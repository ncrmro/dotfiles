# Independent Stow manifest bridge for ncrmro/dotfiles.
# Reads stow.json from the live mutable checkout at activation time so Home
# Manager never blocks dotfiles updates or requires a flake.lock bump. Works
# both standalone (pure Home Manager + GNU Stow) and layered on ks.systems/terminal.
{
  dotfilesSource ? null,
}:
{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  manifest = builtins.fromJSON (builtins.readFile ../../stow.json);
  hasKeystoneDotfiles =
    (options ? keystone) && (options.keystone ? terminal) && (options.keystone.terminal ? dotfiles);
  hasKeystoneDesktop = (options ? keystone) && (options.keystone ? desktop);
  effectiveDesktopEnv =
    if config.dotfiles.desktopEnvironment != null then
      config.dotfiles.desktopEnvironment
    else if hasKeystoneDesktop && (config.keystone.desktop.enable or false) then
      (config.keystone.desktop.environment or null)
    else
      null;
  effectiveOs = if pkgs.stdenv.hostPlatform.isLinux then "linux" else "darwin";
  effectiveHost = if config.dotfiles.host != null then config.dotfiles.host else "";
  manifestPackages = lib.unique (
    (manifest.terminal or [ ])
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux (manifest.linux or [ ])
    ++ lib.optionals (config.dotfiles.profile == "desktop") (manifest.desktop or [ ])
    ++ lib.optionals (config.dotfiles.profile == "desktop" && effectiveDesktopEnv == "hyprland") (
      manifest.hyprland or [ ]
    )
    ++ lib.optionals (effectiveHost != "") ((manifest.hosts or { }).${effectiveHost} or [ ])
  );
  fallbackPackages = lib.unique config.dotfiles.packages;
  useKsStow =
    hasKeystoneDotfiles && (pkgs ? keystone-terminal) && (pkgs.keystone-terminal ? stow-dotfiles);
  stowRuntimeInputs = [
    pkgs.coreutils
    pkgs.jq
    pkgs.stow
  ]
  ++ lib.optional useKsStow pkgs.keystone-terminal.stow-dotfiles;

  # Immutable activation script: reads data-only stow.json from the live checkout
  # (never executes mutable code from the checkout) and invokes immutable stow.
  activateDotfiles = pkgs.writeShellApplication {
    name = "dotfiles-activate-stow";
    runtimeInputs = stowRuntimeInputs;
    text = ''
      repo_path=${lib.escapeShellArg config.dotfiles.repoPath}
      target=${lib.escapeShellArg config.home.homeDirectory}
      profile=${lib.escapeShellArg config.dotfiles.profile}
      os_name=${lib.escapeShellArg effectiveOs}
      desktop_env=${
        lib.escapeShellArg (if effectiveDesktopEnv != null then effectiveDesktopEnv else "none")
      }
      host_name=${lib.escapeShellArg effectiveHost}

      if [[ ! -d "$repo_path" ]]; then
        echo "dotfiles: $repo_path is missing or not a directory" >&2
        exit 1
      fi

      packages=()
      if [[ -f "$repo_path/stow.json" ]]; then
        mapfile -t packages < <(
          jq -r \
            --arg profile "$profile" \
            --arg os "$os_name" \
            --arg desktop_env "$desktop_env" \
            --arg host "$host_name" \
            '
            (
              (.terminal // [])
              + (if $os == "linux" then (.linux // []) else [] end)
              + (if $profile == "desktop" then (.desktop // []) else [] end)
              + (if ($profile == "desktop" and $desktop_env == "hyprland") then (.hyprland // []) else [] end)
              + (if $host != "" then (.hosts[$host] // []) else [] end)
            )
            | reduce .[] as $item ([]; if index($item) then . else . + [$item] end)
            | .[]
            ' "$repo_path/stow.json"
        )
      else
        packages=(${lib.escapeShellArgs fallbackPackages})
      fi

      if (( ''${#packages[@]} == 0 )); then
        echo "dotfiles: no Stow packages selected" >&2
        exit 1
      fi

      for pkg in "''${packages[@]}"; do
        if [[ ! "$pkg" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ || ! -d "$repo_path/packages/$pkg" ]]; then
          echo "dotfiles: invalid or missing selected package: $pkg" >&2
          exit 1
        fi
      done

      ${
        if useKsStow then
          ''
            exec ks-stow-dotfiles --repo "$repo_path" --target "$target" "''${packages[@]}"
          ''
        else
          ''
            repo_real="$(realpath "$repo_path")"
            target_real="$(realpath "$target")"
            cd "$(dirname "$(readlink -f "$0")")"
            export HOME=/dev/null
            args=(--dir "$repo_real/packages" --target "$target_real" --no-folding --stow)
            stow "''${args[@]}" --simulate "''${packages[@]}"
            stow "''${args[@]}" "''${packages[@]}"
          ''
      }
    '';
  };
in
{
  options.dotfiles = {
    repoPath = lib.mkOption {
      type = lib.types.str;
      default =
        let
          selected = builtins.getEnv "KS_DEV_DOTFILES_CHECKOUT";
        in
        if selected != "" then selected else "${config.home.homeDirectory}/repos/ncrmro/dotfiles";
      description = "Path to the mutable ncrmro/dotfiles checkout containing stow.json and packages/.";
    };

    profile = lib.mkOption {
      type = lib.types.enum [
        "terminal"
        "desktop"
      ];
      default = "terminal";
      description = "Stow profile layer selected from stow.json.";
    };

    desktopEnvironment = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional desktop environment override for stow.json (e.g. hyprland or gnome).";
    };

    host = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional host key read from stow.json hosts.<name>.";
    };

    packages = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = manifestPackages;
      description = "Resolved Stow packages from stow.json (evaluated for checks and fallback).";
    };
  };

  config = lib.mkMerge [
    {
      home.packages = [
        pkgs.jq
        pkgs.stow
      ];
    }
    (lib.optionalAttrs hasKeystoneDotfiles {
      keystone.terminal.dotfiles = {
        enable = true;
        bootstrap.enable = false;
        # Never lock-diff against a frozen flake snapshot; dotfiles updates independently.
        source = lib.mkDefault null;
        repoPath = lib.mkDefault config.dotfiles.repoPath;
        packages = lib.mkForce fallbackPackages;
      };

      home.activation.keystoneStowDotfiles = lib.mkForce (
        lib.hm.dag.entryBefore [ "writeBoundary" ] ''
          run ${activateDotfiles}/bin/dotfiles-activate-stow
        ''
      );
    })
    (lib.optionalAttrs (!hasKeystoneDotfiles) {
      home.activation.dotfilesStow = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
        run ${activateDotfiles}/bin/dotfiles-activate-stow
      '';
    })
  ];
}
