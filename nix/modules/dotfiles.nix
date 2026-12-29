# Independent Stow manifest bridge for ncrmro/dotfiles.
# Reads stow.json from the live mutable checkout at activation time so Home
# Manager never blocks dotfiles updates or requires a flake.lock bump. Works
# both standalone (pure Home Manager + GNU Stow) and layered on ks.systems/terminal.
{
  # Accepted for backwards compatibility with consumers that previously passed
  # a locked snapshot; intentionally unused so Home Manager never lock-diffs.
  dotfilesSource ? null,
}:
let
  _unused = dotfilesSource;
in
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
  keystoneDesktopActive = hasKeystoneDesktop && (config.keystone.desktop.enable or false);
  effectiveDesktopEnv =
    if config.dotfiles.desktopEnvironment != null then
      config.dotfiles.desktopEnvironment
    else if keystoneDesktopActive then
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
  resolvedPackages = lib.unique config.dotfiles.packages;
  extraPackages = lib.filter (pkg: !(builtins.elem pkg manifestPackages)) resolvedPackages;
  useKsStow =
    hasKeystoneDotfiles && (pkgs ? keystone-terminal) && (pkgs.keystone-terminal ? stow-dotfiles);
  stowRuntimeInputs = [
    pkgs.coreutils
    pkgs.jq
  ]
  ++ (if useKsStow then [ pkgs.keystone-terminal.stow-dotfiles ] else [ pkgs.stow ]);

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
      extra_packages=(${lib.escapeShellArgs extraPackages})

      if [[ ! -d "$repo_path" ]]; then
        echo "dotfiles: $repo_path is missing or not a directory" >&2
        exit 1
      fi

      packages=()
      if [[ -f "$repo_path/stow.json" ]]; then
        resolved="$(
          jq -r \
            --arg profile "$profile" \
            --arg os "$os_name" \
            --arg desktop_env "$desktop_env" \
            --arg host "$host_name" \
            '
            def arr($v; $name):
              if $v == null then []
              elif ($v | type) == "array" then $v
              else error("stow.json field \($name) must be an array")
              end;
            if type != "object" then error("stow.json root must be an object") else . end
            | if (.hosts != null and (.hosts | type) != "object") then error("stow.json hosts must be an object") else . end
            | (
                arr(.terminal; "terminal")
                + (if $os == "linux" then arr(.linux; "linux") else [] end)
                + (if $profile == "desktop" then arr(.desktop; "desktop") else [] end)
                + (if ($profile == "desktop" and $desktop_env == "hyprland") then arr(.hyprland; "hyprland") else [] end)
                + (if $host != "" then arr((.hosts // {})[$host]; "hosts.\($host)") else [] end)
              )
            | map(
                if (type != "string") or (test("^[a-zA-Z0-9][a-zA-Z0-9._-]*$") | not) then
                  error("stow.json contains invalid package entry: \(tojson)")
                else
                  .
                end
              )
            | reduce .[] as $item ([]; if index($item) then . else . + [$item] end)
            | .[]
            ' "$repo_path/stow.json"
        )"
        while IFS= read -r pkg; do
          [[ -n "$pkg" ]] && packages+=("$pkg")
        done <<< "$resolved"
        for extra in "''${extra_packages[@]}"; do
          seen=false
          for existing in "''${packages[@]}"; do
            if [[ "$existing" == "$extra" ]]; then
              seen=true
              break
            fi
          done
          if [[ "$seen" == false ]]; then
            packages+=("$extra")
          fi
        done
      else
        packages=(${lib.escapeShellArgs resolvedPackages})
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
            cd /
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
      default = if keystoneDesktopActive then "desktop" else "terminal";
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
      default = [ ];
      description = "Additional Stow packages merged on top of stow.json manifest defaults.";
    };
  };

  config = lib.mkMerge [
    {
      dotfiles.packages = lib.mkBefore manifestPackages;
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
        packages = lib.mkForce resolvedPackages;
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
