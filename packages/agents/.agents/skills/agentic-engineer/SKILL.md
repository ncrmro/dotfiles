---
name: agentic-engineer
description: >-
  Personal manual-only hub for bespoke agentic workflows (including T3 reorient and quiesce),
  Quiescent-first knowledge graph retrieval with local/Forgejo/GitHub fallback references,
  Foundry/Keystone/resident-agent operations, metrics-driven observability (Grafana, Loki,
  RustFS, Data Lake, DuckDB), research-vs-product well-being lattice prioritization, arbitrary
  map-reduce DAG loops, and Lineage question-to-eval mining.
disable-model-invocation: true
---

# Agentic Engineer

Single personal, manual-only moving home for bespoke agentic workflows, Quiescent-first retrieval habits, and concept fallback maps when Quiescent is down, degraded, or lagging fresh commits.

## 1. Try Quiescent Search First

Query the personal Quiescent MCP knowledge graph before guessing mutable facts, repo conventions, service contracts, priorities, or cross-repo lineage.

- **MCP endpoints:**
  - Primary standalone worker: `https://wiki.ncrmro.com/quiescent/mcp` (Kanidm `pi-cli` JWT via `quiescent-mcp-bridge`, exposes both `quiescent_*` and `wiki_*` aliases).
  - Legacy fallback + REST: `https://wiki.ncrmro.com/mcp` and `GET https://wiki.ncrmro.com/api/v1/search?q=<query>&mode=hybrid&hops=2&limit=10` (plus `/api/v1/index.json`, `/api/v1/llms.txt`).
- **3-tool retrieval pattern:**
  1. `quiescent_search(query, mode="hybrid", limit=10, hops=2, sources?, types?, edgeTypes?)` (alias `wiki_search`) — hybrid BM25 + `embeddinggemma` (`768d int8`) RRF weighted by `doc_class` (`storyline` `1.4`, `usecase`/`adr`/`runbook` `1.25`, `agents` `1.15`, `changelog` `0.65`, `superseded` `0.3`) and `lineage-favorite-v1` priors (`1.35×` boost / `0.5×` mute). Keep queries short (3–6 focused keywords) and follow truncated hits with `quiescent_read_md(provenance.path)`.
  2. `quiescent_graph_query(node_id, hops=2, directed?, edge_types?)` (alias `wiki_graph_query`) — traverse canonical nodes (`Organization:*`, `Interest:*`, `Relationship:*`, `ResearchQuestion:*`, `RepoDoc:*`, `Schema:*`) and Hypernode neighborhoods.
  3. `quiescent_read_md(path)` (alias `wiki_read_md`) — fetch the exact canonical Markdown anchor (`KS-USC-*`, `FLEET-USC-*`, `AGENT-USC-*`, `USC-*`, `priorities.md`, `horizons.md`, `design-partners.md`).
- **Retrieval & safety invariants:**
  - Never pass `ref=...` (rejected fail-closed with `untrusted_ref_not_permitted`).
  - Keep external `ddgs` queries strictly privacy-redacted (`search-plan.v1`): never include private repo paths, internal hostnames, or `local-only` text.
  - Default `enable_thinking: false` for grounded JSON/routing turns on local `qwen3-14b` / `GLM-5.3-Flash-EXL3`; use 1-shot `search-plan.v1` or deterministic pre-fetch on `4B` models.
  - Always send `Client-Name: evals` on automated eval, experiment, or batch calls to `ai-gateway.ncrmro.com`.
  - Fail closed on N2K boundaries (`local-only` > `self-hosted-only` > `sanitized-external-ok` > `upstream-ok`): abstain (`abstained: true`) when data is absent, private, or out of org scope.

### Worked Quiescent Search Examples

| Goal | First Quiescent Query (`mode="hybrid"`, `hops=2`) | Fallback When Missing/Down |
| --- | --- | --- |
| **Microphone array & fleet sound** (`RQ-0235`, `RQ-0232`) | `quiescent_search("RQ-0235 RQ-0232 consumer microphone array acoustic sampling fact_acoustic_capture KS-USC-0011")` | `references/dags-acoustics-video-examples.md` § 1 |
| **Boiled-egg 30m video & arbitrary map-reduce looper DAGs** (`RQ-0244`, `video-rsi`) | `quiescent_search("video-rsi actions-loop map-reduce RO-Crate ATIF receipt chain video_research")` | `references/dags-acoustics-video-examples.md` § 2 |
| **Quiescent / ETL / Data Lake split & snapshots** | `quiescent_search("forgejo context layer ETL search-embeddings v2.bundle DuckLake snapshot qgraph")` | `references/quiescent-and-datalake.md` |
| **Priority lattice, partners, interests & well-being** | `quiescent_read_md("priorities.md")`, `quiescent_read_md("horizons.md")`, `quiescent_graph_query("Organization:keystone", hops=2)` | `references/research-product-lattice.md` |
| **Foundry, Keystone & resident-agent contracts** | `quiescent_search("USC-0019 USC-0021 USC-0027 KS-USC-0001 FLEET-USC-0007 resident-agents")` | `references/foundry-ks-residents.md` |
| **Metrics, Grafana/Loki, RustFS & Kimball DuckDB** | `quiescent_search("45_atif_lineage.sql metric_targets workerd_requests_total ocean-ingress quiescent-mcp")` | `references/metrics-observability-lake.md` |
| **Lineage previous work & eval candidate mining** | `quiescent_search("AGENT-USC-0001 FactRecallSuite lineage-private transcript-snapshot linked-artifacts")` | `references/lineage-mining-and-evals.md` |

