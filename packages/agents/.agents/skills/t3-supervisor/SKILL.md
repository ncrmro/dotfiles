---
name: t3-supervisor
description: >-
  Run a single child-first T3 thread supervision pass anchored to Forgejo priorities.md
  (auto-re-reading when its Forgejo SHA-256 changes), settling child threads before top-level
  threads, consolidating overlapping threads, enforcing branch/issue/changelog/worktree hygiene,
  and surfacing human platform and product decisions without creating a cron job by default.
disable-model-invocation: true
---

# T3 Supervisor

Use when supervising active T3 Code threads across projects so child threads settle first, top-level threads consolidate and close cleanly, local worktrees stay hygienic, remote branches/issues/changelogs stay current, and human decisions are surfaced in strict `priorities.md` due-date order.

**On-demand by default (no cron):** Do **not** call `schedule_task` or register a recurring cron job unless the user explicitly asks to schedule one. Run one complete supervision pass and hand back a crisp priority-ordered decision report.

For deferred T3 tools (`t3_thread_*`, `list_thread_pull_requests`, `pull_request_*`, `unwatch_pull_request`), resolve schemas with `tool_search` and invoke via `tool_call`. Always refer to every T3 thread using its returned `link` verbatim (never a bare title or raw ID).

## 1. Check `priorities.md` Freshness on Forgejo (SHA-256 Gate)

Before ranking or steering any thread, run the bundled SHA-256 freshness script:

```bash
~/.agents/skills/t3-supervisor/scripts/check-priorities-sha.sh --print-if-changed --update-cache
```

- On the first pass of a thread (or whenever `changed=true` because the latest SHA-256 of `priorities.md` on Forgejo `origin/main` changed), re-read the printed `priorities.md` completely and re-rank all work against its current commitments:
  1. Chronological `active` / `rc` commitments by due date (hard deadlines first).
  2. `next` milestone items (1 milestone out max — checklist trackers only, no speculative child PRs).
  3. `parked` items (roadmap only — flag any active implementation drift immediately).
- If the script returns `changed=false` and `priorities.md` is not yet in this thread's context, pass `--always-print` once so rankings remain grounded.
- Never trust stale memory for due dates, active gates, or product priorities.

## 2. Inspect & Settle Child Threads First

1. Call `t3_thread_list` with `allProjects: true`, `settled: false`, `includeSubagents: true`.
2. Exclude supervisory threads (yourself, `governer`, `propigator`, or any thread whose sole role is supervision) from steering.
3. Partition unsettled threads into **child/subagent threads** (`parentThreadId != null`) and **top-level threads** (`parentThreadId == null`).
4. **Process child threads first:**
   - Read each `completed`, `failed`, or `interrupted` child thread with `t3_thread_read` (`view: "messages"`, bounded `limit`).
   - Confirm its output has been delivered or captured by its parent thread (or persisted to git/Forgejo).
   - Settle finished child threads immediately via `t3_thread_organize({ threadId, action: "settle" })` once verified complete and clean.
   - If a child thread failed or left uncommitted/unpushed work that its parent still needs, report that to the parent thread via `t3_thread_send` (`mode: "auto"`) rather than spawning duplicate children.

## 3. Consolidate, Steer & Settle Top-Level Threads

Process top-level threads in `priorities.md` due-date order:

1. Read each top-level thread whose status is `completed`, `interrupted`, `failed`, or that has open PRs without an active watch (`t3_thread_read`), and verify live Forgejo PR/CI/review/issue state where needed (`pull_request_read`, `issue_read`).
2. **Consolidate overlapping threads:** Flag threads touching the same files, PRs, or feature scope; steer duplicates to converge or hand off rather than competing on the same branch/files.
3. **Keep active threads moving cleanly** via `t3_thread_send` (`mode: "auto"`):
   - Commit and push unpushed work to the appropriate remote branch (including branches auto-created on Forgejo issue creation).
   - Open/link PRs, restore dropped PR watches (`watch_pull_request` with `until: "merged"`), address CI failures and automated review `REQUEST_CHANGES`, or re-trigger stalled bot reviews.
   - Avoid burning cycles on `parked` drift — pause and surface to the user whether to convert to Draft/park or finish.
4. **Close and settle completed top-level threads:** Once a thread's child threads are settled, its PRs are merged (or explicitly handed off with no remaining work), issues/changelogs are updated, and its local worktree is cleaned up, settle it via `t3_thread_organize({ threadId, action: "settle" })` (or nudge the thread to run `/t3-quiesce` if durable artifacts still need capture).

## 4. Enforce Git, Forgejo & Local Worktree Hygiene

On every pass, push threads toward strict repository hygiene so only actively worked-on branches remain checked out locally:

- **Canonical checkouts clean:** Keep `~/repos/<owner>/<repo>` clean on `main`; flag any untracked/dirty files on canonical `main`.
- **Branches pushed to remote:** Ensure all active work is pushed to its remote branch on Forgejo/GitHub (including branches auto-created when Forgejo issues are opened).
- **Issues & changelogs current:** Verify every affected Forgejo issue has updated progress/closure comments and every repo requiring UTC `docs/changelog/` entries has its changelog updated in the latest push.
- **Prune finished local worktrees:** Remove merged/stale worktrees under `~/repos/.worktrees/` (only after verifying zero uncommitted changes, remote branch pushed or merged, and no active T3 thread bound to that worktree path) and run `git worktree prune`.

## 5. Never Bypass Safety & Human Gates

- **Never** bypass branch protection, required human approvals, explicit review holds, human-merged repos (such as `ncrmro/agents`), or protected infrastructure/Flux paths in `ncrmro/ks-config`.
- **Never** spawn speculative child PRs for `next` or `parked` milestones.
- **Never** collect or relay sudo passwords; surface exact canonical-checkout operator commands for the user to run directly in their own terminal.

## 6. Deliver the Priority-Ordered Supervisor Report

Report four concise sections with clickable file/PR/issue links and verbatim thread `link`s:

1. **Priorities Freshness & Actions Taken:** `priorities.md` Forgejo SHA-256 status (`changed` / commit), child threads settled, top-level threads settled/consolidated/nudged, and git/worktree/issue/changelog hygiene actions.
2. **Decisions, Platform Code & Product Gates for `@ncrmro` (Ordered by `priorities.md` Due Date):**
   - Product decisions & priority trade-offs.
   - PRs awaiting human review/CODEOWNER merge or explicit approval holds.
   - Platform/operator commands requiring interactive sudo or host action (from clean canonical `main`).
3. **Drift Into `next` or `parked` Scope:** Any threads/PRs working outside active commitments.
4. **Gaps on Imminent `active` / `rc` Deadlines:** Active commitments approaching due dates with zero active threads or unaddressed blockers.
