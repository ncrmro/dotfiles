#!/usr/bin/env bash
# Self-contained synthetic fixture tests for eval_explore.sql (zero external deps beyond duckdb).
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sql_file="${script_dir}/eval_explore.sql"
skill_file="${script_dir}/../SKILL.md"

if ! command -v duckdb >/dev/null 2>&1; then
  printf 'error: duckdb CLI is required to run eval-explore fixture tests\n' >&2
  exit 1
fi

skill_bytes="$(wc -c < "${skill_file}" | tr -d '[:space:]')"
if [[ "${skill_bytes}" -gt 2048 ]]; then
  printf 'FAIL: SKILL.md exceeds 2048-byte L2 slim-skill budget (%s bytes)\n' "${skill_bytes}" >&2
  exit 1
fi

tmp_dir="$(mktemp -d)"
trap 'rm -rf "${tmp_dir}"' EXIT

mkdir -p \
  "${tmp_dir}/runs/EV-9001" \
  "${tmp_dir}/snaps/dt=2026-12-01" \
  "${tmp_dir}/snaps/dt=2026-12-10" \
  "${tmp_dir}/snaps/dt=2026-12-20"

# 1. Root baseline run (missing eval_id in JSON -> exercises filename regex fallback;
#    usage_reported=false -> exercises honest SQL NULL preservation).
cat >"${tmp_dir}/runs/EV-9001/s1-base.atif.json" <<'EOF'
{
  "session_id": "sess-root",
  "agent": {"name": "runner", "model_name": "model-a"},
  "steps": [{"timestamp": "2026-12-10T10:00:00Z", "message": "init"}],
  "final_metrics": {"total_prompt_tokens": 100, "total_completion_tokens": 20, "total_cost_usd": 0.01},
  "extra": {
    "wave": 1,
    "arm": "baseline",
    "item_id": "item-1",
    "verdict": "fail",
    "score": 0.0,
    "usage_reported": false,
    "duration_ms": 500,
    "artifact_sha256": "aaa111",
    "trajectory_sha256": "traj-1",
    "produced_artifacts": [{"sha256": "sha-art-1", "uri": "mem://EV-9001/commit/deadbeef1234567890abcdef1234567890abcdef/out.json"}],
    "note": "Refs https://example.test/EV-9001/deadbeef1234567890abcdef1234567890abcdef and EV-9002"
  }
}
EOF

# 2. Child run via parent_session_id (candidate wave 1, item-1 improved)
cat >"${tmp_dir}/runs/EV-9001/s2-child.atif.json" <<'EOF'
{
  "session_id": "sess-child",
  "agent": {"name": "runner", "model_name": "model-a"},
  "steps": [{"timestamp": "2026-12-10T10:01:00Z", "message": "child"}],
  "final_metrics": {"total_prompt_tokens": 80, "total_completion_tokens": 20, "total_cost_usd": 0.005},
  "extra": {
    "eval_id": "EV-9001",
    "wave": 1,
    "arm": "candidate",
    "item_id": "item-1",
    "parent_session_id": "sess-root",
    "verdict": "pass",
    "score": 1.0,
    "usage_reported": true,
    "duration_ms": 400,
    "artifact_sha256": "bbb222",
    "trajectory_sha256": "traj-2",
    "consumed_artifacts": [{"sha256": "sha-art-1"}],
    "produced_artifacts": [{"sha256": "sha-art-2", "uri": "mem://stage2.json"}]
  }
}
EOF

# 3. Downstream artifact-linked run (candidate wave 2, item-2 added; exercises artifact_sha256 edge)
cat >"${tmp_dir}/runs/EV-9001/s3-downstream.atif.json" <<'EOF'
{
  "session_id": "sess-leaf",
  "agent": {"name": "judge", "model_name": "model-a"},
  "steps": [{"timestamp": "2026-12-10T10:02:00Z", "message": "leaf"}],
  "final_metrics": {"total_prompt_tokens": 90, "total_completion_tokens": 10, "total_cost_usd": 0.004},
  "extra": {
    "eval_id": "EV-9001",
    "wave": 2,
    "arm": "candidate",
    "item_id": "item-2",
    "verdict": "pass",
    "score": 0.8,
    "usage_reported": true,
    "duration_ms": 300,
    "artifact_sha256": "ccc333",
    "consumed_artifacts": [{"sha256": "sha-art-2"}]
  }
}
EOF

# 4. Human calibration labels JSONL
cat >"${tmp_dir}/labels.jsonl" <<'EOF'
{"benchmark": "EV-9001", "asset_sha256": "bbb222", "verdict": "pass", "score": 1.0}
{"benchmark": "EV-9001", "asset_sha256": "ccc333", "verdict": "fail", "score": 0.3}
EOF

# 5. Date-partitioned snapshots for AS OF test
printf '{"v":1}\n' >"${tmp_dir}/snaps/dt=2026-12-01/data.json"
printf '{"v":2}\n' >"${tmp_dir}/snaps/dt=2026-12-10/data.json"
printf '{"v":3}\n' >"${tmp_dir}/snaps/dt=2026-12-20/data.json"

run_sql() {
  duckdb -dark-mode -noheader -csv -init "${sql_file}" -c "$1" < /dev/null
}

# Test A: filename regex fallback + honest NULL when usage_reported=false
out_a="$(run_sql "
  SELECT eval_id, session_id, total_tokens IS NULL
  FROM json_glob_runs('${tmp_dir}/runs/**/*.atif.json')
  WHERE session_id = 'sess-root';
