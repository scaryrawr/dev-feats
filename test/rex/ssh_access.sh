# shellcheck shell=bash
# Shared checks for scenarios that pair Rex with an SSH server feature.

key_dir="$(mktemp -d)"
trap 'rm -rf "$key_dir"' EXIT
ssh-keygen -q -t ed25519 -N '' -f "$key_dir/id_ed25519"
mkdir -p ~/.ssh
chmod 700 ~/.ssh
cat "$key_dir/id_ed25519.pub" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys

ssh_run() {
    ssh -p 2222 -i "$key_dir/id_ed25519" -o BatchMode=yes -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR "$(id -un)@127.0.0.1" "$@"
}

for _ in $(seq 1 10); do
    ssh_run true 2> /dev/null && break
    sleep 1
done

check "SSH login works" ssh_run true
check "Rex server is reachable over SSH" ssh_run env REX_AUTOSTART=0 rex ls
