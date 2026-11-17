# Headless desktop on ncrmro-workstation

Run `headless-desktop` over SSH to start a software-rendered Sway desktop,
ChatGPT, and RDP. `headless-desktop status` checks all four services;
`headless-desktop stop` stops them. Startup is manual. Disconnecting SSH or
RDP leaves the desktop running; rebooting stops it.

Connect Microsoft Remote Desktop / Windows App on Mac or Windows to
`100.64.0.3:3389` through the tailnet. Use username `ncrmro` and retrieve the
separate password with `cat ~/.local/share/headless-desktop/password` over SSH.
The TLS certificate is self-signed. The password was rotated during the rename
from `dot-desktop`; replace any saved old password.

Use a single 1920x1080 screen and disable dynamic resolution in the client.
The server uses 24-bit colour, classic RDP graphics, and a 15 FPS capture cap.
Dynamic graphics/resizing previously caused high xrdp CPU usage and poor input
responsiveness. Clipboard support through this bridge is limited.

Sway uses its headless backend and pixman software renderer. WayVNC listens
only on IPv4/IPv6 loopback at port 5909; xrdp exposes TLS on the Tailscale
address at port 3389. Legacy VNC authentication restricts the password to
8 characters; generation uses 8 random base64 characters. Credentials and TLS
keys stay outside Git in the private state directory. Runtime configuration
and logs live under `$XDG_RUNTIME_DIR/headless-desktop`.

The workstation has locally GC-rooted `sway`, `wayvnc`, and `xrdp` packages
under `~/.local/share/headless-desktop/`. This command currently depends on
those links and the installed `chatgpt`, `tailscale`, `openssl`, `flock`, and
systemd tools. It does not install dependencies on a fresh host. The existing
physical Hyprland RDP service also uses 3389: stop the headless desktop before
switching to that service.