")"
[[ "${out_a}" == "EV-9001,sess-root,true" ]] || { printf 'FAIL Test A: got %s\n' "${out_a}" >&2; exit 1; }

# Test B: single-scan multi-regex RE2 extraction preserving overlapping IDs in one URL
out_b="$(run_sql "
  WITH runs AS MATERIALIZED (
    SELECT session_id, extra_text FROM json_glob_runs('${tmp_dir}/runs/**/*.atif.json') WHERE session_id = 'sess-root'
  ),
  refs AS (
    SELECT UNNEST(list_concat(
      extract_re2_refs(extra_text, 'token', '(?P<id>EV-[0-9]{4})', 'id'),
      extract_re2_refs(extra_text, 'sha',   '(?P<sha>[a-f0-9]{40})', 'sha')
    )) AS hit
    FROM runs
  )
  SELECT hit.kind, COUNT(DISTINCT hit.ref)
  FROM refs
  GROUP BY hit.kind
  ORDER BY hit.kind;
")"
expected_b=$'sha,1\ntoken,2'
[[ "${out_b}" == "${expected_b}" ]] || { printf 'FAIL Test B:\nexpected:\n%s\ngot:\n%s\n' "${expected_b}" "${out_b}" >&2; exit 1; }

# Test C: causal edges (parent_session + artifact_sha256) + recursive ancestors + two-root common subgraph
out_c_nodes="$(run_sql "
  SELECT depth, session_id
  FROM causal_ancestors('${tmp_dir}/runs/**/*.atif.json', 'sess-leaf')
  ORDER BY depth, session_id;
")"
expected_c_nodes=$'1,sess-child\n2,sess-root'
[[ "${out_c_nodes}" == "${expected_c_nodes}" ]] || { printf 'FAIL Test C1:\nexpected:\n%s\ngot:\n%s\n' "${expected_c_nodes}" "${out_c_nodes}" >&2; exit 1; }

out_c_common="$(run_sql "
  SELECT COUNT(*) FROM causal_common_subgraph('${tmp_dir}/runs/**/*.atif.json', 'sess-root', 'sess-leaf');
")"
[[ "${out_c_common}" == "3" ]] || { printf 'FAIL Test C2: expected 3 shared cone nodes, got %s\n' "${out_c_common}" >&2; exit 1; }

# Test D: arm_ablation_diff + item_flip_diff + wave_trajectory
out_d_lift="$(run_sql "
  SELECT eval_id, wave, base_score, cand_score, lift_pp, base_tokens IS NULL, paired_trials
  FROM arm_ablation_diff('${tmp_dir}/runs/**/*.atif.json')
  WHERE wave = 1;
")"
[[ "${out_d_lift}" == "EV-9001,1,0.0,1.0,100.0,true,1" ]] || { printf 'FAIL Test D1: got %s\n' "${out_d_lift}" >&2; exit 1; }

out_d_flips="$(run_sql "
  SELECT item_id, status, artifact_changed
  FROM item_flip_diff('${tmp_dir}/runs/**/*.atif.json')
  ORDER BY item_id;
")"
expected_d_flips=$'item-1,improved,true\nitem-2,added,false'
[[ "${out_d_flips}" == "${expected_d_flips}" ]] || { printf 'FAIL Test D2:\nexpected:\n%s\ngot:\n%s\n' "${expected_d_flips}" "${out_d_flips}" >&2; exit 1; }

out_d_wave="$(run_sql "
  SELECT wave, mean_score, delta_pp
  FROM wave_trajectory('${tmp_dir}/runs/**/*.atif.json')
  WHERE arm = 'candidate'
  ORDER BY wave;
")"
expected_d_wave=$'1,1.0,NULL\n2,0.8,-20.0'
[[ "${out_d_wave}" == "${expected_d_wave}" ]] || { printf 'FAIL Test D3:\nexpected:\n%s\ngot:\n%s\n' "${expected_d_wave}" "${out_d_wave}" >&2; exit 1; }

# Test E: judge_calibration + json_auto_glob
out_e="$(run_sql "
  SELECT paired_judgments, verdict_agree_rate, mean_score_bias
  FROM judge_calibration('${tmp_dir}/labels.jsonl', '${tmp_dir}/runs/**/*.atif.json');
")"
[[ "${out_e}" == "2,0.5,0.25" ]] || { printf 'FAIL Test E: got %s\n' "${out_e}" >&2; exit 1; }

out_e_auto="$(run_sql "
  SELECT COUNT(*) FROM json_auto_glob('${tmp_dir}/labels.jsonl');
")"
[[ "${out_e_auto}" == "2" ]] || { printf 'FAIL Test E2: expected 2 rows from json_auto_glob, got %s\n' "${out_e_auto}" >&2; exit 1; }

# Test F: as_of_glob point-in-time snapshot selection
out_f="$(run_sql "
  SELECT snap_dt
  FROM as_of_glob('${tmp_dir}/snaps/dt=*/data.json', DATE '2026-12-15');
")"
[[ "${out_f}" == "2026-12-10" ]] || { printf 'FAIL Test F: got %s\n' "${out_f}" >&2; exit 1; }

printf 'ok: eval-explore skill (%s B) and all DuckDB fixture tests passed\n' "${skill_bytes}"
