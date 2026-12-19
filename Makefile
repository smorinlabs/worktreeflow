.PHONY: test lint format typecheck coverage audit check build clean help completions-bash completions-zsh completions-fish version bump-patch bump-minor bump-major release ci-deps lefthook-install lefthook-run install-local install-pypi update-pypi uninstall

help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

test: ## Run tests
	uv run pytest tests/ -v --tb=short

lint: ## Run linting checks
	uv run ruff check src/ tests/
	uv run ruff format --check src/ tests/

format: ## Auto-format code
	uv run ruff format src/ tests/
	uv run ruff check --fix src/ tests/

typecheck: ## Run type checking
	uv run ty check src/worktreeflow/

coverage: ## Run tests with coverage report
	uv run pytest tests/ --cov=worktreeflow --cov-report=term-missing --cov-fail-under=35 -v --tb=short

audit: ## Run dependency vulnerability audit (pip-audit)
	uv export --no-emit-project --format requirements.txt | uv run pip-audit --disable-pip --require-hashes -r /dev/stdin

check: lint typecheck coverage audit ## Run all quality, test, coverage, and audit checks

build: ## Build the package
	uv build

clean: ## Remove build artifacts
	rm -rf dist/ build/ *.egg-info src/*.egg-info
	find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name '*.pyc' -delete 2>/dev/null || true

version: ## Show current version
	uv run python -c "from importlib.metadata import version; print(version('worktreeflow'))"

bump-patch: ## Bump patch version (e.g. 0.3.0 → 0.3.1)
	uv run python scripts/bump_version.py patch

bump-minor: ## Bump minor version (e.g. 0.3.0 → 0.4.0)
	uv run python scripts/bump_version.py minor

bump-major: ## Bump major version (e.g. 0.3.0 → 1.0.0)
	uv run python scripts/bump_version.py major

release: ## Sync, commit, tag (run make bump-* first)
	uv sync
	$(eval VERSION := $(shell uv run python -c "from importlib.metadata import version; print(version('worktreeflow'))"))
	git add pyproject.toml
	git commit -m "chore: bump version to $(VERSION)"
	git tag "v$(VERSION)"
	@echo ""
	@echo "Created tag v$(VERSION)."
	@echo "Run 'git push && git push --tags' to publish."

completions-bash: ## Generate bash completions
	_WTF_COMPLETE=bash_source uv run wtf

completions-zsh: ## Generate zsh completions
	_WTF_COMPLETE=zsh_source uv run wtf

completions-fish: ## Generate fish completions
	_WTF_COMPLETE=fish_source uv run wtf

ci-deps: ## Install CI/dev dependencies (lefthook, actionlint)
	@echo "Checking CI dependencies..."
	@command -v uv >/dev/null 2>&1 && echo "  uv: installed" || { echo "  uv: installing..."; curl -LsSf https://astral.sh/uv/install.sh | sh; }
# Neither tool gets a `curl | ...` script fallback. Piping a download into a
# shell reports success when the download produced nothing: a network failure
# gives empty input and the shell exits 0, so make sees an install that never
# happened. lefthook additionally has no script left to fetch (2.x removed
# install.sh; the old URL 404s). actionlint's script exists but defaults to
# writing the binary into the current directory, not onto PATH, so it would
# drop an untracked binary in the repo root while `lefthook.yml` still calls
# bare `actionlint` and fails. Both branches therefore fail with guidance.
	@if command -v lefthook >/dev/null 2>&1; then echo "  lefthook: installed"; \
	elif command -v brew >/dev/null 2>&1; then echo "  lefthook: installing via brew..."; brew install lefthook; \
	else echo "  lefthook: not found. Install via 'brew install lefthook', 'npm install -g lefthook', or see https://lefthook.dev/install/"; exit 1; fi
	@if command -v actionlint >/dev/null 2>&1; then echo "  actionlint: installed"; \
	elif command -v brew >/dev/null 2>&1; then echo "  actionlint: installing via brew..."; brew install actionlint; \
	else echo "  actionlint: not found. Install via 'brew install actionlint', or see https://github.com/rhysd/actionlint/blob/main/docs/install.md"; exit 1; fi
	uv sync --group dev
	@echo "All CI dependencies ready."

lefthook-install: ## Install and activate lefthook pre-commit hooks
	@command -v lefthook >/dev/null 2>&1 || { echo "lefthook not found. Run 'make ci-deps' first."; exit 1; }
	lefthook install
	@echo "Lefthook pre-commit hooks activated."

lefthook-run: ## Manually run all lefthook pre-commit checks
	@command -v lefthook >/dev/null 2>&1 || { echo "lefthook not found. Run 'make ci-deps' first."; exit 1; }
	lefthook run pre-commit --all-files

install-local: ## Install from local repo (editable, changes reflected immediately)
	uv tool install -e .
	@echo ""
	@echo "Installed worktreeflow from local source (editable mode)."
	@uv tool list 2>/dev/null | grep -E '^worktreeflow ' \
	  || { echo "  ERROR: worktreeflow is not listed by 'uv tool list'"; exit 1; }
	@command -v wtf >/dev/null 2>&1 \
	  || echo "  Note: 'wtf' is not on PATH yet — run: uv tool update-shell"
	@echo "  Local code changes are reflected immediately."
	@echo ""
	@echo "Quick reference:"
	@echo "  wtf --help        Show all commands"
	@echo "  wtf doctor        Check your environment"
	@echo "  wtf tutorial      Interactive tutorial"
	@echo "  wtf quickstart    Quick start guide"
	@echo "  wtf new FEATURE   Create a feature worktree"
	@echo "  wtf pub           Publish your branch"
	@echo "  wtf pr            Create a pull request"
	@echo "  wtf up            Update worktree with upstream"
	@echo "  wtf clean         Clean up after merge"

install-pypi: ## Install or upgrade worktreeflow from PyPI
	uv tool install --upgrade worktreeflow
	@echo ""
	@uv tool list 2>/dev/null | grep -E '^worktreeflow ' \
	  || { echo "  ERROR: worktreeflow is not listed by 'uv tool list'"; exit 1; }
	@command -v wtf >/dev/null 2>&1 \
	  || echo "  Note: 'wtf' is not on PATH yet — run: uv tool update-shell"
	@echo ""
	@echo "Quick reference:"
	@echo "  wtf --help        Show all commands"
	@echo "  wtf doctor        Check your environment"
	@echo "  wtf tutorial      Interactive tutorial"
	@echo "  wtf quickstart    Quick start guide"
	@echo "  wtf new FEATURE   Create a feature worktree"
	@echo "  wtf pub           Publish your branch"
	@echo "  wtf pr            Create a pull request"
	@echo "  wtf up            Update worktree with upstream"
	@echo "  wtf clean         Clean up after merge"

update-pypi: install-pypi ## Update worktreeflow from PyPI (alias for install-pypi)

uninstall: ## Uninstall worktreeflow
	uv tool uninstall worktreeflow
