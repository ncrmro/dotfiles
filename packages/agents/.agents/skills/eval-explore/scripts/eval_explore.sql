-- eval_explore.sql: Domain-agnostic read-only DuckDB macros for exploring JSON/JSONL
-- eval artifacts, portable RE2 named-group extraction, causal Node/Edge lineage,
-- arm ablation diffs, item/stage flip detection, judge calibration, and AS OF globs.
--
-- Usage:
--   duckdb -dark-mode -init ~/.agents/skills/eval-explore/scripts/eval_explore.sql \
--     -c "SELECT * FROM arm_ablation_diff('results/**/*.atif.json');"

-- ---------------------------------------------------------------------------
-- 1. Schema-resilient JSON glob readers (filename fallback + honest SQL NULLs)
-- ---------------------------------------------------------------------------

-- Read ATIF-like or structured eval run JSON files with an explicit top-level envelope
-- so heterogeneous nested `extra` fields never break schema inference.
CREATE OR REPLACE MACRO json_glob_runs(
  glob_path,
  id_regex := '/([A-Za-z]+-[0-9]+)'
) AS TABLE (
  SELECT
    session_id,
    COALESCE(
      extra->>'$.eval_id',
      extra->>'$.benchmark',
      NULLIF(regexp_extract(filename, id_regex, 1), '')
    )                                                                             AS eval_id,
    COALESCE(TRY_CAST(extra->>'$.wave' AS INT), TRY_CAST(extra->>'$.model_wave' AS INT), 1) AS wave,
    COALESCE(extra->>'$.arm', extra->>'$.ablation_arm', 'default')                AS arm,
    COALESCE(agent->>'$.model_name', extra->>'$.model', 'unknown')                AS model,
    COALESCE(agent->>'$.name', 'unknown')                                         AS agent_name,
    COALESCE(extra->>'$.item_id', extra->>'$.stage_id', extra->>'$.task_id', session_id) AS item_id,
    COALESCE(
      extra->>'$.parent_session_id',
      extra->'$.lineage'->>'$.parent_session_id',
      extra->'$.foundry'->>'$.parent_session_id'
    )                                                                             AS parent_session_id,
    extra->>'$.verdict'                                                           AS verdict,
    COALESCE(
      TRY_CAST(extra->>'$.score' AS DOUBLE),
      TRY_CAST(extra->>'$.recall_score' AS DOUBLE),
      CASE
        WHEN TRY_CAST(extra->>'$.oracle_passed' AS BOOLEAN) IS TRUE THEN 1.0
        WHEN TRY_CAST(extra->>'$.oracle_passed' AS BOOLEAN) IS FALSE THEN 0.0
        ELSE NULL
      END
    )                                                                             AS score,
    CASE
      WHEN TRY_CAST(extra->>'$.usage_reported' AS BOOLEAN) IS FALSE THEN NULL
      ELSE TRY_CAST(final_metrics->>'$.total_prompt_tokens' AS DOUBLE)
    END                                                                           AS prompt_tokens,
    CASE
      WHEN TRY_CAST(extra->>'$.usage_reported' AS BOOLEAN) IS FALSE THEN NULL
      ELSE TRY_CAST(final_metrics->>'$.total_cached_tokens' AS DOUBLE)
    END                                                                           AS cached_tokens,
    CASE
      WHEN TRY_CAST(extra->>'$.usage_reported' AS BOOLEAN) IS FALSE THEN NULL
      ELSE TRY_CAST(final_metrics->>'$.total_completion_tokens' AS DOUBLE)
    END                                                                           AS completion_tokens,
    CASE
      WHEN TRY_CAST(extra->>'$.usage_reported' AS BOOLEAN) IS FALSE THEN NULL
      ELSE TRY_CAST(final_metrics->>'$.total_prompt_tokens' AS DOUBLE)
         + TRY_CAST(final_metrics->>'$.total_completion_tokens' AS DOUBLE)
    END                                                                           AS total_tokens,
    CASE
      WHEN TRY_CAST(extra->>'$.usage_reported' AS BOOLEAN) IS FALSE THEN NULL
      ELSE TRY_CAST(final_metrics->>'$.total_cost_usd' AS DOUBLE)
    END                                                                           AS cost_usd,
    TRY_CAST(extra->>'$.duration_ms' AS DOUBLE)                                   AS duration_ms,
    COALESCE(
      extra->>'$.artifact_sha256',
      extra->'$.canonical_assets[0]'->>'$.sha256'
    )                                                                             AS artifact_sha256,
    extra->>'$.trajectory_sha256'                                                 AS trajectory_sha256,
    COALESCE(
      CAST(extra->'$.produced_artifacts' AS JSON[]),
      CAST(extra->'$.lineage'->'$.produced_artifacts' AS JSON[]),
      CAST(extra->'$.foundry'->'$.produced_artifacts' AS JSON[]),
      CAST([] AS JSON[])
    )                                                                             AS produced_artifacts,
    COALESCE(
      CAST(extra->'$.consumed_artifacts' AS JSON[]),
      CAST(extra->'$.lineage'->'$.consumed_artifacts' AS JSON[]),
      CAST(extra->'$.foundry'->'$.consumed_artifacts' AS JSON[]),
      CAST([] AS JSON[])
    )                                                                             AS consumed_artifacts,
    CAST(extra AS VARCHAR)                                                        AS extra_text,
    filename                                                                      AS source_file
  FROM read_json(
    glob_path,
    format = 'auto',
    filename = true,
    columns = {
      session_id: 'VARCHAR',
      agent: 'JSON',
      steps: 'JSON[]',
      final_metrics: 'JSON',
      extra: 'JSON'
    }
  )
  WHERE NOT contains(filename, '/.git/')
    AND NOT contains(filename, '/node_modules/')
);

