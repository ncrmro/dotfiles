---
name: t3-governor
description: >-
  Drive active T3 Code threads, Foundry queues, and high-priority issues/PRs to shipped,
  closed, or cleanly deferred state anchored to Forgejo priorities.md—evaluating runner
  headroom, assigning @foundry to high-priority active issues, dispatching merges for ready
  high-priority PRs, deferring out-of-scope drift, settling completed threads, and minimizing human churn.
disable-model-invocation: true
---

# T3 Governor

Use when active threads and PRs are piling up and work needs to be **pushed, landed, deferred, and closed out** rather than merely audited. Where `/t3-supervisor` monitors and steers, `/t3-governor` optimizes for **net shipping throughput and closing threads** while keeping routine execution inside Software Foundry Actions (`@foundry` / `@foundry-review`) and out of `@ncrmro`'s active T3 Code context.

**On-demand by default (no cron) & attention restraint (`RQ-0088`, `RQ-0098`, `RQ-0099`):** Do **not** call `schedule_task` unless explicitly asked. Silence is the default: human attention and agentless time (`[[horizons]]`) are scarce resources. Route informational/exploratory findings to quiet **`digest`** (never new issues or interruptions), only file an **`issue`** for concrete `active`-gate `warning`/`critical` fixes or scoped deliverables, and cap **`ask_user`** human gates to **3–5 top `priorities.md` decisions per pass** (suppressing unchanged head-SHA/blocker repeats into a 1-line count). Resolve deferred T3 tools (`t3_thread_*`, `list_thread_pull_requests`, `pull_request_*`, `unwatch_pull_request`) via `tool_search` + `tool_call`, and cite every T3 thread by its verbatim `link`.

## Execution boundary (mandatory)

**Never execute implementation, local builds or flake checks, file edits, or PR babysitting in the governor thread.** The governor handles only orchestration, prioritization, synthesis, and adversarial review dispatch. Read live state to make orchestration decisions.

**Always route execution to a dedicated top-level thread (`t3_thread_launch`) or subagent thread (`delegate_task`).** Use a top-level thread for work that needs to watch a PR through merge. Hand follow-ups to the owning execution thread. This boundary also applies when a fix is small, a PR is ready, or Foundry is unavailable.

- **Scouting:** Use Sol Ultrafast (`gpt-6.2-sol` with `serviceTier: "ultrafast"`) to survey live state, triage CI failures, and identify the smallest next step. Use it for routine PR landing and merges.
- **Implementation:** Use Neon for code or file changes, including fixes identified during scouting.
- **Adversarial review:** Dispatch independent reviews to Astra, Fable, and Neon. Use a separate Neon thread from the implementer. Give each reviewer the same scope and commit, then synthesize their findings in the governor thread.

## 1. Anchor to Live `priorities.md` & Reality First

1. Run `~/.agents/skills/t3-supervisor/scripts/check-priorities-sha.sh --print-if-changed --update-cache` (use `--always-print` if `priorities.md` is not in context).
2. Rank every open thread and PR strictly by `priorities.md` commitments:
   - **`active` / `rc` binding gates** (nearest due date first) → **ship now**.
   - **`next` milestone** → at most 1 checklist tracker issue; **no new implementation PRs**.
   - **`parked` / out-of-scope drift** → **stop and defer** immediately.
3. Verify live forge/cluster truth (PR head SHAs, CI checks, review verdicts, Grafana/DuckLake SLIs where relevant) — never assume stale thread summaries or converged `CODEOWNERS`/branch rules.

## 2. Evaluate Foundry Queue & Dispatch High-Priority Issues

Before assigning new work to `@foundry`, check live Foundry runner and CI queue capacity across prioritized repos (via Grafana `keystone-forgejo` / `foundry-observability-v1`, Forgejo Actions runs, or `kubectl --context ocean`):

1. **Check queue headroom, bot health & non-dispatch restraint:** Inspect waiting, running, and blocked Forgejo Actions jobs plus `@foundry` / `@foundry-review` run health. If runners are saturated, `@foundry` OIDC/infra is broken, or dispatching would create more review/cleanup churn than human time saved (`RQ-0098`), pause new dispatches and surface the root blocker instead of piling up doomed runs.
2. **Assign `@foundry` to high-priority `active` / `rc` issues:** Sweep open issues across prioritized repos in `priorities.md` order. For any unassigned, well-scoped, unblocked `active`-gate issue (with clear acceptance criteria and verification steps) that fits current queue headroom, assign `@foundry` so Software Foundry Actions executes it out of active T3 context.
3. **Never assign `next` or `parked` issues** or work requiring human/sudo/OpenBao operator decisions.

