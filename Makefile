# Git exports GIT_DIR/GIT_INDEX_FILE/GIT_WORK_TREE to hooks (always GIT_DIR in a linked worktree). Flutter's own
# version check is a git query against the SDK checkout, so an inherited GIT_DIR makes it report 0.0.0-unknown
# and pub resolution fails; clear them so the pre-commit hooks behave like a normal shell.
MELOS := env -u GIT_DIR -u GIT_INDEX_FILE -u GIT_WORK_TREE PATH="$$PATH:$$HOME/.pub-cache/bin" melos

.PHONY: bootstrap format format-check analyze lint-ios lint-android lint check gen-android gen-ios gen pr-review

## Install melos (if needed) and bootstrap the workspace
bootstrap:
	dart pub global activate melos
	$(MELOS) bootstrap

## Format all Dart sources in place (explicit 120-column width)
format:
	$(MELOS) run format:fix

## Check Dart formatting without modifying files (explicit 120-column width; fails if anything is unformatted)
format-check:
	$(MELOS) run format

## Run flutter analyze across every package
analyze:
	$(MELOS) run analyze

## Run SwiftLint on credential_manager_ios (must be installed: brew install swiftlint)
lint-ios:
	cd packages/credential_manager_ios && swiftlint lint --strict

## Run Detekt on credential_manager_android
lint-android:
	cd packages/credential_manager_android/android && ./gradlew detekt --no-daemon

## Run all native linters (SwiftLint + Detekt)
lint: lint-ios lint-android

## Run everything CI checks: format, analyze, and native lint
check: format-check analyze lint

## Regenerate the Android jnigen bindings (lib/src/third_party/android_bindings.g.dart). Needs the Android SDK + JDK;
## jnigen resolves the Gradle classpath through the example app itself.
gen-android:
	cd packages/credential_manager_android && dart run tool/jnigen.dart

## Regenerate the iOS ffigen bindings (lib/src/third_party/ios_bindings.g.dart + src/ios_bindings.m). macOS + Xcode only.
gen-ios:
	cd packages/credential_manager_ios && dart run tool/ffigen.dart

## Regenerate all native-interop bindings, then reformat
gen: gen-android gen-ios format

## Run the local AI PR reviewer against a PR number (requires gh, jq, perl, claude).
## Usage: make pr-review PR=123 [DRY_RUN=1] [KEEP=1]   (REVIEW_MODEL=<model> to override the model)
pr-review:
	@if [ -z "$(PR)" ]; then echo "usage: make pr-review PR=<number> [DRY_RUN=1] [KEEP=1]" >&2; exit 1; fi
	scripts/pr-review/review.sh $(PR) $(if $(DRY_RUN),--dry-run,) $(if $(KEEP),--keep,)
