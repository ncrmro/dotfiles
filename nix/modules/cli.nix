# Keystone- and cluster-independent personal developer CLI toolkit (Linux + macOS).
# Cluster/fleet tools with locked versions (kubectl, kubelogin-oidc, helm, k9s)
# belong to the fleet/desktop layer (e.g. ks-config / ks.systems/services).
{
  pkgs,
  ...
}:
{
  programs.uv.enable = true;
  programs.git.lfs.enable = true;

  home.packages = with pkgs; [
    # Containers & dev environments
    lazydocker
    devenv

    # Archives & runtimes
    zip
    unzip
    python3
    python3Packages.pip

    # Secrets, dotfiles, docs, and network diagnostics
    sops
    stow
    jq
    marksman
    dig
    nmap
    socat
    openssl
    github-copilot-cli
    csview
  ];

  programs.zsh.shellAliases = {
    "docker comppose" = "docker-compose";
    dc = "docker-compose";
    k = "kubectl";
    ztab = "zellij action rename-tab";
  };

  programs.git.settings.alias = {
    s = "switch";
    f = "fetch";
    p = "pull";
    rff = "reset --force";
  };
}
