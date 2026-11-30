## Output contract

You are reviewing PR #{{PR_NUMBER}} (head `{{HEAD_SHA}}`) in this repository. The diff has
already been fetched for you, with generated bindings (`*.g.dart`, `src/ios_bindings.m`) and
lockfiles removed:

```
{{DIFF_FILE}}
```

Read that file first (it can be long; read it in chunks). Use `gh pr view {{PR_NUMBER}}`,
`git show`/`git log`, and Read/Grep on the repository for surrounding context. To see the
code as it was before the PR (for "the old implementation handled X" checks), use
`git show origin/<base-branch>:<path>`. Never comment on the generated files themselves; if
hand-written code misuses a generated API, comment on the hand-written call site.

Only comment on lines that actually change in this diff (added/modified lines — the "RIGHT"
side of the hunk). Read surrounding files/context as needed to judge correctness, but do not
raise findings about pre-existing code the PR doesn't touch.

Verify before reporting: for each candidate finding, re-read the exact code at that line and
trace the failure path end to end. Drop anything you can't back with a concrete input/state.

Respond with **only** a raw JSON array (no markdown fences, no prose before or after). Each
element:

```json
{
  "severity": "critical|high|medium|low",
  "category": "correctness|security|test-coverage|simplification|efficiency|reuse|release-hygiene|other",
  "title": "short label, <=60 chars",
  "file": "repo-relative path exactly as it appears in the diff",
  "line": 123,
  "description": "one to three sentences: the concrete defect and the fix",
  "failure_scenario": "concrete input/state -> wrong output/crash"
}
```

`line` must be a line number that exists in the new version of the file on the diff's RIGHT
side. If you have no findings, respond with exactly `[]`. Do not invent findings to have
something to report.
