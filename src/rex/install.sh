#!/bin/sh
set -eu

REX_CHANNEL="${CHANNEL:-stable}"

case "$REX_CHANNEL" in
stable | preview | snapshot) ;;
*)
  echo "Error: Invalid Rex channel '$REX_CHANNEL'. Expected stable, preview, or snapshot." >&2
  exit 1
  ;;
esac

case "$(uname -m)" in
x86_64 | aarch64 | arm64) ;;
*)
  echo "Error: Rex requires an x86-64 or ARM64 Linux container." >&2
  exit 1
  ;;
esac

if [ "$(id -u)" -ne 0 ]; then
  echo "Error: This feature must be installed as root." >&2
  exit 1
fi

. /etc/os-release

case "$ID" in
debian | ubuntu)
  export DEBIAN_FRONTEND=noninteractive
  if ! dpkg -s curl ca-certificates tar gzip >/dev/null 2>&1; then
    apt-get update
    apt-get install -y --no-install-recommends curl ca-certificates tar gzip
  fi
  ;;
fedora | rhel)
  dnf install -y --setopt=install_weak_deps=False curl ca-certificates tar gzip
  ;;
alpine)
  apk add --no-cache curl ca-certificates tar gzip
  ;;
*)
  echo "Error: Unsupported distribution '$ID'. Use Debian, Ubuntu, Fedora, RHEL, or Alpine." >&2
  exit 1
  ;;
esac

installer="$(mktemp)"
trap 'rm -f "$installer"' EXIT
curl -fsSL https://pkgs.superlogical.com/rex/install.sh -o "$installer"
sh "$installer" --tarball --channel "$REX_CHANNEL"
