<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Owner decisions

This is the one place for decisions of the owner that are not an [ADR](adr/README.md).
A decision has one record. The commit that replaces a decision deletes the old text.

| Date | Decision |
|---|---|
| 2026-12-23 | Agents push only work branches. The coordinator merges its own green, reviewed PRs. Record: [AGENTS.md, "Commits and PRs"](../AGENTS.md#commits-and-prs). |
| 2026-12-23 | No GitHub branch protection. Do not propose it again. |
| 2026-12-23 | The fuller agent process is approved: a coordinator, at most 2 workers in worktrees, task files in `tasks/`, review, CI/CD. 2026-12-24: it waits until the first VM run of the KDE trial. |
| 2026-12-23 | The local branches `rescue/*` hold unmerged work. Keep them until the owner decides. |
| 2026-12-24 | desktop-themes-rs stays the main product while a separate KDE Plasma desktop trial runs. Decide again after its first VM run. |
