# 2026-12-30T002200Z — Add `resident-a2a` local skill with client aliases

## Summary
- Added `packages/agents/.agents/skills/resident-a2a/SKILL.md` and executable `scripts/resident-a2a.mjs` so any local workstation agent (`pi`, `claude`, `codex`, `gemini`, `antigravity`, `opencode`) can inspect agent cards (`--card`) and message live Ocean resident agents (`luce`, `vega`, `drago`) over HTTPS A2A (`https://wiki.ncrmro.com/a2a/<bot>`).
- Authenticated via `kanidm-device-token pi-cli` (or `RESIDENT_A2A_TOKEN` override) with structured 6-field caller provenance, terminal-slug Quiescent lattice `View` overrides (`--view`, `--pins`, `--no-boost`), and `Client-Name: evals` priority tagging (`--evals`).
- Added relative client alias symlinks under `.claude/skills/resident-a2a`, `.codex/skills/resident-a2a`, and `.gemini/config/skills/resident-a2a`.

## Verification
- `node --check packages/agents/.agents/skills/resident-a2a/scripts/resident-a2a.mjs` passed.
- Smoke-tested `--card` and `--message --view product --pins loveland-yoga,lineage --evals --json` against a local `startA2aServer` instance.
- `~/repos/ncrmro/dotfiles/install.sh --check agents` succeeded with zero Stow conflicts.

## Observability
Observability: N/A

## Product metrics
Product metrics: N/A
