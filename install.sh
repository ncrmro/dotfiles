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
host_explicit=false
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
      case "$2" in
        terminal|desktop) profile="$2" ;;
        *) printf 'Invalid --profile value: %s (expected terminal or desktop)\n' "$2" >&2; exit 2 ;;
      esac
      shift 2
      ;;
    --os)
      (( $# >= 2 )) || { echo "Missing value for $1" >&2; exit 2; }
      case "$2" in
        linux|darwin) os_name="$2" ;;
        *) printf 'Invalid --os value: %s (expected linux or darwin)\n' "$2" >&2; exit 2 ;;
      esac
      shift 2
      ;;
    --desktop-env)
      (( $# >= 2 )) || { echo "Missing value for $1" >&2; exit 2; }
      case "$2" in
        hyprland|gnome|none) desktop_env="$2" ;;
        *) printf 'Invalid --desktop-env value: %s (expected hyprland, gnome, or none)\n' "$2" >&2; exit 2 ;;
      esac
      shift 2
      ;;
    --host)
      (( $# >= 2 )) || { echo "Missing value for $1" >&2; exit 2; }
      host_name="$2"
      host_explicit=true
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
  if [[ "${host_explicit}" != true ]]; then
    eff_host="$(hostname -s 2>/dev/null || hostname 2>/dev/null || true)"
  fi

  local eff_profile="${profile}"
  local eff_desktop="${desktop_env}"

  if command -v jq >/dev/null 2>&1; then
    jq -e 'type == "object"' "${manifest}" >/dev/null || {
      printf 'dotfiles: %s must be a JSON object\n' "${manifest}" >&2
      return 1
    }

    if [[ -z "${eff_profile}" ]]; then
      if [[ -n "${eff_host}" ]] && jq -e --arg host "${eff_host}" '(.hosts // {}) | type == "object" and has($host)' "${manifest}" >/dev/null 2>&1; then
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
        elif [[ -n "${eff_host}" ]] && jq -e --arg host "${eff_host}" '(.hosts[$host] // []) | type == "array" and any(type == "string" and startswith("hyprland-"))' "${manifest}" >/dev/null 2>&1; then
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
      def arr($v; $name):
        if $v == null then []
        elif ($v | type) == "array" then $v
        else error("stow.json field \($name) must be an array")
        end;
      if type != "object" then error("stow.json root must be an object") else . end
      | if (.hosts != null and (.hosts | type) != "object") then error("stow.json hosts must be an object") else . end
      | (
          arr(.terminal; "terminal")
          + (if $os == "linux" then arr(.linux; "linux") else [] end)
          + (if $profile == "desktop" then arr(.desktop; "desktop") else [] end)
          + (if ($profile == "desktop" and $desktop_env == "hyprland") then arr(.hyprland; "hyprland") else [] end)
          + (if $host != "" then arr((.hosts // {})[$host]; "hosts.\($host)") else [] end)
        )
      | map(
          if (type != "string") or (test("^[a-zA-Z0-9][a-zA-Z0-9._-]*$") | not) then
            error("stow.json contains invalid package entry: \(tojson)")
          else
            .
          end
        )
      | reduce .[] as $item ([]; if index($item) then . else . + [$item] end)
      | .[]
      ' "${manifest}"
  elif command -v python3 >/dev/null 2>&1; then
    python3 - "${manifest}" "${eff_profile}" "${eff_os}" "${eff_desktop}" "${eff_host}" <<'PY'
import json, os, re, sys

PKG_RE = re.compile(r"^[a-zA-Z0-9][a-zA-Z0-9._-]*\Z")
manifest_path, profile, os_name, desktop_env, host = sys.argv[1:6]
with open(manifest_path, encoding="utf-8") as fh:
    data = json.load(fh)

if not isinstance(data, dict):
    sys.exit("stow.json root must be an object")

hosts = data.get("hosts")
if hosts is None:
    hosts = {}
elif not isinstance(hosts, dict):
    sys.exit("stow.json hosts must be an object")

def get_list(obj, key, label):
    val = obj.get(key)
    if val is None:
        return []
    if not isinstance(val, list):
        sys.exit(f"stow.json field {label} must be an array")
    return val

if not profile:
    if host and host in hosts:
        profile = "desktop"
    elif any(os.environ.get(k) for k in ("WAYLAND_DISPLAY", "DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE")):
        profile = "desktop"
    else:
        profile = "terminal"

if not desktop_env:
    if profile == "desktop":
        host_pkgs = get_list(hosts, host, f"hosts.{host}") if host else []
        if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") or "Hyprland" in os.environ.get("XDG_CURRENT_DESKTOP", ""):
            desktop_env = "hyprland"
        elif any(isinstance(p, str) and p.startswith("hyprland-") for p in host_pkgs):
            desktop_env = "hyprland"
        else:
            desktop_env = "none"
    else:
        desktop_env = "none"

packages = list(get_list(data, "terminal", "terminal"))
if os_name == "linux":
    packages.extend(get_list(data, "linux", "linux"))
if profile == "desktop":
    packages.extend(get_list(data, "desktop", "desktop"))
    if desktop_env == "hyprland":
        packages.extend(get_list(data, "hyprland", "hyprland"))
if host:
    packages.extend(get_list(hosts, host, f"hosts.{host}"))

seen = set()
for pkg in packages:
    if not isinstance(pkg, str) or not PKG_RE.match(pkg):
        sys.exit(f"stow.json contains invalid package entry: {pkg!r}")
    if pkg not in seen:
        seen.add(pkg)
        print(pkg)
PY
  else
    printf 'install.sh requires jq or python3 to read %s.\n' "${manifest}" >&2
    return 1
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
  resolved="$(resolve_manifest)"
  while IFS= read -r pkg; do
    [[ -n "${pkg}" ]] && packages+=("${pkg}")
  done <<< "${resolved}"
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
repo_real="$(cd "${repo_dir}" && pwd -P)"
target_real="$(cd "${target}" && pwd -P)"
cd /
export HOME=/dev/null
stow_args=(--dir "${repo_real}/packages" --target "${target_real}" --no-folding --stow)
stow "${stow_args[@]}" --simulate "${packages[@]}"
if [[ "${check}" != true ]]; then
  stow "${stow_args[@]}" "${packages[@]}"
fi
