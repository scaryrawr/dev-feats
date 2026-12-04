#!/bin/bash
set -e

source dev-container-features-test-lib

check "rex is installed on musl" rex version
check "personal server starts without systemd" env REX_AUTOSTART=0 rex ls

secrets=/workspaces/.codespaces/shared/.env-secrets
if [[ -e "$secrets" ]]; then
    printf 'Refusing to overwrite an existing Codespaces environment file.\n' >&2
    exit 1
fi
trap 'rm -f "$secrets"' EXIT
mkdir -p /workspaces/.codespaces/shared
{
    printf 'REX_TEST_ALPINE_VALUE='
    printf 'alpine managed value' | base64 | tr -d '\n'
    printf '\n'
} > "$secrets"

check "Zsh leaves non-Rex shells unchanged on Alpine" \
    env -u REX_BLOCK -u REX_TEST_ALPINE_VALUE zsh -c 'test -z "${REX_TEST_ALPINE_VALUE+x}"'
check "Zsh loads managed credentials on Alpine" \
    env REX_BLOCK=block:test REX_TEST_ALPINE_VALUE=stale zsh -c 'test "$REX_TEST_ALPINE_VALUE" = "alpine managed value"'

reportResults
