#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="${IMAGE:-osworld-ssh:dev}"
PLATFORM="${PLATFORM:-linux/amd64}"

cd "${ROOT_DIR}"

if ! docker buildx inspect >/dev/null 2>&1; then
  docker buildx create --use >/dev/null
fi

docker buildx build \
  --platform "${PLATFORM}" \
  --tag "${IMAGE}" \
  --load \
  "$@" \
  .

printf 'Built %s for %s\n' "${IMAGE}" "${PLATFORM}"
