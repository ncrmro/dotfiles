---
name: kanidm-dev-sidecar
description: Wire Docker or Podman Compose and local scripts to production services using the enrolled workstation Kanidm device credential.
---

Use `ks-dev-sidecar` from `~/repos/ks.systems/services/services/dev-access-sidecar` for app-side AI Gateway, Pages, Grafana MCP, Lake SQL, or eligible Immich gateway reads. Default to mock. Opt into live traffic with the stack's `--kanidm` launcher or `DEV_SIDECAR_MODE=kanidm`.

- On the unlocked workstation, use the enrolled device credential at `${XDG_CONFIG_HOME:-$HOME/.config}/keystone/kanidm-device-token` (0600). The authorized provisioning helper is `~/repos/ncrmro/ks-config/bin/ai-gateway-enroll`. Prefer the file mount over inline `KANIDM_DEVICE_TOKEN`: set `KANIDM_DEVICE_TOKEN_HOST_FILE` to the host path, mount it read-only, and set `KANIDM_DEVICE_TOKEN_FILE` to the container path. Mount only this credential. The sidecar exchanges short-lived OAuth tokens in memory.
- Set `KS_DEV_SIDECAR_DIR`, `KANIDM_TOKEN_URL`, and upstream URLs. Have backend services wait for `/healthz` and use `http://ks-dev-sidecar:8090` or `/ai-gateway/v1` on that base. Host scripts use the app's published loopback URL (e.g. `http://127.0.0.1:4321`); keep sidecar ports unpublished. Apply the workstation overlay when sharing an app URL over the tailnet.
- Never ask the user to paste static API keys for a sidecar-covered service. Forgejo/GitHub use separately provisioned scoped read-only token files.
- Wiki's `sa-token-sidecar` is separate. `dev/wiki/dev-up.sh --sa` uses short-lived Kubernetes ServiceAccount JWTs and OpenBao connector sync through a shared secrets volume. `--sa --kanidm` enables both paths. See `~/repos/ncrmro/ks-config/dev/wiki/compose.yaml` and the Lineage and data-lake `compose.sidecar.yaml` overlays.
