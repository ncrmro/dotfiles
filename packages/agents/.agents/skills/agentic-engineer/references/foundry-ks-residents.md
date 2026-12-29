# Foundry, Keystone & Resident Agents Reference

Fallback reference for operating the split-privilege software factory (**Foundry**), **Keystone** OS/Services/Fleet (`ks/*` + `ncrmro/ks-config`), and **Resident Agents** (`ncrmro/agents` + `ks/resident-agents`) when Quiescent is unavailable.

## 1. Canonical Repositories & Files to Always Check

| Domain | Local Checkout | Forgejo / GitHub | Authoritative Files |
| --- | --- | --- | --- |
| **Foundry Runtime & Specs** | `~/repos/ncrmro/foundry` | FJ `https://git.ncrmro.com/ncrmro/foundry` *(canonical)* · GH `https://github.com/ncrmro/foundry` *(mirror)* | `AGENTS.md`, `CONTRIBUTING.md`, `docs/spec.md`, `docs/storage.md`, `docs/runbook.md`, `docs/usecases/USC-0001..0030`, `.forgejo/workflows/map-reduce.yaml`, `.forgejo/workflows/adversarial-review.yaml`, `actions/{agent-cell,map-reduce,n2k-preflight,s3-raw-artifact,pages-publish,website-audit}/` |
| **Shared Resident Action & Skills** | `~/repos/ncrmro/agents` | FJ `https://git.ncrmro.com/ncrmro/agents` | `AGENTS.md`, `action.yml`, `docs/software-factory.md`, `docs/knowledge-graph-context-thesis.md`, `docs/skill-knowledge-matrix.md`, `docs/decision-kernel.md`, `docs/proactive-agents.md`, `docs/usecases/AGENT-USC-0001..0002`, `resident-agents/{SYSTEM.md,vega,luce,drago}`, `schemas/governance-policy.v1.json`, `evals/recall/manifest.json` |
| **Keystone Resident Agents** | `~/repos/ks/resident-agents` | FJ `https://git.ncrmro.com/ks/resident-agents` | `README.md`, `docs/`, `k8s/`, `schemas/`, `scripts/` |
| **Keystone Services (K8s Bases)** | `~/repos/ks/services` | FJ `https://git.ncrmro.com/ks/services` | `docs/usecases/KS-USC-0001..0012` (OpenBao, sudo/RBAC, hardware crypto, ZFS/NFS/OpenEBS, Kimball/Grafana, Kanidm sidecar, OS/desktop/terminal, website shipping, lake-to-site payloads, signed releases, quiet hardware defaults, Apple S3 ingest) |
| **Keystone OS / Desktop / Terminal** | `~/repos/ks/{os,desktop,terminal,native-apple,actions}` | FJ `https://git.ncrmro.com/ks/{os,desktop,terminal,native-apple,actions}` | Upstream NixOS modules, Hyprland/GNOME desktop, Home Manager + Stow (`ks-stow-dotfiles`), iOS client (`ks/native-apple`), reusable release/RustFS/OIDC actions (`ks/actions`) |
| **Fleet Operator Config (`ocean`)** | `~/repos/ncrmro/ks-config` | FJ `https://git.ncrmro.com/ncrmro/ks-config` | `docs/usecases/FLEET-USC-0001..0011`, `docs/ai-gateway-model-names.md`, `docs/llm-inference-gateway-concurrency.md`, `k8s-cluster/`, `hosts/` |

## 2. How to Think About & Process Tasks Across These Control Planes

### A. Foundry (`ncrmro/foundry` — Host-Agnostic Upstream Factory)
- **Host-agnostic boundary:** Never leak personal hostnames, private org names, or Keystone-only overlays into upstream `ncrmro/foundry` core contracts (`CONTRIBUTING.md`).
- **Single canonical forge per repo:** Forgejo (`git.ncrmro.com`) is canonical for issues/PRs and monotonic IDs (`USC-0012`); GitHub mirrors code only.
- **Guarded Monotonic Issues (`USC-0027`):** Mutable state lives in the Forgejo issue body + dated journal comments; immutable contracts (Draft 2020-12 JSON Schemas `USC-0022`, `CODEOWNERS`, policies, release baselines) live in protected Git `main`. Keep max 1 active implementation PR per monotonic ID.
- **Assignment-driven intake (`USC-0019`) & Kueue priorities (`USC-0021`):** Prefer filing bounded issues for Foundry/resident bots (`@foundry`, `vega`, `luce`, `drago`) over doing routine implementation manually, respecting `ncrmro/wiki/priorities.md` (assign active-gate work; leave `next`/`parked` unassigned).
- **Split-privilege & N2K (`USC-0025`, `USC-0029`):** Separate untrusted agent execution from privileged promotion/deployment; enforce the monotonic most-restrictive-wins `data_boundary` lattice (`local-only` > `self-hosted-only` > `upstream-ok` > `sanitized-external-ok`) via `actions/n2k-preflight`.

### B. Keystone (`ks/*` + `ncrmro/ks-config`)
- **Physical Edge vs. Foundry Compute isolation:** Bare-metal life support (UPS, ZFS pool, SMART/thermals, WAN/router, tailnet relay, home photo backup/restore) MUST keep working even if Forgejo, OpenBao, or GPU/CI compute is offline.
- **Upstream vs. Fleet config split:** Host-agnostic OS, terminal, desktop, and K8s service bases live in `ks/{os,desktop,terminal,services}`; personal fleet topology, secrets wiring, Flux overlays, and host overrides live in `ncrmro/ks-config`.
- **Operator commands & sudo:** Never run operator commands (`ks update`, `reconfigure-ocean.py`, `ocean-admin-apply`) from a worktree. Merge PRs into `ncrmro/ks-config` `main` first, then hand the exact command to the human operator from clean `~/repos/ncrmro/ks-config`. On provisioned hosts, `kubectl --context ocean` is read-only (`view`), and `sudo kubectl --context ocean` is operator `cluster-admin`.

### C. Resident Agents (`ncrmro/agents` + `ks/resident-agents`)
- **Thin procedural skills vs. free skills (`docs/knowledge-graph-context-thesis.md`):** Keep `.agents/skills/` in `ncrmro/agents` strictly limited to thin procedural habits and Forgejo native event roles (`vega` implementer, `luce` reviewer/triage, `drago` maintainer). Mutable domain specs belong in owning repos indexed by Quiescent — never copy personal skills into `ncrmro/agents/.agents/skills/` (because `scripts/consumer-skills.mjs` ships every directory there to consumer repos).
- **Native event continuation & merge policy:** Native Forgejo issue/PR/review/check events own continuation; never poll or sleep on a runner. `ncrmro/agents` itself is human-merged only; PRs touching `.agents/skills/**`, `AGENTS.md`, `personas/**`, or `.forgejo/workflows/**` require an `## Eval evidence` block.
- **Model routing (`FLEET-USC-0008`):** Use exact concrete model names (`personal/workstation/qwen3-14b`, `personal/spark-cluster-0/GLM-5.3-Flash-EXL3`, `personal/workstation/embeddinggemma`), `enable_thinking: false` for grounded JSON/routing, and `Client-Name: evals` for eval/batch traffic.
