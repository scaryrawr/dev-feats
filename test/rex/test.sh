#!/bin/bash
set -e

source dev-container-features-test-lib

check "rex is installed" rex version
check "personal server started by lifecycle hook" env REX_AUTOSTART=0 rex ls
check "startup is idempotent" rex server start
check "server remains accessible" env REX_AUTOSTART=0 rex ls

reportResults
