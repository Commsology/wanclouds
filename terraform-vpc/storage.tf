# =============================================================================
# Data Volumes for Migration Agents
# =============================================================================

# Linux Backup Manager Data Volume
resource "ibm_is_volume" "linux_backup_manager_data" {
  count = var.deploy_linux_backup_manager ? 1 : 0

  name           = "${var.project_prefix}-linux-bm-data"
  resource_group = data.ibm_resource_group.main.id
  profile        = "custom"
  zone           = var.zone
  iops           = var.data_volume_iops
  capacity       = var.data_volume_size

  tags = ["wanclouds-poc", "migration", "backup-manager", "linux"]
}

# Windows Backup Manager Data Volume
resource "ibm_is_volume" "windows_backup_manager_data" {
  count = var.deploy_windows_backup_manager ? 1 : 0

  name           = "${var.project_prefix}-windows-bm-data"
  resource_group = data.ibm_resource_group.main.id
  profile        = "custom"
  zone           = var.zone
  iops           = var.data_volume_iops
  capacity       = var.data_volume_size

  tags = ["wanclouds-poc", "migration", "backup-manager", "windows"]
}

# VMware Backup Manager Data Volume
resource "ibm_is_volume" "vmware_backup_manager_data" {
  count = var.deploy_vmware_backup_manager ? 1 : 0

  name           = "${var.project_prefix}-vmware-bm-data"
  resource_group = data.ibm_resource_group.main.id
  profile        = "custom"
  zone           = var.zone
  iops           = var.data_volume_iops
  capacity       = var.data_volume_size

  tags = ["wanclouds-poc", "migration", "backup-manager", "vmware"]
}

# VMware Migrator Data Volume
resource "ibm_is_volume" "vmware_migrator_data" {
  count = var.deploy_vmware_migrator ? 1 : 0

  name           = "${var.project_prefix}-vmware-migrator-data"
  resource_group = data.ibm_resource_group.main.id
  profile        = "custom"
  zone           = var.zone
  iops           = var.data_volume_iops
  capacity       = var.data_volume_size

  tags = ["wanclouds-poc", "migration", "vmware-migrator"]
}
