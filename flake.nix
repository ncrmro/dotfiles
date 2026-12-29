{
  description = "ncrmro personal dotfiles, cross-platform terminal/desktop Home Manager modules, and standalone profiles";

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

      personal = import ./nix/modules { dotfilesSource = self.outPath; };

      linuxProfile = { pkgs, ... }: {
        home.username = "ncrmro";
        home.homeDirectory = "/home/ncrmro";
        home.stateVersion = "25.05";
        home.packages = [ pkgs.nodejs ];
        keystone.terminal.ai.enable = false;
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
      };

      checks = forAllSystems (
        system:
        let
          pkgs = pkgsForSystem system;
          hasPkg = cfg: pkg: lib.any (p: (lib.getName p) == (lib.getName pkg)) cfg.config.home.packages;
          linuxHome = self.homeConfigurations."ncrmro@linux-terminal";
          desktopHome = self.homeConfigurations."ncrmro@linux-desktop";
          macHome = self.homeConfigurations."ncrmro@ncrmro-macbook";
          unsupHome = self.homeConfigurations."nicholas@unsup-macbook";
          hasThemeLayers = cfg:
            let
              names = map (catalog: catalog.name) cfg.config.keystone.terminal.theme.catalogs;
            in
            lib.head names == "terminal" && lib.last names == "user" && names == lib.unique names;
          allStowPackagesExist =
            cfg:
            lib.all (pkg: builtins.pathExists (self.outPath + "/packages/${pkg}")) cfg.config.dotfiles.packages;
        in
        {
          cli-tools-contract =
            assert lib.assertMsg (lib.all hasThemeLayers [
              linuxHome
              desktopHome
              macHome
              unsupHome
            ]) "Keep one terminal theme catalog first and personal overrides last";
            assert lib.assertMsg (
              hasPkg linuxHome pkgs.nodejs && hasPkg desktopHome pkgs.nodejs
            ) "Linux agent profiles require Node for T3 sign-in";
            assert lib.assertMsg (
              builtins.elem "ghostty" desktopHome.config.dotfiles.packages
              && !(builtins.elem "ghostty" linuxHome.config.dotfiles.packages)
              && builtins.elem "zsh" linuxHome.config.dotfiles.packages
              && allStowPackagesExist desktopHome
              && lib.all (
                pkg: builtins.elem pkg desktopHome.config.dotfiles.packages
              ) linuxHome.config.dotfiles.packages
            ) "Desktop must extend the terminal Stow selection";
            assert lib.assertMsg (hasPkg linuxHome pkgs.kubelogin-oidc)
              "linux-terminal must include kubelogin-oidc from shared homeModules.cli";
            assert lib.assertMsg (hasPkg macHome pkgs.kubelogin-oidc)
              "ncrmro-macbook must include kubelogin-oidc from shared homeModules.cli";
            assert lib.assertMsg (hasPkg unsupHome pkgs.kubelogin-oidc)
              "unsup-macbook must include kubelogin-oidc from shared homeModules.cli";
            assert lib.assertMsg (
              hasPkg linuxHome pkgs.kubectl && hasPkg macHome pkgs.kubectl && hasPkg unsupHome pkgs.kubectl
            ) "all cross-platform profiles must include kubectl from shared homeModules.cli";
            assert lib.assertMsg (
              linuxHome.config.programs.k9s.enable
              && macHome.config.programs.k9s.enable
              && unsupHome.config.programs.k9s.enable
            ) "all cross-platform profiles must enable k9s from shared homeModules.cli";
            assert lib.assertMsg (
              allStowPackagesExist linuxHome && allStowPackagesExist macHome && allStowPackagesExist unsupHome
            ) "every declared dotfiles.packages entry must exist under packages/";
            pkgs.runCommand "dotfiles-cli-tools-contract" { } ''
              touch "$out"
            '';
        }
      );

      formatter = forAllSystems (system: (pkgsForSystem system).nixfmt);
    };
}
