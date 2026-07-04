#!/usr/bin/env bash
set -euo pipefail

OSWORLD_USER="${OSWORLD_USER:-osworld}"
OSWORLD_HOME="$(getent passwd "${OSWORLD_USER}" | cut -d: -f6 || true)"
if [ -z "${OSWORLD_HOME}" ]; then
  echo "error: user ${OSWORLD_USER} does not exist" >&2
  exit 1
fi
SSH_DIR="${OSWORLD_HOME}/.ssh"
AUTHORIZED_KEYS="${SSH_DIR}/authorized_keys"

mkdir -p "${SSH_DIR}" /run/sshd

if [ -f /tmp/ssh/authorized_keys ]; then
  cp /tmp/ssh/authorized_keys "${AUTHORIZED_KEYS}"
fi

if [ -n "${SSH_AUTHORIZED_KEYS:-}" ]; then
  touch "${AUTHORIZED_KEYS}"
  printf '%s\n' "${SSH_AUTHORIZED_KEYS}" >> "${AUTHORIZED_KEYS}"
fi

chown -R "${OSWORLD_USER}:${OSWORLD_USER}" "${SSH_DIR}"
chmod 0700 "${SSH_DIR}"
if [ -f "${AUTHORIZED_KEYS}" ]; then
  chmod 0600 "${AUTHORIZED_KEYS}"
else
  echo "warning: no SSH authorized_keys provided at /tmp/ssh/authorized_keys or SSH_AUTHORIZED_KEYS" >&2
fi

group_for_gid() {
  local gid="$1"
  local base_name="$2"
  local group_name

  group_name="$(getent group "${gid}" | cut -d: -f1 || true)"
  if [ -z "${group_name}" ]; then
    group_name="${base_name}"
    if getent group "${group_name}" >/dev/null; then
      group_name="${base_name}${gid}"
    fi
    groupadd --gid "${gid}" "${group_name}"
  fi

  printf '%s' "${group_name}"
}

add_user_to_path_gid() {
  local path="$1"
  local base_group="$2"
  local gid
  local group_name

  if [ ! -e "${path}" ]; then
    return 0
  fi

  gid="$(stat -c '%g' "${path}")"
  group_name="$(group_for_gid "${gid}" "${base_group}")"
  usermod -aG "${group_name}" "${OSWORLD_USER}"
}

# When Kubernetes mounts /dev/kvm from the node, mirror its numeric group.
add_user_to_path_gid /dev/kvm kvmhost

# Also support deployments that use a mounted Docker socket instead of TCP DinD.
if [ -S /var/run/docker.sock ]; then
  add_user_to_path_gid /var/run/docker.sock dockerhost
fi

DOCKER_HOST="${DOCKER_HOST:-tcp://127.0.0.1:2375}"
sed -i '/^SetEnv DOCKER_HOST=/d' /etc/ssh/sshd_config
printf 'SetEnv DOCKER_HOST=%s\n' "${DOCKER_HOST}" >> /etc/ssh/sshd_config

ssh-keygen -A

if [ "$#" -gt 0 ]; then
  exec "$@"
fi

exec /usr/sbin/sshd -D -e
