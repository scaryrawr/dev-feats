#!/bin/bash

set -e

source dev-container-features-test-lib

check "sshd_config sets GatewayPorts no" grep -x "GatewayPorts no" /etc/ssh/sshd_config
check "sshd uses GatewayPorts no" bash -c '/usr/sbin/sshd -T | grep -ix "gatewayports no"'

reportResults
