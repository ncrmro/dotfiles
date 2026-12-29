# Restore the standalone Linux terminal build

Advance only nixpkgs from `08188e72` to `c4761e97`. The previous pin tried to
compile Nix 2.35 fetchers against incompatible libgit2 headers through
`devenv`. The new pin has substitutes for both packages. Keep the shared
CLI tools and Stow selection unchanged.

Observability: N/A

Product metrics: N/A
