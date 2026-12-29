# One module set for standalone (Keystone-independent) profiles and Keystone consumers.
{
  dotfilesSource ? null,
}:
let
  dotfiles = import ./dotfiles.nix { inherit dotfilesSource; };
  ai = ./ai.nix;
  base = import ./base.nix {
    dotfilesModule = dotfiles;
    aiModule = ai;
  };
  cli = ./cli.nix;
  keystone = ./keystone.nix;
  standalone = {
    imports = [
      base
      cli
    ];
  };
  terminal = {
    imports = [
      standalone
      keystone
    ];
  };
in
{
  inherit
    dotfiles
    ai
    base
    cli
    keystone
    standalone
    terminal
    ;
  stow = dotfiles;
  default = terminal;
  desktop = import ./desktop.nix { terminalModule = terminal; };
  macos = ./macos.nix;
}