## 2. Bespoke Personal Workflows (Moving Home)

Dispatch explicit workflow requests directly to their playbook in this skill:

- **`reorient`** *(also standalone `/t3-reorient`)* — Read-only sync against local git/worktree drift, active/recent sibling T3 threads, open/merged PRs, CI checks, issues, and targeted Quiescent context. Read `references/t3-workflows.md` § 1.
- **`quiesce`** *(also standalone `/t3-quiesce`)* — Two-phase wrap-up: audit live thread state, confirm one compact quiesce plan with the user, persist durable context to the git-forge layer, settle child threads first, clean up finished worktrees, offload routine follow-ups to Foundry bots or fresh T3 threads, and settle cleanly. Read `references/t3-workflows.md` § 2.
- **`supervisor`** *(standalone `/t3-supervisor`)* — Single-pass child-first thread supervision anchored to Forgejo `priorities.md` (with automatic SHA-256 freshness re-read via `t3-supervisor/scripts/check-priorities-sha.sh`), settling child threads before top-level threads, consolidating overlaps, enforcing branch/issue/changelog/worktree hygiene, and surfacing human platform/product decisions without creating a cron job by default.
- **`eval` / `mine-questions`** — Mine real historical user questions from `ncrmro/lineage` (`~/.local/state/lineage-private/`), query linked RQ artifacts, and run `fact-suite-v1` recall/ablation evals directly in `ncrmro/agents` against live Quiescent MCP. Read `references/lineage-mining-and-evals.md`.
- **`dag-loop`** — Design and submit bounded multi-pass agentic map-reduce DAG workflows (leader loop + reusable `map-reduce.yaml` + deterministic oracles + chained `ATIF-v1.8` / `RO-Crate 1.1` receipts). Read `references/dags-acoustics-video-examples.md`.
- **`prioritize`** — Separate Research (`RQ-*`) from Product (`PRD-*`), protect Agentless Life (`horizons.md`), check `priorities.md` (1 milestone out max), and weight work by the Design-Partner × Interest × Priority lattice. Read `references/research-product-lattice.md`.

## 3. Concept Fallback Map (When Quiescent Is Down or Incomplete)

If `quiescent_search` errors, returns `degraded_sources`, or lacks a freshly landed repo commit, open the exact concept reference below — each lists canonical **local checkouts**, **Forgejo repos**, **GitHub repos**, **files to always check**, and **task checklists**:

| Concept | Fallback Reference File | Primary Local / Forge Anchors |
| --- | --- | --- |
| Quiescent MCP, ETL & Data Lake | `references/quiescent-and-datalake.md` | `~/repos/ncrmro/{quiescent,data-lake,wiki}`, `~/repos/ncrmro/ks-config` |
| Bespoke T3 Workflows (`reorient`, `quiesce`, `supervisor`) | `references/t3-workflows.md` | `~/repos/ncrmro/dotfiles/packages/agents/` |
| Foundry, Keystone & Resident Agents | `references/foundry-ks-residents.md` | `~/repos/ncrmro/{foundry,agents,ks-config}`, `~/repos/ks/{os,services,desktop,terminal,resident-agents,actions}` |
| Metrics, Grafana, Loki, RustFS & DuckDB | `references/metrics-observability-lake.md` | Grafana MCP, `~/repos/ncrmro/{data-lake,ks-config,foundry,wiki}` |
| Research vs. Product, Well-Being & Priority Lattice | `references/research-product-lattice.md` | `~/repos/ncrmro/{wiki,research,product,workshop,marketing}` |
| Microphone Array Acoustics & Boiled-Egg Map-Reduce DAGs | `references/dags-acoustics-video-examples.md` | `~/repos/ncrmro/{research,data-lake,lineage,foundry}`, `~/repos/ks/{services,workshop}` |
| Lineage Previous-Work Mining & Direct `ncrmro/agents` Evals | `references/lineage-mining-and-evals.md` | `~/repos/ncrmro/{lineage,agents,evals}`, `~/.local/state/lineage-private/` |

## 4. Non-Negotiable Operating Checks

1. **Quiescent first, exact files second:** Never rely on stale memory when either Quiescent MCP or the local checkout has the authoritative file.
2. **Metrics before prose:** Check Grafana MCP (`query_prometheus`, `query_loki`, `get_annotations`) and DuckDB/DuckLake Kimball views before guessing fleet health, adoption, or eval lift.
3. **Separate research from product, optimize for well-being:** Exploration lives in `ncrmro/research` (`RQ-NNNN`, non-executing); committed user/partner outcomes live in `ncrmro/product` (`PRD-NNNN`) anchored to `ncrmro/wiki/priorities.md` and `horizons.md` (protecting Agentless Life and avoiding 0–100 flourishing scores).
4. **Worktree & PR discipline:** Keep `~/repos/<owner>/<repo>` clean on `main`; develop in `~/repos/.worktrees/<owner>/<repo>/<branch>`; never mark breaking changes or publish releases without explicit sign-off; prefer offloading routine follow-ups to Foundry bots.
5. **Prove eval discriminability:** Every `fact-suite-v1` eval in `ncrmro/agents` requires `oracle = 100%` (`0%` decoy FP), `nop = 0%`, `Client-Name: evals`, `enable_thinking: false`, two-phase `ATIF-v1.8`, and an honest `conclusion.json`.
