# desktop-themes-rs: notes for AI agents

A desktop theme and features manager (GNOME first), GPL-3.0-or-later, developed on Silverblue:
a Rust workspace, the GNOME Shell extension in `bridge/` and the themes in `themes/`.
`CLAUDE.md` only imports this file.

- Read [docs/decisions.md](docs/decisions.md) (owner decisions) before you propose or start work.
- [Architecture](docs/architecture.md), [ADRs](docs/adr/), [specs](docs/spec/README.md),
  [glossary](docs/spec/glossary.md), [theme modules](docs/module-system.md).

## Ways to hurt yourself

1. **Never kill by pattern** (`pkill`, `killall`, `pgrep | kill`, a PID found by name). Kill only
   PIDs you spawned and recorded.
2. **Never write to the live session**: `dconf write|reset`, `gsettings set|reset`,
   `themes apply|reset`, `gio::Settings::set_*`, a gnome-shell restart. Test through
   `tools/headless/run.sh`, with a fake `HOME` and `DESKTOP_THEMES_ROOT`: `run.sh` alone leaves your
   files open to `themes` ([CONTRIBUTING.md](CONTRIBUTING.md)). `tools/integration-test.sh`: VM only.
3. **The repo is public.** No user or host names, home paths, IPs, SSIDs or e-mail (commit with the
   GitHub noreply address), nothing about a private theme, also in queries to outside services. Use placeholders (`/home/user`).
4. **An experimental theme** (`EXPERIMENTAL=true`) needs the user's yes in this conversation.
5. **Copy** generated GTK files into `~/.config/gtk-4.0`, never link them: Flatpak apps cannot
   read the link target ([ADR 0004](docs/adr/0004-design-tokens-generate-libadwaita-css.md)).
6. **`scripts/bootstrap.sh` replaces the installed binaries.** Run `target/debug/...` instead.
7. **Never commit generated or third-party assets** (`themes/*/gtk4`, icons, fonts, Apple or
   Microsoft material). `scripts/` download them at pinned revisions.

The hook `.claude/hooks/guard.sh` catches only the plain cases.

## Hit every surface

Before you call work done, say which of these applied:

- Skins `macos`, `windows11`, `default`, in the bridge and `docs/features.md`.
- CLI, window, quick-settings toggle, D-Bus service: a feature in one usually belongs in all.
- Strings: English ids, Ukrainian in `po/uk.po` (`just i18n`). Settings: `crates/desk-settings`,
  then `just gen`; never hand-edit generated files.
- Accessibility: labels, keyboard, focus order, contrast.
- Docs, CHANGELOG `Unreleased`, an ADR for a new decision.
- Revert and rollback; INHERITS chains; mixed modules.

## Verifying

- `just check-changed` (changed code only); CI runs the full suite.
- On Linux, build and test in the Fedora toolbox (`toolbox run -c <name> ...`).
- GNOME Shell end-to-end tests only in the container (`just e2e`).
- No `sleep` or polling in tests; wait on an event or a value.
- Generated CSS and palettes have snapshots in `crates/theme-tokens/tests`; review an intended diff.
- SPDX header on every file; give the reason for a new dependency in the PR.

## Commits and PRs

- The coordinator pushes `{feat,fix,chore,docs,build,ci,daily,task}/*` and merges green, reviewed
  PRs. Workers never push. All else: the maintainer.
- Never commit `HANDOFF*.md`.
- This file, `CLAUDE.md` and `.claude/**/*.md` have a size budget: cut before you add.
