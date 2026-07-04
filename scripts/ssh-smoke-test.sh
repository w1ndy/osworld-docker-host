#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:-${IMAGE:-osworld-ssh:dev}}"
PLATFORM="${PLATFORM:-linux/amd64}"
TMP_DIR="$(mktemp -d)"
CONTAINER_ID=""

cleanup() {
  if [ -n "${CONTAINER_ID}" ]; then
    docker rm -f "${CONTAINER_ID}" >/dev/null 2>&1 || true
  fi
  rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

ssh-keygen -q -t ed25519 -N "" -f "${TMP_DIR}/id_ed25519"
cp "${TMP_DIR}/id_ed25519.pub" "${TMP_DIR}/authorized_keys"

CONTAINER_ID="$(
  docker run \
    --detach \
    --rm \
    --platform "${PLATFORM}" \
    --publish 127.0.0.1::22 \
    --volume "${TMP_DIR}/authorized_keys:/tmp/ssh/authorized_keys:ro" \
    "${IMAGE}"
)"

PORT="$(docker port "${CONTAINER_ID}" 22/tcp | sed -E 's/.*:([0-9]+)$/\1/')"
SSH_OPTS=(
  -i "${TMP_DIR}/id_ed25519"
  -p "${PORT}"
  -o BatchMode=yes
  -o ConnectTimeout=1
  -o StrictHostKeyChecking=no
  -o UserKnownHostsFile="${TMP_DIR}/known_hosts"
)

for _ in $(seq 1 30); do
  if ssh "${SSH_OPTS[@]}" osworld@127.0.0.1 'id -un' >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

ssh "${SSH_OPTS[@]}" osworld@127.0.0.1 '
  set -euo pipefail
  test "$(id -un)" = "osworld"
  test "${HOME}" = "/home/osworld"
  test "${DOCKER_HOST}" = "tcp://127.0.0.1:2375"
  sudo -n true
  command -v docker
  docker --version
  docker buildx version
  docker compose version
  command -v qemu-system-x86_64
  qemu-system-x86_64 --version
  command -v qemu-img
  command -v python3
  stat -c "%a %U %G" "${HOME}/.ssh"
  stat -c "%a %U %G" "${HOME}/.ssh/authorized_keys"
'

printf 'SSH smoke test passed for %s on 127.0.0.1:%s\n' "${IMAGE}" "${PORT}"
