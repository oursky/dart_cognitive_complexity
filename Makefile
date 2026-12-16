DART ?= dart

.PHONY: help deps test e2e lint format check publish-dry-run

help: ## List the targets.
	@grep -E '^[a-z0-9-]+:.*## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*## "}; {printf "  %-16s %s\n", $$1, $$2}'

deps: ## Fetch dependencies.
	$(DART) pub get

test: ## Run the unit tests.
	$(DART) test

e2e: ## Run the end-to-end tests: dart analyze with the plugin (about 15 s).
	$(DART) test --run-skipped -t e2e

lint: ## Analyze, and check the formatting.
	$(DART) analyze
	$(DART) format --output=none --set-exit-if-changed .

format: ## Format the Dart files.
	$(DART) format .

check: lint test e2e ## Run lint, test and e2e. Run this before a release.

publish-dry-run: ## Check what dart pub publish would upload.
	$(DART) pub publish --dry-run
