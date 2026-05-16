#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
image="${JCODE_CONTAINER_CARGO_IMAGE:-localhost/jcode-rust:1.91-dev}"
cache_root="${JCODE_CONTAINER_CARGO_CACHE:-${HOME}/.cache/jcode/container-cargo}"
containerfile="${JCODE_CONTAINERFILE:-${repo_root}/Containerfile.dev}"
image_hash_file="${cache_root}/image.sha256"

log() {
  printf 'container_cargo: %s\n' "$*" >&2
}

if ! command -v podman >/dev/null 2>&1; then
  printf 'error: podman is required for container cargo fallback\n' >&2
  exit 127
fi

mkdir -p "$cache_root"
containerfile_hash=$(sha256sum "$containerfile" | awk '{print $1}')
cached_hash=$(cat "$image_hash_file" 2>/dev/null || true)

if ! podman image exists "$image" >/dev/null 2>&1 || [[ "$cached_hash" != "$containerfile_hash" ]]; then
  log "building ${image} from ${containerfile}"
  podman build -f "$containerfile" -t "$image" "$repo_root"
  printf '%s\n' "$containerfile_hash" >"$image_hash_file"
fi

mkdir -p \
  "$cache_root/registry" \
  "$cache_root/git" \
  "$cache_root/sccache" \
  "$repo_root/target"

exec podman run --rm \
  -e CARGO_INCREMENTAL="${CARGO_INCREMENTAL:-0}" \
  -e CARGO_LOG="${CARGO_LOG:-}" \
  -e CARGO_TARGET_DIR=/work/target \
  -e SCCACHE_DIR=/sccache \
  -e JCODE_IN_CONTAINER_CARGO=1 \
  -e JCODE_CONTAINER_CARGO=0 \
  -e JCODE_DEV_FEATURE_PROFILE="${JCODE_DEV_FEATURE_PROFILE:-}" \
  -e JCODE_FAST_LINKER="${JCODE_FAST_LINKER:-auto}" \
  -e JCODE_SELFDEV_LOW_MEMORY="${JCODE_SELFDEV_LOW_MEMORY:-auto}" \
  -v "${repo_root}:/work:Z" \
  -v "${cache_root}/registry:/usr/local/cargo/registry:Z" \
  -v "${cache_root}/git:/usr/local/cargo/git:Z" \
  -v "${cache_root}/sccache:/sccache:Z" \
  -w /work \
  "$image" \
  /work/scripts/dev_cargo.sh "$@"
