#!/bin/bash
# =============================================================================
# VMware Migrator Initialization Script
# Wanclouds VPC+ Migration Infrastructure
# =============================================================================

LOG_FILE="/var/log/wanclouds-init.log"
exec > >(tee -a $LOG_FILE) 2>&1

echo "$(date '+%Y-%m-%d %H:%M:%S') - Starting VMware Migrator initialization..."

# -----------------------------------------------------------------------------
# System Updates
# -----------------------------------------------------------------------------
apt-get update -y
apt-get install -y curl wget jq parted unzip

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
    ssh-keygen -t rsa -b 4096 -f /root/.ssh/id_rsa -N "" -C "wanclouds-vmware-migrator"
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
# Install OVFTool (required by vmware-migrator)
# Using zip version to avoid interactive EULA prompt from .bundle installer
# -----------------------------------------------------------------------------
cd /root

echo "Downloading OVFTool..."
wget "https://github.com/rgl/ovftool-binaries/raw/main/archive/VMware-ovftool-4.6.3-24031167-lin.x86_64.zip" -O ovftool.zip || \
    echo "WARNING: Failed to download OVFTool"

if [ -f ovftool.zip ]; then
    unzip -o ovftool.zip -d /usr/lib/
    ln -sf /usr/lib/ovftool/ovftool /usr/local/bin/ovftool
    chmod +x /usr/local/bin/ovftool
    echo "OVFTool installed: $(ovftool --version 2>/dev/null || echo 'version check failed')"
else
    echo "WARNING: OVFTool zip not found"
fi

# -----------------------------------------------------------------------------
# Download and Run VMware Migrator Binary (per Wanclouds docs)
# -----------------------------------------------------------------------------
wget "${wanclouds_agent_download_url}/vmware-migrator" -O vmware-migrator || \
    wget "https://agents.wanclouds.net/vpc-stage/vmware/vmware-migrator" -O vmware-migrator || \
    echo "WARNING: Failed to download vmware-migrator binary"

chmod +x vmware-migrator

echo "Starting vmware-migrator..."
nohup sudo USER_ID=${wanclouds_user_id} ./vmware-migrator > /var/log/vmware-migrator.log 2>&1 &

echo "$(date '+%Y-%m-%d %H:%M:%S') - VMware Migrator initialization complete"
