# OSWorld SSH Image

This image gives each student an SSH login named `osworld` with:

- OpenSSH server configured for key-only login
- passwordless `sudo` for the `osworld` user
- Docker CLI, Buildx, and Compose from the official Docker CLI image
- QEMU/KVM tooling for OSWorld-style VM workloads
- runtime group repair for mounted `/dev/kvm` and `/var/run/docker.sock`

The image expects Docker execution to be provided by the pod, usually with a `docker:dind` sidecar listening only on `127.0.0.1:2375`, or by mounting a Docker socket and setting `DOCKER_HOST=unix:///var/run/docker.sock`.

## Build locally

```bash
scripts/build-image.sh
scripts/smoke-test.sh
```

Override the image tag if needed:

```bash
IMAGE=ghcr.io/OWNER/REPO:dev scripts/build-image.sh
```

## Try SSH locally

```bash
scripts/run-local-ssh.sh
ssh -p 2222 osworld@127.0.0.1
```

The local helper mounts your Docker socket so `docker ps` works inside the SSH session. If `/dev/kvm` exists on the host, it is passed through too.

## Kubernetes notes

Create the authorized key secret:

```bash
kubectl create secret generic osworld-ssh-authorized-keys \
  --from-file=authorized_keys="${HOME}/.ssh/id_rsa.pub"
```

Then adapt `examples/osworld-pod.yaml` with your image name and cluster policy. The example uses a pod-local DinD sidecar and mounts `/dev/kvm` into both containers. Your nodes must expose `/dev/kvm`, and the namespace must allow privileged containers or an equivalent device-plugin setup.

Do not expose the Docker TCP port outside the pod. It is intentionally bound to `127.0.0.1` because unauthenticated Docker API access is root-equivalent inside the pod.

## Published image

The GitHub Actions workflow publishes to:

```text
ghcr.io/<owner>/<repo>
```

It builds on pull requests and pushes `latest`, branch, tag, and SHA tags for `main` and `v*` tags.
