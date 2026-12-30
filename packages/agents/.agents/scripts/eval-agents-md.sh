#!/usr/bin/env bash
# Quick RSI check & live ablation runner for ~/.agents/AGENTS.md.
#
# Ownership:
#   - ncrmro/dotfiles owns personal workstation AGENTS.md, personal skills,
#     client Stow aliases, and this wrapper (~/.agents/scripts/eval-agents-md.sh).
#   - ncrmro/agents owns shared Foundry/resident runtime + the canonical
#     eval-recall.mjs harness and fact-suite-v1 suites.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: eval-agents-md.sh [options]

Fast static + Stow + eval-suite validation (default, <2s, no GPU):
  eval-agents-md.sh [--file <path/to/AGENTS.md>] [--skip-stow] [--skip-manifest]

Live ablation against ncrmro/agents fact-suites (uses Client-Name: evals):
  eval-agents-md.sh --live [--file <path/to/AGENTS.md>]
    [--suite <id,...>] [--arms <a,b>] [--model <model>]
    [--k <trials>] [--warmup <n>] [--out <dir>]

Options:
  --file <path>        Candidate AGENTS.md (default: ./packages/agents/.agents/AGENTS.md if present, else ~/.agents/AGENTS.md)
  --live               Run live no-skill vs with-skill ablation via ~/repos/ncrmro/agents/scripts/eval-recall.mjs
  --suite <ids>        Comma-separated fact-suite IDs (default: governance-recall,foundry-agentic-forge,operator-sudo-termius-scoped-dev-rbac,maslow-proactive-restraint)
  --arms <arms>        Comma-separated arms (default: no-skill,with-skill)
  --model <model>      Gateway model (default: personal/workstation/qwen3-14b)
  --k <int>            Interleaved trials (default: 3)
  --warmup <int>       Warmup trials (default: 1)
  --out <dir>          Output directory for ATIF + conclusion.json
  --max-bytes <int>    Succinctness gate max bytes (default: 10240)
  --workstation-file <p> Optional host overlay workstation.md to validate (default: auto-detect)
  --dotfiles-repo <p>  Path to ncrmro/dotfiles (default: ~/repos/ncrmro/dotfiles)
  --agents-repo <p>    Path to ncrmro/agents (default: ~/repos/ncrmro/agents)
  --skip-stow          Skip dotfiles install.sh --check agents
  --skip-manifest      Skip ncrmro/agents eval-recall.mjs --validate
  -h, --help           Show this help
EOF
}

