# Connect to GNOME while Windows is running

Open the saved connection to `100.64.0.3:3389` in Windows App on your Mac
over Tailscale. Sign in as `ncrmro` with the saved RDP password. You can
retrieve it on the workstation with `cat ~/.local/share/headless-desktop/password`.

ChatGPT starts with the desktop. To open Chrome, click the workspace
indicator at the upper left, type `chrome`, and choose a profile.
Disconnecting leaves your apps running. Shutting down Windows closes the
headless desktop automatically so you can return to the physical Linux desktop.

## Workstation setup

With the `bin` package stowed and user lingering enabled for `ncrmro`,
enable both user units once:

```sh
systemctl --user daemon-reload
systemctl --user enable --now windows-headless-desktop.path windows-headless-desktop.service
```

The path unit watches the PID file for `windows11-restore`. The service
checks the VM state at user-manager startup and whenever that file changes.
GNOME listens on TCP 3389, which the workstation firewall allows over Tailscale.

Run `headless-desktop status` to check GNOME, its private PipeWire graph,
RDP, and ChatGPT. The Windows GPU handoff stops the regular PipeWire stack.
Headless screen sharing uses a separate user-only socket and a software
driver. A policy-only WirePlumber instance connects the video streams
without scanning for devices or starting a PulseAudio server.
