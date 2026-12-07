#!/bin/bash
# =============================================================================
# VMware Backup Manager Initialization Script
# Wanclouds VPC+ Migration Infrastructure
# =============================================================================

LOG_FILE="/var/log/wanclouds-init.log"
exec > >(tee -a $LOG_FILE) 2>&1

echo "$(date '+%Y-%m-%d %H:%M:%S') - Starting VMware Backup Manager initialization..."

# -----------------------------------------------------------------------------
# System Updates
# -----------------------------------------------------------------------------
apt-get update -y
apt-get install -y curl wget jq parted

# -----------------------------------------------------------------------------
# Format and Mount Data Volume
# -----------------------------------------------------------------------------
DATA_MOUNT="/data"
DATA_DEVICE=""

for disk in /dev/vdb /dev/vdc /dev/vdd /dev/vde; do
    if [ -b "$disk" ]; then
        SIZE_GB=$(lsblk -b -dn -o SIZE "$disk" 2>/dev/null | awk '{printf "%d", $1/1073741824}')
        echo "Found device $disk with size $${SIZE_GB}GB"
        if [ "$SIZE_GB" -ge 100 ]; then
            DATA_DEVICE="$disk"
            echo "Selected $DATA_DEVICE as data volume ($${SIZE_GB}GB)"
            break
        fi
    fi
done

if [ -n "$DATA_DEVICE" ]; then
    if ! blkid "$DATA_DEVICE" | grep -q "ext4"; then
        echo "Formatting $DATA_DEVICE..."
        mkfs.ext4 -F "$DATA_DEVICE"
    fi
    mkdir -p "$DATA_MOUNT"
    if ! grep -q "$DATA_MOUNT" /etc/fstab; then
        echo "$DATA_DEVICE $DATA_MOUNT ext4 defaults,nofail 0 2" >> /etc/fstab
    fi
    mount -a
    echo "Data volume mounted at $DATA_MOUNT"
else
    echo "WARNING: No suitable data volume found"
    mkdir -p "$DATA_MOUNT"
fi

# -----------------------------------------------------------------------------
# Generate SSH Key
# -----------------------------------------------------------------------------
if [ ! -f /root/.ssh/id_rsa ]; then
    ssh-keygen -t rsa -b 4096 -f /root/.ssh/id_rsa -N "" -C "wanclouds-vmware-backup-manager"
fi

# -----------------------------------------------------------------------------
# Configure /etc/hosts for vCenter
# -----------------------------------------------------------------------------
%{ for ip, hostname in vcenter_hosts ~}
if ! grep -q "${hostname}" /etc/hosts; then
    echo "${ip} ${hostname}" >> /etc/hosts
fi
%{ endfor ~}

# -----------------------------------------------------------------------------
# Create Agent Environment Variables
# -----------------------------------------------------------------------------
cat > /etc/agent_env_vars << EOF
NAME=wanclouds-backup-manager-linux
USER_ID=${wanclouds_user_id}
EOF

echo "Created /etc/agent_env_vars"

# -----------------------------------------------------------------------------
# Download and Run Prerequisite Setup (per Wanclouds VMware docs)
# This is the only script needed for VMware backup manager setup
# -----------------------------------------------------------------------------
cd /root

wget "${wanclouds_agent_download_url}/backup-manager-prerequisite-setup.sh" -O backup-manager-prerequisite-setup.sh || \
    wget "https://agents.wanclouds.net/vpc-stage/backup-manager/backup-manager-prerequisite-setup.sh" -O backup-manager-prerequisite-setup.sh

chmod +x backup-manager-prerequisite-setup.sh

echo "Running VMware prerequisite setup..."
./backup-manager-prerequisite-setup.sh || echo "WARNING: prerequisite setup exited with code $?"

# -----------------------------------------------------------------------------
# Download and Run Backup Manager Script (installs the agent)
# -----------------------------------------------------------------------------
wget "${wanclouds_agent_download_url}/backup-manager-linux-script.sh" -O backup-manager-linux-script.sh || \
    wget "https://agents.wanclouds.net/vpc-stage/backup-manager/backup-manager-linux-script.sh" -O backup-manager-linux-script.sh

chmod +xrw backup-manager-linux-script.sh

echo "Running backup manager script..."
./backup-manager-linux-script.sh || echo "WARNING: backup-manager-linux-script.sh exited with code $?"

echo "$(date '+%Y-%m-%d %H:%M:%S') - VMware Backup Manager initialization complete"
echo "Check agent status: systemctl status agent"
echo "View logs: journalctl -fu agent"
