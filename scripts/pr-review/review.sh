#!/usr/bin/env bash
# Local PR reviewer.
#
# Fans out specialist Claude Code review passes over a GitHub PR's diff (security,
# test-coverage, hygiene, and whichever of android/ios/web/dart/docs apply to the changed
# files), synthesizes the results with a primary reviewer pass, and posts the surviving
# findings as ONE PR review with inline comments. Modeled on the "LLM as one bounded,
# structured-output stage in a normal pipeline" pattern from
# https://www.huuhka.net/building-your-own-pr-reviewer-with-coding-agents/, right-sized to a
# single local script instead of a hosted event-driven service.
#
# Pipeline:
#   1. Fetch the diff once, drop generated/lock files, and index every RIGHT-side line.
#   2. Run the specialists in parallel (read-only tools) against that filtered diff.
#   3. Synthesize with the primary reviewer, which also sees the PR's existing review
#      comments so re-runs don't repeat findings that were already raised.
#   4. Validate each finding's file:line against the diff locally; in-diff findings become
#      inline comments, the rest go in the review body. Post a single COMMENT review.
#
# Usage:
#   scripts/pr-review/review.sh <pr-number> [--dry-run] [--keep]
#     --dry-run  print findings, post nothing
#     --keep     keep the work directory (diff, raw/final findings, logs) for inspection
#   REVIEW_MODEL=<model>  optional model override passed to every claude call
#
# Requires: gh (authenticated), jq, perl, claude (Claude Code CLI, logged in).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROMPTS_DIR="$SCRIPT_DIR/prompts"

# Diff sections for these paths are dropped before review: generated bindings, lockfiles and
# Xcode project churn add tens of thousands of lines with nothing a reviewer can act on.
GENERATED_RE='(\.g\.dart$|/src/ios_bindings\.m$|(^|/)pubspec\.lock$|(^|/)package-lock\.json$|(^|/)Podfile\.lock$|\.pbxproj$)'

usage() {
  echo "Usage: $0 <pr-number> [--dry-run] [--keep]" >&2
  exit 1
}

[[ $# -ge 1 ]] || usage
PR="$1"
shift
DRY_RUN=false
KEEP=false
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=true ;;
    --keep) KEEP=true ;;
    *) usage ;;
  esac
done

for bin in gh jq perl claude; do
  command -v "$bin" >/dev/null 2>&1 || { echo "error: '$bin' is required on PATH" >&2; exit 1; }
done

REPO="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
echo "==> Reviewing $REPO#$PR"

PR_JSON="$(gh pr view "$PR" --json headRefOid,files)"
HEAD_SHA="$(jq -r '.headRefOid' <<<"$PR_JSON")"
FILES="$(jq -r '.files[].path' <<<"$PR_JSON")"

WORKDIR="$(mktemp -d)"
cleanup() {
  if $KEEP; then echo "==> Work directory kept: $WORKDIR"; else rm -rf "$WORKDIR"; fi
}
trap cleanup EXIT

