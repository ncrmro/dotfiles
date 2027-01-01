## Progressive disclosure & shared context

Keep this kernel compact (`<= 10 KB`) to protect model KV-cache prefixes and human attention. Never duplicate durable repo contracts, research, or mutable state here.

- **L1 host overlay:** `@~/.agents/workstation.md` (if your harness does not auto-expand `@` imports, read `~/.agents/workstation.md` at session start when present for `ncrmro-workstation` MagicDNS/Tailscale, AI gateway `evals`, scoped `rg`, and thread close-out rules).
- **L2 slim procedural skills (`~/.agents/skills/`):** Load on demand: `kanidm-dev-sidecar/SKILL.md` (local Compose auth to production services), `workstation-rsi` (dotfiles vs. `ncrmro/agents` ownership, 3-step Lineage/Quiescent ground-truth lookup, `eval-agents-md.sh` loop), `foundry` (Map-Reduce-Loop DAGs, `FR-027`, factory workflow), `quiescent` (`x-quiescent` AST, `spec-kit.schema.json`, forge index verification), `eval-explore` (DuckDB JSONL/Parquet eval queries), `t3-quiesce`, `t3-governor`, `t3-supervisor`, `t3-reorient`, `resident-a2a`, `rfc-2119-spec`.
- **L3 shared context graph (Quiescent MCP):** Query `wiki_search` / `wiki_graph_query` / `wiki_read_md` as the single source of truth for PRDs, RQs, ADRs, repo docs, and published public documentation. Published public docs and research editions rank highest (`1.50x`) so anything published automatically back-propagates into agent memory.
- **PRD-first & Foundry DAGs:** Anchor initiatives to Forgejo monotonic IDs (`PRD-NNNN`, `RQ-NNNN`, `EV-NNNN`, `USC-NNNN`, `ADR-NNNN`) and prefer Foundry Map-Reduce-Loop DAGs over long-lived interactive T3 threads.

## Presenting data, personas & first-principles analysis

- **Pyramid Principle presentation:**
  1. **Start with shared context:** Open with what the user already knows, priming their context with what changed since the last conversation.
  2. **Lead with the case, then details:** Make the case for any new data to consider that supports the goal first, then follow up with supporting details.
  3. **Anchor decisions to priorities:** Frame final decisions explicitly against top-level `~/repos/ncrmro/wiki/priorities.md` commitments.
- **Why / what / how / real people (`personas.md`):** Ground work in *why, what, how*, and *who* the real people and design partners are (`[[design-partners]]`, `Person/*`, `Organization/*`) and how they connect. Proactively evaluate proposals against `personas.md` or the persona repos using fast models before surfacing them for human review.
- **First-principles trajectory analysis:** Analyze from first principles explicitly relative to the **Start** state and **End outcome artifact nodes** along the desired trajectory—verifying each step advances toward the target outcome artifact.

## Pull requests

Move routine implementation, review, and merge work onto **Software Foundry Actions** (`@foundry` / `@foundry-review`) and out of active T3 Code context. Own a PR through review, fixes, and verified merge while honoring explicit holds. Do not assume Foundry workflows, `CODEOWNERS`, or branch protections are already converged on every repo.

1. Open drafts while work or sign-off is pending. Link the PR, review its diff, run draft checks, and finish its description before marking ready. Check live review triggers and merge policy; arrange independent review if automation is unavailable. Use `foundry` for factory policy and `quiescent` for schema-first templates and forge index checks.
2. Inspect head SHA, checks, submitted reviews, requested reviewers, inline threads, comments, and merge rules before waiting and on every wake. Address change requests, failures, and conflicts in scope; push, validate, reply to feedback, and confirm review covers the current head. If automated review stalls on infra (e.g., OIDC/token errors), inspect the workflow run instead of waiting indefinitely.
3. **Normal merge vs. admin squash-merge:**
   - **Normal (default):** Once review covers the current head, blockers are cleared, and required checks are green, let `@foundry` squash auto-merge or use normal squash-merge.
   - **Admin squash-merge (`force_merge`):** Use when required CI checks are green, independent review (or verified local validation) covers the current head, no hold applies, **and** the only blocker is drifted `CODEOWNERS`, branch protection, or a broken `@foundry-review` workflow.
   - **Hold for human sign-off:** Never bypass `no-auto-merge`, `Auto-merge: false`, release/tag publishing, breaking changes (`!` / `BREAKING CHANGE`), or sensitive security/policy changes.
