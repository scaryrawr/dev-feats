#!/bin/bash

set -e

source dev-container-features-test-lib

check "running on RHEL 8" bash -c '. /etc/os-release && [ "$ID" = rhel ] && [ "${VERSION_ID%%.*}" = 8 ]'
check "default checks pass" bash ./test.sh

reportResults
