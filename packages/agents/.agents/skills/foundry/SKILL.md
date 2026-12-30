---
name: foundry
description: >-
  Operate, extend, and verify the Foundry software factory across ncrmro/foundry,
  ks/foundry-actions, and ncrmro/ks-config (declarative Forgejo reconciler, CODEOWNERS teams,
  bot permissions, reusable Actions/OIDC workflows, and RustFS/ATIF evidence).
---

# Foundry Software Factory

Use when working on Foundry's declarative Forgejo reconciler, reusable Actions workflows, bot permissions (`@foundry` write, `@foundry-review` read), or fleet repository enrollment.

## 0. Default Human Release Approval Posture (`FR-027`)

- **Use judgment on `@foundry` assignment & draft PRs first:** Check `~/repos/ncrmro/wiki/priorities.md` and the PRD milestone lifecycle (`parked` -> `next` -> `active` -> `rc`) and use your judgment when deciding whether to assign `@foundry` to well-scoped, unblocked `active`-gate work (leave `next` and `parked` issues unassigned). **Always open PRs as drafts (`--draft`)** while work is in progress or awaiting human sign-off.
- **Undrafted PRs auto-review and auto-merge:** Under Foundry's default posture, any undrafted PR (or a draft PR when undrafted via `ready_for_review`) automatically triggers `@foundry-review` and **squash auto-merges** via `@foundry` once `@foundry-review` approves and required checks pass — unless opted out (`no-auto-merge` label, `Auto-merge: false`, `no-agent`/`no-agents`) or touching human-gated release metadata (`^(\.release/.*|cliff\.toml)$`, `release/*`) or policy/workflow/agent-guidance files.
- **Required branch protection posture on `main`:** `required_approvals: 1`, `dismiss_stale_approvals: true`, `ignore_stale_approvals: false`, `block_on_rejected_reviews: true`, `block_on_official_review_requests: true`, `enable_merge_whitelist: false`, `enable_approvals_whitelist: false`, `default_merge_style: "squash"`, `allow_merge_commits: false`.

## 1. Core Repositories & Ownership

- **`ncrmro/foundry`** (`~/repos/ncrmro/foundry`): Core spec (`SPEC.md`), Docker Compose runtime (`compose/`), declarative reconciler (`docs/runbooks/k8s/reconciler/files/reconcile-repos.mjs`), and unit tests (`scripts/reconcile-repos.test.mjs`).
- **`ks/foundry-actions`** (`~/repos/ks/foundry-actions`): Reusable Forgejo Actions workflows (`publish-research.yml`, `n2k-preflight`, build/cache, agentic DAGs) pinned by full commit SHA.
- **`ncrmro/ks-config`** (`~/repos/ncrmro/ks-config`): Ocean fleet GitOps enrollment (`k8s-cluster/platform/flux/apps/foundry-reconciler/90-fleet.spec.yaml` and `kustomization.yaml` pin).

## 2. Declarative Reconciler Workflow (`reconcile-repos.mjs`)

1. **Always audit before reconciling:** Run `--mode audit --repos <owner/repo>` first, inspect `drift=` / `warnings=` output, then run `--mode reconcile --repos <owner/repo>` and verify a second pass emits `actions=[none]`.
2. **Logical `teams:` catalog & owner-kind projection:** Declare team members, `permission` (`read`, `write`, `admin`), and `codeowners_mode` (`auto`, `team`, `members`) once at top-level `teams:` in `90-fleet.spec.yaml`. `probeOwnerKind` automatically projects to native Forgejo org teams (`@<org>/<team>`) for Organizations vs. direct collaborator grants (`@<member>`) for personal user namespaces, preserving unrelated collaborators.
3. **Least-churn `CODEOWNERS`:** Keep managed rules inside `# BEGIN FOUNDRY MANAGED CODEOWNERS` / `# END FOUNDRY MANAGED CODEOWNERS` *before* unmanaged path rules (Forgejo evaluates Go regular expressions last-match-wins, so catch-alls use `.*`). Never use raw `file_refs` for `CODEOWNERS`, and never overlap `files`/`file_refs` with `codeowners.rules`.
4. **Protected-branch PR fallback:** Direct API updates on branch-protected `main` return HTTP `403` (`"user cannot commit to repo"`) or `422` (`ErrFilePathProtected`) and automatically fall back to a single idempotent PR (`chore/foundry-reconcile-codeowners`).
5. **Known v1 boundaries (see `RQ-0259`):**
   - `prune_members` is not yet executed in `reconcileRepo`; member revocation is manual in v1.
   - Until `getOrgTeamsCached`/`getTeamMembersCached` cache in-flight Promises, run multi-repo Organization rollouts with `--concurrency 1` or pre-create org teams once at org scope.

## 3. Quiescent Forge-Wide Indexing, Schemas & Issue/PR Templates

- **Attempt Quiescent forge-wide indexing & validation first:** Before hand-authoring `.forgejo/ISSUE_TEMPLATE/*.yaml`, `.forgejo/pull_request_template.md`, or cross-repo `file_refs`, query Quiescent MCP (`wiki_search` / `wiki_graph_query`) for existing canonical schemas, templates, and lineage, and use Quiescent's schema-driven toolchain (see the `quiescent` skill) rather than ad-hoc comment fences (`BEGIN:*` markers).
- **Schema-compiled templates & validation (`USC-0022`):**
  - Compile `.forgejo/ISSUE_TEMPLATE/*.yaml` from Draft 2020-12 `x-quiescent.issueForm` schemas (`node scripts/sync-schema-hints.mjs --sync` / `--check`) and validate against `ncrmro/foundry/schemas/forgejo/issue-form.schema.json`.
  - Keep `.forgejo/pull_request_template.md` sections aligned with Quiescent AST extraction (`x-quiescent.extract`) and `@quiescent/graph` validation (`qgraph scan` / `qgraph snapshot` / `validateGraph`) so PRs, issues, PRDs, and RQs index cleanly across the forge.

## 4. Reusable Workflows, OIDC & N2K Preflight

- Pin every external action/workflow to a full 40-char commit SHA and use `enable-openid-connect: true` instead of static long-lived secrets where supported.
- For public research publication (`publish-research.yaml`), validate locally with `publish_research.py prepare` before pushing; `public.yaml` and `public-edition.md` must never contain `git.ncrmro.com`, `.svc.cluster.local`, `.ts.net`, or private/CGNAT IPs.

## 5. Verification & Change Records

- Run `node --test scripts/reconcile-repos.test.mjs` (and `pnpm test:actions` when touching actions) in `ncrmro/foundry` before pushing.
- Add a UTC changelog entry under `docs/changelog/YYYY-MM-DDTHHMMSSZ-<slug>.md` with explicit **Observability** (citing `foundry-observability-v1` when runtime/reconciler behavior changes) and **Product metrics** sections.
- Pin `ncrmro/ks-config`'s `foundry-reconciler/kustomization.yaml` to the merged `ncrmro/foundry` commit SHA via PR.