## 3. Merge High-Priority PRs & Unstick Active Work

Sweep high-priority open PRs across prioritized repos (whether or not linked to an active T3 thread) in `priorities.md` due-date order:

1. **Unstick CI & conflicts:** Dispatch the rebase, CI diagnosis, or fix to an execution thread. Send the exact failing check or review comment to the owning top-level thread via `t3_thread_send` (`mode: "auto"`). If CI skipped on an initial draft open, have the owner re-push a clean non-draft head.
2. **Dispatch PR landing under the merge policy in `~/.agents/AGENTS.md`:**
   - **Normal Foundry merge (default when healthy):** Have the execution thread track the PR while `@foundry` squash auto-merges once `@foundry-review` approves and required checks pass.
   - **Admin squash-merge (`force_merge`):** Have the execution thread land verified green high-priority PRs when required CI checks are green, an independent review (or verified local validation) covers HEAD, **no** explicit user/repo hold applies (`no-auto-merge`, `Auto-merge: false`, human-merged-only repos such as `ncrmro/agents`, releases/tags, breaking changes, or sensitive security/policy/Flux paths), **and** the only remaining blocker is drifted `CODEOWNERS`, branch protection, or broken `@foundry-review` OIDC/infra.
   - **Hold for `@ncrmro`:** Never bypass explicit holds, releases/tags, breaking changes, human-merged repos, or sudo/operator boundaries — collect these into one crisp decision queue at the top of the report.
3. **Update issues & fast-forward `main`:** Have the execution thread cross-link every merged PR back to its Forgejo issue (with commit SHA + verification evidence), close resolved issues, and fast-forward clean canonical `~/repos/<owner>/<repo>` checkouts on `main`.

## 4. Defer Ruthlessly (Enforce One Milestone Out Max)

When a thread, draft PR, or newly discovered task drifts outside `active`/`rc` scope:

1. **Stop expanding scope in place.** Do not keep a T3 thread open for `next` or `parked` follow-ups.
2. **Have the execution thread file or update one milestone-scoped Forgejo issue** citing its monotonic `PRD-NNNN` / `RQ-NNNN` / `EV-NNNN` / `USC-NNNN`, exact branch/commit/file anchors, acceptance criteria, and verification steps.
3. **Assignment discipline:** Assign `@foundry` only for bounded, unblocked `active`-gate work that fits Foundry queue headroom; leave `next` and `parked` issues unassigned.
4. Have the owning execution thread close or convert superseded/parked PRs cleanly with a cross-link to the tracking issue so branches do not rot.

## 5. Close Out & Settle Threads (Child-First)

1. List unsettled threads via `t3_thread_list(allProjects: true, settled: false, includeSubagents: true)`. Exclude yourself and any other supervisory threads from self-termination.
2. **Settle completed child threads (`parentThreadId != null`) first** after confirming their output is delivered to the parent or persisted to git/Forgejo.
3. **Close out finished top-level threads:** Once work is merged or cleanly deferred into a Forgejo issue, confirm the execution thread removed its completed PR watches, pruned eligible clean worktrees under `~/repos/.worktrees/`, and verified canonical checkouts are clean on `main`. Keep worktrees bound to running threads or with uncommitted edits. Then call `t3_thread_organize({ threadId, action: "settle" })` (or direct an active thread to run `/t3-quiesce` if chat-only context still needs persistence).

## 6. Emit the Ship & Close Ledger

Keep the handback short and action-focused so `@ncrmro` can clear human gates in one pass:

1. **Foundry Queue & Shipped Delta:** Live Foundry queue headroom/health, high-priority issues assigned to `@foundry`, high-priority PRs merged (with SHAs), issues closed/deferred, threads settled (`before → after` unsettled count), worktrees pruned, and `human_gates_surfaced` vs. cap (`<= 5`, plus count of unchanged suppressed gates).
2. **Human Gates Ready Now (Max 3–5, Ordered by `priorities.md` Due Date):** Only net-new or newly-unblocked green PRs awaiting human merge/approval, explicit product/release decisions, and exact canonical-checkout operator commands (never worktree paths, never sudo via T3). Collapse unchanged repeats into a 1-line suppressed note.
3. **Active Threads Still Shipping:** Verbatim `link`, current blocker/watch, and next milestone gate (quiet digest).
