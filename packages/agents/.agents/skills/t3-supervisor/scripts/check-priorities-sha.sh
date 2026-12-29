#!/usr/bin/env bash
set -euo pipefail

wiki_repo="${T3_SUPERVISOR_WIKI_REPO:-${HOME}/repos/ncrmro/wiki}"
remote_name="${T3_SUPERVISOR_REMOTE:-origin}"
branch_name="${T3_SUPERVISOR_BRANCH:-main}"
rel_path="${T3_SUPERVISOR_PRIORITIES_PATH:-priorities.md}"
cache_file="${T3_SUPERVISOR_CACHE_FILE:-${XDG_STATE_HOME:-${HOME}/.local/state}/t3-supervisor/priorities.sha256}"

print_if_changed=false
always_print=false
update_cache=false
no_fetch=false

usage() {
  cat <<'EOF'
Usage: check-priorities-sha.sh [OPTIONS]

Check the latest SHA-256 of priorities.md on Forgejo (via git fetch/show on the
local ncrmro/wiki checkout, with local working-tree fallback) against a cached
digest so agents automatically re-read priorities.md whenever it changes.

Options:
  --print-if-changed   Print priorities.md contents when the SHA-256 changed
  --always-print       Always print priorities.md contents
  --update-cache       Persist the observed SHA-256 to the cache file
  --no-fetch           Skip `git fetch` (inspect existing tracking ref / local file)
  --repo PATH          Wiki repository path (default: ~/repos/ncrmro/wiki)
  --remote NAME        Git remote name (default: origin)
  --branch NAME        Git branch name (default: main)
  --file RELPATH       File path in repo (default: priorities.md)
  --cache PATH         SHA-256 cache file path
  -h, --help           Show this help
EOF
}

require_option_value() {
  local flag="$1"
  if (( $# < 2 )); then
    printf 'Missing value for option: %s\n' "${flag}" >&2
    usage >&2
    exit 2
  fi
}

while (( $# > 0 )); do
  case "$1" in
    --print-if-changed)
      print_if_changed=true
      shift
      ;;
    --always-print)
      always_print=true
      shift
      ;;
    --update-cache)
      update_cache=true
      shift
      ;;
    --no-fetch)
      no_fetch=true
      shift
      ;;
    --repo)
      require_option_value "$@"
      wiki_repo="$2"
      shift 2
      ;;
    --remote)
      require_option_value "$@"
      remote_name="$2"
      shift 2
      ;;
    --branch)
      require_option_value "$@"
      branch_name="$2"
      shift 2
      ;;
    --file)
      require_option_value "$@"
      rel_path="$2"
      shift 2
      ;;
    --cache)
      require_option_value "$@"
      cache_file="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

hash_file() {
  local target="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$target" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$target" | awk '{print $1}'
  else
    printf 'Neither sha256sum nor shasum is available on PATH.\n' >&2
    return 1
  fi
}

tmp_content="$(mktemp "${TMPDIR:-/tmp}/t3-supervisor-priorities.XXXXXXXXXX")"
tmp_cache=""
cleanup() {
  rm -f "${tmp_content}"
  if [[ -n "${tmp_cache}" ]]; then
    rm -f "${tmp_cache}"
  fi
}
trap cleanup EXIT

source_kind=""
remote_commit="unknown"

if [[ -d "${wiki_repo}/.git" || -f "${wiki_repo}/.git" ]]; then
  fetched=false
  if [[ "${no_fetch}" == false ]]; then
    if git -C "${wiki_repo}" fetch --quiet "${remote_name}" "${branch_name}" 2>/dev/null; then
      fetched=true
    fi
  fi
  ref="${remote_name}/${branch_name}"
  if git -C "${wiki_repo}" rev-parse --verify --quiet "${ref}" >/dev/null 2>&1 \
    && git -C "${wiki_repo}" show "${ref}:${rel_path}" >"${tmp_content}" 2>/dev/null; then
    remote_commit="$(git -C "${wiki_repo}" rev-parse "${ref}")"
    if [[ "${fetched}" == true ]]; then
      source_kind="forgejo-git"
    else
      source_kind="cached-remote-ref"
    fi
  fi
fi

if [[ -z "${source_kind}" ]]; then
  local_file="${wiki_repo}/${rel_path}"
  if [[ -f "${local_file}" ]]; then
    cp "${local_file}" "${tmp_content}"
    source_kind="local-fallback"
    if [[ -d "${wiki_repo}/.git" || -f "${wiki_repo}/.git" ]]; then
      remote_commit="$(git -C "${wiki_repo}" rev-parse HEAD 2>/dev/null || printf 'unknown')"
    fi
  else
    printf 'ERROR: Could not read %s from %s (remote %s/%s or local working tree).\n' \
      "${rel_path}" "${wiki_repo}" "${remote_name}" "${branch_name}" >&2
    exit 1
  fi
fi

current_sha="$(hash_file "${tmp_content}")"
cached_sha=""
if [[ -f "${cache_file}" ]]; then
  cached_sha="$(tr -d '[:space:]' <"${cache_file}")"
fi

changed=false
if [[ -z "${cached_sha}" || "${current_sha}" != "${cached_sha}" ]]; then
  changed=true
fi

if [[ "${update_cache}" == true ]]; then
  cache_dir="$(dirname "${cache_file}")"
  mkdir -p "${cache_dir}"
  tmp_cache="$(mktemp "${cache_dir}/priorities.sha256.XXXXXXXXXX")"
  printf '%s\n' "${current_sha}" >"${tmp_cache}"
  mv "${tmp_cache}" "${cache_file}"
fi

printf 'changed=%s\n' "${changed}"
printf 'source=%s\n' "${source_kind}"
printf 'remote_commit=%s\n' "${remote_commit}"
printf 'remote_sha256=%s\n' "${current_sha}"
printf 'cached_sha256=%s\n' "${cached_sha:-none}"

if [[ "${always_print}" == true || ( "${print_if_changed}" == true && "${changed}" == true ) ]]; then
  printf -- '--- %s ---\n' "${rel_path}"
  cat "${tmp_content}"
fi