-- Schema-agnostic helper for heterogeneous JSON/JSONL files (conclusion.json, summaries, labels).
CREATE OR REPLACE MACRO json_auto_glob(glob_path) AS TABLE (
  SELECT *
  FROM read_json_auto(glob_path, union_by_name = true, filename = true)
  WHERE NOT contains(filename, '/.git/')
    AND NOT contains(filename, '/node_modules/')
);

-- ---------------------------------------------------------------------------
-- 2. Portable RE2 named-group regex extraction (single-scan composable helper)
-- ---------------------------------------------------------------------------

-- Extract typed `{kind, ref}` structs from text using a portable RE2 named-group pattern
-- `(?P<name>...)`. Compose multiple calls with `list_concat(...)` in one MATERIALIZED CTE
-- to preserve overlapping IDs inside the same URL, path, or log line.
CREATE OR REPLACE MACRO extract_re2_refs(
  text_val,
  pattern_kind,
  re2_pattern,
  group_name := 'ref'
) AS
  list_transform(
    regexp_extract_all(COALESCE(text_val, ''), re2_pattern, [group_name]),
    lambda hit: {'kind': pattern_kind, 'ref': struct_extract(hit, group_name)}
  );

-- ---------------------------------------------------------------------------
-- 3. Zero-DB causal Node/Edge graph & WITH RECURSIVE traversal
-- ---------------------------------------------------------------------------

-- Derive directed causal edges strictly from `parent_session_id` and content-addressed
-- SHA-256 producer -> consumer artifact joins.
CREATE OR REPLACE MACRO causal_edges(glob_path) AS TABLE (
  WITH runs AS MATERIALIZED (
    SELECT * FROM json_glob_runs(glob_path)
  ),
  parent_edges AS (
    SELECT
      parent.session_id       AS from_session_id,
      child.session_id        AS to_session_id,
      'parent_session'        AS edge_kind,
      CAST(NULL AS VARCHAR)   AS artifact_sha256,
      CAST(NULL AS VARCHAR)   AS artifact_uri
    FROM runs child
    JOIN runs parent
      ON child.parent_session_id = parent.session_id
    WHERE parent.session_id <> child.session_id
  ),
  produced AS (
    SELECT
      r.session_id            AS from_session_id,
      p.art->>'$.sha256'      AS artifact_sha256,
      p.art->>'$.uri'         AS artifact_uri
    FROM runs r, UNNEST(r.produced_artifacts) AS p(art)
    WHERE p.art->>'$.sha256' IS NOT NULL
  ),
  consumed AS (
    SELECT
      r.session_id            AS to_session_id,
      c.art->>'$.sha256'      AS artifact_sha256
    FROM runs r, UNNEST(r.consumed_artifacts) AS c(art)
    WHERE c.art->>'$.sha256' IS NOT NULL
  ),
  artifact_edges AS (
    SELECT
      p.from_session_id,
      c.to_session_id,
      'artifact_sha256'       AS edge_kind,
      p.artifact_sha256,
      p.artifact_uri
    FROM produced p
    JOIN consumed c USING (artifact_sha256)
    WHERE p.from_session_id <> c.to_session_id
  )
  SELECT DISTINCT *
  FROM (
    SELECT * FROM parent_edges
    UNION ALL
    SELECT * FROM artifact_edges
  )
  ORDER BY from_session_id, to_session_id, edge_kind
);

