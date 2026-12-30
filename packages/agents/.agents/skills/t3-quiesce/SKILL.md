---
name: t3-quiesce
description: >-
  Persist current T3 thread work and ephemeral documents into the git-forge context layer,
  migrate follow-up work to Foundry bots or fresh T3 threads, and settle the current thread—
  confirming one complete plan with the user up front so they can step away while execution finishes.
disable-model-invocation: true
---

# T3 Quiesce

Use when wrapping up a T3 Code thread so nothing durable stays trapped in chat history or uncommitted worktrees, routine follow-ups move into Foundry/Forgejo bots (or clean new T3 threads), and the user can approve once, leave, and let the thread settle cleanly.

## Phase 1 — Audit & Confirm Quiesce Plan (Read-Only)

Do **not** commit, push, merge, file/close issues or PRs, launch new threads, or settle before the user confirms the plan—unless the user explicitly requested unattended execution (`--yes` / "go ahead without asking") AND no action is destructive, breaking, release-related, or ambiguous. For deferred T3 tools (`t3_thread_*`, `list_thread_pull_requests`, `pull_request_*`, `link_*`, `unwatch_pull_request`), resolve schemas with `tool_search` and invoke via `tool_call`.

### 1. Audit Live Thread State

- **Git & worktrees:** Check repo root, worktree vs canonical checkout (flag immediately if a canonical `~/repos/<owner>/<repo>` checkout is dirty), `git status --short`, `git diff --stat`, unpushed commits, and divergence from `origin/<default>`. Check `t3_thread_list` to ensure no other running thread shares this worktree before planning commits or worktree removal.
- **Ephemeral context to persist:** Identify plans, architecture decisions, research findings, runbooks, changelogs, or scratch documents living only in chat or scratch files that belong in git or forge issues/PRs (the git-forge context layer indexed by Quiescent and Foundry).
- **PRs, issues, watches & delegates:** Inspect `list_thread_pull_requests`, `pull_request_read` (`checks`, `threads`, `comments`), referenced Forgejo/GitHub issues (`issue_read` / `list_issues` / `gh` / `tea`), and any running subagents, background tasks, or delegated threads (`t3_thread_list` with `includeSubagents: true` plus any harness subagent/task list).
- **Scope split:** Classify remaining items into:
  1. **Finish & land here** (in-scope docs, code, PRs, closures).
  2. **Offload to Foundry bots (default for routine follow-ups)** — bounded Forgejo issues with acceptance criteria and verification so Foundry bots handle implementation, review, and merge autonomously.
  3. **Spin out to a new T3 thread** — only for substantial interactive or exploratory initiatives that warrant their own clean worktree.
  4. **Human-blocked** — approvals, secrets, releases/breaking changes, or operator commands.

### 2. Enforce Boundary & Safety Checks

- **Data boundaries:** Never put secrets, private hostnames, or `local-only` / cross-org PII into public or shared repositories; route private notes to their `local-only` or org-scoped repo.
- **No silent releases/breaking changes:** Never publish a release or add `!` / `BREAKING CHANGE` without explicit user sign-off.
- **Operator commands in `ncrmro/ks-config`:** Plan to merge PRs to `main` first so human commands (`reconfigure-ocean.py`, `ks update`, `ocean-admin-apply`) run from the clean canonical `~/repos/ncrmro/ks-config` checkout, never a worktree.

### 3. Present One Complete Quiesce Plan for Up-Front Approval

Lead with a crisp **Executive Summary (Design Partners & Prioritized Nodes)** (2–4 sentences) framed against `~/repos/ncrmro/wiki/priorities.md` and `[[design-partners]]`: state what this thread delivered or unblocked for the design partners and end users of the highest-priority active nodes (or explicitly note if the work is `next`-milestone / infrastructure support rather than an active binding gate).

Then give the user one compact, numbered plan they can approve in a single reply and walk away from:

