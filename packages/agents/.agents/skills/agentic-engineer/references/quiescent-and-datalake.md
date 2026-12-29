# Quiescent Search, ETL & Data Lake Reference

Fallback playbook when `wiki.ncrmro.com/quiescent/mcp` is unreachable, returning `degraded_sources`, or lagging freshly merged commits.

## 1. Architecture Boundary (Quiescent vs. Data Lake)

Keep a strict separation of concerns between the search library/worker and the data-lake ETL pipeline:

- **Quiescent (`ncrmro/quiescent`) owns parsing, graph semantics, and search:** Markdown AST section chunking (`section-chunk.schema.json`), wikilink/token extraction, `@quiescent/graph` (`packages/graph/bin/qgraph.mjs`), `@quiescent/mcp` (`packages/mcp`), boundary masking (`sectionMaskFilter`), and hybrid BM25 + `int8` vector RRF ranking (`doc_class` × `lineage-favorite-v1`).
- **Data Lake (`ncrmro/data-lake`) owns ingestion, checkpoints, immutable snapshots, embeddings, and publishing:** Authorized Forgejo repo discovery, incremental default-branch file fetching & commits ETL, immutable DuckLake snapshots (`AT (VERSION => <ducklake_snapshot_id>)`), self-hosted `embeddinggemma` (`768d int8`) embedding batches, Kimball Gold SQL views, and `search-embeddings.v2` (`v2.bundle`) publishing to RustFS.
- **Serving (`workerd-ncrmro` on Ocean):** Serves pre-built graph + vector artifacts from RustFS via Envoy Gateway (`https://wiki.ncrmro.com/quiescent/mcp` with RFC 9728 OAuth 2.0 metadata + legacy `/mcp` and `/api/v1/{search,index.json,llms.txt}`).

## 2. Canonical Repositories & Exact Files to Always Check

| Surface | Local Checkout | Forgejo / GitHub | Files to Check |
| --- | --- | --- | --- |
| **Quiescent core & MCP** | `~/repos/ncrmro/quiescent` | `https://git.ncrmro.com/ncrmro/quiescent` | `packages/graph/bin/qgraph.mjs`, `packages/mcp/`, `docs/boundaries.md`, `docs/conventions.md`, `docs/bitemporal-snapshots.md`, `docs/observability-otel.md` |
| **Data Lake ETL & Embeddings** | `~/repos/ncrmro/data-lake` | `https://git.ncrmro.com/ncrmro/data-lake` | `lake/forgejo.py`, `lake/forgejo_commits.py`, `lake/search_embeddings.py`, `lake/quiescent_eval.py`, `lake/kg_provenance.py`, `lake/ducklake.py`, `analytics/quiescent_eval.sql`, `analytics/forgejo.sql`, `analytics/forgejo_context.sql` *(PR #141)*, `docs/search-embeddings.md`, `docs/data-lake.md`, `docs/owner-boundaries.md` |
| **Wiki Graph & Snapshots** | `~/repos/ncrmro/wiki` | `https://git.ncrmro.com/ncrmro/wiki` | `AGENTS.md`, `priorities.md`, `horizons.md`, `design-partners.md`, `product-lineage.md`, `data/quiescent-hypernodes.json`, `.forgejo/workflows/quiescent-snapshot.yml` |
| **Ocean Worker & Envoy Wiring** | `~/repos/ncrmro/ks-config` | `https://git.ncrmro.com/ncrmro/ks-config` | `k8s-cluster/apps/wiki/quiescent.policy.json`, `k8s-cluster/apps/wiki/manifests.yaml`, `k8s-cluster/apps/openbao/provision_search.py`, `docs/changelog/2026-12-28T160000Z-quiescent-mcp-live-cutover.md`, `docs/changelog/2026-12-29T003000Z-quiescent-foundry-repo-embeddings.md` |
| **Shared Search Contract & Thesis** | `~/repos/ncrmro/agents` | `https://git.ncrmro.com/ncrmro/agents` | `.agents/skills/quiescent-search/SKILL.md`, `docs/knowledge-graph-context-thesis.md`, `evals/recall/manifest.json`, `evals/recall/datalake-and-wiki-orientation.fact-suite.json` |

## 3. How to Use Quiescent Most Effectively

1. **Start with a single scoped `quiescent_search`:** Prefer exact domain tokens (`KS-USC-`, `FLEET-USC-`, `AGENT-USC-`, `USC-`, `RQ-`, `PRD-`, `EV-`, table names, schema IDs) with `mode="hybrid"`, `hops=2`, `limit=10`.
2. **Filter when you know the corpus:** Pass `sources: ["wiki"]` for personal/partner ontology or `sources: ["repo_docs"]` for repo ADRs, schemas, and use cases.
3. **Traverse before reading blindly:** Use `quiescent_graph_query("Organization:<slug>", hops=2)` or `quiescent_graph_query("Interest:<slug>", hops=2)` to discover linked people, relationships, RQs, and PRDs without opening ten files.
4. **Read the exact anchor:** Call `quiescent_read_md(path)` on the highest-scoring `usecase`, `adr`, `runbook`, or wiki file returned by search. For known root wiki steering files (`priorities.md`, `horizons.md`, `design-partners.md`, `product-lineage.md`, `product.md`), call `quiescent_read_md(path)` directly — `quiescent_search` indexes typed `Type/slug.md` nodes and `repo_docs` and can omit root `.md` pages from search hits.
5. **Check for freshness gaps:** Because snapshots lag local commits until the ETL/snapshot job publishes, always verify against `git -C ~/repos/<owner>/<repo> log -n 5` when checking very recent PRs (e.g., new `RQ-*` files in `ncrmro/research` or new schemas in `ncrmro/data-lake`).

## 4. Offline / Degraded Fallback Commands

When Quiescent MCP is down or returning `401`/`503`/`degraded_sources`:

```bash
# 1. Check scoped repo docs directly (skip worktrees and large files)
rg -j4 --max-filesize 1M -g '!.worktrees' -g '!node_modules' '<pattern>' ~/repos/ncrmro ~/repos/ks

# 2. Check latest origin/main even if a local checkout is on another branch
git -C ~/repos/ncrmro/research log origin/main --oneline -n 20
git -C ~/repos/ncrmro/wiki show origin/main:priorities.md

# 3. Verify Quiescent MCP endpoint & Kanidm token health
/etc/profiles/per-user/ncrmro/bin/kanidm-device-token pi-cli >/dev/null && echo "kanidm token ok"
curl -fsS https://wiki.ncrmro.com/.well-known/oauth-protected-resource/quiescent/mcp
```

## 5. Snapshot-Gated Retrieval Quality & Provenance

- **Immutable DuckLake snapshot pins (`ncrmro/data-lake`):** `fct_forgejo_search_snapshot` and `fct_forgejo_snapshot_repo` record `ducklake_snapshot_id`, `snapshot_sha256`, `bundle_sha256`, and per-repo `tip_sha`. Any eval or agent run can reproduce the exact corpus state via DuckLake time-travel (`AT (VERSION => <ducklake_snapshot_id>)`).
- **Automated interest retrieval tracking (`ncrmro/data-lake`):** `lake/quiescent_eval.py` persists snapshot-gated retrieval metrics into `fact_quiescent_interest_eval` with Gold views `quiescent_interest_eval_daily_v` and `quiescent_interest_eval_summary_v` (`analytics/quiescent_eval.sql`).
- **Fail-closed export guard:** Never export `local-only` files into `v2.bundle`, and never coerce unobserved metrics to `0` (store SQL `NULL`).