# --- 1. diff: fetch once, filter generated files, index RIGHT-side lines ---
gh pr diff "$PR" >"$WORKDIR/full.diff"
awk -v re="$GENERATED_RE" '
  /^diff --git / { path = $4; sub(/^b\//, "", path); skip = (path ~ re) }
  !skip { print }
' "$WORKDIR/full.diff" >"$WORKDIR/pr.diff"

# "path<TAB>line" for every added or context line on the new side: the only lines GitHub
# accepts an inline comment on.
awk '
  /^diff --git / { path = $4; sub(/^b\//, "", path); next }
  /^\+\+\+ / || /^--- / { next }
  /^@@ / { split($3, a, ","); line = substr(a[1], 2) + 0; next }
  /^\+/ || /^ / { print path "\t" line; line++; next }
' "$WORKDIR/pr.diff" >"$WORKDIR/right_lines.tsv"

REVIEWED_FILES="$(awk '/^diff --git / { p = $4; sub(/^b\//, "", p); print p }' "$WORKDIR/pr.diff")"
GENERATED_FILES="$(grep -E "$GENERATED_RE" <<<"$FILES" || true)"

echo "==> Files changed: $(wc -l <<<"$FILES" | tr -d ' ') ($(wc -l <"$WORKDIR/full.diff" | tr -d ' ') diff lines," \
  "$(wc -l <"$WORKDIR/pr.diff" | tr -d ' ') after dropping generated files)"
sed 's/^/    /' <<<"$REVIEWED_FILES"
if [[ -n "$GENERATED_FILES" ]]; then
  echo "    (generated/lock files, not reviewed:)"
  sed 's/^/      /' <<<"$GENERATED_FILES"
fi

# Existing inline review comments, so the synthesis pass can skip findings already raised.
gh api --paginate "repos/$REPO/pulls/$PR/comments" \
  | jq -s '[.[][] | {path, line: (.line // .original_line), outdated: (.line == null), body: (.body | .[0:600])}]' \
    >"$WORKDIR/existing_comments.json"
echo "==> Existing inline review comments: $(jq 'length' "$WORKDIR/existing_comments.json")"

# --- 2. pick specialists based on touched (non-generated) paths ---
SPECIALISTS=(security tests hygiene)
NEEDS_DOCS=false
grep -q '^packages/credential_manager_android/' <<<"$REVIEWED_FILES" && { SPECIALISTS+=(android); NEEDS_DOCS=true; }
grep -q '^packages/credential_manager_ios/' <<<"$REVIEWED_FILES" && { SPECIALISTS+=(ios); NEEDS_DOCS=true; }
grep -q '^packages/credential_manager_web/' <<<"$REVIEWED_FILES" && { SPECIALISTS+=(web); NEEDS_DOCS=true; }
grep -qE '\.dart$' <<<"$REVIEWED_FILES" && { SPECIALISTS+=(dart); NEEDS_DOCS=true; }
# pubspec.yaml changes alone (e.g. a version bump with no code) don't need the API/setup-docs
# reviewer — NEEDS_DOCS is only set by an actual source-surface change above.
$NEEDS_DOCS && SPECIALISTS+=(docs)

echo "==> Specialists: ${SPECIALISTS[*]}"

# Read-only: no bypassPermissions (it ignores the allowlist). In -p mode anything not allowed
# here is denied, and the edit tools are explicitly disallowed on top.
CLAUDE_FLAGS=(
  --allowedTools "Read Grep Glob Bash(gh pr diff:*) Bash(gh pr view:*) Bash(git log:*) Bash(git show:*) Bash(git diff:*)"
  --disallowedTools "Edit Write NotebookEdit"
  --add-dir "$WORKDIR"
  --output-format json
)
if [[ -n "${REVIEW_MODEL:-}" ]]; then CLAUDE_FLAGS+=(--model "$REVIEW_MODEL"); fi

render_prompt() {
  local file="$1"
  local text
  text="$(cat "$PROMPTS_DIR/_schema.md" "$file")"
  text="${text//\{\{PR_NUMBER\}\}/$PR}"
  text="${text//\{\{DIFF_FILE\}\}/$WORKDIR/pr.diff}"
  text="${text//\{\{HEAD_SHA\}\}/$HEAD_SHA}"
  printf '%s' "$text"
}

# Pull the JSON array out of a model reply, tolerating markdown fences or stray prose.
extract_json_array() {
  local raw sliced
  raw="$(cat)"
  if jq -e 'type == "array"' >/dev/null 2>&1 <<<"$raw"; then
    printf '%s' "$raw"
    return 0
  fi
  sliced="$(perl -0777 -ne 'print $1 if /(\[.*\])/s' <<<"$raw")"
  jq -e 'type == "array"' >/dev/null 2>&1 <<<"$sliced" || return 1
  printf '%s' "$sliced"
}

run_specialist() {
  local name="$1"
  local out_file="$WORKDIR/${name}.json"
  echo "    -> running $name reviewer..."
  local prompt
  prompt="$(render_prompt "$PROMPTS_DIR/${name}.md")"
  if claude "${CLAUDE_FLAGS[@]}" -p "$prompt" >"$WORKDIR/${name}.raw" 2>"$WORKDIR/${name}.log" \
    && jq -r '.result' "$WORKDIR/${name}.raw" | extract_json_array >"$out_file"; then
    return 0
  fi
  echo "    !! $name reviewer failed or returned no JSON array (see ${name}.log / ${name}.raw; rerun with --keep)" >&2
  echo "[]" >"$out_file"
  touch "$WORKDIR/${name}.failed"
}

pids=()
for s in "${SPECIALISTS[@]}"; do
  run_specialist "$s" &
  pids+=($!)
done
for pid in "${pids[@]}"; do
  wait "$pid"
done

echo "==> Specialist findings:"
FAILED=0
SPEC_FILES=()
for s in "${SPECIALISTS[@]}"; do
  SPEC_FILES+=("$WORKDIR/${s}.json")
  if [[ -e "$WORKDIR/${s}.failed" ]]; then
    echo "    $s: FAILED"
    FAILED=$((FAILED + 1))
  else
    echo "    $s: $(jq 'length' "$WORKDIR/${s}.json")"
  fi
done
if [[ "$FAILED" -eq "${#SPECIALISTS[@]}" ]]; then
  echo "error: every specialist failed; not posting anything." >&2
  KEEP=true
  exit 1
fi

RAW_FINDINGS="$(jq -s 'add' "${SPEC_FILES[@]}")"
echo "$RAW_FINDINGS" >"$WORKDIR/raw_findings.json"

if [[ "$(jq 'length' <<<"$RAW_FINDINGS")" -eq 0 ]]; then
  echo "==> No specialist findings. Nothing to synthesize or post."
  exit 0
fi

# --- 3. synthesize ---
echo "==> Synthesizing findings with primary reviewer..."
SYNTH_PROMPT="$(render_prompt "$PROMPTS_DIR/primary.md")"
SYNTH_PROMPT="${SYNTH_PROMPT//\{\{FINDINGS_JSON\}\}/$RAW_FINDINGS}"
SYNTH_PROMPT="${SYNTH_PROMPT//\{\{EXISTING_COMMENTS_JSON\}\}/$(cat "$WORKDIR/existing_comments.json")}"

if ! FINAL_JSON="$(claude "${CLAUDE_FLAGS[@]}" -p "$SYNTH_PROMPT" 2>"$WORKDIR/primary.log" \
  | jq -r '.result' | extract_json_array)"; then
  echo "error: primary reviewer failed or returned no JSON array (see primary.log)" >&2
  KEEP=true
  exit 1
fi
FINAL_JSON="$(jq 'map(. as $f | . + {_rank: ((["critical","high","medium","low"] | index($f.severity)) // 4)})
                  | sort_by(._rank) | map(del(._rank))' <<<"$FINAL_JSON")"
echo "$FINAL_JSON" >"$WORKDIR/final.json"

COUNT="$(jq 'length' <<<"$FINAL_JSON")"
echo "==> $COUNT finding(s) after synthesis"
if [[ "$COUNT" -eq 0 ]]; then echo "Nothing to post."; exit 0; fi

# --- 4. validate lines locally, then post one review ---
INLINE='[]'
OUTSIDE=''
while IFS= read -r finding; do
  title="$(jq -r '.title' <<<"$finding")"
  severity="$(jq -r '.severity' <<<"$finding")"
  category="$(jq -r '.category // "general"' <<<"$finding")"
  file="$(jq -r '.file' <<<"$finding")"
  line="$(jq -r '.line' <<<"$finding")"
  desc="$(jq -r '.description' <<<"$finding")"
  scenario="$(jq -r '.failure_scenario // empty' <<<"$finding")"

  body="**[$severity] $title** _(${category})_

${desc}"
  if [[ -n "$scenario" ]]; then body="$body

**Failure scenario:** $scenario"; fi

  if [[ "$line" =~ ^[0-9]+$ ]] && grep -qxF "$(printf '%s\t%s' "$file" "$line")" "$WORKDIR/right_lines.tsv"; then
    echo "[$severity] $file:$line — $title"
    INLINE="$(jq --arg p "$file" --argjson l "$line" --arg b "$body" \
      '. + [{path: $p, line: $l, side: "RIGHT", body: $b}]' <<<"$INLINE")"
  else
    echo "[$severity] $file:$line — $title  (not on a diff line; goes in the review body)"
    OUTSIDE="$OUTSIDE
- **[$severity] \`$file:$line\` — $title** _(${category})_: $desc"
  fi
done < <(jq -c '.[]' <<<"$FINAL_JSON")

REVIEW_BODY="Automated review (\`scripts/pr-review\`; specialists: ${SPECIALISTS[*]}) of \`${HEAD_SHA:0:7}\`: $COUNT finding(s), $(jq 'length' <<<"$INLINE") inline. Generated bindings and lockfiles were not reviewed."
if [[ -n "$OUTSIDE" ]]; then REVIEW_BODY="$REVIEW_BODY

Findings on lines outside the diff:
$OUTSIDE"; fi
if [[ "$FAILED" -gt 0 ]]; then REVIEW_BODY="$REVIEW_BODY

_Note: $FAILED specialist pass(es) failed, so this review may be incomplete._"; fi

if $DRY_RUN; then
  echo "==> Dry run: nothing posted."
  exit 0
fi

jq -n --arg sha "$HEAD_SHA" --arg body "$REVIEW_BODY" --argjson comments "$INLINE" \
  '{commit_id: $sha, event: "COMMENT", body: $body, comments: $comments}' >"$WORKDIR/review.json"
if url="$(gh api -X POST "repos/$REPO/pulls/$PR/reviews" --input "$WORKDIR/review.json" -q .html_url)"; then
  echo "==> Posted review: $url"
else
  # GitHub rejects the whole review if any inline anchor is invalid; fall back to one comment.
  echo "    (review with inline comments was rejected; posting everything as one PR comment)" >&2
  ALL="$(jq -r '.[] | "- **[\(.severity)] `\(.file):\(.line)` — \(.title)** _(\(.category // "general"))_: \(.description)"' <<<"$FINAL_JSON")"
  gh pr comment "$PR" --body "$REVIEW_BODY

$ALL" >/dev/null
  echo "==> Posted fallback PR comment."
fi
