## Pull requests

Own a pull request through agent review, fixes, and verified merge. Follow any explicit draft, human-review, or merge hold.

1. Use the forge's draft flag at creation when the implementation, validation, or PR description is still in progress. Link the PR to the working thread when you open it. Keep review requests and reviewer pings until the PR is ready. Reread the current diff, run the checks available to drafts, and finish the description before marking it ready. Confirm the repository's agent review has started or request it. Arrange an independent agent review if the repository has no automated reviewer.
2. Read the current head, checks, submitted reviews, inline threads, PR comments, and merge requirements before waiting and on every wake, including a checks-only wake. Include feedback posted before the watch started. Address agent change requests in scope, reply with the fix or explain any disagreement, and push and validate the revision. Request re-review as needed and verify that review covers the resulting head and that blocking requests are cleared.
3. Enable the host's normal auto-merge or merge queue when permitted. If the host does not enforce agent review, wait for that review and clear its blockers before enabling auto-merge. Preserve branch protection, required checks, and human approvals. Where auto-merge is unavailable, use the normal merge path once the current head has cleared review and checks and merging is authorized.
4. In T3, linking and watching are separate. When the next step depends on CI, review, approval, or queue progress, call `watch_pull_request` with `until: "merged"` if the PR is not already watched, then yield. On a wake, keep the existing watch while you act on anything you can resolve. If a human decision is needed, state exactly what is pending and leave the watch active. Close out after verifying the PR merged or reporting that it closed without merging.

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