-- Upstream ancestors of `target_session_id` with cycle guard (`visited`) and depth cap.
CREATE OR REPLACE MACRO causal_ancestors(glob_path, target_session_id) AS TABLE (
  WITH RECURSIVE
  runs AS MATERIALIZED (SELECT * FROM json_glob_runs(glob_path)),
  edges AS MATERIALIZED (SELECT * FROM causal_edges(glob_path)),
  walk AS (
    SELECT
      1                                           AS depth,
      e.from_session_id                           AS session_id,
      e.edge_kind,
      e.artifact_sha256,
      e.to_session_id                             AS via_session_id,
      [target_session_id, e.from_session_id]      AS visited
    FROM edges e
    WHERE e.to_session_id = target_session_id

    UNION ALL

    SELECT
      w.depth + 1                                 AS depth,
      e.from_session_id                           AS session_id,
      e.edge_kind,
      e.artifact_sha256,
      e.to_session_id                             AS via_session_id,
      list_append(w.visited, e.from_session_id)   AS visited
    FROM walk w
    JOIN edges e ON e.to_session_id = w.session_id
    WHERE NOT list_contains(w.visited, e.from_session_id)
      AND w.depth < 32
  ),
  dedup AS (
    SELECT
      session_id,
      MIN(depth)                                  AS depth,
      ARG_MIN(edge_kind, depth)                   AS edge_kind,
      ARG_MIN(artifact_sha256, depth)             AS artifact_sha256,
      ARG_MIN(via_session_id, depth)              AS via_session_id
    FROM walk
    GROUP BY session_id
  )
  SELECT
    d.depth,
    r.session_id,
    r.eval_id,
    r.arm,
    r.item_id,
    r.verdict,
    r.score,
    d.edge_kind,
    d.artifact_sha256,
    d.via_session_id
  FROM dedup d
  JOIN runs r USING (session_id)
  ORDER BY d.depth, r.session_id
);

-- Downstream descendants of `root_session_id` with cycle guard (`visited`) and depth cap.
CREATE OR REPLACE MACRO causal_descendants(glob_path, root_session_id) AS TABLE (
  WITH RECURSIVE
  runs AS MATERIALIZED (SELECT * FROM json_glob_runs(glob_path)),
  edges AS MATERIALIZED (SELECT * FROM causal_edges(glob_path)),
  walk AS (
    SELECT
      1                                           AS depth,
      e.to_session_id                             AS session_id,
      e.edge_kind,
      e.artifact_sha256,
      e.from_session_id                           AS via_session_id,
      [root_session_id, e.to_session_id]          AS visited
    FROM edges e
    WHERE e.from_session_id = root_session_id

    UNION ALL

    SELECT
      w.depth + 1                                 AS depth,
      e.to_session_id                             AS session_id,
      e.edge_kind,
      e.artifact_sha256,
      e.from_session_id                           AS via_session_id,
      list_append(w.visited, e.to_session_id)     AS visited
    FROM walk w
    JOIN edges e ON e.from_session_id = w.session_id
    WHERE NOT list_contains(w.visited, e.to_session_id)
      AND w.depth < 32
  ),
  dedup AS (
    SELECT
      session_id,
      MIN(depth)                                  AS depth,
      ARG_MIN(edge_kind, depth)                   AS edge_kind,
      ARG_MIN(artifact_sha256, depth)             AS artifact_sha256,
      ARG_MIN(via_session_id, depth)              AS via_session_id
    FROM walk
    GROUP BY session_id
  )
  SELECT
    d.depth,
    r.session_id,
    r.eval_id,
    r.arm,
    r.item_id,
    r.verdict,
    r.score,
    d.edge_kind,
    d.artifact_sha256,
    d.via_session_id
  FROM dedup d
  JOIN runs r USING (session_id)
  ORDER BY d.depth, r.session_id
);

-- Full causal cone (ancestors + self + descendants) around `anchor_session_id`.
CREATE OR REPLACE MACRO causal_cone(glob_path, anchor_session_id) AS TABLE (
  WITH combined AS (
    SELECT 'ancestor' AS direction, * FROM causal_ancestors(glob_path, anchor_session_id)
    UNION ALL
    SELECT
      'self' AS direction,
      0 AS depth,
      session_id,
      eval_id,
      arm,
      item_id,
      verdict,
      score,
      CAST(NULL AS VARCHAR) AS edge_kind,
      CAST(NULL AS VARCHAR) AS artifact_sha256,
      CAST(NULL AS VARCHAR) AS via_session_id
    FROM json_glob_runs(glob_path)
    WHERE session_id = anchor_session_id
    UNION ALL
    SELECT 'descendant' AS direction, * FROM causal_descendants(glob_path, anchor_session_id)
  )
  SELECT *
  FROM combined
  ORDER BY
    CASE direction WHEN 'ancestor' THEN -depth WHEN 'self' THEN 0 ELSE depth END,
    session_id
);

