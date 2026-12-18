#!/bin/bash

set -e

source dev-container-features-test-lib

sudoIf() {
    if [ "$(id -u)" -ne 0 ]; then
        sudo "$@"
    else
        "$@"
    fi
}

sshd_option() {
    sudoIf /usr/sbin/sshd -T | awk -v key="$1" 'tolower($1) == key { print tolower($2) }'
}

key_dir="$(mktemp -d)"
trap 'rm -rf "$key_dir"' EXIT
ssh-keygen -q -t ed25519 -N '' -f "$key_dir/id_ed25519"
mkdir -p ~/.ssh
chmod 700 ~/.ssh
cat "$key_dir/id_ed25519.pub" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
echo 'DEV_FEATS_SSHD_TEST=from-etc-environment' | sudoIf tee -a /etc/environment > /dev/null

ssh_run() {
    ssh -p 2222 -i "$key_dir/id_ed25519" -o BatchMode=yes -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "$(id -un)@127.0.0.1" "$@"
}

wait_for_sshd() {
    for _ in $(seq 1 10); do
        if ssh_run true 2> /dev/null; then
            return 0
        fi
        sleep 1
    done
    ssh_run true
}

restart_with_stale_pid() {
    sudoIf kill "$(cat /var/run/sshd.pid)"
    sleep 1
    echo "$$" | sudoIf tee /var/run/sshd.pid > /dev/null
    sudoIf /usr/local/share/ssh-init.sh true
    wait_for_sshd
}

wait_for_sshd || true

check "ssh-init.sh is installed" test -x /usr/local/share/ssh-init.sh
check "sshd log exists" test -f /tmp/sshd.log
check "sshd log mentions sshd" grep -q sshd /tmp/sshd.log
check "sshd listens on port 2222" sudoIf lsof -nP -iTCP:2222 -sTCP:LISTEN
check "sshd uses port 2222" test "$(sshd_option port)" = 2222
check "sshd uses PAM" test "$(sshd_option usepam)" = yes
check "sshd permits root login" test "$(sshd_option permitrootlogin)" = yes
check "sshd uses default GatewayPorts" test "$(sshd_option gatewayports)" = no
if [ "$(id -u)" -ne 0 ]; then
    check "user is in the ssh group" bash -c 'id -nG | tr " " "\n" | grep -qx ssh'
fi
check "ssh login works" test "$(ssh_run id -un)" = "$(id -un)"
check "ssh login applies /etc/environment" test "$(ssh_run printenv DEV_FEATS_SSHD_TEST)" = from-etc-environment
check "ssh-init.sh can run again" sudoIf /usr/local/share/ssh-init.sh true
check "ssh login works after rerunning ssh-init.sh" ssh_run true
check "ssh-init.sh restarts sshd with a stale pid file" restart_with_stale_pid

reportResults
