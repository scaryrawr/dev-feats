#!/bin/bash

set -e

source dev-container-features-test-lib

check "running on RHEL with microdnf only" bash -c '. /etc/os-release && [ "$ID" = rhel ] && ! type dnf > /dev/null 2>&1'
check "default checks pass" bash ./test.sh

reportResults
