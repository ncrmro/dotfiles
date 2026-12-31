---
name: t3-warp
description: >-
  Direct push-to-prod warp loop across NixOS, Ocean K8s (ocean-admin), containerd, and
  RustFS/workerd—synthesizing active thread goals, applying and verifying live state ASAP
  without waiting on PR queues, backfilling Git cleanly, and offering to prune worktrees,
  cross-link artifacts, and settle finished threads.
disable-model-invocation: true
---

# T3 Warp (Direct Push-to-Prod & Thread Collapse)

Use when PR queues or multi-thread sprawl block a live outcome and `@ncrmro` wants the fastest verified path to production across **Kubernetes (`ocean-admin`)**, **NixOS**, **containerd**, and **RustFS/`workerd`**, followed by Git backfill and cleanup.

## 1. Synthesize Goals Across Active Threads

1. Run `t3_thread_list(allProjects: true, settled: false, includeSubagents: true)` and read active parents (`t3_thread_read`).
2. Collapse overlapping threads into one **target live outcome** (exact URLs, pods, NixOS units, or release SHAs to prove).

## 2. Direct Push-to-Prod (Zero PR Wait)

Pick the fastest non-destructive live push path:
- **Kubernetes (`ocean-admin`):** Verify `kubectl --context ocean-admin auth whoami` (non-sudo Kanidm OIDC `cluster-admin`). Apply manifests/HTTPRoutes/NetworkPolicies directly (`kubectl --context ocean-admin apply -f …`) or rollout-restart workloads.
- **RustFS / `workerd`:** Publish bundles straight to RustFS and flip `current.json` when CI/PR queues stall.
- **Containerd / OCI:** Build/import images directly and roll target Deployments.
- **NixOS:** Build (`nix build`) and switch locally. **Never** collect/relay sudo via T3—hand `@ncrmro` the exact canonical-checkout command if interactive sudo is required.

## 3. Verify Live, Backfill Git & Offer Cleanup

1. **Verify live:** Prove `200 OK`, `x-workerd-release-sha`, or `kubectl --context ocean wait` before claiming done.
2. **Backfill Git:** Commit/push the verified delta to canonical `main`/PR so Flux/GitOps converges without drift.
3. **Cross-link & offer cleanup:** Link live URLs/SHAs/PRs and offer to prune stale `~/repos/.worktrees/` and settle completed threads child-first (`t3_thread_organize(action: "settle")`).
