#!/bin/bash
set -e

source dev-container-features-test-lib

check "runs as remote user" test "$(id -un)" = vscode
check "remote user owns the running server" env REX_AUTOSTART=0 rex ls
check "startup is idempotent as remote user" rex server start

reportResults