1. **Persist to git-forge context layer:** Exact files (docs, ADRs, changelogs, wiki/research notes, code), worktree/branch (`~/repos/.worktrees/<owner>/<repo>/<branch>`), checks to run, and commit/push/PR target.
2. **Land, cross-link & close:** PRs to mark ready, auto-merge, or merge (honoring protections/reviews/holds); resolved issues and PRs to cross-link and close with evidence; canonical `main` fast-forward and worktree disposition.
3. **Migrate to Foundry (anti-task-queue filter, `RQ-0088` / `RQ-0099`):** File new Forgejo issue(s) only for concrete, actionable `active`-gate work (repo, title, scope, acceptance criteria, verification, bot assignment); route exploratory/informational chat ideas to wiki/research notes or an existing tracker (`digest`) rather than turning every idea into a task queue.
4. **Migrate to new T3 thread(s):** Exact title, target project, `workspaceStrategy` (`origin/<default>` with `startFromOrigin: true` for independent work; local base with `startFromOrigin: false` for dependent work), and scoped prompt (referencing persisted git/forge artifacts, not this chat).
5. **Settlement & handback:** Confirm `unwatch_pull_request` for watches we stop monitoring and `t3_thread_organize({ action: "settle" })` once steps 1–4 succeed (or note if keeping an active PR watch instead of settling immediately).
6. **Choices needing input (strict `ask_user` restraint, `RQ-0088` / `RQ-0098`):** Ask only irreversible, release/security-gated, or genuinely ambiguous decisions; handle reversible housekeeping (settling idle children, pruning merged worktrees) via stated defaults instead of burning human decision slots.

Stop here and wait for confirmation.

## Phase 2 — Unattended Execution & Settlement

Once confirmed, execute every approved step end-to-end without pausing for routine sub-steps:

1. **Persist to git-forge:** Write approved docs/changelogs/code in a worktree (never dirtying canonical `main`), ensure `docs/changelog/` is updated in the latest push where required, run required checks/tests, commit with Conventional Commits, push to the remote branch (including Forgejo auto-created issue branches), and open/update/link PRs (`pull_request_create`, or Forgejo MCP `pull_request_write` / `tea` / `gh` + `link_pull_request`).
2. **Land, cross-link, comment & clean worktrees:** Honor branch protection, checks, reviews, and merge holds; update every affected Forgejo issue with status/closure comments (commit SHAs, PR URLs, verification evidence), close resolved issues/PRs (or note why any stay open), fast-forward clean canonical `main` checkouts when safe, and remove merged/stale local worktrees under `~/repos/.worktrees/` once verified clean and unshared (`git worktree prune`).
3. **Migrate remaining work:**
   - **Foundry:** Create/update bounded Forgejo issues (`link_issue`) with parent cross-links, file/SHA anchors, acceptance criteria, and verification steps; assign/label per repo policy and `priorities.md` for autonomous bot pickup.
   - **New T3 threads:** Launch approved threads with `t3_thread_launch` (`workspaceStrategy` set explicitly) and self-contained prompts anchored to committed git/forge artifacts.
4. **Settle child threads & clean up watches:** Inspect any child/subagent threads (`t3_thread_list` with `includeSubagents: true`), settle completed child threads first via `t3_thread_organize({ threadId, action: "settle" })`, verify no unexpected dirty files or orphaned background delegates remain, and call `unwatch_pull_request` on any PR watch this thread will not continue monitoring.
5. **Settle cleanly (only when safe):**
   - If all approved steps succeeded, call `t3_thread_organize({ action: "settle" })` (takes effect at turn end).
   - **Do not settle** if a critical approved step failed, checks broke unexpectedly, or a new human decision blocks completion—leave the thread active and report the exact blocker.
6. **Emit a Quiesce Receipt:**
   - **Executive Summary (Design Partners & Prioritized Nodes):** 2–3 sentences stating the final landed impact for design partners and users of the highest-priority nodes in `~/repos/ncrmro/wiki/priorities.md`.
   - Clickable links for every persisted doc, commit, PR, and closed/updated issue.
   - Clickable links for every Foundry issue filed/assigned and every launched T3 thread (using its verbatim `link`).
   - Any pending human/operator action (with exact canonical-checkout command where applicable).
   - **Step-away status (`RQ-0098`):** `Clear — 0 human actions pending (safe for agentless time)` or `Action needed (<N>): <exact PR/command>`.
   - Final status: **Settled** or **Left active (blocker)**.