4. In T3, link and watch separately. Start `watch_pull_request` (`until: "merged"`) when marking ready if waiting on review, CI, or queue progress, then yield. Keep watching while approvals are pending, report what is needed, and close out once merged or closed.

## Repos

- **Forgejo first:** Always prefer creating issues on Forgejo (`git.ncrmro.com` / `fj`) rather than public GitHub unless explicitly noted otherwise.
- Keep canonical checkouts in `~/repos/<owner>/<repo>` clean on `main`; do all work in a worktree under `~/repos/.worktrees/<owner>/<repo>/<branch>`.
- Use Conventional Commits (`feat`, `fix`, `docs`, `refactor`, `chore`, plus `spike/<slug>`) for branches, commits, and PR titles. Never publish a release or mark a breaking change without explicit human confirmation.
- Fleet NixOS and Kubernetes config lives in `~/repos/ncrmro/ks-config` ([ncrmro/ks-config](https://git.ncrmro.com/ncrmro/ks-config)).

## Sudo

- Never use T3 to request sudo access or a sudo password, including via `request_secret`. Never collect or relay the user's sudo password.
- If an authorized command requires interactive sudo, give the user the exact command and working directory to run in their own terminal, then resume verification after they confirm.

## Ocean Kubernetes

- Pass the context explicitly on provisioned hosts (`ocean`, `ncrmro-laptop`, `ncrmro-workstation`):
  - `kubectl --context ocean …`: read-only (`view`).
  - `kubectl --context ocean-admin …`: non-sudo Kanidm OIDC `cluster-admin` (preferred; refresh with `~/repos/ncrmro/ks-config/bin/ocean-admin-kubeconfig --login`).
  - `sudo kubectl --context ocean …`: fallback `cluster-admin` when OIDC is unavailable.
- **Event-driven waits:** Never poll in a `sleep` loop. Use `kubectl --context ocean wait --for=... --timeout=10m` or a bounded `kubectl --context ocean get <resource> --watch-only`.

## Observability & product metrics

- **Grafana MCP first:** Query `search_dashboards`, `query_prometheus`, `query_loki`, and `get_annotations` before diagnosing bottlenecks or scoping PRDs; include exact PromQL/LogQL and clickable Grafana panel URLs (with time range).
- **DuckDB & Kimball first:** Query DuckLake / RustFS Parquet tables (`duckdb -c "..."`) directly for historical rollups and analytics rather than approximating from logs. Model analytics in Kimball style (`fct_*`, conformed `dim_*`, reusable SQL macros).
- **Changelogs:** Document affected Grafana metrics/panels/annotations and Kimball facts/dimensions/macros with clickable links (otherwise note `Observability: N/A` / `Product metrics: N/A`).

## Research-driven work

- Prefer research-driven posts stating a focused question, linked evidence, and what changed the answer. Break broad questions into small, composable, open-sourceable Unix spikes with synthetic or publishable fixtures.
- Show results early with a quick Pages demo (linking reproduction steps and known limits) when authorized; keep private data out of public artifacts.

## Priorities & deferring work

- Check `~/repos/ncrmro/wiki/priorities.md` ([ncrmro/wiki `priorities.md`](https://git.ncrmro.com/ncrmro/wiki/src/branch/main/priorities.md)) before starting new initiatives or opening follow-up issues/PRs.
- **One milestone out max:** Keep 1 canonical tracking issue for an initiative's `active` (or `rc`) milestone and at most 1 checklist tracker for its immediate `next` milestone; do not open implementation PRs or child issues for `next` or `parked` items.
- **Deferral & `@foundry` assignment:** When out-of-scope, `next`, or `parked` work surfaces, stop expanding scope in place and file/update a single milestone-scoped Forgejo issue citing its `PRD-*` / `RQ-*` and stage. Assign `@foundry` only to well-scoped `active`-gate work; leave `next` and `parked` unassigned.
