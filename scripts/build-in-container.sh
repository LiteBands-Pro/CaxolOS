#!/usr/bin/env bash
# Task 8: build the ISO in a privileged Arch container (Ubuntu, Fedora, WSL2, CI...).
# Needs docker, or podman run as root. ISO lands in ./out (override: CAXOLOS_OUT=/path).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
OUT=${CAXOLOS_OUT:-$ROOT/out}
IMAGE=${CAXOLOS_IMAGE:-docker.io/library/archlinux:latest}
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd -P)
for d in "$ROOT" "$OUT"; do
  if [[ "$d" =~ ^/mnt/[a-zA-Z](/|$) ]]; then
    echo "ERROR: $d is on a Windows drive. Copy the project into the WSL home (~/caxolos)."; exit 1
  fi
done
ENGINE=${ENGINE:-}
if [ -z "$ENGINE" ]; then
  if command -v docker >/dev/null; then ENGINE=docker
  elif command -v podman >/dev/null; then ENGINE=podman
  else echo "ERROR: install docker or podman"; exit 1; fi
fi
if [ "$ENGINE" = podman ] && [ "$EUID" -ne 0 ]; then
  echo "ERROR: mkarchiso needs rootful podman: sudo bash scripts/build-in-container.sh"; exit 1
fi

# Sources are mounted read-only and copied in; all heavy work stays on a Linux volume.
"$ENGINE" run --rm --privileged \
  -v "$ROOT":/src:ro -v "$OUT":/out -v /var/tmp \
  -e HOST_UID="${SUDO_UID:-$(id -u)}" -e HOST_GID="${SUDO_GID:-$(id -g)}" \
  "$IMAGE" bash -euc '
    pacman -Syu --noconfirm --needed archiso base-devel git
    mkdir /var/tmp/src
    cp -a /src/scripts /src/packages.d /src/overlay /src/live /var/tmp/src/
    CAXOLOS_OUT=/out bash /var/tmp/src/scripts/build-iso.sh
    chown "$HOST_UID:$HOST_GID" /out/*.iso /out/*.iso.sha256 /out/aur-commits.txt
  '
