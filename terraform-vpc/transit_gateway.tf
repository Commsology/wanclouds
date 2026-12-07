# =============================================================================
# Transit Gateway - Classic to VPC Connectivity
# =============================================================================

resource "ibm_tg_gateway" "migration" {
  count = var.enable_transit_gateway ? 1 : 0

  name           = "${var.project_prefix}-tgw"
  location       = var.region
  global         = false
  resource_group = data.ibm_resource_group.main.id

  tags = ["wanclouds-poc", "migration"]
}

# =============================================================================
# Transit Gateway Connections
# =============================================================================

# VPC Connection
resource "ibm_tg_connection" "vpc" {
  count = var.enable_transit_gateway ? 1 : 0

  gateway      = ibm_tg_gateway.migration[0].id
  network_type = "vpc"
  name         = "${var.project_prefix}-vpc-connection"
  network_id   = ibm_is_vpc.migration.crn
}

# Classic Infrastructure Connection
resource "ibm_tg_connection" "classic" {
  count = var.enable_transit_gateway ? 1 : 0

  gateway      = ibm_tg_gateway.migration[0].id
  network_type = "classic"
  name         = var.classic_connection_name
}

# Additional VPC Connections
resource "ibm_tg_connection" "additional_vpc" {
  for_each = var.enable_transit_gateway ? var.additional_vpc_connections : {}

  gateway      = ibm_tg_gateway.migration[0].id
  network_type = "vpc"
  name         = each.key
  network_id   = each.value
}

# =============================================================================
# Resource Group Data Source
# =============================================================================

data "ibm_resource_group" "main" {
  name = var.resource_group_name
}
