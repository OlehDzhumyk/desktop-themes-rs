# SPDX-License-Identifier: GPL-3.0-or-later
# Developer command surface. Run inside the Fedora toolbox (see CONTRIBUTING.md). `just --list`.
set shell := ["bash", "-euo", "pipefail", "-c"]

# list recipes
default:
    @just --list

# everything CI checks, locally
check: fmt-check lint test xtask-check bridge shellcheck privacy ast-grep orphan-rs rust-version theme-schemas

# fast checks for what you changed vs origin/main
check-changed:
    tools/check-changed.sh

# tests: cargo-nextest when installed (failure-only output), else cargo test
test:
    if command -v cargo-nextest >/dev/null; then \
      cargo nextest run --workspace --locked --status-level fail --final-status-level fail && cargo test --workspace --locked --doc; \
    else cargo test --workspace --locked; fi

# format all Rust
fmt:
    cargo fmt --all

fmt-check:
    cargo fmt --all --check

# clippy plus the other linters
lint: clippy bridge-lint

clippy:
    cargo clippy --workspace --locked --all-targets -- -D warnings

bridge-lint:
    cd bridge && npm run lint

# bridge typecheck + lint + unused code/exports (knip)
bridge:
    cd bridge && npm run typecheck && npm run lint && npm run knip

shellcheck:
    git ls-files -z | xargs -0 grep -IlE '^#!.*(ba)?sh' | xargs shellcheck --severity=warning

# personal/machine-specific strings in tracked files (generic + your untracked patterns)
privacy:
    tools/privacy-check.sh --all

# generated files (GSettings schema, accessors, docs/settings.md) match the settings registry
xtask-check:
    cargo xtask check

# regenerate them after editing crates/desk-settings/src/registry.rs
gen:
    cargo xtask gen

# translation template + merge into po/*.po, then the i18n lint
i18n:
    cargo xtask pot
    cargo test -p desk-settings --locked --test i18n_lint

# .rs files that no crate compiles (dead copies of modules), see tools/check-orphan-rs.sh
orphan-rs:
    tools/check-orphan-rs.sh

# rust-version in Cargo.toml equals the toolchain CI and Fedora use (F-4), see tools/check-rust-version.sh
rust-version:
    tools/check-rust-version.sh

# theme .dconf keys exist in their GSettings schemas, see tools/check-theme-dconf-schemas.py
theme-schemas:
    python3 tools/check-theme-dconf-schemas.py

# structural lint rules (tools/ast-grep) and their own tests
ast-grep:
    ast-grep scan
    ast-grep test --skip-snapshot-tests

# workflow lint: actionlint (and zizmor when installed)
workflows:
    actionlint
    if command -v zizmor >/dev/null; then zizmor --persona pedantic .github/workflows; fi

# optional hygiene tools, skipped when not installed
hygiene:
    if command -v typos >/dev/null; then typos; else echo "typos not installed, skipped"; fi
    if command -v cargo-machete >/dev/null; then cargo machete; else echo "cargo-machete not installed, skipped"; fi

# bytes of agent context vs the recorded budget
context-budget:
    @tools/agent-context-bytes.sh

# GNOME Shell end-to-end tests in a podman container (tests/e2e, ADR 0007): just e2e -k clipboard
[positional-arguments]
e2e *args:
    tools/e2e.sh "$@"

# labwc + desk-shell + deskd Wayland end-to-end tests in a container (tests/e2e-wayland): just e2e-wayland -k toggle
[positional-arguments]
e2e-wayland *args:
    tools/e2e-wayland.sh "$@"

# enable the repository's git hooks. They are copied into the common git directory and set by an
# absolute path, so branches and worktrees without .githooks have them too. Rerun after a change.
install-hooks:
    d="$(cd "$(git rev-parse --git-common-dir)" && pwd)/desk-hooks"; mkdir -p "$d"; cp .githooks/* "$d/"; git config core.hooksPath "$d"
    @echo "hooks installed (pre-commit, pre-push)"

# install pinned cargo-nextest and ast-grep into ~/.local/bin
tools:
    tools/install-dev-tools.sh
