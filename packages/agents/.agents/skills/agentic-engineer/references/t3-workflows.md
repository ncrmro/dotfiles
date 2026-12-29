# Bespoke T3 Workflows (`reorient`, `quiesce`, & `supervisor`)

Shared reference for personal T3 Code thread workflows alongside the standalone manual-only `/t3-reorient`, `/t3-quiesce`, and `/t3-supervisor` skills. Add new personal T3/operator workflows here and register them in `../SKILL.md`.

**Local & GitHub source:** `~/repos/ncrmro/dotfiles/packages/agents/.agents/skills/agentic-engineer/references/t3-workflows.md` (`https://github.com/ncrmro/dotfiles`).

For deferred T3 tools (`t3_thread_*`, `list_thread_pull_requests`, `pull_request_*`, `link_*`, `unwatch_pull_request`), resolve schemas with `tool_search` and invoke via `tool_call`. Always refer to every T3 thread using its returned `link` verbatim (never a bare title or raw ID).

---

## 1. Workflow: `reorient` (Standalone `/t3-reorient`)

Use when resuming a paused thread, syncing before a rebase/PR/merge, or checking whether sibling T3 threads or upstream commits have changed the ground under this thread.

**Read-only by default:** Never rebase, reset, commit, push, merge, close issues/PRs, interrupt other threads, or edit files during `reorient` unless explicitly asked in the same prompt.

### 1.1 Snapshot Local Workspace & Upstream Drift

1. Inspect the active repo root, worktree path, branch, `git status --short`, `git worktree list`, and `git stash list`.
2. Run a read-only `git fetch origin --prune` when the remote is configured and reachable (otherwise fall back to existing tracking refs and note that fetch was skipped).
3. Compare `HEAD` against `origin/<default>`:
   - Ahead/behind counts (`git rev-list --left-right --count origin/<default>...HEAD`).
   - Recent commits landed on `origin/<default>` since branch divergence (`git log --oneline -n 15 origin/<default> --not HEAD`).
   - Flag overlapping touched files if the branch is behind or has dirty edits.

### 1.2 Survey Active & Recent T3 Threads

1. Call `t3_thread_list` for the current project (`settled: false` first, then recent completed/settled threads; pass `includeSubagents: true` when checking delegated children). Pass `allProjects: true` only if this task spans multiple repositories or the user asked for a global sweep.
2. Call `t3_thread_search` with the current branch name, PR number, issue key, or feature slug when the project has many threads.
3. Call `t3_thread_read` (`view: "messages"`, bounded `limit`) on overlapping or recently completed sibling threads to capture landed commits, handoffs, interface changes, and superseded work.

### 1.3 Inspect PRs, CI Checks, Reviews & Issues

1. Call `list_thread_pull_requests` to see what T3 already links to this thread.
2. Call `pull_request_list` (open and recently updated/merged) and `pull_request_read` (`include: ["checks", "threads", "comments"]`) for this thread's PR(s) and overlapping repo PRs.
3. Where T3 PR tools omit review verdicts, requested reviewers, or issue status — or for Forgejo repositories — query Forgejo MCP (`pull_request_read`, `issue_read`, `list_issues`) or `tea`/`gh` directly.
4. Note any PR or issue worked on in this thread that is missing `link_pull_request` / `link_issue` or has a dropped PR watch.

### 1.4 Check the Git-Forge Context Layer (Targeted Only)

If recent commits, sibling threads, or PRs reference updated ADRs, specs, milestones, or wiki/research notes, run a targeted Quiescent MCP query (`quiescent_search` / `quiescent_read_md`) or read the cited `docs/changelog/` files. Keep lookups bounded; do not scan unrelated repos or full chat histories.

### 1.5 Deliver a Concise Reorientation Brief

Report five short sections with clickable file/URL/thread links:

- **Thread & Git State:** Repo, worktree/branch, HEAD vs `origin/<default>` (ahead/behind), uncommitted changes, and key commits that landed upstream.
- **Sibling Threads:** Each overlapping thread's verbatim `link`, live status, and relevant handoffs or conflicts.
- **PRs, CI & Issues:** Linked and overlapping PRs (state, remote head vs local HEAD, CI checks, unresolved review comments/verdicts) plus relevant issues.
- **Drift & Superseded Work:** Explicitly flag if another thread already landed part or all of this work, if a rebase/conflict resolution is required, or if scope has drifted.
- **Recommended Next Step:** 1–3 concrete options (e.g., rebase onto `origin/<default>`, address review findings, drop superseded edits, open/watch PR, or run `/agentic-engineer quiesce` to capture and settle).

---

## 2. Workflow: `quiesce` (Standalone `/t3-quiesce`)

Use when wrapping up a T3 Code thread so nothing durable stays trapped in chat history or uncommitted worktrees, routine follow-ups move into Foundry/Forgejo bots (or clean new T3 threads), and the user can approve once, leave, and let the thread settle cleanly.

### Phase 1 — Audit & Confirm Quiesce Plan (Read-Only)

Do **not** commit, push, merge, file/close issues or PRs, launch new threads, or settle before the user confirms the plan — unless the user explicitly requested unattended execution (`--yes` / "go ahead without asking") AND no action is destructive, breaking, release-related, or ambiguous.

