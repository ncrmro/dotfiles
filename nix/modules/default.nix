# One module set for standalone profiles and consumers pinning a source tree.
{ dotfilesSource }:
let
  dotfiles = import ./dotfiles.nix { inherit dotfilesSource; };
  base = import ./base.nix { dotfilesModule = dotfiles; };
  cli = ./cli.nix;
  terminal = {
    imports = [
      base
      cli
    ];
  };
in
{
  inherit
    dotfiles
    base
    cli
    terminal
    ;
  default = terminal;
  desktop = import ./desktop.nix { terminalModule = terminal; };
  macos = ./macos.nix;
}
