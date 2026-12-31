# =============================================================================
# VMware Migrator VSI
# =============================================================================

resource "ibm_is_instance" "vmware_migrator" {
  count = var.deploy_vmware_migrator ? 1 : 0

  name           = "${var.project_prefix}-vmware-migrator"
  vpc            = ibm_is_vpc.migration.id
  resource_group = data.ibm_resource_group.main.id
  zone           = var.zone
  profile        = var.vsi_profile
  image          = data.ibm_is_image.linux.id
  keys           = [ibm_is_ssh_key.migration.id]

  primary_network_interface {
    name            = "eth0"
    subnet          = ibm_is_subnet.migration.id
    security_groups = [ibm_is_security_group.vmware_migrator.id]
  }

  volumes = [ibm_is_volume.vmware_migrator_data[0].id]

  user_data = templatefile("${path.module}/templates/vmware_migrator_init.sh", {
    wanclouds_user_id = var.wanclouds_user_id
    # The variable names the backup-manager folder; the migrator is in the
    # vmware folder beside it.
    wanclouds_agent_download_url = replace(var.wanclouds_agent_download_url, "/\\/backup-manager\\/?$/", "/vmware")
    vcenter_hosts                = var.vcenter_hosts
  })

  tags = ["wanclouds-poc", "migration", "vmware-migrator"]
}

# VMware Migrator Floating IP
resource "ibm_is_floating_ip" "vmware_migrator" {
  count = var.deploy_vmware_migrator && var.create_floating_ips ? 1 : 0

  name           = "${var.project_prefix}-vmware-migrator-fip"
  resource_group = data.ibm_resource_group.main.id
  target         = ibm_is_instance.vmware_migrator[0].primary_network_interface[0].id

  tags = ["wanclouds-poc", "migration", "vmware-migrator"]
}