1. **Audit live thread state:**
   - **Git & worktrees:** Check repo root, worktree vs canonical checkout (flag immediately if a canonical `~/repos/<owner>/<repo>` checkout is dirty), `git status --short`, `git diff --stat`, unpushed commits, and divergence from `origin/<default>`. Check `t3_thread_list` to ensure no other running thread shares this worktree before planning commits or worktree removal.
   - **Ephemeral context to persist:** Identify plans, architecture decisions, research findings, runbooks, changelogs, or scratch documents living only in chat or scratch files that belong in git or forge issues/PRs (the git-forge context layer indexed by Quiescent and Foundry).
   - **PRs, issues, watches & delegates:** Inspect `list_thread_pull_requests`, `pull_request_read` (`checks`, `threads`, `comments`), referenced Forgejo/GitHub issues (`issue_read` / `list_issues` / `gh` / `tea`), and any running subagents, background tasks, or delegated threads (`t3_thread_list` with `includeSubagents: true`).
   - **Scope split:** Classify remaining items into:
     1. **Finish & land here** (in-scope docs, code, PRs, closures).
     2. **Offload to Foundry bots (default for routine follow-ups)** — bounded Forgejo issues with acceptance criteria and verification so Foundry bots handle implementation, review, and merge autonomously (check `ncrmro/wiki/priorities.md` before assigning `@foundry`; leave `next`/`parked` issues unassigned).
     3. **Spin out to a new T3 thread** — only for substantial interactive or exploratory initiatives that warrant their own clean worktree.
     4. **Human-blocked** — approvals, secrets, releases/breaking changes, or operator commands.
2. **Enforce boundary & safety checks:**
   - **Data boundaries:** Never put secrets, private hostnames, or `local-only` / cross-org PII into public or shared repositories; route private notes to their `local-only` or org-scoped repo.
   - **No silent releases/breaking changes:** Never publish a release or add `!` / `BREAKING CHANGE` without explicit user sign-off.
   - **Operator commands in `ncrmro/ks-config`:** Plan to merge PRs to `main` first so human commands (`reconfigure-ocean.py`, `ks update`, `ocean-admin-apply`) run from the clean canonical `~/repos/ncrmro/ks-config` checkout, never a worktree.
3. **Present one complete quiesce plan for up-front approval:**
   1. **Persist to git-forge context layer:** Exact files, worktree/branch (`~/repos/.worktrees/<owner>/<repo>/<branch>`), checks to run, and commit/push/PR target.
   2. **Land, cross-link & close:** PRs to mark ready, auto-merge, or merge (honoring protections/reviews/holds); resolved issues and PRs to cross-link and close with evidence; canonical `main` fast-forward and worktree disposition.
   3. **Migrate to Foundry:** Exact Forgejo issue(s) to create or update (repo, title, scope, acceptance criteria, verification, and bot assignment/triage).
   4. **Migrate to new T3 thread(s):** Exact title, target project, `workspaceStrategy` (`origin/<default>` with `startFromOrigin: true` for independent work; local base with `startFromOrigin: false` for dependent work), and scoped prompt referencing persisted git/forge artifacts.
   5. **Settlement & handback:** Confirm `unwatch_pull_request` for watches we stop monitoring and `t3_thread_organize({ action: "settle" })` once steps 1–4 succeed (or note if keeping an active PR watch).
   6. **Choices needing input (if any):** Ask only decisions that materially change the outcome.

Stop here and wait for confirmation.

### Phase 2 — Unattended Execution & Settlement

Once confirmed, execute every approved step end-to-end without pausing for routine sub-steps:

1. **Persist to git-forge:** Write approved docs/changelogs/code in a worktree (never dirtying canonical `main`), run required checks/tests, commit with Conventional Commits, push, and open/update/link PRs (`pull_request_create`, or Forgejo MCP `pull_request_write` / `tea` / `gh` + `link_pull_request`).
2. **Land, cross-link & close:** Honor branch protection, checks, reviews, and merge holds; cross-link and close every resolved issue and PR with commit SHAs, PR URLs, and verification evidence (or note why any stay open); fast-forward clean canonical `main` checkouts when safe.
3. **Migrate remaining work:**
   - **Foundry:** Create/update bounded Forgejo issues (`link_issue`) with parent cross-links, file/SHA anchors, acceptance criteria, and verification steps; assign/label per repo policy and `priorities.md`.
   - **New T3 threads:** Launch approved threads with `t3_thread_launch` (`workspaceStrategy` set explicitly) and self-contained prompts anchored to committed git/forge artifacts.
4. **Settle child threads & clean up watches:** Inspect any child/subagent threads (`t3_thread_list` with `includeSubagents: true`), settle completed child threads first via `t3_thread_organize({ threadId, action: "settle" })`, verify no unexpected dirty files or orphaned background delegates remain, remove merged/stale local worktrees once verified clean, and call `unwatch_pull_request` on any PR watch this thread will not continue monitoring.
5. **Settle cleanly (only when safe):** Call `t3_thread_organize({ action: "settle" })` if all approved steps succeeded; otherwise leave the thread active and report the exact blocker.
6. **Emit a Quiesce Receipt:** Clickable links for every persisted doc, commit, PR, closed/updated issue, Foundry issue, launched T3 thread (verbatim `link`), any pending human/operator command from clean canonical `main`, and final status (**Settled** or **Left active (blocker)**).

---

## 3. Workflow: `supervisor` (Standalone `/t3-supervisor`)

On-demand child-first supervision across unsettled T3 threads without creating a cron job by default. See the canonical standalone playbook at `../../t3-supervisor/SKILL.md` and its Forgejo `priorities.md` SHA-256 freshness script at `../../t3-supervisor/scripts/check-priorities-sha.sh`.
