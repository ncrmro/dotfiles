## Pull requests

Own a pull request through agent review, fixes, and verified merge. Follow user and repository holds on review or merging, including auto-merge opt-outs.

1. Use the forge's draft flag at creation when the implementation, validation, or PR description is still in progress. Link the PR to the working thread when you open it. Reread the current diff, run the checks available to drafts, and finish the description before marking it ready. Once ready, confirm the repository's agent review has started or request it. Arrange an independent agent review if the repository has no automated reviewer.
2. Read the current head, checks, submitted reviews, requested reviewers, inline threads, PR comments, and merge requirements before waiting and on every wake, including a checks-only wake. Read feedback posted before the watch started. If the PR tool omits review verdicts or requested reviewers, query the forge directly. Address agent change requests, check failures, and merge conflicts in scope. Push and validate the revision, and reply to review feedback with the fix or explain any disagreement. Request re-review as needed and verify that review covers the resulting head and that blocking requests are cleared. If automated review stalls, inspect its workflow run.
3. Once agent review covers the current head and its blockers are cleared, enable the host's normal auto-merge or merge queue when permitted. Preserve branch protection, required checks, and human approvals. Where auto-merge is unavailable, use the normal merge path once the current head has cleared review and checks and merging is authorized.
4. In T3, linking and watching are separate. Start the watch in the same turn you make the PR ready if it is waiting on review, CI, approval, or queue progress. If you need to start or restore a watch, read the full state and handle actionable items before calling `watch_pull_request` with `until: "merged"`, then yield. The watch persists across pushes. Keep it active while approvals or human decisions are pending and report exactly what is needed. Close out after verifying the merge or reporting that the PR closed without merging. Stop monitoring earlier if the user asks.

## Workstation agent configuration

`ncrmro/dotfiles` owns Stow package selection in `~/repos/ncrmro/dotfiles/stow.json` (including `agents` on `ncrmro-workstation`) and personal AI coding CLI choices (`pi`, `claude`, `codex`, `gemini`, `opencode`) in `nix/modules/ai.nix`. Home Manager reads `stow.json` from the live checkout without locked-source diff blocking (`keystone.terminal.dotfiles.source = null`), so dotfiles can be updated and re-stowed at any time without waiting on `ks-config`.

- Edit this prompt and personal skills in a worktree of `ncrmro/dotfiles` under `packages/agents/.agents/`. Keep client aliases in the same Stow package. Never point installed skills at a temporary worktree.
- Existing Stow links reflect merged edits after fast-forwarding `~/repos/ncrmro/dotfiles`. To link new files or packages immediately without running Home Manager, run `~/repos/ncrmro/dotfiles/install.sh --check` and then `~/repos/ncrmro/dotfiles/install.sh` (or pass `agents` explicitly). Stow does not pull Git changes or own every file under `~/.agents`.
- For a missing skill, compare `~/repos/ncrmro/dotfiles` with `origin/main`, inspect the link with `readlink -e`, and run `~/repos/ncrmro/dotfiles/install.sh --check agents`. Preserve unrelated skills and report conflicts before replacing anything.

## Repos

- Canonical checkouts live in `~/repos/<owner>/<repo>` and must always stay clean on `main`; do all work in a worktree under `~/repos/.worktrees/<owner>/<repo>/<branch>`.
- Use Conventional Commits (`feat`, `fix`, `docs`, `refactor`, `chore`) consistently for branch/worktree names (`<type>/<slug>`, plus `spike/<slug>` for exploratory spikes), commit messages, and PR titles; never publish a release or mark a breaking change (`!` / `BREAKING CHANGE`) without explicit human confirmation.

