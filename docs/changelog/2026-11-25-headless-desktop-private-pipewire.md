# Isolate headless desktop screen sharing

The Windows GPU handoff stops the regular PipeWire stack. Start a private
PipeWire graph for headless GNOME and give its RDP service a policy-only
WirePlumber instance to link the video streams. The graph lives under a
mode-0700 runtime directory and has no hardware monitors or PulseAudio
server. Systemd ties the services to the headless session.

During the running Windows VM, an authenticated loopback FreeRDP client
received a rendered desktop frame. The private graph had one active video
link and zero hardware devices while the regular media stack stayed
inactive. The Windows VM stayed running throughout.