-- Two-root common subgraph: intersect the reachable causal cones of `session_a` and `session_b`.
CREATE OR REPLACE MACRO causal_common_subgraph(glob_path, session_a, session_b) AS TABLE (
  WITH
  cone_a AS (SELECT session_id, direction AS dir_a, depth AS depth_a FROM causal_cone(glob_path, session_a)),
  cone_b AS (SELECT session_id, direction AS dir_b, depth AS depth_b FROM causal_cone(glob_path, session_b)),
  runs AS (SELECT * FROM json_glob_runs(glob_path))
  SELECT
    r.session_id,
    r.eval_id,
    r.item_id,
    a.dir_a,
    a.depth_a,
    b.dir_b,
    b.depth_b
  FROM cone_a a
  JOIN cone_b b USING (session_id)
  JOIN runs r USING (session_id)
  ORDER BY (a.depth_a + b.depth_b), r.session_id
);

-- ---------------------------------------------------------------------------
-- 4. Ablation lift, wave trajectories, item flips, calibration & AS OF globs
-- ---------------------------------------------------------------------------

-- Compare two arms at `(eval_id, wave, model)` grain with paired trial count and honest NULLs.
CREATE OR REPLACE MACRO arm_ablation_diff(
  glob_path,
  base_arm := 'baseline',
  cand_arm := 'candidate'
) AS TABLE (
  SELECT
    eval_id,
    wave,
    model,
    ROUND(AVG(score) FILTER (WHERE arm = base_arm), 3)                            AS base_score,
    ROUND(AVG(score) FILTER (WHERE arm = cand_arm), 3)                            AS cand_score,
    ROUND(
      (AVG(score) FILTER (WHERE arm = cand_arm) - AVG(score) FILTER (WHERE arm = base_arm)) * 100.0,
      1
    )                                                                             AS lift_pp,
    ROUND(AVG(total_tokens) FILTER (WHERE arm = base_arm), 0)                     AS base_tokens,
    ROUND(AVG(total_tokens) FILTER (WHERE arm = cand_arm), 0)                     AS cand_tokens,
    ROUND(
      AVG(total_tokens) FILTER (WHERE arm = cand_arm) - AVG(total_tokens) FILTER (WHERE arm = base_arm),
      0
    )                                                                             AS token_delta,
    ROUND(AVG(duration_ms) FILTER (WHERE arm = base_arm), 0)                      AS base_duration_ms,
    ROUND(AVG(duration_ms) FILTER (WHERE arm = cand_arm), 0)                      AS cand_duration_ms,
    LEAST(
      COUNT(*) FILTER (WHERE arm = base_arm),
      COUNT(*) FILTER (WHERE arm = cand_arm)
    )::INT                                                                        AS paired_trials
  FROM json_glob_runs(glob_path)
  GROUP BY eval_id, wave, model
  ORDER BY eval_id, wave, model
);

-- Multi-wave trajectory using LAG over waves per `(eval_id, arm, model)`.
CREATE OR REPLACE MACRO wave_trajectory(glob_path) AS TABLE (
  WITH per_wave AS (
    SELECT
      eval_id,
      arm,
      model,
      wave,
      AVG(score) AS mean_score,
      AVG(total_tokens) AS mean_tokens,
      COUNT(*)::INT AS runs
    FROM json_glob_runs(glob_path)
    GROUP BY eval_id, arm, model, wave
  )
  SELECT
    eval_id,
    arm,
    model,
    wave,
    runs,
    ROUND(mean_score, 3)                                                          AS mean_score,
    ROUND(
      (mean_score - LAG(mean_score) OVER (PARTITION BY eval_id, arm, model ORDER BY wave)) * 100.0,
      1
    )                                                                             AS delta_pp,
    ROUND(mean_tokens, 0)                                                         AS mean_tokens,
    ROUND(
      mean_tokens - LAG(mean_tokens) OVER (PARTITION BY eval_id, arm, model ORDER BY wave),
      0
    )                                                                             AS token_delta
  FROM per_wave
  ORDER BY eval_id, arm, model, wave
);

