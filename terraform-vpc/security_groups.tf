# =============================================================================
# Backup Manager Security Group
# =============================================================================

resource "ibm_is_security_group" "backup_manager" {
  name           = "${var.project_prefix}-backup-manager-sg"
  vpc            = ibm_is_vpc.migration.id
  resource_group = data.ibm_resource_group.main.id

  tags = ["wanclouds-poc", "migration", "backup-manager"]
}

# SSH access (Linux)
resource "ibm_is_security_group_rule" "backup_manager_ssh" {
  count     = length(var.management_source_cidrs)
  group     = ibm_is_security_group.backup_manager.id
  direction = "inbound"
  remote    = var.management_source_cidrs[count.index]
  protocol  = "tcp"
  port_min  = 22
  port_max  = 22
}

# RDP access (Windows)
resource "ibm_is_security_group_rule" "backup_manager_rdp" {
  count     = length(var.management_source_cidrs)
  group     = ibm_is_security_group.backup_manager.id
  direction = "inbound"
  remote    = var.management_source_cidrs[count.index]
  protocol  = "tcp"
  port_min  = 3389
  port_max  = 3389
}

# WinRM access (Windows remote management)
resource "ibm_is_security_group_rule" "backup_manager_winrm" {
  count     = length(var.management_source_cidrs)
  group     = ibm_is_security_group.backup_manager.id
  direction = "inbound"
  remote    = var.management_source_cidrs[count.index]
  protocol  = "tcp"
  port_min  = 5985
  port_max  = 5986
}

# Allow all traffic from Classic infrastructure (10.0.0.0/8)
resource "ibm_is_security_group_rule" "backup_manager_classic" {
  group     = ibm_is_security_group.backup_manager.id
  direction = "inbound"
  remote    = "10.0.0.0/8"
}

# Allow all outbound traffic
resource "ibm_is_security_group_rule" "backup_manager_egress" {
  group     = ibm_is_security_group.backup_manager.id
  direction = "outbound"
  remote    = "0.0.0.0/0"
}

# =============================================================================
# VMware Migrator Security Group
# =============================================================================

resource "ibm_is_security_group" "vmware_migrator" {
  name           = "${var.project_prefix}-vmware-migrator-sg"
  vpc            = ibm_is_vpc.migration.id
  resource_group = data.ibm_resource_group.main.id

  tags = ["wanclouds-poc", "migration", "vmware-migrator"]
}

# SSH access
resource "ibm_is_security_group_rule" "vmware_migrator_ssh" {
  count     = length(var.management_source_cidrs)
  group     = ibm_is_security_group.vmware_migrator.id
  direction = "inbound"
  remote    = var.management_source_cidrs[count.index]
  protocol  = "tcp"
  port_min  = 22
  port_max  = 22
}

# Allow all traffic from Classic infrastructure (for vCenter access via TGW)
resource "ibm_is_security_group_rule" "vmware_migrator_classic" {
  group     = ibm_is_security_group.vmware_migrator.id
  direction = "inbound"
  remote    = "10.0.0.0/8"
}

# Allow all outbound traffic (vCenter communication)
resource "ibm_is_security_group_rule" "vmware_migrator_egress" {
  group     = ibm_is_security_group.vmware_migrator.id
  direction = "outbound"
  remote    = "0.0.0.0/0"
}
