#!/bin/bash

set -e

source dev-container-features-test-lib

check "sshd_config sets GatewayPorts clientspecified" grep -x "GatewayPorts clientspecified" /etc/ssh/sshd_config
check "sshd uses GatewayPorts clientspecified" bash -c '/usr/sbin/sshd -T | grep -ix "gatewayports clientspecified"'

reportResults
