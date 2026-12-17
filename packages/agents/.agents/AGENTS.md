## Repos

- Canonical checkouts live in `~/repos/<owner>/<repo>` and must always stay clean on `main`; do all work in a worktree under `~/repos/.worktrees/<owner>/<repo>/<branch>`.
- Use Conventional Commits (`feat`, `fix`, `docs`, `refactor`, `chore`) consistently for branch/worktree names (`<type>/<slug>`), commit messages, and PR titles; never publish a release or mark a breaking change (`!` / `BREAKING CHANGE`) without explicit human confirmation.

- Fleet NixOS and Kubernetes config lives in `~/repos/ncrmro/ks-config`.
- Its origin is Forgejo: [ncrmro/ks-config](https://git.ncrmro.com/ncrmro/ks-config).

## Ocean Kubernetes

- On any provisioned host (`ocean`, `ncrmro-laptop`, `ncrmro-workstation`), pass `--context ocean` explicitly:
  - `kubectl --context ocean …` is read-only (`view`: no Secrets, mutations, exec, or port-forward).
  - `sudo kubectl --context ocean …` is `cluster-admin` (via `/root/.kube/config`), allowing any of those hosts to deploy changes or grant short-term, narrowly scoped RBAC escalation for elevated agent work without SSHing to `ocean`.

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
