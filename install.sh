#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
manifest="${repo_dir}/stow.json"

usage() {
  cat >&2 <<'EOF'
Usage: install.sh [--check] [--list] [--profile terminal|desktop] [--os linux|darwin]
                  [--desktop-env hyprland|gnome|none] [--host HOST] [--target DIR]
                  [PACKAGE ...]

Applies Stow packages from this repository independently of Home Manager.
When no PACKAGE arguments are passed, resolves packages from stow.json.
EOF
}

check=false
list_only=false
profile=""
os_name=""
desktop_env=""
host_name=""
target="${HOME}"

while (( $# > 0 )); do
  case "$1" in
    --check)
      check=true
      shift
      ;;
    --list)
      list_only=true
      shift
      ;;
    --profile)
      (( $# >= 2 )) || { echo "Missing value for $1" >&2; exit 2; }
      profile="$2"
      shift 2
      ;;
    --os)
      (( $# >= 2 )) || { echo "Missing value for $1" >&2; exit 2; }
      os_name="$2"
      shift 2
      ;;
    --desktop-env)
      (( $# >= 2 )) || { echo "Missing value for $1" >&2; exit 2; }
      desktop_env="$2"
      shift 2
      ;;
    --host)
      (( $# >= 2 )) || { echo "Missing value for $1" >&2; exit 2; }
      host_name="$2"
      shift 2
      ;;
    --target)
      (( $# >= 2 )) || { echo "Missing value for $1" >&2; exit 2; }
      target="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    -*)
      printf 'Unsupported option: %s\n' "$1" >&2
      usage
      exit 2
      ;;
    *)
      break
      ;;
  esac
done

resolve_manifest() {
  local eff_os="${os_name}"
  if [[ -z "${eff_os}" ]]; then
    case "$(uname -s)" in
      Linux) eff_os="linux" ;;
      Darwin) eff_os="darwin" ;;
      *) eff_os="unknown" ;;
    esac
  fi

  local eff_host="${host_name}"
  if [[ -z "${eff_host}" ]]; then
    eff_host="$(hostname -s 2>/dev/null || hostname 2>/dev/null || true)"
  fi

  local eff_profile="${profile}"
  local eff_desktop="${desktop_env}"

  if command -v jq >/dev/null 2>&1; then
    if [[ -z "${eff_profile}" ]]; then
      if [[ -n "${eff_host}" ]] && jq -e --arg host "${eff_host}" '(.hosts // {}) | has($host)' "${manifest}" >/dev/null 2>&1; then
        eff_profile="desktop"
      elif [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        eff_profile="desktop"
      else
        eff_profile="terminal"
      fi
    fi

    if [[ -z "${eff_desktop}" ]]; then
      if [[ "${eff_profile}" == "desktop" ]]; then
        if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] || [[ "${XDG_CURRENT_DESKTOP:-}" == *Hyprland* ]]; then
          eff_desktop="hyprland"
        elif [[ -n "${eff_host}" ]] && jq -e --arg host "${eff_host}" '(.hosts[$host] // []) | any(startswith("hyprland-"))' "${manifest}" >/dev/null 2>&1; then
          eff_desktop="hyprland"
        else
          eff_desktop="none"
        fi
      else
        eff_desktop="none"
      fi
    fi

    jq -r \
      --arg profile "${eff_profile}" \
      --arg os "${eff_os}" \
      --arg desktop_env "${eff_desktop}" \
      --arg host "${eff_host}" \
      '
      (
        (.terminal // [])
        + (if $os == "linux" then (.linux // []) else [] end)
        + (if $profile == "desktop" then (.desktop // []) else [] end)
        + (if ($profile == "desktop" and $desktop_env == "hyprland") then (.hyprland // []) else [] end)
        + (if $host != "" then (.hosts[$host] // []) else [] end)
      )
      | reduce .[] as $item ([]; if index($item) then . else . + [$item] end)
      | .[]
      ' "${manifest}"
  elif command -v python3 >/dev/null 2>&1; then
    python3 - "${manifest}" "${eff_profile}" "${eff_os}" "${eff_desktop}" "${eff_host}" <<'PY'
import json, os, sys

manifest_path, profile, os_name, desktop_env, host = sys.argv[1:6]
with open(manifest_path, encoding="utf-8") as fh:
    data = json.load(fh)

hosts = data.get("hosts") or {}
if not profile:
    if host and host in hosts:
        profile = "desktop"
    elif any(os.environ.get(k) for k in ("WAYLAND_DISPLAY", "DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE")):
        profile = "desktop"
    else:
        profile = "terminal"

if not desktop_env:
    if profile == "desktop":
        if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") or "Hyprland" in os.environ.get("XDG_CURRENT_DESKTOP", ""):
            desktop_env = "hyprland"
        elif host and any(p.startswith("hyprland-") for p in hosts.get(host, [])):
            desktop_env = "hyprland"
        else:
            desktop_env = "none"
    else:
        desktop_env = "none"

packages = list(data.get("terminal") or [])
if os_name == "linux":
    packages.extend(data.get("linux") or [])
if profile == "desktop":
    packages.extend(data.get("desktop") or [])
    if desktop_env == "hyprland":
        packages.extend(data.get("hyprland") or [])
if host:
    packages.extend(hosts.get(host) or [])

seen = set()
for pkg in packages:
    if pkg not in seen:
        seen.add(pkg)
        print(pkg)
PY
  else
    printf 'install.sh requires jq or python3 to read %s.\n' "${manifest}" >&2
    exit 1
  fi
}

packages=()
if (( $# > 0 )); then
  packages=("$@")
else
  if [[ ! -f "${manifest}" ]]; then
    printf 'Missing Stow manifest: %s\n' "${manifest}" >&2
    exit 1
  fi
  mapfile -t packages < <(resolve_manifest)
fi

if (( ${#packages[@]} == 0 )); then
  printf 'No Stow packages selected.\n' >&2
  exit 1
fi

for pkg in "${packages[@]}"; do
  if [[ ! "${pkg}" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ || ! -d "${repo_dir}/packages/${pkg}" ]]; then
    printf 'dotfiles: invalid or missing selected package: %s\n' "${pkg}" >&2
    exit 1
  fi
done

if [[ "${list_only}" == true ]]; then
  printf '%s\n' "${packages[@]}"
  exit 0
fi

if command -v ks-stow-dotfiles >/dev/null 2>&1; then
  cmd=(ks-stow-dotfiles --repo "${repo_dir}" --target "${target}")
  if [[ "${check}" == true ]]; then
    cmd+=(--check)
  fi
  exec "${cmd[@]}" "${packages[@]}"
fi

if ! command -v stow >/dev/null 2>&1; then
  printf 'GNU stow (or ks-stow-dotfiles) is required to install dotfiles.\n' >&2
  exit 1
fi

# Ignore ambient ~/.stowrc and working-directory .stowrc so only explicit flags apply.
repo_real="$(realpath "${repo_dir}")"
target_real="$(realpath "${target}")"
cd "$(dirname "$(readlink -f "$0")")"
export HOME=/dev/null
stow_args=(--dir "${repo_real}/packages" --target "${target_real}" --no-folding --stow)
stow "${stow_args[@]}" --simulate "${packages[@]}"
if [[ "${check}" != true ]]; then
  stow "${stow_args[@]}" "${packages[@]}"
fi
