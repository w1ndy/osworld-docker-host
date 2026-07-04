#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:-${IMAGE:-osworld-ssh:dev}}"
PLATFORM="${PLATFORM:-linux/amd64}"

docker run --rm --platform "${PLATFORM}" --entrypoint bash "${IMAGE}" -lc '
  set -euo pipefail
  test "$(id -un osworld)" = "osworld"
  test "$(getent passwd osworld | cut -d: -f6)" = "/home/osworld"
  command -v docker
  docker --version
  docker buildx version
  docker compose version
  command -v qemu-system-x86_64
  command -v qemu-img
  command -v python3
  command -v sshd
  ssh-keygen -A
  /usr/sbin/sshd -t
'

printf 'Smoke test passed for %s\n' "${IMAGE}"
