#!/usr/bin/env bash
#-------------------------------------------------------------------------------------------------------------
# Copyright (c) Microsoft Corporation. All rights reserved.
# Licensed under the MIT License. See https://go.microsoft.com/fwlink/?linkid=2090316 for license information.
#-------------------------------------------------------------------------------------------------------------
#
# Based on https://github.com/devcontainers/features/tree/main/src/sshd, with added
# support for Fedora and RHEL-based distributions.
#
# Note: You can change your user's password with "sudo passwd $(whoami)" (or just "passwd" if running as root).

SSHD_PORT="${SSHD_PORT:-"2222"}"
USERNAME="${USERNAME:-"${_REMOTE_USER:-"automatic"}"}"
START_SSHD="${START_SSHD:-"false"}"
NEW_PASSWORD="${NEW_PASSWORD:-"skip"}"
GATEWAY_PORTS="${GATEWAYPORTS:-"no"}"

set -e

if [ "$(id -u)" -ne 0 ]; then
    echo -e 'Script must be run as root. Use sudo, su, or add "USER root" to your Dockerfile before running this script.'
    exit 1
fi

if type apt-get > /dev/null 2>&1; then
    ADJUSTED_ID="debian"
else
    OS_ID="$(. /etc/os-release && echo "${ID}")"
    OS_ID_LIKE="$(. /etc/os-release && echo "${ID_LIKE}")"
    case " ${OS_ID} ${OS_ID_LIKE} " in
        *" fedora "* | *" rhel "*)
            ADJUSTED_ID="rhel"
            if type dnf > /dev/null 2>&1; then
                PKG_MGR_CMD="dnf"
            elif type microdnf > /dev/null 2>&1; then
                PKG_MGR_CMD="microdnf"
            else
                echo "Unable to find dnf or microdnf, which are required on '${OS_ID}'."
                exit 1
            fi
            ;;
        *)
            echo "Linux distro '${OS_ID}' is not supported. This feature supports Debian/Ubuntu and Fedora/RHEL-based distributions."
            exit 1
            ;;
    esac
fi

