# Worked Examples: Microphone Array Acoustics & Boiled-Egg Map-Reduce Looper DAGs

Two concrete end-to-end patterns demonstrating (1) Quiescent-first search + multi-repo fallback for hardware/fleet acoustics and (2) arbitrary agentic map-reduce looper DAG workflows anchored by the 30m+ boiled-egg video experiment.

---

## 1. Example A: Microphone Array & Fleet Acoustics (`RQ-0235`, `RQ-0232`)

Use this pattern when researching or instrumenting distributed consumer microphones, fan/HDD sound attribution, quiet-office thermal/power telemetry, or voice capture hardware.

### Quiescent Search Queries (Try First)
```text
quiescent_search("RQ-0235 consumer microphone array tri-array HDD baseline periodic sampler", mode="hybrid", hops=2)
quiescent_search("RQ-0232 quiet-office fleet acoustics presence preemption KS-USC-0011", mode="hybrid", hops=2)
quiescent_search("fact_acoustic_capture v_acoustics_stage_summary dim_acoustic_sensor", mode="hybrid", hops=2)
quiescent_search("ks-speak smart-speaker ESP microphone speaker", mode="hybrid", hops=2)
```

### Fallback Local & Forgejo Paths (When Quiescent Is Down or Lagging `origin/main`)

| Component | Local Path | Forgejo Repo & Path | What to Check |
| --- | --- | --- | --- |
| **Fleet Mic Array Research** | `~/repos/ncrmro/research` *(check `origin/main` if local branch differs)* | `ncrmro/research:questions/RQ-0235-fleet-consumer-mic-acoustic-sampling/{question.md,findings.md,evidence/}` | Tri-mic setup (MacBook + 2× USB Logitech BRIO + Framework HDA), 6-host sysfs/hwmon/power-profile audit, least-privilege elevation (`nct6775`, `powerprofilesctl`, macOS TCC). |
| **Quiet-Office Preemption Research** | `~/repos/ncrmro/research` | `ncrmro/research:questions/RQ-0232-kueue-presence-acoustics-thermal-provenance/{question.md,findings.md,public-edition.md}` | Kueue workload provenance joined with ambient acoustics & workstation QoS (`RQ-0123`). |
| **Kimball Acoustics ETL & Views** | `~/repos/ncrmro/data-lake` | `ncrmro/data-lake:lake/acoustics.py`, `analytics/acoustics.sql`, `k8s/app/etl-acoustics.yaml` | `fact_acoustic_capture`, `dim_acoustic_sensor`, `dim_workload_stage`, `fact_host_telemetry_1s`, `v_acoustics_stage_summary`, `v_acoustics_fleet_thermal_bounds`, ATIF-v1.8/RO-Crate export. |
| **Quiet Hardware Service Contract** | `~/repos/ks/services` | `ks/services:docs/usecases/KS-USC-0011-quiet-hardware-compaction-and-presence-defaults.md` | Quiet-by-default hardware/presence policies across Keystone services. |
| **Voice Hardware Projects** | `~/repos/ks/workshop`, `~/repos/ncrmro/workshop` | `ks/workshop:projects/ks-speak/`, `ncrmro/workshop:projects/smart-speaker/` | ESP32-S3 / dual-mic voice capture hardware catalog & missing-measurement stop rule (`AGENT-USC-0002`). |

### Boundary & Verification Rules
- **Audio privacy boundary:** Raw WAV recordings and personal desk/room photos remain strictly `local-only` (never committed to git); derived numeric RMS/crest/frequency-band telemetry and host thermal/fan/IOPS series are `sanitized-external-ok`.
- **Verify via DuckDB:** Inspect `v_acoustics_stage_summary` and `v_acoustics_fleet_thermal_bounds` before attributing noise culprits (e.g., idle `performance` CPU governor driving laptop fan RPM vs. NAS HDD IOPS).

---

## 2. Example B: Boiled-Egg 30m+ Video Experiment & Arbitrary Map-Reduce Looper DAGs

The 30m+ soft-boiled egg comparison video experiment (`IMG_9283.MOV`, `RQ-0244`) demonstrates the canonical **map-reduce looper** architecture: allowing agents to define, submit, grade, and iteratively refine arbitrary multi-stage DAG workflows with deterministic oracles, fail-closed N2K redaction gates, and cryptographically chained `ATIF-v1.8` + `RO-Crate 1.1` receipts.

### Quiescent Search Queries (Try First)
```text
quiescent_search("video-rsi actions-loop map-reduce leader.yaml oracles receipt chain", mode="hybrid", hops=2)
quiescent_search("USC-0003 USC-0017 composable DAG map-reduce agent-cell n2k-preflight", mode="hybrid", hops=2)
quiescent_search("video_research.py multi-STT triage EDL cuts RO-Crate ATIF-v1.8", mode="hybrid", hops=2)
quiescent_search("docs/agentic-dags.md JSON-Schema verified handoff", mode="hybrid", hops=2)
```

