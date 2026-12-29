# Metrics-Driven Engineering: Grafana, Loki, RustFS, Data Lake & DuckDB

Agentic engineering is metrics-driven. Measure before claiming lift, verify live state through Grafana MCP and DuckDB Kimball views rather than scraping prose or guessing from logs, and record observability + product metric impacts in every changelog.

## 1. Canonical Repositories & Files to Always Check

| Layer | Local Checkout | Forgejo | Files to Check |
| --- | --- | --- | --- |
| **Grafana / Alloy / Loki / Mimir** | `~/repos/ncrmro/ks-config` | `https://git.ncrmro.com/ncrmro/ks-config` | `docs/usecases/FLEET-USC-0005-wiki-kimball-grafana-partner-workflows.md`, `docs/usecases/FLEET-USC-0010-grafana-dashboards-and-org-isolation.md`, `docs/changelog/2026-12-28T205600Z-quiescent-usage-observability-queries.md`, `k8s-cluster/overlays/ocean/platform/envoy-gateway/base/envoy-proxy.yaml` |
| **Kimball DuckLake & SQL Marts** | `~/repos/ncrmro/data-lake` | `https://git.ncrmro.com/ncrmro/data-lake` | `docs/analytics-standard.md`, `docs/querying.md`, `docs/data-lake.md`, `lake/metric_targets.py`, `lake/eval_tables.py`, `lake/acoustics.py`, `lake/quiescent_eval.py`, `lake/ai_gateway_usage.py`, `analytics/*.sql` (`acoustics.sql`, `forgejo.sql`, `quiescent_eval.sql`, `research_corpus.sql`, `site_governance.sql`) |
| **Foundry RustFS & DuckDB Eval Runbooks** | `~/repos/ncrmro/foundry` | `https://git.ncrmro.com/ncrmro/foundry` | `docs/storage.md`, `docs/runbooks/duckdb/evals/20_evals.sql` (`ablation_lift()`), `docs/runbooks/duckdb/evals/45_atif_lineage.sql` (`atif_lineage_runs`, `atif_lineage_edges`, `atif_lineage_ancestors`), `scripts/validate-atif.mjs` |
| **Governance & Metric Targets** | `~/repos/ncrmro/wiki` | `https://git.ncrmro.com/ncrmro/wiki` | `governance.yaml`, `data/metric-targets.json`, `dashboards/` |
| **Governance Schema & Analytics Flow** | `~/repos/ncrmro/agents` | `https://git.ncrmro.com/ncrmro/agents` | `schemas/governance-policy.v1.json`, `docs/analytics-workflow.md`, `docs/usecases/AGENT-USC-0001-lineage-studio-and-eval-engineering.md` |

## 2. Live Observability First (Grafana MCP, Loki & Mimir)

Use Grafana MCP (`search_dashboards`, `query_prometheus`, `query_loki`, `get_annotations`) before guessing cluster, host, NAS (`ks-nas`), or Quiescent behavior. Include the exact PromQL/LogQL query and clickable Grafana panel URL with time range in reports.

### Ready-to-Run Quiescent Adoption & Latency Queries (Loki & Mimir)

```logql
# Quiescent MCP calls/hour by Kanidm identity, client_name, URI, and status (Loki)
sum by (jwt_user, client_name, uri, status) (
  count_over_time(
    {namespace="ocean-ingress"}
    | json
    | host="wiki.ncrmro.com"
    | uri=~"/quiescent/mcp.*|/mcp.*|/api/(?:v1/)?search.*"
    [1h]
  )
)

# P95 request duration (ms) on Quiescent MCP endpoints (Loki)
quantile_over_time(0.95,
  {namespace="ocean-ingress"}
  | json
  | host="wiki.ncrmro.com"
  | uri=~"/quiescent/mcp.*|/mcp.*"
  | unwrap request_duration_ms [1h]
) by (uri)
```

```promql
# workerd-ncrmro request rate by org, site, and status (Mimir)
sum by (org, site, tier, status) (rate(workerd_requests_total{org="ncrmro",tier="prod"}[5m]))

# 4xx / 5xx error rate (Mimir)
sum by (org, site, status) (rate(workerd_requests_total{org="ncrmro",tier="prod",status=~"4..|5.."}[5m]))
```

- **Key dashboards:** [Workerd Web Releases](https://grafana.ncrmro.com/d/workerd-web-releases) (`workerd-web-releases`), plus platform, AI gateway, and partner measure dashboards (`role: measure` rules stay always-silent; Grafana stays the sole alerting engine).

## 3. RustFS Storage & Immutable `ATIF-v1.8` Discipline

- **Uncompressed text on ZFS zstd (`USC-0007`):** Store raw uncompressed `ATIF-v1.8` JSON (`*.atif.json`), minimal Playwright HARs (`recordHar: { mode: "minimal", content: "omit" }`), and PNG evidence under scoped RustFS prefixes:
  - `s3://foundry/pages/<owner>/<repo>/runs/<run_id>/` (never bucket-wide `s3://foundry/atif/**/*.atif.json`).
  - `s3://data-lake/<owner>/search/v2.bundle` for Quiescent `int8` vector bundles.
- **Merkle Super-ATIF:** Forbid nested `subagent_trajectories`; reference child leaves via SHA-256 pointers and `parent_session_id`, validated by `node ~/repos/ncrmro/foundry/scripts/validate-atif.mjs`.

## 4. Kimball Star Schema & DuckDB 2.0.1 / DuckLake Patterns

- **Query DuckDB directly:** Prefer `duckdb -c "..."` over DuckLake / RustFS Parquet (`httpfs`) or local `.duckdb` files rather than scraping prose.
- **Kimball conventions:**
  - Explicit atomic grain on every fact table (`fct_*` / `fact_*`: e.g., `fact_quiescent_interest_eval`, `fact_acoustic_capture`, `fact_host_telemetry_1s`, `fact_commits_daily`, `fct_forgejo_search_snapshot` *(PR #141)*, `eval_runs`, `eval_atif_steps`, `foundry_artifact_receipts`).
  - Conformed dimensions (`dim_host`, `dim_org`, `dim_repo`, `dim_date`, `dim_acoustic_sensor`, `dim_workload_stage`).
  - Reusable Gold SQL views/macros (`analytics/*.sql`, `ablation_lift()`, `atif_repo_glob`, `atif_lineage_runs`, `atif_lineage_edges`) exposed read-only to Grafana via `ncrmro-lake-quack` (`quack:9494`).
  - Store unobserved metrics as SQL `NULL` (never coerce missing values to `0`).
  - Use UTC half-open date ranges `[start, nextDay(end))` for KPI windows (`KpiMetricBinding`).
- **Changelog requirement:** Every change touching runtime behavior, telemetry, or analytics must document affected Grafana metrics/panels/annotations (`Observability: ...` or `Observability: N/A`) and affected Kimball facts/dimensions/views (`Product metrics: ...` or `Product metrics: N/A`).
