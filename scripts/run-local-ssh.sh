#!/usr/bin/env bash
set -euo pipefail

IMAGE="${IMAGE:-osworld-ssh:dev}"
PLATFORM="${PLATFORM:-linux/amd64}"
PORT="${PORT:-2222}"
KEY_FILE="${KEY_FILE:-${HOME}/.ssh/id_rsa.pub}"
CONTAINER_DOCKER_HOST="${CONTAINER_DOCKER_HOST:-unix:///var/run/docker.sock}"

if [ ! -f "${KEY_FILE}" ]; then
  echo "missing public key: ${KEY_FILE}" >&2
  echo "set KEY_FILE=/path/to/key.pub or create one with ssh-keygen" >&2
  exit 1
fi

docker_args=(
  --rm
  --interactive
  --tty
  --platform "${PLATFORM}"
  --publish "${PORT}:22"
  --env "DOCKER_HOST=${CONTAINER_DOCKER_HOST}"
  --volume "${KEY_FILE}:/tmp/ssh/authorized_keys:ro"
)

if [ "${CONTAINER_DOCKER_HOST}" = "unix:///var/run/docker.sock" ]; then
  docker_socket="${DOCKER_SOCKET:-}"
  if [ -z "${docker_socket}" ]; then
    docker_host_uri="$(docker context inspect --format '{{.Endpoints.docker.Host}}' 2>/dev/null || true)"
    if [[ "${docker_host_uri}" == unix://* ]]; then
      docker_socket="${docker_host_uri#unix://}"
    else
      docker_socket="/var/run/docker.sock"
    fi
  fi
  docker_args+=(--volume "${docker_socket}:/var/run/docker.sock")
fi

if [ -e /dev/kvm ]; then
  docker_args+=(--device /dev/kvm)
fi

docker run "${docker_args[@]}" "${IMAGE}"
