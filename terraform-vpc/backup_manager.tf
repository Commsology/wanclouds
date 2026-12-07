# =============================================================================
# Linux Backup Manager VSI
# =============================================================================

resource "ibm_is_instance" "linux_backup_manager" {
  count = var.deploy_linux_backup_manager ? 1 : 0

  name           = "${var.project_prefix}-linux-backup-manager"
  vpc            = ibm_is_vpc.migration.id
  resource_group = data.ibm_resource_group.main.id
  zone           = var.zone
  profile        = var.vsi_profile
  image          = data.ibm_is_image.linux.id
  keys           = [ibm_is_ssh_key.migration.id]

  primary_network_interface {
    name            = "eth0"
    subnet          = ibm_is_subnet.migration.id
    security_groups = [ibm_is_security_group.backup_manager.id]
  }

  volumes = [ibm_is_volume.linux_backup_manager_data[0].id]

  user_data = templatefile("${path.module}/templates/linux_backup_manager_init.sh", {
    wanclouds_user_id            = var.wanclouds_user_id
    wanclouds_agent_download_url = var.wanclouds_agent_download_url
  })

  tags = ["wanclouds-poc", "migration", "backup-manager", "linux"]
}

# Linux Backup Manager Floating IP
resource "ibm_is_floating_ip" "linux_backup_manager" {
  count = var.deploy_linux_backup_manager && var.create_floating_ips ? 1 : 0

  name           = "${var.project_prefix}-linux-backup-manager-fip"
  resource_group = data.ibm_resource_group.main.id
  target         = ibm_is_instance.linux_backup_manager[0].primary_network_interface[0].id

  tags = ["wanclouds-poc", "migration", "backup-manager", "linux"]
}

# =============================================================================
# Windows Backup Manager VSI
# =============================================================================

resource "ibm_is_instance" "windows_backup_manager" {
  count = var.deploy_windows_backup_manager ? 1 : 0

  name           = "${var.project_prefix}-windows-backup-manager"
  vpc            = ibm_is_vpc.migration.id
  resource_group = data.ibm_resource_group.main.id
  zone           = var.zone
  profile        = var.vsi_profile
  image          = data.ibm_is_image.windows.id
  keys           = [ibm_is_ssh_key.migration.id]

  primary_network_interface {
    name            = "eth0"
    subnet          = ibm_is_subnet.migration.id
    security_groups = [ibm_is_security_group.backup_manager.id]
  }

  volumes = [ibm_is_volume.windows_backup_manager_data[0].id]

  user_data = templatefile("${path.module}/templates/windows_backup_manager_init.ps1", {
    wanclouds_user_id            = var.wanclouds_user_id
    wanclouds_agent_download_url = var.wanclouds_agent_download_url
    windows_admin_password       = var.windows_admin_password
    source_server_ips            = var.windows_source_server_ips
  })

  tags = ["wanclouds-poc", "migration", "backup-manager", "windows"]
}

# Windows Backup Manager Floating IP
resource "ibm_is_floating_ip" "windows_backup_manager" {
  count = var.deploy_windows_backup_manager && var.create_floating_ips ? 1 : 0

  name           = "${var.project_prefix}-windows-backup-manager-fip"
  resource_group = data.ibm_resource_group.main.id
  target         = ibm_is_instance.windows_backup_manager[0].primary_network_interface[0].id

  tags = ["wanclouds-poc", "migration", "backup-manager", "windows"]
}

# =============================================================================
# VMware Backup Manager VSI
# =============================================================================

resource "ibm_is_instance" "vmware_backup_manager" {
  count = var.deploy_vmware_backup_manager ? 1 : 0

  name           = "${var.project_prefix}-vmware-backup-manager"
  vpc            = ibm_is_vpc.migration.id
  resource_group = data.ibm_resource_group.main.id
  zone           = var.zone
  profile        = var.vsi_profile
  image          = data.ibm_is_image.linux.id
  keys           = [ibm_is_ssh_key.migration.id]

  primary_network_interface {
    name            = "eth0"
    subnet          = ibm_is_subnet.migration.id
    security_groups = [ibm_is_security_group.backup_manager.id]
  }

  volumes = [ibm_is_volume.vmware_backup_manager_data[0].id]

  user_data = templatefile("${path.module}/templates/vmware_backup_manager_init.sh", {
    wanclouds_user_id            = var.wanclouds_user_id
    wanclouds_agent_download_url = var.wanclouds_agent_download_url
    vcenter_hosts                = var.vcenter_hosts
  })

  tags = ["wanclouds-poc", "migration", "backup-manager", "vmware"]
}

# VMware Backup Manager Floating IP
resource "ibm_is_floating_ip" "vmware_backup_manager" {
  count = var.deploy_vmware_backup_manager && var.create_floating_ips ? 1 : 0

  name           = "${var.project_prefix}-vmware-backup-manager-fip"
  resource_group = data.ibm_resource_group.main.id
  target         = ibm_is_instance.vmware_backup_manager[0].primary_network_interface[0].id

  tags = ["wanclouds-poc", "migration", "backup-manager", "vmware"]
}
