# Forgejo MCP, `fj`, `tea`, and Foundry Bot Dispatch Reference

Operational notes for interacting with `git.ncrmro.com` via Forgejo MCP, `fj`, `tea`, or the Forgejo REST API.

## 1. Client Selection & Auth

- **Default:** Use `forgejo` MCP (`pull_request_read`, `issue_read`, `actions_run_read`, etc.), `fj`, or `tea` as appropriate.
- **Direct REST API fallback:** Query Forgejo directly when T3 omits review verdicts/requested reviewers or when `tea` hits a Forgejo 17 decoding bug:
  ```bash
  auth="$(forgejo-mcp-authorization)"
  curl -fsS -H "Authorization: $auth" "https://git.ncrmro.com/api/v1/repos/<owner>/<repo>/pulls/<num>/reviews"
  ```
  - `forgejo-mcp-authorization` reads the workstation `tea` login for the same forge. **Never echo or log its output.**
- **T3 MCP config:** Use `forgejo-bridge` for stdio when Codex already defines `forgejo` as HTTP (`ncrmro/foundry/docs/runbooks/mcp-coding-harnesses.md`).

## 2. Foundry Bot Dispatch & Review

- **Implementation (`@foundry`):** Assigning `@foundry` dispatches autonomous implementation. Check `~/repos/ncrmro/wiki/priorities.md` before assigning; leave `next` and `parked` issues unassigned.
- **Code review (`@foundry-review`):** `@foundry-review` is the active reviewer (replacing `@vega`).
  - **Assignment triggers CI:** `Agent / agent` (`ncrmro/agents/.forgejo/workflows/agent.yaml@main`) triggers on PR **`assignees`** (`github.event.action == 'assigned'`), not solely `requested_reviewers`. Assign `foundry-review` on the PR (or unassign + re-assign to re-trigger on a new head) and verify its native review covers the current head SHA.

## 3. Known Forgejo 17 API & CLI Quirks

- **PR review bodies vs. issue comments:** Forgejo web notifications link native PR review bodies as `#issuecomment-<id>`, but `/issues/<num>/comments` does not return them. Read native review bodies from:
  - `GET /api/v1/repos/<owner>/<repo>/pulls/<num>/reviews`
  - `GET /api/v1/repos/<owner>/<repo>/pulls/<num>/reviews/<review_id>/comments` (inline comments)
- **Actions `run_id` vs. `index_in_repo`:** `forgejo` MCP `actions_run_read` expects the global `run_id` / `job_id`, not the repository-local `index_in_repo` shown in web URLs (`/actions/runs/<index>`).
- **`tea actions runs view/logs`:** Fails to decode Forgejo 17 responses (`ncrmro/wiki/repos.md`). Use `forgejo` MCP `actions_run_read` or the REST API instead.
- **Team membership:** When MCP lacks org-team endpoints, use read-only `tea api` or direct REST calls.
