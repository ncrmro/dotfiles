# Move `.agents` packages out of `ncrmro/dotfiles` into `ncrmro/agents`

- Removed `packages/agents/`, `packages/agents-workstation/`, and legacy unstowed `claude/` from `ncrmro/dotfiles` after consolidating all personal workstation `.agents` config, `eval-agents-md.sh`, and skills into `ncrmro/agents` (synced via `ncrmro/agents/scripts/sync-workstation-agents.sh`).
- Updated `stow.json`, `flake.nix`, `tests/fleet-packages.sh`, `MIGRATIONS.md`, `README.md`, and `AGENTS.md` to reflect the retired Stow packages.
- Observability: N/A
- Product metrics: N/A