### Fallback Local & Forgejo Paths

| Layer | Local Path | Forgejo Repo & Path | Role in the Pattern |
| --- | --- | --- | --- |
| **Video ETL & RO-Crate Builder** | `~/repos/ncrmro/data-lake` | `ncrmro/data-lake:lake/video_research.py`, `scripts/video-research-etl.py`, `tests/test_video_research.py` | Extracts 16 kHz mono WAV, benchmarks self-hosted multi-STT/diarization (`whisper`, local `whisper-cli`, `nemotron-diarization`), runs `qwen3-14b` triage (`Client-Name: evals`), extracts SHA-256 keyframes, scores iterative Pass 1–3 EDL cuts (3-min & 5–8 min), emits strict Option B `ATIF-v1.8` leaf traces + `ro-crate-metadata.json`. |
| **Bounded Actions Map-Reduce Looper** | `~/repos/ncrmro/lineage` | `ncrmro/lineage:scripts/actions-loop/video-rsi/{leader.yaml,map-reduce.yaml,leader.mjs,worker.mjs,oracles.mjs,fixture.mjs,proof.sh,verify.mjs}` | Reference implementation of an iterative leader loop dispatching a generic parallel `map-reduce.yaml` evaluator (`map_cuts`, `map_grounding`, `map_outputs`, `map_redaction` → `reduce`), feeding structured defect hints back into the next pass. |
| **Video RO-Crate Inspector UI** | `~/repos/ncrmro/lineage` | `ncrmro/lineage:src/lib/video-ro-crate.ts`, `src/components/VideoRoCrateInspector.astro`, `e2e/fixtures/repos/example/video-rsi-crate/` | Inspects passes, EDL cuts, STT agreement, keyframes, claims, and SHA-256 receipt chains in Foundry Studio. |
| **Reusable Foundry Map-Reduce DAG** | `~/repos/ncrmro/foundry` | `ncrmro/foundry:.forgejo/workflows/map-reduce.yaml`, `actions/{map-reduce,agent-cell,n2k-preflight,s3-raw-artifact}/`, `docs/usecases/USC-0003-research-dag-map-reduce.md`, `docs/usecases/USC-0017-composable-dag-matrix-reduce.md` | Production cluster-scheduled Forgejo Actions + Kueue map-reduce primitives (`plan` → dynamic parallel `map` matrix → `reduce` → RustFS `ATIF-v1.8`). |
| **Schema-Verified Agentic DAG Contract** | `~/repos/ncrmro/agents` | `ncrmro/agents:docs/agentic-dags.md`, `schemas/research-dag/` | Stage-to-stage Draft 2020-12 JSON Schema handoff discipline. |

### Blueprint: How Agents Arbitrarily Define & Submit Complex Agentic DAG Loops

When generalizing this pattern to any new domain (research synthesis, eval sweeps, video/audio pipelines, code/doc ablation, or hardware analysis):

1. **Declare typed stage contracts first (`USC-0022`):** Define Draft 2020-12 JSON Schemas (`additionalProperties: false`) for `request`, each parallel `map` cell output, and the `reduce` receipt.
2. **Split `leader` (control loop) from reusable `map-reduce` (parallel fan-out):**
   - The **leader** holds the pass budget (`limit`, e.g. `<= 3`), `targetScore`, current candidate artifact, and `previousReceiptSha256`.
   - Each pass dispatches a **reusable `map-reduce` workflow** (`ncrmro/foundry/.forgejo/workflows/map-reduce.yaml` in production Kueue runners; `nektos/act` strictly for offline local smoke tests).
   - Independent **`map_*` cells** evaluate orthogonal axes in parallel (e.g., structural bounds, timestamp/source grounding, deliverable completeness, fail-closed N2K redaction denylist).
   - The **`reduce` job** aggregates cell outputs deterministically, computes the scalar score + structured `fixHint` defect list, and writes an immutable `ATIF-v1.8` receipt chained via `parent_session_id` + `previous_receipt_sha256`.
3. **Enforce hard safety & stopping invariants on every loop:**
   - **Fail-closed N2K gate:** Any denylist or boundary violation forces `score = 0` until scrubbed.
   - **Three explicit terminal stop reasons:** `target-achieved` (`accepted`), `stalled` (`score[i] <= score[i-1]` → `needs-human`), or `budget-capped` (`pass == limit` → `needs-human`). Never loop unboundedly.
   - **Self-hosted eval priority:** Pass `Client-Name: evals` and `enable_thinking: false` on every automated gateway call; validate every emitted ATIF leaf with `node ~/repos/ncrmro/foundry/scripts/validate-atif.mjs` and verify causal edges via DuckDB `45_atif_lineage.sql`.
