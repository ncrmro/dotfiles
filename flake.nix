{
  description = "ncrmro personal dotfiles, independent Stow manifest, AI CLIs, and Home Manager modules";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    terminal = {
      url = "git+ssh://forgejo@git.ncrmro.com:2222/ks/terminal.git?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    desktop = {
      url = "git+ssh://forgejo@git.ncrmro.com:2222/ks/desktop.git";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
      inputs.terminal.follows = "terminal";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      terminal,
      desktop,
      ...
    }:
    let
      lib = nixpkgs.lib;
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = lib.genAttrs systems;

      pkgsForSystem =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [
            terminal.overlays.default
          ]
          ++ lib.optionals (lib.hasSuffix "-linux" system) [
            desktop.overlays.default
          ];
        };

      plainPkgsForSystem =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };

      personal = import ./nix/modules { };
      stowManifest = builtins.fromJSON (builtins.readFile ./stow.json);

      linuxProfile = {
        home.username = "ncrmro";
        home.homeDirectory = "/home/ncrmro";
        home.stateVersion = "25.05";
      };

      mkHome =
        {
          system,
          modules,
        }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsForSystem system;
          extraSpecialArgs = { inherit inputs self; };
          modules = [
            terminal.homeModules.default
          ]
          ++ modules;
        };
    in
    {
      inherit stowManifest;
      homeModules = personal;

      homeConfigurations = {
        "ncrmro@ncrmro-macbook" = mkHome {
          system = "aarch64-darwin";
          modules = [
            personal.terminal
            personal.macos
            ./nix/profiles/ncrmro-macbook.nix
          ];
        };

        "nicholas@unsup-macbook" = mkHome {
          system = "aarch64-darwin";
          modules = [
            personal.terminal
            personal.macos
            ./nix/profiles/unsup-macbook.nix
          ];
        };

        "ncrmro@linux-terminal" = mkHome {
          system = "x86_64-linux";
          modules = [
            personal.terminal
            linuxProfile
          ];
        };

        "ncrmro@linux-desktop" = mkHome {
          system = "x86_64-linux";
          modules = [
            desktop.homeModules.default
            personal.desktop
            linuxProfile
            {
              keystone.desktop.enable = true;
              keystone.desktop.environment = "hyprland";
            }
          ];
        };

        "ncrmro@ncrmro-workstation" = mkHome {
          system = "x86_64-linux";
          modules = [
            desktop.homeModules.default
            personal.desktop
            linuxProfile
            {
              dotfiles.host = "ncrmro-workstation";
              keystone.desktop.enable = true;
              keystone.desktop.environment = "hyprland";
            }
          ];
        };

        # Pure Keystone-independent Home Manager profile (no ks/terminal or ks/desktop).
        "ncrmro@standalone-linux" = home-manager.lib.homeManagerConfiguration {
          pkgs = plainPkgsForSystem "x86_64-linux";
          extraSpecialArgs = { inherit inputs self; };
          modules = [
            personal.standalone
            linuxProfile
          ];
        };
      };

      checks = forAllSystems (
        system:
        let
          pkgs = pkgsForSystem system;
          hasPkg = cfg: pkg: lib.any (p: (lib.getName p) == (lib.getName pkg)) cfg.config.home.packages;
          linuxHome = self.homeConfigurations."ncrmro@linux-terminal";
          desktopHome = self.homeConfigurations."ncrmro@linux-desktop";
          workstationHome = self.homeConfigurations."ncrmro@ncrmro-workstation";
          standaloneHome = self.homeConfigurations."ncrmro@standalone-linux";
          macHome = self.homeConfigurations."ncrmro@ncrmro-macbook";
          unsupHome = self.homeConfigurations."nicholas@unsup-macbook";
          hasThemeLayers =
            cfg:
            let
              names = map (catalog: catalog.name) cfg.config.keystone.terminal.theme.catalogs;
            in
            lib.head names == "terminal" && lib.last names == "user" && names == lib.unique names;
          allStowPackagesExist =
            cfg:
            lib.all (pkg: builtins.pathExists (self.outPath + "/packages/${pkg}")) cfg.config.dotfiles.packages;
          allManifestPackages = lib.unique (
            stowManifest.terminal
            ++ stowManifest.linux
            ++ stowManifest.desktop
            ++ stowManifest.hyprland
            ++ lib.concatLists (builtins.attrValues stowManifest.hosts)
          );
          hasAllAiClis =
            cfg:
            hasPkg cfg pkgs.pi-coding-agent
            && hasPkg cfg pkgs.claude-code
            && hasPkg cfg pkgs.codex
            && hasPkg cfg pkgs.gemini-cli
            && hasPkg cfg pkgs.opencode;
        in
        {
          cli-tools-contract =
            assert lib.assertMsg (lib.all hasThemeLayers [
              linuxHome
              desktopHome
              workstationHome
              macHome
              unsupHome
            ]) "Keep one terminal theme catalog first and personal overrides last";
            assert lib.assertMsg (lib.all (cfg: cfg.config.keystone.terminal.dotfiles.source == null) [
              linuxHome
              desktopHome
              workstationHome
              macHome
              unsupHome
            ]) "Home Manager must never lock-diff dotfiles via keystone.terminal.dotfiles.source";
            assert lib.assertMsg (lib.all (
              pkg: builtins.pathExists (self.outPath + "/packages/${pkg}")
            ) allManifestPackages) "Every package declared in stow.json must exist under packages/";
            assert lib.assertMsg (
              hasPkg linuxHome pkgs.nodejs && hasPkg desktopHome pkgs.nodejs && hasPkg standaloneHome pkgs.nodejs
            ) "Linux agent profiles require Node for T3 sign-in";
            assert lib.assertMsg (
              hasAllAiClis linuxHome
              && hasAllAiClis desktopHome
              && hasAllAiClis workstationHome
              && hasAllAiClis standaloneHome
              && hasAllAiClis macHome
            ) "Personal profiles must install pi, claude, codex, gemini, and opencode from dotfiles";
            assert lib.assertMsg (
              !(hasPkg unsupHome pkgs.pi-coding-agent)
              && !(hasPkg unsupHome pkgs.claude-code)
              && !(hasPkg unsupHome pkgs.codex)
              && !(hasPkg unsupHome pkgs.gemini-cli)
              && !(hasPkg unsupHome pkgs.opencode)
            ) "unsup-macbook must be able to opt out of dotfiles.ai";
            assert lib.assertMsg (
              builtins.elem "ghostty" desktopHome.config.dotfiles.packages
              && !(builtins.elem "ghostty" linuxHome.config.dotfiles.packages)
              && builtins.elem "zsh" linuxHome.config.dotfiles.packages
              && !(builtins.elem "agents" workstationHome.config.dotfiles.packages)
              && !(builtins.elem "agents-workstation" workstationHome.config.dotfiles.packages)
              && builtins.elem "hyprland-workstation" workstationHome.config.dotfiles.packages
              && workstationHome.config.dotfiles.packages == lib.unique workstationHome.config.dotfiles.packages
              && allStowPackagesExist desktopHome
              && allStowPackagesExist workstationHome
              && allStowPackagesExist standaloneHome
              && lib.all (
                pkg: builtins.elem pkg desktopHome.config.dotfiles.packages
              ) linuxHome.config.dotfiles.packages
            ) "Desktop and workstation Stow selections must derive cleanly from stow.json";
            assert lib.assertMsg (
              allStowPackagesExist linuxHome && allStowPackagesExist macHome && allStowPackagesExist unsupHome
            ) "Every declared dotfiles.packages entry must exist under packages/";
            assert lib.assertMsg (
              standaloneHome.config.home.activation ? dotfilesStow
            ) "Standalone profile must work without Keystone Terminal modules";
            pkgs.runCommand "dotfiles-cli-tools-contract"
              {
                nativeBuildInputs = [
                  pkgs.bash
                  pkgs.jq
                ];
              }
              ''
                check_list() {
                  local expected="$1"
                  shift
                  local actual
                  actual="$(bash ${self.outPath}/install.sh --list "$@")"
                  if [ "$actual" != "$expected" ]; then
                    printf 'Mismatch for %s:\nexpected:\n%s\nactual:\n%s\n' "$*" "$expected" "$actual" >&2
                    exit 1
                  fi
                }
                check_list ${lib.escapeShellArg (lib.concatStringsSep "\n" linuxHome.config.dotfiles.packages)} \
                  --profile terminal --os linux --desktop-env none --host ""
                check_list ${lib.escapeShellArg (lib.concatStringsSep "\n" desktopHome.config.dotfiles.packages)} \
                  --profile desktop --os linux --desktop-env hyprland --host ""
                check_list ${lib.escapeShellArg (lib.concatStringsSep "\n" workstationHome.config.dotfiles.packages)} \
                  --profile desktop --os linux --desktop-env hyprland --host ncrmro-workstation
                check_list ${lib.escapeShellArg (lib.concatStringsSep "\n" macHome.config.dotfiles.packages)} \
                  --profile terminal --os darwin --desktop-env none --host ""
                touch "$out"
              '';
        }
      );

      formatter = forAllSystems (system: (pkgsForSystem system).nixfmt);
    };
}
