#!/bin/bash
set -e

source dev-container-features-test-lib

check "running on RHEL" bash -c '. /etc/os-release && [ "$ID" = rhel ]'
check "rex is installed" rex version
source ./ssh_access.sh

reportResults
