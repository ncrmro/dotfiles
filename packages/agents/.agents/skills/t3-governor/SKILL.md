---
name: t3-governor
description: >-
  Drive active T3 Code threads and open PRs to shipped, closed, or cleanly deferred state
  anchored to Forgejo priorities.md—rebasing and landing green PRs, deferring out-of-scope
  work into milestone-scoped Foundry issues, settling completed threads, and minimizing
  human attention churn.
disable-model-invocation: true
---

# T3 Governor

Use when active threads and PRs are piling up and work needs to be **pushed, landed, deferred, and closed out** rather than merely audited. Where `/t3-supervisor` monitors and steers, `/t3-governor` optimizes for **net shipping throughput and closing threads** while keeping routine execution inside Software Foundry Actions (`@foundry` / `@foundry-review`) and out of `@ncrmro`'s active T3 Code context.

**On-demand by default (no cron):** Do **not** call `schedule_task` unless explicitly asked. Resolve deferred T3 tools (`t3_thread_*`, `list_thread_pull_requests`, `pull_request_*`, `unwatch_pull_request`) via `tool_search` + `tool_call`, and cite every T3 thread by its verbatim `link`.

## 1. Anchor to Live `priorities.md` & Reality First

1. Run `~/.agents/skills/t3-supervisor/scripts/check-priorities-sha.sh --print-if-changed --update-cache` (use `--always-print` if `priorities.md` is not in context).
2. Rank every open thread and PR strictly by `priorities.md` commitments:
   - **`active` / `rc` binding gates** (nearest due date first) → **ship now**.
   - **`next` milestone** → at most 1 checklist tracker issue; **no new implementation PRs**.
   - **`parked` / out-of-scope drift** → **stop and defer** immediately.
3. Verify live forge/cluster truth (PR head SHAs, CI checks, review verdicts, Grafana/DuckLake SLIs where relevant) — never assume stale thread summaries or converged `CODEOWNERS`/branch rules.

## 2. Ship Ready PRs & Unstick Active Work

For each `active` / `rc` PR across unsettled threads and target repos:

1. **Unstick CI & conflicts:** Rebase conflicted branches onto `origin/<default>`, fix small in-scope CI/review findings directly, or nudge the owning thread via `t3_thread_send` (`mode: "auto"`) with the exact failing check/comment. If CI skipped on an initial draft open, re-push a clean non-draft head.
2. **Apply merge inference cleanly (per `~/.agents/AGENTS.md`):**
   - **Normal Foundry merge (default when healthy):** Let `@foundry` squash auto-merge once `@foundry-review` approves and required checks pass.
   - **Admin squash-merge (`force_merge`):** Land verified green PRs rather than stalling T3 threads on human clicks when required CI checks are green, an independent review (or verified local validation) covers HEAD, **no** explicit user/repo hold applies (`no-auto-merge`, `Auto-merge: false`, human-merged-only repos such as `ncrmro/agents`, releases/tags, breaking changes, or sensitive security/policy/Flux paths), **and** the only remaining blocker is drifted `CODEOWNERS`, branch protection, or broken `@foundry-review` OIDC/infra.
   - **Hold for `@ncrmro`:** Never bypass explicit holds, releases/tags, breaking changes, human-merged repos, or sudo/operator boundaries — collect these into one crisp decision queue at the top of the report.
3. **Update issues & fast-forward `main`:** Cross-link every merged PR back to its Forgejo issue (with commit SHA + verification evidence), close resolved issues, and fast-forward clean canonical `~/repos/<owner>/<repo>` checkouts on `main`.

## 3. Defer Ruthlessly (Enforce One Milestone Out Max)

When a thread, draft PR, or newly discovered task drifts outside `active`/`rc` scope:

1. **Stop expanding scope in place.** Do not keep a T3 thread open for `next` or `parked` follow-ups.
2. **File or update one milestone-scoped Forgejo issue** citing its monotonic `PRD-NNNN` / `RQ-NNNN` / `EV-NNNN` / `USC-NNNN`, exact branch/commit/file anchors, acceptance criteria, and verification steps.
3. **Assignment discipline:** Assign `@foundry` only for bounded, unblocked `active`-gate work that fits Foundry Actions; leave `next` and `parked` issues unassigned.
4. Close or convert superseded/parked PRs cleanly with a cross-link to the tracking issue so branches do not rot.

## 4. Close Out & Settle Threads (Child-First)

1. List unsettled threads via `t3_thread_list(allProjects: true, settled: false, includeSubagents: true)`. Exclude yourself and any other supervisory threads from self-termination.
2. **Settle completed child threads (`parentThreadId != null`) first** after confirming their output is delivered to the parent or persisted to git/Forgejo.
3. **Close out finished top-level threads:** Once work is merged or cleanly deferred into a Forgejo issue, unwatch completed PRs (`unwatch_pull_request`), prune merged/clean worktrees under `~/repos/.worktrees/` (never deleting a worktree bound to a running thread or with uncommitted edits), verify canonical `~/repos/<owner>/<repo>` checkouts are clean on `main`, and call `t3_thread_organize({ threadId, action: "settle" })` (or direct an active thread to run `/t3-quiesce` if chat-only context still needs persistence).

## 5. Emit the Ship & Close Ledger

Keep the handback short and action-focused so `@ncrmro` can clear human gates in one pass:

1. **Shipped & Closed Delta:** PRs merged (with SHAs), issues closed, issues deferred/assigned to `@foundry`, threads settled (`before → after` unsettled count), and worktrees pruned.
2. **Human Gates Ready Now (Ordered by `priorities.md` Due Date):** Only green PRs awaiting human merge/approval, explicit product/release decisions, and exact canonical-checkout operator commands (never worktree paths, never sudo via T3).
3. **Active Threads Still Shipping:** Verbatim `link`, current blocker/watch, and next milestone gate.
