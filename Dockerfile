# syntax=docker/dockerfile:1.7

FROM docker:27-cli AS docker-cli

FROM ubuntu:24.04

ARG USERNAME=osworld
ARG USER_UID=1000
ARG USER_GID=1000

ENV DEBIAN_FRONTEND=noninteractive \
    DOCKER_HOST=tcp://127.0.0.1:2375 \
    USER=${USERNAME} \
    HOME=/home/${USERNAME}

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash \
    build-essential \
    ca-certificates \
    coreutils \
    curl \
    git \
    gnupg \
    iproute2 \
    jq \
    less \
    nano \
    openssh-server \
    ovmf \
    procps \
    python3 \
    python3-dev \
    python3-pip \
    python3-venv \
    qemu-system-x86 \
    qemu-utils \
    rsync \
    sudo \
    unzip \
    vim-tiny \
    wget \
    xz-utils \
    && rm -rf /var/lib/apt/lists/*

COPY --from=docker-cli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=docker-cli /usr/local/libexec/docker/cli-plugins /usr/local/libexec/docker/cli-plugins

RUN set -eux; \
    existing_user="$(getent passwd "${USER_UID}" | cut -d: -f1 || true)"; \
    if [ -n "${existing_user}" ] && [ "${existing_user}" != "${USERNAME}" ]; then \
      userdel --remove "${existing_user}" 2>/dev/null || userdel "${existing_user}"; \
    fi; \
    existing_group="$(getent group "${USER_GID}" | cut -d: -f1 || true)"; \
    if [ -n "${existing_group}" ] && [ "${existing_group}" != "${USERNAME}" ]; then \
      groupdel "${existing_group}"; \
    fi; \
    if getent group "${USERNAME}" >/dev/null; then \
      groupmod --gid "${USER_GID}" "${USERNAME}"; \
    else \
      groupadd --gid "${USER_GID}" "${USERNAME}"; \
    fi; \
    if getent passwd "${USERNAME}" >/dev/null; then \
      usermod --uid "${USER_UID}" --gid "${USER_GID}" --home "/home/${USERNAME}" --shell /bin/bash "${USERNAME}"; \
    else \
      useradd --uid "${USER_UID}" --gid "${USER_GID}" --groups sudo --create-home --shell /bin/bash "${USERNAME}"; \
    fi; \
    echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}"; \
    chmod 0440 "/etc/sudoers.d/${USERNAME}"; \
    mkdir -p /run/sshd /tmp/ssh "/home/${USERNAME}/work"; \
    chmod 0755 /run/sshd; \
    sed -ri 's/^#?PasswordAuthentication .*/PasswordAuthentication no/' /etc/ssh/sshd_config; \
    sed -ri 's/^#?PermitRootLogin .*/PermitRootLogin no/' /etc/ssh/sshd_config; \
    sed -ri 's/^#?PubkeyAuthentication .*/PubkeyAuthentication yes/' /etc/ssh/sshd_config; \
    printf '\nAllowUsers %s\n' "${USERNAME}" >> /etc/ssh/sshd_config; \
    printf '%s\n' 'export DOCKER_HOST="${DOCKER_HOST:-tcp://127.0.0.1:2375}"' > /etc/profile.d/docker-host.sh; \
    chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}"

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 0755 /usr/local/bin/entrypoint.sh

WORKDIR /home/${USERNAME}/work

EXPOSE 22

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
