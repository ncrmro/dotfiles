# CLAUDE.md

Read [AGENTS.md](AGENTS.md) for the dotfiles editing contract and
[README.md](README.md) for the `packages/` layout, Stow commands, and desktop
separation rules.

Key rules:
- New work goes under `packages/<tool>/` (linked via GNU Stow with `--no-folding`), never into legacy top-level directories.
- Never edit symlinked files in `$HOME` outside this checkout, and never hardcode `/nix/store` paths in `packages/`.
- Record any deleted or renamed destination path in [MIGRATIONS.md](MIGRATIONS.md).
- Run `./tests/run.sh` (or `./tests/install-wrapper.sh` for fast wrapper checks) before committing.
