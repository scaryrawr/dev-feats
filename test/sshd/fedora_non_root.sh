#!/bin/bash

set -e

source dev-container-features-test-lib

check "running on Fedora" bash -c '. /etc/os-release && [ "$ID" = fedora ]'
check "runs as remote user" test "$(id -un)" = vscode
check "default checks pass as remote user" bash ./test.sh

reportResults
