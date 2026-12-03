#!/bin/bash
set -e

source dev-container-features-test-lib

check "rex is installed on musl" rex version
check "personal server starts without systemd" env REX_AUTOSTART=0 rex ls

reportResults
