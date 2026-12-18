#!/bin/bash

set -e

source dev-container-features-test-lib

check "running on RHEL 9" bash -c '. /etc/os-release && [ "$ID" = rhel ] && [ "${VERSION_ID%%.*}" = 9 ]'
check "default checks pass" bash ./test.sh

reportResults
