---
name: workstation-rsi
description: >-
  Own workstation AGENTS.md, host overlays, and personal skills in ncrmro/dotfiles vs.
  ncrmro/agents; ground edits via Lineage hotspots, monotonic filters, and Quiescent search;
  and run the eval-agents-md.sh RSI gate and Stow sync loop.
---

# Workstation RSI & Ground-Truth Lookup

## Ownership

- **`ncrmro/dotfiles`** (GitHub): L0 `packages/agents/.agents/AGENTS.md` (`<= 10 KB`), L1 `packages/agents-workstation/.agents/workstation.md` (`<= 3 KB`), L2 personal skills (`<= 2 KB`), `.claude`/`.codex`/`.gemini` aliases, `stow.json` (live Home Manager), `nix/modules/ai.nix`, `eval-agents-md.sh`.
- **`ncrmro/agents`** (Forgejo): shared Foundry Actions & Ocean resident runtime (`AGENTS.md`, `.agents/skills/*`, `personas/*`, `.forgejo/workflows/*`) and eval harness (`scripts/eval-recall.mjs`, `evals/recall/*.fact-suite.json`).
- Keep durable facts in Quiescent/wiki, not `AGENTS.md`.

## 3-Step Ground-Truth Lookup

1. **Hotspots:** Lineage `repo_hotspots` / 14d git churn for real prompt/doc churn.
2. **Monotonic filters:** `node_mentions` (`prd`, `research_question`, `eval`, `use_case`, `skill`, `monotonic_issue`) + `lineage-knots` (`ground-truth-evals`, `prd-evidence`) for session heat and interactive-vs-Foundry ratio.
3. **Quiescent lookup:** `quiescent_search(mode="hybrid", hops=2)` on hot IDs to extend existing `EV-NNNN`/`RQ-NNNN` corpora (`EV-0181`, `EV-0201`, `EV-0222`, `ncrmro/evals#69`).

## RSI & Stow Loop

Work in `~/repos/.worktrees/ncrmro/dotfiles/<type>/<slug>` (never link live files to a worktree):

1. **Fast gate:** `~/.agents/scripts/eval-agents-md.sh --file <wt>/packages/agents/.agents/AGENTS.md`
2. **Live ablation:** Add `--live` (`Client-Name: evals`, `k >= 3`).
3. **Land & sync:** Run `<wt>/tests/fleet-packages.sh`, merge PR, fast-forward `~/repos/ncrmro/dotfiles`, run `install.sh --check agents agents-workstation && install.sh agents agents-workstation`.
4. **Missing skill:** Diff `origin/main`, check `readlink -e`, run `install.sh --check agents`.
