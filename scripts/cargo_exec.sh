#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

# shellcheck source=scripts/remote_config.sh
source "$repo_root/scripts/remote_config.sh"
jcode_load_remote_config

if [[ "${JCODE_REMOTE_CARGO:-0}" == "1" ]]; then
  exec "$repo_root/scripts/remote_build.sh" "$@"
fi

case "${JCODE_CONTAINER_CARGO:-auto}" in
  1|true|yes|on|force)
    exec "$repo_root/scripts/container_cargo.sh" "$@"
    ;;
  0|false|no|off|never)
    ;;
  auto|"")
    if ! command -v cargo >/dev/null 2>&1; then
      exec "$repo_root/scripts/container_cargo.sh" "$@"
    fi
    ;;
  *)
    printf 'error: unsupported JCODE_CONTAINER_CARGO=%s (expected auto|on|off)\n' "${JCODE_CONTAINER_CARGO}" >&2
    exit 1
    ;;
esac

exec cargo "$@"
