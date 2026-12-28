# Cross-platform operator and developer CLI toolkit (Linux + macOS).
# Single source of truth for user-space CLI tools previously split between
# ks-config's home-manager/common/features/cli and OS-level workarounds.
{
  pkgs,
  ...
}:
{
  programs.uv.enable = true;
  programs.k9s.enable = true;
  programs.git.lfs.enable = true;
  programs.awscli.enable = true;

  home.packages = with pkgs; [
    # Kubernetes & cluster operator tools
    kubectl
    kubelogin-oidc
    kubernetes-helm

    # Containers & dev environments
    lazydocker
    devenv

    # Archives & runtimes
    zip
    unzip
    python312
    python312Packages.pip

    # Secrets, dotfiles, docs, and network diagnostics
    sops
    stow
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
