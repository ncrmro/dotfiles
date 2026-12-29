# Lineage Previous-Work Mining & Direct `ncrmro/agents` Evals

How to mine previous human/agent work with **`ncrmro/lineage`** (especially querying historical user **questions** and linked RQ artifacts) to discover where agents fail or hesitate, and then evaluate and iterate directly in **`ncrmro/agents`** using `evals/recall/manifest.json` + live Quiescent search.

## 1. Canonical Repositories & Files to Always Check

| Surface | Local Checkout / Vault | Forgejo | Files to Check |
| --- | --- | --- | --- |
| **Lineage Explorer & Scripts** | `~/repos/ncrmro/lineage` | `https://git.ncrmro.com/ncrmro/lineage` | `scripts/transcript-snapshot.py`, `scripts/session-snapshot.py`, `scripts/mcp-server.mjs`, `scripts/eval-agent-list-tables.mjs`, `src/lib/linked-artifacts.ts`, `src/pages/api/crates/linked-artifacts.ts`, `recipes/node-slices.sql`, `recipes/trajectories.sql`, `recipes/hypernodes.default.json`, `docs/session-backfill-sources.md`, `docs/ablation-and-code-reaper.md`, `docs/terminology.md` |
| **Private Local Transcript Vault** | `~/.local/state/lineage-private/` *(strictly `local-only`!)* | *(Never push or commit)* | `runs/month=YYYY-MM/runs.parquet`, `steps/month=YYYY-MM/steps.parquet`, `manifest.json`, `qwen-topic-discovery/` (`run-tuple-discovery.mjs`, `question_thread_tuples.json`) |
| **Facts Manifest & Direct Eval Runner** | `~/repos/ncrmro/agents` | `https://git.ncrmro.com/ncrmro/agents` | `evals/recall/manifest.json`, `evals/recall/*.fact-suite.json`, `schemas/eval-recall/fact-suite.schema.json`, `scripts/eval-recall.mjs` *(PR #259)*, `tests/recall-suites.test.mjs`, `tests/eval-recall.test.mjs` *(PR #259)*, `.agents/skills/eval-engineering/SKILL.md` |
| **Longitudinal Eval Archive** | `~/repos/ncrmro/evals` | `https://git.ncrmro.com/ncrmro/evals` | `evals/EV-*/conclusion.json`, `harness/atif.mjs`, `scripts/validate-results.mjs` |

## 2. Researching Previous Work with `ncrmro/lineage` (Question-Mining Queries)

### Step A — Refresh the Local Transcript Vault (`local-only`)
```bash
cd ~/repos/ncrmro/lineage
uv run --with duckdb==2.0.1 python scripts/transcript-snapshot.py --month "$(date +%Y-%m)"
```

### Step B — Query Historical User Questions to Find Eval Candidates (DuckDB)
Run directly against `~/.local/state/lineage-private/` (`local-only` — never commit raw transcripts to git; distill generalized, sanitized `fact-suite-v1` prompts pinned to authoritative upstream docs instead):

```sql
-- 1. Recent real user questions with run/session context & tool-call count (eval candidates)
WITH user_questions AS (
  SELECT
    s.run_id,
    s.session_id,
    s.source,
    s.harness,
    strftime(s.sent_at, '%Y-%m-%d') AS day,
    s.step_index,
    trim(regexp_replace(s.text, '\s+', ' ', 'g')) AS question
  FROM read_parquet('~/.local/state/lineage-private/steps/*/*.parquet') s
  WHERE s.role = 'user'
    AND s.text IS NOT NULL
    AND length(trim(s.text)) BETWEEN 20 AND 400
    AND (
      contains(s.text, '?')
      OR regexp_matches(lower(trim(s.text)), '^(how|what|why|where|which|when|can we|should we|do we|is there)\b')
    )
),
run_tool_stats AS (
  SELECT
    run_id,
    COUNT(*) FILTER (WHERE tool_name IS NOT NULL) AS tool_calls,
    COUNT(*) FILTER (WHERE lower(coalesce(tool_name, '')) LIKE '%quiescent%' OR lower(coalesce(tool_name, '')) LIKE '%wiki_search%') AS quiescent_calls
  FROM read_parquet('~/.local/state/lineage-private/steps/*/*.parquet')
  GROUP BY run_id
)
SELECT
  q.day,
  q.source,
  q.harness,
  q.session_id,
  COALESCE(t.tool_calls, 0) AS run_tool_calls,
  COALESCE(t.quiescent_calls, 0) AS quiescent_calls,
  substr(q.question, 1, 180) AS question_preview
FROM user_questions q
LEFT JOIN run_tool_stats t USING (run_id)
WHERE COALESCE(t.quiescent_calls, 0) = 0
ORDER BY q.day DESC, q.step_index ASC
LIMIT 40;
```

```sql
-- 2. Recurring topic hotspots across user questions (high-frequency eval targets)
SELECT
  CASE
    WHEN regexp_matches(lower(text), 'quiescent|wiki|graph|embedding') THEN 'quiescent-wiki'
    WHEN regexp_matches(lower(text), 'foundry|kueue|forgejo|action|dag|map.?reduce') THEN 'foundry-dags'
    WHEN regexp_matches(lower(text), 'duckdb|ducklake|datalake|data.?lake|rustfs|kimball') THEN 'datalake-duckdb'
    WHEN regexp_matches(lower(text), 'grafana|loki|mimir|promql|alert|metric') THEN 'observability'
    WHEN regexp_matches(lower(text), 'keystone|ks-config|ks update|openbao|zfs|nfs|ocean') THEN 'keystone-fleet'
    WHEN regexp_matches(lower(text), 'lineage|atif|ro-crate|eval|fact-suite') THEN 'lineage-evals'
    WHEN regexp_matches(lower(text), 'mic|acoustic|sound|fan|hdd|noise|video|egg|whisper') THEN 'acoustics-video'
    WHEN regexp_matches(lower(text), 'priorit|partner|maslow|horizon|research|prd') THEN 'priorities-lattice'
    ELSE 'other'
  END AS topic_bucket,
  COUNT(*) AS question_count,
  COUNT(DISTINCT session_id) AS distinct_sessions
FROM read_parquet('~/.local/state/lineage-private/steps/*/*.parquet')
WHERE role = 'user'
  AND text IS NOT NULL
  AND length(trim(text)) BETWEEN 20 AND 400
  AND (contains(text, '?') OR regexp_matches(lower(trim(text)), '^(how|what|why|where|which|when|can we|should we|do we)\b'))
GROUP BY 1
ORDER BY question_count DESC;
```

### Step C — Query Linked Artifacts by Research Question or Digest (`ncrmro/lineage`)
- **HTTP API (Studio SSR):** `GET /api/crates/linked-artifacts?ref=fj/ncrmro/research/rq/RQ-XXXX` or `?ref=artifact/sha256/<64-hex>` (`src/lib/linked-artifacts.ts`).
- **Read-only MCP (`scripts/mcp-server.mjs`):** `knot_search`, `segment_traverse` (`direction: "both"`), `seam_discover` (finds `manual_to_twin` `>= 2×` repeated manual sessions, `cross_dag_handoff`, `baseline_pin`, `kpi_link`), `filter_set_run`.
- **SQLite / DuckDB Lineage Recipes:** Query `v_slice_summary` and `v_artifact_chains` (`recipes/node-slices.sql`) to find `RQ-*` / `PRD-*` / `EV-*` co-occurrence chains with missing eval coverage, and `v_trajectory_progress` (`recipes/trajectories.sql`) to spot trajectories lacking passing attestations.
- **Tuple Discovery Pattern (`~/.local/state/lineage-private/qwen-topic-discovery/run-tuple-discovery.mjs`):** When clustering raw user questions with a local `qwen3-14b` model (`enable_thinking: false`, `Client-Name: evals`), pass `(question, 1-sentence thread_summary)` tuples rather than bare questions — this cut unclassified turns by 36% and surfaced concrete high-value eval buckets.

## 3. Running Fact-Suite Evals Directly in `ncrmro/agents`

Run `fact-suite-v1` recall & Quiescent search ablations directly from `~/repos/ncrmro/agents` using `evals/recall/manifest.json` and `scripts/eval-recall.mjs` *(introduced in `ncrmro/agents#259`; on earlier `main` commits, validate suites via `node --test tests/recall-suites.test.mjs tests/quiescent-search-recall.test.mjs`)*:

```bash
cd ~/repos/ncrmro/agents

# 1. Validate manifest.json + all 17 fact suites (oracle=100%, nop=0%, fresh SHA-256s)
node scripts/eval-recall.mjs --validate

# 2. Run a live head-to-head Quiescent MCP ablation (no-skill vs quiescent-search vs with-skill+quiescent-search)
node scripts/eval-recall.mjs \
  --suite product-lineage-search \
  --arms no-skill,quiescent-search,thin-kernel+quiescent-search \
  --skill-file ~/.agents/skills/agentic-engineer/SKILL.md \
  --model personal/workstation/qwen3-14b \
  --k 3 --warmup 1 \
  --out /tmp/eval-agentic-engineer
```

### Mandatory Promotion Gates (From `eval-engineering`)
1. **Discriminability:** `oracle = 100%` (`0%` decoy FP) and `nop = 0%` with typed predicates (`json_equals`, `enum_in`, `regex`).
2. **Fair local evaluation:** Always send `Client-Name: evals`, default `enable_thinking: false`, discard `warmup >= 1` per `(model, arm)`, interleave arms across `k >= 3` trials.
3. **Zero leaks & decoy restraint:** `<= 5%` decoy FP rate and `0` cross-org / `local-only` leaks.
4. **Immutable two-phase `ATIF-v1.8` + honest `conclusion.json`:** Freeze Phase-1 inputs + SHA-256 before generation; append Phase-2 `item_scores` after grading; record `supported | refuted | inconclusive | invalid` honestly without moving goalposts.
5. **Pin to upstream ground truth:** Every new fact item in `evals/recall/*.fact-suite.json` pins `source_of_truth` to the authoritative upstream repo/doc/code `commit_sha` + `content_sha256` (never circularly to `SKILL.md` when the fact lives upstream) with `>= 30%` `held_out` split plus `routing_decoy` and `abstention_decoy`.
