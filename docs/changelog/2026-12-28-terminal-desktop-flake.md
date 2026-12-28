# Standalone terminal and desktop flake

Date (UTC): 2026-12-28T14:17:00Z
Issue: [ncrmro/ks-config#935](https://git.ncrmro.com/ncrmro/ks-config/issues/935)

Promote the `spike/terminal-desktop-flake` pilot into a standalone Nix flake in
`ncrmro/dotfiles` while keeping non-Nix GNU Stow installation unchanged.

Export reusable Home Manager modules (`homeModules.{default,dotfiles,cli,terminal,desktop,macos}`)
and standalone cross-platform `homeConfigurations` (`ncrmro@ncrmro-macbook`,
`nicholas@unsup-macbook`, `ncrmro@linux-terminal`) so operator CLI tooling
(`kubectl`, `kubelogin-oidc`, `k9s`, `kubernetes-helm`, `sops`, `stow`) and
Stow package declarations share one source of truth across Linux and macOS.

## Observability

- Deploy and queue wait-time dashboards:
  [Keystone Forgejo](https://grafana.ncrmro.com/d/keystone-forgejo),
  [Software Factory Experimental](https://grafana.ncrmro.com/d/software-factory-experimental)
- Grafana annotation tags: `ks-config-935`, `terminal-desktop-split`