-- Per-item/stage diff classifying improved | regressed | flipped | added | removed | unchanged.
CREATE OR REPLACE MACRO item_flip_diff(
  glob_path,
  base_arm := 'baseline',
  cand_arm := 'candidate'
) AS TABLE (
  WITH
  runs AS MATERIALIZED (SELECT * FROM json_glob_runs(glob_path)),
  base AS (
    SELECT
      eval_id,
      item_id,
      AVG(score) AS score,
      ANY_VALUE(verdict) AS verdict,
      ANY_VALUE(artifact_sha256) AS artifact_sha256,
      ANY_VALUE(trajectory_sha256) AS trajectory_sha256
    FROM runs
    WHERE arm = base_arm
    GROUP BY eval_id, item_id
  ),
  cand AS (
    SELECT
      eval_id,
      item_id,
      AVG(score) AS score,
      ANY_VALUE(verdict) AS verdict,
      ANY_VALUE(artifact_sha256) AS artifact_sha256,
      ANY_VALUE(trajectory_sha256) AS trajectory_sha256
    FROM runs
    WHERE arm = cand_arm
    GROUP BY eval_id, item_id
  )
  SELECT
    COALESCE(b.eval_id, c.eval_id)                                                AS eval_id,
    COALESCE(b.item_id, c.item_id)                                                AS item_id,
    ROUND(b.score, 4)                                                             AS base_score,
    ROUND(c.score, 4)                                                             AS cand_score,
    ROUND(c.score - b.score, 4)                                                   AS score_delta,
    COALESCE(b.verdict, '-') || ' -> ' || COALESCE(c.verdict, '-')                AS verdict_transition,
    (b.artifact_sha256 IS NOT NULL AND c.artifact_sha256 IS NOT NULL AND b.artifact_sha256 <> c.artifact_sha256) AS artifact_changed,
    (b.trajectory_sha256 IS NOT NULL AND c.trajectory_sha256 IS NOT NULL AND b.trajectory_sha256 <> c.trajectory_sha256) AS trajectory_changed,
    CASE
      WHEN b.item_id IS NULL THEN 'added'
      WHEN c.item_id IS NULL THEN 'removed'
      WHEN c.score IS NOT NULL AND b.score IS NOT NULL AND c.score - b.score > 0.0001 THEN 'improved'
      WHEN c.score IS NOT NULL AND b.score IS NOT NULL AND c.score - b.score < -0.0001 THEN 'regressed'
      WHEN COALESCE(b.verdict, '') <> COALESCE(c.verdict, '') THEN 'flipped'
      ELSE 'unchanged'
    END                                                                           AS status
  FROM base b
  FULL OUTER JOIN cand c USING (eval_id, item_id)
  ORDER BY eval_id, item_id
);

-- Judge vs. human label calibration joined on `(eval_id, artifact_sha256)`.
CREATE OR REPLACE MACRO judge_calibration(labels_glob, runs_glob) AS TABLE (
  WITH human AS (
    SELECT
      benchmark AS eval_id,
      asset_sha256 AS artifact_sha256,
      verdict AS human_verdict,
      TRY_CAST(score AS DOUBLE) AS human_score
    FROM read_json_auto(labels_glob, union_by_name = true)
  )
  SELECT
    r.eval_id,
    r.model AS judge_model,
    COUNT(*)::INT AS paired_judgments,
    ROUND(AVG(CASE WHEN r.verdict = h.human_verdict THEN 1.0 ELSE 0.0 END), 3) AS verdict_agree_rate,
    ROUND(AVG(r.score - h.human_score), 3) AS mean_score_bias
  FROM human h
  JOIN json_glob_runs(runs_glob) r
    ON r.eval_id = h.eval_id
   AND r.artifact_sha256 = h.artifact_sha256
  GROUP BY r.eval_id, r.model
  ORDER BY r.eval_id, r.model
);

-- Point-in-time file selection ("AS OF" DATE) over date-partitioned globs.
CREATE OR REPLACE MACRO as_of_glob(
  files_glob,
  as_of_date,
  date_regex := 'dt=([0-9]{4}-[0-9]{2}-[0-9]{2})'
) AS TABLE (
  WITH dated AS (
    SELECT
      file,
      TRY_CAST(NULLIF(regexp_extract(file, date_regex, 1), '') AS DATE) AS snap_dt
    FROM glob(files_glob)
  ),
  latest AS (
    SELECT MAX(snap_dt) AS snap_dt
    FROM dated
    WHERE snap_dt IS NOT NULL AND snap_dt <= CAST(as_of_date AS DATE)
  )
  SELECT d.snap_dt, d.file
  FROM dated d
  JOIN latest l ON d.snap_dt = l.snap_dt
  ORDER BY d.file
);
