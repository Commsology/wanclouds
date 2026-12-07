# =============================================================================
# VPC
# =============================================================================

output "vpc_id" {
  description = "Migration VPC ID"
  value       = ibm_is_vpc.migration.id
}

output "vpc_crn" {
  description = "Migration VPC CRN"
  value       = ibm_is_vpc.migration.crn
}

output "subnet_id" {
  description = "Migration subnet ID"
  value       = ibm_is_subnet.migration.id
}

# =============================================================================
# Linux Backup Manager
# =============================================================================

output "linux_backup_manager_id" {
  description = "Linux Backup Manager VSI ID"
  value       = var.deploy_linux_backup_manager ? ibm_is_instance.linux_backup_manager[0].id : null
}

output "linux_backup_manager_private_ip" {
  description = "Linux Backup Manager private IP"
  value       = var.deploy_linux_backup_manager ? ibm_is_instance.linux_backup_manager[0].primary_network_interface[0].primary_ip[0].address : null
}

output "linux_backup_manager_floating_ip" {
  description = "Linux Backup Manager floating IP (for SSH access)"
  value       = var.deploy_linux_backup_manager && var.create_floating_ips ? ibm_is_floating_ip.linux_backup_manager[0].address : null
}

# =============================================================================
# Windows Backup Manager
# =============================================================================

output "windows_backup_manager_id" {
  description = "Windows Backup Manager VSI ID"
  value       = var.deploy_windows_backup_manager ? ibm_is_instance.windows_backup_manager[0].id : null
}

output "windows_backup_manager_private_ip" {
  description = "Windows Backup Manager private IP"
  value       = var.deploy_windows_backup_manager ? ibm_is_instance.windows_backup_manager[0].primary_network_interface[0].primary_ip[0].address : null
}

output "windows_backup_manager_floating_ip" {
  description = "Windows Backup Manager floating IP (for RDP access)"
  value       = var.deploy_windows_backup_manager && var.create_floating_ips ? ibm_is_floating_ip.windows_backup_manager[0].address : null
}

# =============================================================================
# VMware Backup Manager
# =============================================================================

output "vmware_backup_manager_id" {
  description = "VMware Backup Manager VSI ID"
  value       = var.deploy_vmware_backup_manager ? ibm_is_instance.vmware_backup_manager[0].id : null
}

output "vmware_backup_manager_private_ip" {
  description = "VMware Backup Manager private IP"
  value       = var.deploy_vmware_backup_manager ? ibm_is_instance.vmware_backup_manager[0].primary_network_interface[0].primary_ip[0].address : null
}

output "vmware_backup_manager_floating_ip" {
  description = "VMware Backup Manager floating IP (for SSH access)"
  value       = var.deploy_vmware_backup_manager && var.create_floating_ips ? ibm_is_floating_ip.vmware_backup_manager[0].address : null
}

# =============================================================================
# VMware Migrator
# =============================================================================

output "vmware_migrator_id" {
  description = "VMware Migrator VSI ID"
  value       = var.deploy_vmware_migrator ? ibm_is_instance.vmware_migrator[0].id : null
}

output "vmware_migrator_private_ip" {
  description = "VMware Migrator private IP"
  value       = var.deploy_vmware_migrator ? ibm_is_instance.vmware_migrator[0].primary_network_interface[0].primary_ip[0].address : null
}

output "vmware_migrator_floating_ip" {
  description = "VMware Migrator floating IP (for SSH access)"
  value       = var.deploy_vmware_migrator && var.create_floating_ips ? ibm_is_floating_ip.vmware_migrator[0].address : null
}

# =============================================================================
# Transit Gateway
# =============================================================================

output "transit_gateway_id" {
  description = "Transit Gateway ID"
  value       = var.enable_transit_gateway ? ibm_tg_gateway.migration[0].id : null
}

output "transit_gateway_crn" {
  description = "Transit Gateway CRN"
  value       = var.enable_transit_gateway ? ibm_tg_gateway.migration[0].crn : null
}

# =============================================================================
# Security Groups
# =============================================================================

output "security_group_ids" {
  description = "Security group IDs"
  value = {
    backup_manager  = ibm_is_security_group.backup_manager.id
    vmware_migrator = ibm_is_security_group.vmware_migrator.id
  }
}

# =============================================================================
# Storage Volumes
# =============================================================================

output "data_volume_ids" {
  description = "Data volume IDs"
  value = {
    linux_backup_manager   = var.deploy_linux_backup_manager ? ibm_is_volume.linux_backup_manager_data[0].id : null
    windows_backup_manager = var.deploy_windows_backup_manager ? ibm_is_volume.windows_backup_manager_data[0].id : null
    vmware_backup_manager  = var.deploy_vmware_backup_manager ? ibm_is_volume.vmware_backup_manager_data[0].id : null
    vmware_migrator        = var.deploy_vmware_migrator ? ibm_is_volume.vmware_migrator_data[0].id : null
  }
}

# =============================================================================
# SSH Connection Info
# =============================================================================

output "ssh_commands" {
  description = "SSH commands for accessing the VSIs (requires floating IPs)"
  value = var.create_floating_ips ? {
    linux_backup_manager  = var.deploy_linux_backup_manager ? "ssh root@${ibm_is_floating_ip.linux_backup_manager[0].address}" : null
    vmware_backup_manager = var.deploy_vmware_backup_manager ? "ssh root@${ibm_is_floating_ip.vmware_backup_manager[0].address}" : null
    vmware_migrator       = var.deploy_vmware_migrator ? "ssh root@${ibm_is_floating_ip.vmware_migrator[0].address}" : null
  } : null
}

output "rdp_info" {
  description = "RDP connection info for Windows Backup Manager (requires floating IPs)"
  value = var.deploy_windows_backup_manager && var.create_floating_ips ? {
    address  = ibm_is_floating_ip.windows_backup_manager[0].address
    port     = 3389
    username = "Administrator"
    note     = "Retrieve initial password from IBM Cloud console"
  } : null
}
