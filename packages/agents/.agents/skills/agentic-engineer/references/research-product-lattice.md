# Research vs. Product, Human Well-Being & the Priority Lattice

Use this framework to decide **what deserves agent compute**, **where an artifact belongs**, and **how to weight the Quiescent knowledge graph** without letting internal tooling crowd out real human outcomes.

## 1. Canonical Repositories & Files to Always Check

| Surface | Local Checkout | Forgejo | Files to Check |
| --- | --- | --- | --- |
| **Personal Steering & Lattice** | `~/repos/ncrmro/wiki` | `https://git.ncrmro.com/ncrmro/wiki` | `priorities.md`, `horizons.md`, `design-partners.md`, `product.md`, `product-lineage.md`, `governance.yaml`, `data/quiescent-hypernodes.json`, `schemas/quiescent-hypernode.schema.json`, `data/metric-targets.json`, `Interest/*.md`, `Organization/*.md`, `Relationship/*.md` |
| **Research (Open Questions)** | `~/repos/ncrmro/research` | `https://git.ncrmro.com/ncrmro/research` | `questions/RQ-NNNN-<slug>/{question.md,findings.md,sources.yaml,artifacts.yaml}` *(non-executing!)* |
| **Product (Commitments & Releases)** | `~/repos/ncrmro/product` | `https://git.ncrmro.com/ncrmro/product` | `prds/PRD-NNNN-<slug>/prd.md`, `releases/*/release.yaml`, `docs/customer-segments.md` |
| **Hardware Workshop & Marketing** | `~/repos/ncrmro/{workshop,marketing}`, `~/repos/ks/workshop` | `https://git.ncrmro.com/ncrmro/{workshop,marketing}` | `projects/<slug>/project.yaml`, `library/catalog/`, `<entity>/MKT-NNN-<slug>/` |
| **Pipeline & Restraint Specs** | `~/repos/ncrmro/agents` | `https://git.ncrmro.com/ncrmro/agents` | `docs/usecases/AGENT-USC-0002-product-pipeline-and-workshop-cad.md`, `docs/proactive-agents.md`, `evals/recall/maslow-proactive-restraint.fact-suite.json`, `evals/recall/design-partners-and-smart-home.fact-suite.json` |

## 2. Separating Research from Product (With Well-Being as the End Goal)

Keep the boundary sharp so curiosity never disguises itself as a shipping commitment, and shipping never skips evidence:

1. **Research (`ncrmro/research`, `RQ-NNNN`):**
   - Question-form titles, falsifiable hypotheses, pinned prior art (`sources.yaml` with 40-char commit SHAs), and non-executing evidence.
   - Use `Refs #N` on intermediate PRs and `Closes #N` only when answered with evidence.
   - May conclude `supported`, `refuted`, or `inconclusive` — a refuted research question is a win if it prevents building the wrong product.
2. **Product (`ncrmro/product`, `PRD-NNNN`, `releases/`):**
   - Anchored to a concrete design partner or user outcome, dated milestone gate (`priorities.md`), and real Kimball/Grafana target metrics (`data/metric-targets.json`).
   - **Personal end-goal — promoting human well-being (`ncrmro/wiki/horizons.md`):**
     - **Protect Agentless Life:** Art, marriage, friendships, physical practice, mentorship, community, and rest are primary. Agents **never** interrupt, optimize, or instrument protected agentless time; their job is to absorb repetitive admin so the human uses agents *less* while achieving better outcomes (`RQ-0098`, `RQ-0099`, `PRD-0011`).
     - **Maslow periodic coverage check (never a score):** Use Maslow's hierarchy (`physiological`, `safety`, `belonging`, `esteem`, `self_actualization`) as a qualitative periodic coverage check — **never** emit a numeric `0–100` flourishing score or PagerDuty-style escalation for personal life tiers (`EV-0207`).
     - **Attention restraint:** Respect default `governance-policy.v1` caps (`human_interruption_per_day: 3`, `inter_resident_summons_per_day: 6`, `session_thread_ack_budget: 2`) and emit `SILENCE` when no actionable threshold is crossed.

## 3. Building & Using the Priority Lattice to Weight the Knowledge Graph

`ncrmro/wiki` defines a declarative **three-layer lattice** uniting **Interests**, **Design Partners**, and **Dated Priorities** (`data/quiescent-hypernodes.json`, `schemas/quiescent-hypernode.schema.json`, `priorities.md`):

```text
  hypernode:interests (Interest/*, Person/*)
                  \
                   +──▶ overlaps[] (required_edges joining Interest × Partner × priorities)
                  /            │
  hypernode:design-partners    ▼
  (Organization/*,       Quiescent Graph Weighting:
   Relationship/*)       doc_class weight × lineage-favorite-v1 (1.35× boost / 0.5× mute)
                         × active-stage priority boost (rc/active > next > parked)
```

### How to Apply the Lattice When Planning or Weighting Search

1. **Check `priorities.md` first (`one milestone out max`):**
   - **Active / `rc`:** Allowed 1 canonical tracking issue and active implementation PRs; eligible for `@foundry` assignment.
   - **Next (1 milestone out):** At most 1 checklist tracker; zero speculative child PRs; leave unassigned.
   - **Parked:** Roadmap row only; zero new issues or PRs until explicitly unparked.
2. **Trace overlap intersections (`data/quiescent-hypernodes.json` — `local-only`):**
   - Nodes sitting at the intersection of **an active Interest + a Design Partner + a dated row in `priorities.md`** (each `overlap:<interest>-<partner>` entry declared locally in `ncrmro/wiki/data/quiescent-hypernodes.json`) carry the highest structural leverage and should receive `lineage-favorite-v1` anchor boosts (`boost_multiplier: 1.35–1.4`) in Quiescent ranking and `fact-suite-v1` search trails. Inspect concrete overlap IDs via local `~/repos/ncrmro/wiki/data/quiescent-hypernodes.json` or Quiescent MCP rather than copying private partner pairings into public repositories.
   - Purely internal plumbing that touches zero active partner overlaps or priority gates should be deprioritized or paused until active gates close.
3. **Honor per-partner N2K boundaries fail-closed:**
   - Check `governance.yaml` and `Relationship/*-design-partner.md` before proposing any telemetry, scouting, or outreach.
   - Keep `local-only` partner records and cross-org financial/telemetry details out of external models and public repositories; keep healthcheck-only partners strictly scoped to declared health checks until human policy merge.
