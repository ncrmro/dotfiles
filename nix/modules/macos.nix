# macOS-specific Home Manager activation helpers (LaunchAgents + coreutils).
{
  lib,
  pkgs,
  ...
}:
{
  programs.home-manager.enable = true;
  home.enableNixpkgsReleaseCheck = lib.mkDefault false;

  home.activation = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    macosCoreutilsForActivation = lib.hm.dag.entryBefore [ "setupLaunchAgents" ] ''
      export PATH="${pkgs.coreutils}/bin:$PATH"
    '';

    macosLaunchAgents = lib.hm.dag.entryBetween [ "linkGeneration" ] [ "keystoneEnsurePaths" ] ''
      if [ -d "$newGenPath/LaunchAgents" ]; then
        dstDir="$HOME/Library/LaunchAgents"
        mkdir -p "$dstDir"

        find -L "$newGenPath/LaunchAgents" -maxdepth 1 -name '*.plist' -type f | while IFS= read -r srcPath; do
          agentFile="''${srcPath##*/}"
          agentName="''${agentFile%.plist}"
          dstPath="$dstDir/$agentFile"

          if [ -f "$dstPath" ] && cmp -s "$srcPath" "$dstPath"; then
            /bin/launchctl print "gui/$UID/$agentName" >/dev/null 2>&1 \
              || /bin/launchctl bootstrap "gui/$UID" "$dstPath" >/dev/null 2>&1 \
              || true
            continue
          fi

          /bin/launchctl bootout "gui/$UID/$agentName" >/dev/null 2>&1 || true
          install -m 444 "$srcPath" "$dstPath"
          /bin/launchctl bootstrap "gui/$UID" "$dstPath" >/dev/null 2>&1 || true
        done
      fi
    '';
  };
}
