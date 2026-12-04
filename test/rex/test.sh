#!/bin/bash
set -e

source dev-container-features-test-lib

check "SSH server is installed as a dependency" test -x /usr/sbin/sshd
check "SSH server is running" /etc/init.d/ssh status
check "rex is installed" rex version
check "personal server started by lifecycle hook" env REX_AUTOSTART=0 rex ls
check "startup is idempotent" rex server start
check "server remains accessible" env REX_AUTOSTART=0 rex ls

reportResults
