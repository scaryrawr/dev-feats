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
  packages=""
  for tool in curl tar gzip; do
    command -v "$tool" >/dev/null 2>&1 || packages="$packages $tool"
  done
  rpm -q ca-certificates >/dev/null 2>&1 || packages="$packages ca-certificates"
  if [ -n "$packages" ]; then
    package_manager=dnf
    command -v dnf >/dev/null 2>&1 || package_manager=microdnf
    # shellcheck disable=SC2086
    "$package_manager" install -y --setopt=install_weak_deps=0 $packages
  fi
  ;;
*)
  echo "Error: Unsupported distribution '$ID'. Use Debian, Ubuntu, Fedora, or RHEL." >&2
  exit 1
  ;;
esac

installer="$(mktemp)"
trap 'rm -f "$installer"' EXIT
curl -fsSL https://pkgs.superlogical.com/rex/install.sh -o "$installer"
sh "$installer" --tarball --channel "$REX_CHANNEL"

feature_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
mkdir -p /etc/profile.d /etc/fish/conf.d
cp "$feature_dir/codespaces-env.sh" /etc/profile.d/rex-codespaces.sh
cp "$feature_dir/codespaces-env.fish" /etc/fish/conf.d/rex-codespaces.fish
chmod 644 /etc/profile.d/rex-codespaces.sh /etc/fish/conf.d/rex-codespaces.fish

case "$ID" in
debian | ubuntu) zshenv=/etc/zsh/zshenv ;;
*) zshenv=/etc/zshenv ;;
esac
mkdir -p "$(dirname "$zshenv")"
if ! grep -Fxq '# Rex devcontainer: Codespaces environment for Rex terminals.' "$zshenv" 2>/dev/null; then
    cat >> "$zshenv" <<'ZSH'

# Rex devcontainer: Codespaces environment for Rex terminals.
if [ -r /etc/profile.d/rex-codespaces.sh ]; then
    . /etc/profile.d/rex-codespaces.sh
fi
ZSH
fi

if [ ! -x /usr/sbin/sshd ] && ! command -v sshd >/dev/null 2>&1; then
  cat >&2 <<'MSG'
Warning: No SSH server is installed. Rex works inside the container, but
connecting to it over SSH requires one. Add ghcr.io/scaryrawr/dev-feats/sshd:1
(Debian, Ubuntu, Fedora, RHEL) or ghcr.io/devcontainers/features/sshd:1
(Debian, Ubuntu) to your dev container features.
MSG
fi
