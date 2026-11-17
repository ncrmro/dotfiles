# Manual headless desktop

Add a Stow-managed headless-desktop command with start, stop and status.
Sway uses CPU rendering; TLS RDP binds to the tailnet and WayVNC stays on
loopback. Startup stays manual. Rename the dot-desktop prototype and rotate
its password. Preserve 24-bit graphics, disabled dynamic channels and 15 FPS
which resolved the previously observed high RDP CPU and input latency.

Claude reviewed read-only with tools disabled. Applied empty-password and
missing-key recovery, Tailscale error handling and removal of unreachable
fallback code. Made repeated stop safe. Verified lingering and the installed
WayVNC multi-address syntax; retained both loopback addresses.

Validated Bash syntax, repeated start/stop, all four services active and
local RDP login with the rotated password. Mac/Windows reconnection remains
to be verified. Packages are locally GC-rooted; fresh-host provisioning is
not automatic. Physical Hyprland RDP also uses port 3389.
