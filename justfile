# worktreeflow — Git workflow manager for feature branches using worktrees
# Delegates to Makefile to preserve single-source quality gates.

default:
    @just --list

# Run tests
[group('test')]
test:
    make test

# Run linting checks (ruff check + format --check)
[group('quality')]
lint:
    make lint

# Run type checking (ty)
[group('quality')]
typecheck:
    make typecheck

# Run tests with coverage report
[group('test')]
coverage:
    make coverage

# Run dependency vulnerability audit (pip-audit)
[group('security')]
audit:
    make audit

# Run all quality, test, coverage, and audit checks
[group('workflow')]
check:
    make check

# Run local CI parity checks for the current OS (override via LOCAL_CI_OS_OVERRIDE=Linux|Darwin; pass --dry-run to preview)
[group('workflow')]
[positional-arguments]
ci-local *args:
    #!/usr/bin/env bash
    set -euo pipefail
    dry_run=0
    for arg in "$@"; do
        case "$arg" in
            --dry-run) dry_run=1 ;;
            *) echo "Unknown option for ci-local: $arg (supported: --dry-run)" >&2; exit 2 ;;
        esac
    done
    raw_os="${LOCAL_CI_OS_OVERRIDE:-$(uname -s)}"
    case "$raw_os" in
        Darwin|darwin|macOS|macos) target_os="macos" ;;
        Linux|linux)               target_os="linux" ;;
        *) echo "Unsupported OS for ci-local: ${raw_os}" >&2; exit 1 ;;
    esac
    echo "[ci-local] target_os=${target_os} (portable suite)"
    if [ "$dry_run" -eq 1 ]; then
        echo "[ci-local] DRY RUN:"
        echo "  just lint"
        echo "  just typecheck"
        echo "  just coverage"
        echo "  just audit"
        exit 0
    fi
    command -v make >/dev/null 2>&1 || { echo "ERROR: make not found on PATH." >&2; exit 1; }
    command -v uv >/dev/null 2>&1 || { echo "ERROR: uv not found. Install via: brew install uv (or curl -LsSf https://astral.sh/uv/install.sh | sh)" >&2; exit 1; }
    just lint
    just typecheck
    just coverage
    just audit
