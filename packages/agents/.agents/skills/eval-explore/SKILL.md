---
name: eval-explore
description: >-
  Explore, diff, and trace lineage across JSON, JSONL, and Parquet eval artifacts
  with read-only DuckDB globs, RE2 named-group regexes, and recursive SQL.
---

# Eval Exploration & Agnostic DuckDB Lineage

Use to **explore, diff, or trace lineage** over existing eval artifacts (`*.atif.json`, `conclusion.json`, `*.jsonl`, Parquet).
Not for authoring/running evals (`eval-engineering`) or Markdown AST schemas/Forgejo templates/wiki search (`quiescent`).

## Model (4 Primitives + `share_level`)

- **`Node`** (`{ id, kind, members?, share_level }`): composite containers (formerly *Hypernode*/*Knot*) use `members[]`.
- **`Edge`** (`{ from, to, kind }`): `parent_session`, `artifact_sha256`, `DerivedFrom`, `Evidences`.
- **`View`** (`{ slug, pins[], combine }`) + **`checks[]`** (`{ target, rule, status, commit_sha }`).
- Clamp `share_level` with `Math.min` (fail-closed `0: local-only`); keep local transcripts private.

## DuckDB Patterns

Macros: `duckdb -dark-mode -init ~/.agents/skills/eval-explore/scripts/eval_explore.sql -c "<SQL>"`

1. **Scoped globs:** `read_json(glob, format='auto', filename=true, columns={...})` or `read_json_auto(glob, union_by_name=true, filename=true)`. Derive missing IDs via `regexp_extract(filename, '<re>', 1)`; skip `/.git/` and `/node_modules/`.
2. **Single-scan RE2:** Use `(?P<name>...)` (`extract_re2_refs` / `regexp_extract_all`, compatible with `@quiescent/graph/patterns`) in one `MATERIALIZED` CTE (`UNNEST(list_concat(...))`) so overlapping IDs survive.
3. **Zero-DB lineage:** Join `parent_session_id` + `produced`/`consumed` `sha256` (`causal_edges`, `causal_cone`, `causal_common_subgraph`); guard `WITH RECURSIVE` via `NOT list_contains(visited, next) AND depth < 32`.
4. **Diffs & `AS OF`:** `arm_ablation_diff`, `wave_trajectory`, `item_flip_diff`, `judge_calibration`, UTC `[start, nextDay)`, `as_of_glob`.
5. **Verify:** Read-only `SELECT`/`WITH` only; keep missing metrics SQL `NULL` (never `0`); never extrapolate fixtures to live systems.
