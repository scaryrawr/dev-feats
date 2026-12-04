#!/bin/bash
set -e

source dev-container-features-test-lib

secrets=/workspaces/.codespaces/shared/.env-secrets
if [[ -e "$secrets" ]]; then
    printf 'Refusing to overwrite an existing Codespaces environment file.\n' >&2
    exit 1
fi
workdir=$(mktemp -d /tmp/rex-codespaces-test.XXXXXXXX)
trace="$workdir/trace"
trap 'sudo rm -f "$secrets"; rm -rf "$workdir"' EXIT
sudo mkdir -p /workspaces/.codespaces/shared

write_secrets() {
    {
        printf 'GITHUB_TOKEN='
        printf '%s' "$1" | base64 | tr -d '\n'
        printf '\nGITHUB_CODESPACE_TOKEN='
        printf 'not-a-real-codespace-token' | base64 | tr -d '\n'
        printf '\nREX_TEST_VALUE='
        printf '%s' "a=b \$literal" | base64 | tr -d '\n'
        printf '\nREX_TEST_MULTILINE='
        printf 'first\nsecond' | base64 | tr -d '\n'
        printf '\nREX_TEST_TRAILING_NEWLINES='
        printf 'first\nsecond\n\n' | base64 | tr -d '\n'
        printf '\nREX_TEST_EMPTY=\nREX_TEST_INVALID=%s\ninvalid-key=aWdub3JlZA==\nno-equals-sign\nREX_TEST_END=' 'cGFydGlhbA==%%%'
        printf 'last line' | base64 | tr -d '\n'
    } | sudo tee "$secrets" >/dev/null
}

write_secrets not-a-real-token
export REX_TEST_EXPECTED_LITERAL="a=b \$literal"
export REX_TEST_EXPECTED_MULTILINE=$'first\nsecond'
export REX_TEST_EXPECTED_TRAILING_NEWLINES=$'first\nsecond\n\n'

check "server runs as the remote user" env REX_AUTOSTART=0 rex ls
for shell in bash zsh; do
    check "$shell leaves non-Rex shells unchanged" \
        env -u REX_BLOCK -u SSH_CONNECTION -u GITHUB_TOKEN "$shell" -l <<'SH'
            test -z "${GITHUB_TOKEN+x}"
SH
    check "$shell loads fresh credentials and literal values" \
        env -u SSH_CONNECTION REX_BLOCK=block:test GITHUB_TOKEN=stale REX_TEST_INVALID=unchanged "$shell" -l <<'SH'
            test "$GITHUB_TOKEN" = not-a-real-token &&
            test "$GITHUB_CODESPACE_TOKEN" = not-a-real-codespace-token &&
            test "$REX_TEST_VALUE" = "$REX_TEST_EXPECTED_LITERAL" &&
            test "$REX_TEST_MULTILINE" = "$REX_TEST_EXPECTED_MULTILINE" &&
            test "$REX_TEST_TRAILING_NEWLINES" = "$REX_TEST_EXPECTED_TRAILING_NEWLINES" &&
            test "${REX_TEST_EMPTY+x}" = x && test -z "$REX_TEST_EMPTY" &&
            test "$REX_TEST_INVALID" = unchanged &&
            test "$REX_TEST_END" = "last line"
SH
    env -u SSH_CONNECTION REX_BLOCK=block:test "$shell" -xlc '
        case "$-" in *x*) exit 0 ;; *) exit 1 ;; esac
    ' 2> "$trace"
    check "$shell does not trace credentials" \
        bash -c '! grep -Fq "not-a-real-" "$1"' _ "$trace"
done

check "Fish leaves non-Rex shells unchanged" \
    env -u REX_BLOCK -u SSH_CONNECTION -u GITHUB_TOKEN fish -c 'not set -q GITHUB_TOKEN'

fish_environment() {
    env -u SSH_CONNECTION REX_BLOCK=block:test GITHUB_TOKEN=stale REX_TEST_INVALID=unchanged fish <<'FISH'
test "$GITHUB_TOKEN" = not-a-real-token; or exit 1
test "$GITHUB_CODESPACE_TOKEN" = not-a-real-codespace-token; or exit 1
test "$REX_TEST_VALUE" = "$REX_TEST_EXPECTED_LITERAL"; or exit 1
test "$REX_TEST_MULTILINE" = "$REX_TEST_EXPECTED_MULTILINE"; or exit 1
test "$REX_TEST_TRAILING_NEWLINES" = "$REX_TEST_EXPECTED_TRAILING_NEWLINES"; or exit 1
test "$REX_TEST_INVALID" = unchanged; or exit 1
test "$REX_TEST_END" = 'last line'; or exit 1
set -q REX_TEST_EMPTY; and test -z "$REX_TEST_EMPTY"
FISH
}
check "Fish loads fresh credentials and literal values" fish_environment

fish_tracing() {
    env -u SSH_CONNECTION REX_BLOCK=block:test fish 2> "$trace" <<'FISH' || return
set -g fish_trace 1
source /etc/fish/conf.d/rex-codespaces.fish
test "$fish_trace" = 1
FISH
    ! grep -Fq 'not-a-real-' "$trace"
}
check "Fish restores tracing without exposing credentials" fish_tracing

mkdir -p "$workdir/zsh" "$workdir/xdg"
check "Zsh loads credentials with custom ZDOTDIR" \
    env -u SSH_CONNECTION REX_BLOCK=block:test ZDOTDIR="$workdir/zsh" zsh -l <<'SH'
test "$GITHUB_TOKEN" = not-a-real-token
SH
check "Fish loads credentials with custom XDG_CONFIG_HOME" \
    env -u SSH_CONNECTION REX_BLOCK=block:test XDG_CONFIG_HOME="$workdir/xdg" fish <<'FISH'
test "$GITHUB_TOKEN" = not-a-real-token
FISH

{
    printf '\nPATH='
    printf '%s' '/rex-test-bin:/usr/bin' | base64 | tr -d '\n'
    printf '\n'
} | sudo tee -a "$secrets" >/dev/null
fish_path() {
    env -u SSH_CONNECTION REX_BLOCK=block:test fish --no-config <<'FISH'
set -gx PATH /usr/bin /bin
source /etc/fish/conf.d/rex-codespaces.fish
test "$PATH[1]" = /usr/bin; or exit 1
test "$PATH[2]" = /bin; or exit 1
test "$PATH[3]" = /rex-test-bin; or exit 1
test (count $PATH) -eq 3
FISH
}
check "Fish preserves existing PATH entries without duplicates" fish_path

write_secrets refreshed-fake-token
for shell in bash zsh fish; do
    check "$shell rereads current credentials" \
        env -u SSH_CONNECTION REX_BLOCK=block:test "$shell" -l <<'SH'
            test "$GITHUB_TOKEN" = refreshed-fake-token
SH
done

sudo rm "$secrets"
for shell in bash zsh fish; do
    check "$shell works without a Codespaces environment file" \
        env -u SSH_CONNECTION -u GITHUB_TOKEN REX_BLOCK=block:test "$shell" -l <<'SH'
            test -z "$GITHUB_TOKEN"
SH
done

reportResults