# Clean up
if [ "${ADJUSTED_ID}" = "debian" ]; then
    rm -rf /var/lib/apt/lists/*
fi

# Determine the appropriate non-root user
if [ "${USERNAME}" = "auto" ] || [ "${USERNAME}" = "automatic" ]; then
    USERNAME=""
    POSSIBLE_USERS=("vscode" "node" "codespace" "$(awk -v val=1000 -F ":" '$3==val{print $1}' /etc/passwd)")
    for CURRENT_USER in "${POSSIBLE_USERS[@]}"; do
        if id -u ${CURRENT_USER} > /dev/null 2>&1; then
            USERNAME=${CURRENT_USER}
            break
        fi
    done
    if [ "${USERNAME}" = "" ]; then
        USERNAME=root
    fi
elif [ "${USERNAME}" = "none" ] || ! id -u ${USERNAME} > /dev/null 2>&1; then
    USERNAME=root
fi

apt_get_update()
{
    if [ "$(find /var/lib/apt/lists/* | wc -l)" = "0" ]; then
        echo "Running apt-get update..."
        apt-get update -y
    fi
}

# Checks if packages are installed and installs them if not
check_packages() {
    if [ "${ADJUSTED_ID}" = "debian" ]; then
        if ! dpkg -s "$@" > /dev/null 2>&1; then
            apt_get_update
            apt-get -y install --no-install-recommends "$@"
        fi
    elif ! rpm -q "$@" > /dev/null 2>&1; then
        ${PKG_MGR_CMD} -y install --setopt=install_weak_deps=0 "$@"
    fi
}

if [ "${ADJUSTED_ID}" = "debian" ]; then
    # Ensure apt is in non-interactive to avoid prompts
    export DEBIAN_FRONTEND=noninteractive

    # Install openssh-server openssh-client
    check_packages openssh-server openssh-client lsof
else
    # shadow-utils provides groupadd, usermod, and chpasswd on minimal images
    check_packages openssh-server openssh-clients lsof shadow-utils

    # Debian generates host keys when the package is installed; RHEL leaves this to a systemd unit
    ssh-keygen -A
fi

# Generate password if new password set to the word "random"
if [ "${NEW_PASSWORD}" = "random" ]; then
    NEW_PASSWORD="$(openssl rand -hex 16)"
    EMIT_PASSWORD="true"
elif [ "${NEW_PASSWORD}" != "skip" ]; then
    # If new password not set to skip, set it for the specified user
    echo "${USERNAME}:${NEW_PASSWORD}" | chpasswd
fi

if getent group ssh > /dev/null; then
  echo "'ssh' group already exists."
else
  echo "adding 'ssh' group, as it does not already exist."
  groupadd ssh
fi

# Add user to ssh group
if [ "${USERNAME}" != "root" ]; then
    usermod -aG ssh ${USERNAME}
fi

# Setup sshd
mkdir -p /var/run/sshd
sed -i 's/session\s*required\s*pam_loginuid\.so/session optional pam_loginuid.so/g' /etc/pam.d/sshd
sed -i 's/#*PermitRootLogin prohibit-password/PermitRootLogin yes/g' /etc/ssh/sshd_config
sed -i -E "s/#*\s*Port\s+.+/Port ${SSHD_PORT}/g" /etc/ssh/sshd_config
sed -i "s/#GatewayPorts no/GatewayPorts ${GATEWAY_PORTS}/g" /etc/ssh/sshd_config
# Need to UsePAM so /etc/environment is processed
sed -i -E "s/#?\s*UsePAM\s+.+/UsePAM yes/g" /etc/ssh/sshd_config

# Write out a scripts that can be referenced as an ENTRYPOINT to auto-start sshd and fix login environments
tee /usr/local/share/ssh-init.sh > /dev/null \
<< 'EOF'
#!/usr/bin/env bash
# This script is intended to be run as root with a container that runs as root (even if you connect with a different user)
# However, it supports running as a user other than root if passwordless sudo is configured for that same user.

set -e 

sudoIf()
{
    if [ "$(id -u)" -ne 0 ]; then
        sudo "$@"
    else
        "$@"
    fi
}

EOF
if [ "${ADJUSTED_ID}" = "debian" ]; then
tee -a /usr/local/share/ssh-init.sh > /dev/null \
<< 'EOF'

# ** Start SSH server **
sudoIf /etc/init.d/ssh start 2>&1 | sudoIf tee /tmp/sshd.log > /dev/null
EOF
else
tee -a /usr/local/share/ssh-init.sh > /dev/null \
<< 'EOF'

# ** Start SSH server **
# Fedora and RHEL only ship a systemd unit for sshd, so start the daemon directly.
startSshd()
{
    local pid
    pid="$(cat /var/run/sshd.pid 2>/dev/null || true)"
    if [ -n "${pid}" ] && [ "$(cat "/proc/${pid}/comm" 2>/dev/null)" = "sshd" ]; then
        echo "OpenSSH server is already running."
        return
    fi
    echo "Starting OpenSSH server: sshd"
    sudoIf ssh-keygen -A
    sudoIf /usr/sbin/sshd
}
startSshd 2>&1 | sudoIf tee /tmp/sshd.log > /dev/null
EOF
fi
tee -a /usr/local/share/ssh-init.sh > /dev/null \
<< 'EOF'

set +e
exec "$@"
EOF
chmod +x /usr/local/share/ssh-init.sh

# If we should start sshd now, do so
if [ "${START_SSHD}" = "true" ]; then
    /usr/local/share/ssh-init.sh
fi

# Output success details
echo -e "Done!\n\n- Port: ${SSHD_PORT}\n- User: ${USERNAME}"
if [ "${EMIT_PASSWORD}" = "true" ]; then
    echo "- Password: ${NEW_PASSWORD}"
fi

# Clean up
if [ "${ADJUSTED_ID}" = "debian" ]; then
    rm -rf /var/lib/apt/lists/*
else
    ${PKG_MGR_CMD} clean all
fi

echo -e "\nForward port ${SSHD_PORT} to your local machine and run:\n\n  ssh -p ${SSHD_PORT} -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o GlobalKnownHostsFile=/dev/null ${USERNAME}@localhost\n"
