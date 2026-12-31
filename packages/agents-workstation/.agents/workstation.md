# Workstation Overlay (`ncrmro-workstation`)

Host-specific rules stowed by `packages/agents-workstation` onto `ncrmro-workstation` (`~/.agents/workstation.md`) for remote laptop/iPhone Tailscale access, local AI gateway priority, and T3 Code workflows.

## Local dev URLs & clickable links

- Always report dev server and local preview URLs as clickable Markdown links using the host's short MagicDNS hostname (e.g., [Foundry Studio](http://ncrmro-workstation:4323/)) rather than `localhost`, `127.0.0.1`, or raw IPs.
- Bind **both** the server process (`--host 0.0.0.0`) **and** any Docker/Podman published host port (`0.0.0.0:<port>:<port>`, e.g. `STUDIO_BIND_HOST=0.0.0.0` — never `127.0.0.1:<port>`), and allow MagicDNS `Host` headers in Vite 6+ (`vite.server.allowedHosts: true`). On NixOS, `/etc/hosts` maps the short hostname to `127.0.0.2` and Headscale MagicDNS maps it to `100.64.x.x`, so `127.0.0.1`-only publishes return `Connection refused` and default Vite returns `403 Forbidden`.
- Verify the exact reported MagicDNS URL responds before sharing it (e.g. `curl -fsS http://ncrmro-workstation:4323/healthz`).
- Never wrap clickable URLs in inline code backticks.
- In T3 Code, link cited files as clickable Markdown with plain absolute paths like [file.ts:42](/abs/path/file.ts:42) — never wrap file links in backticks and never use `file://` URIs.

## AI gateway (`evals` priority)

- Mark every model request from an eval, experiment, or batch run as `evals` so the AI gateway serves it after people and agent jobs ([priority order](https://git.ncrmro.com/ncrmro/ks-config/src/branch/main/docs/llm-inference-gateway-concurrency.md)).
- Host Pi: `pi --evals -p "..."` with `ai-gateway`.
- `ncrmro/agents` Actions: client name comes from the runner or `AI_GATEWAY_CLIENT_NAME` Actions variable, never a repo file.
- Other callers (containers/sandboxes): send header `Client-Name: evals`.

## Searching repos

- Search one repo: `rg <pattern> ~/repos/<org>/<repo>`.
- Across repos: `rg -j4 --max-filesize 1M -g '!.worktrees' <pattern> ~/repos/<org>` (search a worktree directly when needed).

## Thread focus & close-out

- Keep sub-agent and worker threads tightly scoped; recommend a new thread for adjacent initiatives instead of expanding scope in place.
- Roll routine implementation, review, and merge work onto Foundry bots (`codex-subscription`).
- Before settling, cross-link and close resolved issues/PRs (or state why any stay open).
- For Ocean/fleet updates in `ncrmro/ks-config` (OS, OpenBao vault reconfigure/vend, and Flux/K8s services), merge the PR to `main` first and hand off `ks update ocean` (or `ks update --services-only ocean` for OpenBao/K8s-only changes) from clean canonical `~/repos/ncrmro/ks-config` — never raw `./bin/deploy`, `reconfigure-ocean.py`, `ocean-admin-apply`, or a worktree.
- Run adversarial reviews asynchronously after reporting completion.