- Fleet NixOS and Kubernetes config lives in `~/repos/ncrmro/ks-config`.
- Its origin is Forgejo: [ncrmro/ks-config](https://git.ncrmro.com/ncrmro/ks-config).

## Sudo

- Never use T3 to request sudo access or a sudo password, including through `request_secret`. Never collect or relay the user's sudo password.
- If an authorized command requires interactive sudo authentication, give the user the exact command and working directory to run directly in their own terminal. Resume verification once they confirm it ran.

## Ocean Kubernetes

- On any provisioned host (`ocean`, `ncrmro-laptop`, `ncrmro-workstation`), pass the context explicitly:
  - `kubectl --context ocean …` is read-only (`view`: no Secrets, mutations, exec, or port-forward).
  - `kubectl --context ocean-admin …` is non-sudo Kanidm OIDC `cluster-admin` (preferred over `sudo kubectl` when active; refresh via `~/repos/ncrmro/ks-config/bin/ocean-admin-kubeconfig --login`).
  - `sudo kubectl --context ocean …` is the fallback `cluster-admin` (via `/root/.kube/config`) when `ocean-admin` OIDC is unavailable, allowing deployment or short-term narrowly scoped RBAC escalation without SSHing to `ocean`.
- **Event-driven cluster waits (`kubectl --watch` / `kubectl wait`):** Never poll Kubernetes state in a `sleep` loop. Use `kubectl --context ocean wait --for=... --timeout=10m` or a bounded background `kubectl --context ocean get <resource> --watch-only` script (exiting cleanly on the target transition or timeout) so the harness wakes reactively when cluster state changes.

## AI gateway

- Mark every model request from an eval, experiment or batch run as `evals`, so the AI gateway serves it after people and agent jobs ([priority order](https://git.ncrmro.com/ncrmro/ks-config/src/branch/main/docs/llm-inference-gateway-concurrency.md)).
- Pi on the host: run `pi --evals` with the `ai-gateway` provider, e.g. `pi --evals -p "run the batch"`.
- The `ncrmro/agents` action takes its name from the runner or the `AI_GATEWAY_CLIENT_NAME` Actions variable, never from a repo file.
- Other callers, including Pi in a container or sandbox, send the header `Client-Name: evals`.

## Searching repos

Keep searches scoped and limit broad scans to reduce disk and CPU load.

- Search one repo: `rg <pattern> ~/repos/<org>/<repo>`.
- Across repos: `rg -j4 --max-filesize 1M -g '!.worktrees' <pattern> ~/repos/<org>`.
  - Worktrees are skipped; search one directly: `rg <pattern> ~/repos/.worktrees/<name>`.

## Local dev URLs & clickable links

- Always report dev server and local preview URLs as clickable Markdown links using the host's short MagicDNS hostname (e.g., [Foundry Studio](http://ncrmro-workstation:4323/)) rather than `localhost`, `127.0.0.1`, or raw IPs.
- Bind **both** the server process (`--host 0.0.0.0`) **and** any Docker/Podman published host port (`0.0.0.0:<port>:<port>`, e.g. `STUDIO_BIND_HOST=0.0.0.0` — never `127.0.0.1:<port>`), and allow MagicDNS `Host` headers in Vite 6+ dev servers (`vite.server.allowedHosts: true`). On NixOS, `/etc/hosts` maps the short hostname to `127.0.0.2` and Headscale MagicDNS maps it to `100.64.x.x`, so `127.0.0.1`-only port publishes return `Connection refused` and default Vite returns `403 Forbidden` even when `localhost` works.
- Before reporting a dev/preview URL, verify it responds on the exact reported MagicDNS URL (e.g. `curl -fsS http://ncrmro-workstation:4323/healthz`).
- Never wrap clickable URLs in inline code backticks (backticked URLs render as inert `<code>`, not clickable links).
- In T3 Code, link cited files as clickable Markdown with plain absolute paths like [file.ts:42](/abs/path/file.ts:42) — never wrap file links in backticks and never use `file://` URIs.

## Thread focus & close-out

- Keep sub-agent and worker threads tightly scoped to their assigned task; when new functions, adjacent features, or follow-up initiatives arise, recommend starting a new thread and notify the coordinator/user instead of expanding scope in place.
- Optimize for rolling out Foundry and its Forgejo/Foundry bots (backed by `codex-subscription`) to handle routine implementation, review, and merge work autonomously rather than actively managing work by hand.
- Before settling a thread, cross-link and close any resolved issues and PRs (or explicitly note why any remain open).
- For any operator/human action in `ncrmro/ks-config` (e.g. `reconfigure-ocean.py`, `ks update`, `ocean-admin-apply`), merge the PR into `ncrmro/ks-config` `main` first and give instructions to run from the clean canonical `~/repos/ncrmro/ks-config` checkout—never ask the user to run one-off scripts out of a worktree.
- Run adversarial reviews asynchronously after notifying the coordinator/user that work is done, rather than blocking delivery on them.

## Observability (Grafana MCP & changelogs)

- **Grafana MCP first:** Use Grafana MCP (`search_dashboards`, `query_prometheus`, `query_loki`, `get_annotations`) as the primary source for live cluster, host, and NAS (`ks-nas`) SLIs, alerts, and deploy/incident timelines rather than guessing from raw logs or files. Include the exact PromQL/LogQL query and clickable Grafana panel URL (with time range) in reports.
- **Changelogs:** In every changelog entry for changes that touch runtime behavior, telemetry, or observability, document all relevant Grafana metrics, dashboard panels, and alert or event annotations with clickable links to their canonical definitions and dashboards (otherwise note `Observability: N/A`).

## Product & fleet metrics (Kimball & DuckDB)

- **DuckDB first:** Query DuckLake / RustFS Parquet tables (`httpfs` or local `.duckdb`) directly with `duckdb -c "..."` for historical trends, storage/fleet rollups, and product analytics—never approximate counts from scraped logs or prose when a DuckDB table or macro exists.
- **Kimball modeling & changelogs:** Model product and fleet analytics in Kimball style (explicit atomic grain, `fct_*` fact tables, conformed `dim_*` dimensions such as `dim_host`, `dim_org`, `dim_repo`, `dim_date`, and reusable SQL views/macros for derived KPIs). Document all affected facts, dimensions, and metric definitions in the changelog with clickable links to their canonical SQL/schema definitions and dashboards (otherwise note `Product metrics: N/A`).

## Priorities & deferring work

- Check `~/repos/ncrmro/wiki/priorities.md` ([ncrmro/wiki `priorities.md`](https://git.ncrmro.com/ncrmro/wiki/src/branch/main/priorities.md)) before starting new initiatives or opening follow-up issues/PRs.
- **One milestone out max:** Keep 1 canonical tracking issue for an initiative's `active` (or `rc`) milestone and at most 1 checklist tracker for its immediate `next` milestone; do not open implementation PRs or child issues for `next` or `parked` items.
- **When to defer & whether to assign `@foundry`:** When out-of-scope, `next`, or `parked` work surfaces, stop expanding scope in place and file (or update) a single milestone-scoped Forgejo issue citing its `PRD-*` / `RQ-*` and stage. Use your judgment based on `priorities.md` and current milestones on whether to assign `@foundry` to active-gate work; leave `next` and `parked` issues unassigned.

## Forgejo & Foundry CLIs (`fj`, `tea`, Forgejo MCP)

- **Load the `foundry` skill** whenever interacting with Forgejo MCP, `fj`, or `tea` CLI (including Foundry enrollment, reconciliation, permissions, reusable Actions, or `@foundry` / `@foundry-review` bot dispatch and review).
- **Bot review dispatch:** Assign `@foundry-review` (not merely `requested_reviewers`, and never retired `@vega`) to trigger automated Foundry PR review (`github.event.action == 'assigned'`), and confirm its native verdict covers the current PR head. Check repository policy and `priorities.md` before assigning `@foundry`.
- **CLI / MCP fallbacks:** Query Forgejo directly when T3 omits review state or requested reviewers. If `tea actions runs view/logs` fails to decode Forgejo 17 responses, fall back to Forgejo MCP (`actions_run_read` using global `run_id`/`job_id`) or authenticated Forgejo REST API (`forgejo-mcp-authorization`, keeping its output private).