candidate=""
mode="check"
suites="governance-recall,foundry-agentic-forge,operator-sudo-termius-scoped-dev-rbac,maslow-proactive-restraint"
arms="no-skill,with-skill"
model="personal/workstation/qwen3-14b"
k_trials="3"
warmup_trials="1"
out_dir=""
max_bytes="10240"
workstation_file=""
workstation_max_bytes="3072"
dotfiles_repo="${HOME}/repos/ncrmro/dotfiles"
agents_repo="${HOME}/repos/ncrmro/agents"
skip_stow="false"
skip_manifest="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --file)
      [[ $# -ge 2 ]] || { printf 'error: --file requires a path\n' >&2; exit 2; }
      candidate="$2"; shift 2 ;;
    --live)
      mode="live"; shift ;;
    --suite)
      [[ $# -ge 2 ]] || { printf 'error: --suite requires a value\n' >&2; exit 2; }
      suites="$2"; shift 2 ;;
    --arms)
      [[ $# -ge 2 ]] || { printf 'error: --arms requires a value\n' >&2; exit 2; }
      arms="$2"; shift 2 ;;
    --model)
      [[ $# -ge 2 ]] || { printf 'error: --model requires a value\n' >&2; exit 2; }
      model="$2"; shift 2 ;;
    --k)
      [[ $# -ge 2 ]] || { printf 'error: --k requires an integer\n' >&2; exit 2; }
      k_trials="$2"; shift 2 ;;
    --warmup)
      [[ $# -ge 2 ]] || { printf 'error: --warmup requires an integer\n' >&2; exit 2; }
      warmup_trials="$2"; shift 2 ;;
    --out)
      [[ $# -ge 2 ]] || { printf 'error: --out requires a directory\n' >&2; exit 2; }
      out_dir="$2"; shift 2 ;;
    --max-bytes)
      [[ $# -ge 2 ]] || { printf 'error: --max-bytes requires an integer\n' >&2; exit 2; }
      max_bytes="$2"; shift 2 ;;
    --workstation-file)
      [[ $# -ge 2 ]] || { printf 'error: --workstation-file requires a path\n' >&2; exit 2; }
      workstation_file="$2"; shift 2 ;;
    --dotfiles-repo)
      [[ $# -ge 2 ]] || { printf 'error: --dotfiles-repo requires a path\n' >&2; exit 2; }
      dotfiles_repo="$2"; shift 2 ;;
    --agents-repo)
      [[ $# -ge 2 ]] || { printf 'error: --agents-repo requires a path\n' >&2; exit 2; }
      agents_repo="$2"; shift 2 ;;
    --skip-stow)
      skip_stow="true"; shift ;;
    --skip-manifest)
      skip_manifest="true"; shift ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      printf 'error: unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2 ;;
  esac
done

if [[ -z "${candidate}" ]]; then
  if [[ -f "./packages/agents/.agents/AGENTS.md" ]]; then
    candidate="./packages/agents/.agents/AGENTS.md"
  else
    candidate="${HOME}/.agents/AGENTS.md"
  fi
fi

if [[ ! -f "${candidate}" || ! -s "${candidate}" ]]; then
  printf 'FAIL: candidate AGENTS.md missing or empty: %s\n' "${candidate}" >&2
  exit 1
fi

bytes="$(wc -c < "${candidate}" | tr -d '[:space:]')"
words="$(wc -w < "${candidate}" | tr -d '[:space:]')"
lines="$(wc -l < "${candidate}" | tr -d '[:space:]')"
est_tokens=$(( (bytes + 3) / 4 ))

printf 'candidate=%s bytes=%s words=%s lines=%s est_tokens=%s max_bytes=%s\n' \
  "${candidate}" "${bytes}" "${words}" "${lines}" "${est_tokens}" "${max_bytes}"

if [[ "${bytes}" -gt "${max_bytes}" ]]; then
  printf 'FAIL: AGENTS.md exceeds succinctness budget (%s > %s bytes); move durable facts to Quiescent/wiki.\n' \
    "${bytes}" "${max_bytes}" >&2
  exit 1
fi

required_headings=(
  "## Progressive disclosure & shared context"
  "## Presenting data, personas & first-principles analysis"
  "## Pull requests"
  "## Repos"
  "## Sudo"
  "## Priorities & deferring work"
)

for heading in "${required_headings[@]}"; do
  if ! grep -Fq "${heading}" "${candidate}"; then
    printf 'FAIL: missing required section heading: %s\n' "${heading}" >&2
    exit 1
  fi
done

if [[ -z "${workstation_file}" ]]; then
  candidate_dir="$(cd "$(dirname "${candidate}")" && pwd -P)"
  sibling_ws="${candidate_dir}/../../agents-workstation/.agents/workstation.md"
  if [[ -f "${sibling_ws}" ]]; then
    workstation_file="${sibling_ws}"
  elif [[ -f "${HOME}/.agents/workstation.md" ]]; then
    workstation_file="${HOME}/.agents/workstation.md"
  fi
fi

if [[ -n "${workstation_file}" ]]; then
  if [[ ! -f "${workstation_file}" || ! -s "${workstation_file}" ]]; then
    printf 'FAIL: workstation overlay missing or empty: %s\n' "${workstation_file}" >&2
    exit 1
  fi
  ws_bytes="$(wc -c < "${workstation_file}" | tr -d '[:space:]')"
  printf 'workstation_overlay=%s bytes=%s max_bytes=%s\n' \
    "${workstation_file}" "${ws_bytes}" "${workstation_max_bytes}"
  if [[ "${ws_bytes}" -gt "${workstation_max_bytes}" ]]; then
    printf 'FAIL: workstation.md exceeds budget (%s > %s bytes)\n' \
      "${ws_bytes}" "${workstation_max_bytes}" >&2
    exit 1
  fi
fi

if [[ "${skip_stow}" != "true" && -x "${dotfiles_repo}/install.sh" ]]; then
  stow_pkgs=(agents)
  if [[ -d "${dotfiles_repo}/packages/agents-workstation" ]]; then
    stow_pkgs+=(agents-workstation)
  fi
  stow_out="$("${dotfiles_repo}/install.sh" --check "${stow_pkgs[@]}" 2>&1)" || {
    printf 'FAIL: dotfiles Stow check failed:\n%s\n' "${stow_out}" >&2
    exit 1
  }
  printf 'stow_check=ok\n'
fi

if [[ "${skip_manifest}" != "true" && -f "${agents_repo}/scripts/eval-recall.mjs" ]]; then
  if node "${agents_repo}/scripts/eval-recall.mjs" --validate >/dev/null 2>&1; then
    printf 'manifest_validate=ok\n'
  elif [[ "${mode}" == "live" ]]; then
    node "${agents_repo}/scripts/eval-recall.mjs" --validate
  else
    printf 'manifest_validate=warn (run: node %s/scripts/eval-recall.mjs --validate)\n' "${agents_repo}" >&2
  fi
fi

if [[ "${mode}" == "check" ]]; then
  printf 'PASS: AGENTS.md fast RSI check passed.\n'
  exit 0
fi

if [[ ! -f "${agents_repo}/scripts/eval-recall.mjs" ]]; then
  printf 'FAIL: ncrmro/agents eval-recall.mjs not found at %s\n' "${agents_repo}/scripts/eval-recall.mjs" >&2
  exit 1
fi

cmd=(
  node "${agents_repo}/scripts/eval-recall.mjs"
  --suite "${suites}"
  --arms "${arms}"
  --skill-file "${candidate}"
  --model "${model}"
  --k "${k_trials}"
  --warmup "${warmup_trials}"
)
if [[ -n "${out_dir}" ]]; then
  cmd+=(--out "${out_dir}")
fi

printf 'running_live_eval=%s\n' "${cmd[*]}"
"${cmd[@]}"
