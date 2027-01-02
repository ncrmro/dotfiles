---
name: resident-a2a
description: >-
  Message live Ocean resident agents (luce, vega, drago) directly over A2A HTTP/JSON-RPC
  with verified Kanidm pi-cli OIDC auth, canonical 6-field caller provenance, and optional
  Quiescent lattice View / terminal-slug weighting.
---

# Resident A2A Messaging Skill

Use this skill from any local agent (`pi`, `claude`, `codex`, `gemini`, `antigravity`, `opencode`) to inspect or message live Keystone resident agents (`luce`, `vega`, `drago`) over A2A without dropping into Chatto or bypassing access controls.

## Prerequisites & Auth

- Authenticates automatically with your enrolled workstation Kanidm `pi-cli` token via `kanidm-device-token pi-cli` against `https://agent-router.ncrmro.com/a2a/<bot>` (Tailscale + Envoy `SecurityPolicy`).
- Optional overrides:
  - `RESIDENT_A2A_BASE_URL` (default `https://agent-router.ncrmro.com/a2a`)
  - `RESIDENT_A2A_TOKEN` (explicit bearer token for local/port-forwarded testing)

## Usage

Inspect a resident's A2A Agent Card:

```bash
node ~/.agents/skills/resident-a2a/scripts/resident-a2a.mjs --agent vega --card
```

Send an interactive A2A turn to `luce`, `vega`, or `drago` (default `mode=pi` uses the pod's full Pi session with Quiescent, Grafana, and Forgejo MCP tools):

```bash
node ~/.agents/skills/resident-a2a/scripts/resident-a2a.mjs \
  --agent luce \
  --view product \
  --pins keystone,eonmun,loveland-yoga,lineage \
  --message "Summarize site and ETL health across lineage.ncrmro.com, eonmun.com, and ks.systems."
```

Run a fast grounded 4-layer KV-cache eval turn (`--mode core --evals` attaches `Client-Name: evals` so batch/eval runs yield to interactive users):

```bash
node ~/.agents/skills/resident-a2a/scripts/resident-a2a.mjs \
  --agent vega \
  --mode core \
  --view engineering \
  --evals \
  --message "Identify missing collectors or repeating manual seams from Quiescent."
```

Run an unweighted ablation control (`--no-boost`):

```bash
node ~/.agents/skills/resident-a2a/scripts/resident-a2a.mjs \
  --agent luce \
  --mode core \
  --no-boost \
  --evals \
  --message "Which sites are prioritized under product scope?"
```

## Role-Focused Terminal-Slug `View` Parameterization

All `--view` and `--pins` arguments MUST use canonical lowercase kebab-case slugs (`^[a-z0-9]+(?:-[a-z0-9]+)*$`):

- `product` (`luce`): design-partner outcomes, `lineage.ncrmro.com`, `eonmun.com`, `ks.systems`, weighted `lovelandyoga.com` & public social surfaces.
- `engineering` (`vega`): resident skunkworks (`agents`), `quiescent`, `lineage`, `foundry`, `data-lake`, proactive skill/cron/eval seam discovery.
- `research`: active RQs, AI/aerospace/Artera research & evals.
- `platform-ops` (`drago`): Ocean Kubernetes, Flux, OpenBao, RustFS, Kueue/AI gateway, ETL health.

## Safety & N2K Invariants

- Always stamp `org_boundary` explicitly (default `org:ncrmro`). Cross-org mismatches abstain fail-closed inside the resident pod.
- Never pass `local-only` secrets, tokens, or unapproved tenant PII to external endpoints.
- Always pass `--evals` (`Client-Name: evals`) for automated benchmarks or repeated sweeps.
