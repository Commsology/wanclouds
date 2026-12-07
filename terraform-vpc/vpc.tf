# =============================================================================
# VPC
# =============================================================================

resource "ibm_is_vpc" "migration" {
  name                        = "${var.project_prefix}-vpc"
  resource_group              = data.ibm_resource_group.main.id
  address_prefix_management   = "manual"
  default_network_acl_name    = "${var.project_prefix}-default-acl"
  default_security_group_name = "${var.project_prefix}-default-sg"
  default_routing_table_name  = "${var.project_prefix}-default-rt"

  tags = ["wanclouds-poc", "migration"]
}

# =============================================================================
# Address Prefix
# =============================================================================

resource "ibm_is_vpc_address_prefix" "migration" {
  name = "${var.project_prefix}-prefix"
  vpc  = ibm_is_vpc.migration.id
  zone = var.zone
  cidr = var.vpc_address_prefix
}

# =============================================================================
# Subnet
# =============================================================================

resource "ibm_is_subnet" "migration" {
  name            = "${var.project_prefix}-subnet"
  vpc             = ibm_is_vpc.migration.id
  resource_group  = data.ibm_resource_group.main.id
  zone            = var.zone
  ipv4_cidr_block = var.subnet_cidr
  public_gateway  = ibm_is_public_gateway.migration.id

  depends_on = [ibm_is_vpc_address_prefix.migration]

  tags = ["wanclouds-poc", "migration"]
}

# =============================================================================
# Public Gateway (for internet access - agent downloads)
# =============================================================================

resource "ibm_is_public_gateway" "migration" {
  name           = "${var.project_prefix}-pgw"
  vpc            = ibm_is_vpc.migration.id
  resource_group = data.ibm_resource_group.main.id
  zone           = var.zone

  tags = ["wanclouds-poc", "migration"]
}

# =============================================================================
# SSH Key
# =============================================================================

resource "ibm_is_ssh_key" "migration" {
  name           = "${var.project_prefix}-key"
  resource_group = data.ibm_resource_group.main.id
  public_key     = local.ssh_public_key

  tags = ["wanclouds-poc", "migration"]
}

# =============================================================================
# Image Data Sources
# =============================================================================

data "ibm_is_image" "linux" {
  name = var.linux_image_name
}

data "ibm_is_image" "windows" {
  name = var.windows_image_name
}
