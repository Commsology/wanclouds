# Deploy the Wanclouds migration servers with Terraform


Run Terraform in `terraform-vpc` to create the VPC, public gateway, Transit Gateway and the Wanclouds backup manager and VMware migrator servers.

By the end of this tutorial you will have:

- a `terraform.tfvars` file with your values;
- a VPC in `us-south-1` that holds the migration servers;
- a Transit Gateway connected to the VPC and to IBM Cloud Classic;
- the private addresses, and the floating IPs if you asked for them, of the servers.

![Terraform reads terraform.tfvars and creates a VPC, a subnet, a public gateway, a Transit Gateway and the migration servers in IBM Cloud.](images/02-deploy.drawio.svg)

[Download the diagram](images/02-deploy.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. The VPC and its subnet
2. Public gateway on the subnet
3. Transit Gateway with a VPC connection and a Classic connection
4. Servers, their data volumes and floating IPs

## Before you begin

- You have an IBM Cloud Platform API key and an IBM Cloud resource group. Terraform needs the resource group name because `resource_group_name` has no default.
- You have your Wanclouds `USER_ID` from the VPC+ console. Each agent sends it to identify your account.
- You have Terraform 1.5 or later. The configuration requires it.
- You have an SSH key pair. If `ssh_public_key` is empty, Terraform reads `~/.ssh/id_rsa.pub`.
- Your account uses IBM Cloud Classic infrastructure, because the Transit Gateway has a Classic connection. `classic_connection_name` names that connection and defaults to `classic-connection`.

[Understand the Wanclouds VPC+ migration setup on IBM Cloud](01-understand-the-wanclouds-vpc-plus-migration-setup.md) explains each resource that this tutorial creates.

## Terms used in this tutorial

- **Terraform:** a tool that creates cloud resources from files that describe them.
- **`terraform.tfvars`:** a file of values for the variables that the configuration declares. It holds secrets, so the repository ignores it in Git.
- **Plan:** the list of changes that Terraform would make. `terraform plan` shows it and changes nothing.
- **`user_data`:** a script that a server runs when it first boots. Terraform passes one to each migration server.
- **Floating IP:** a public IPv4 address that you attach to a server so that you can reach it from the internet.

## Step 1: Open the Terraform folder

The Terraform files for the migration servers are in the folder `terraform-vpc`. They are in the public repository [commsology/wanclouds](https://github.com/commsology/wanclouds), and every file is printed in [Files used in this page](#files-used-in-this-page). Create the folder from those files, or clone the repository with `git clone https://github.com/commsology/wanclouds.git`. Then open the folder.

```bash
cd terraform-vpc
```

The folder holds `vpc.tf`, `security_groups.tf`, `storage.tf`, `backup_manager.tf`, `vmware_migrator.tf`, `transit_gateway.tf`, `variables.tf`, `provider.tf`, `outputs.tf`, `terraform.tfvars.example` and a `templates` folder.

## Step 2: Create your variables file

Copy the example file. The copy is the file that Terraform reads.

```bash
cp terraform.tfvars.example terraform.tfvars
```

Open `terraform.tfvars` and set these values:

- `ibmcloud_api_key` is your IBM Cloud Platform API key. You can leave it unset and export `IBMCLOUD_API_KEY` instead.
- `resource_group_name` is the resource group that holds the new resources.
- `ssh_public_key` is the text of your public key. Leave it empty to use `~/.ssh/id_rsa.pub`.
- `wanclouds_user_id` is your Wanclouds `USER_ID`. The init scripts write it into the agent configuration.
- `windows_source_server_ips` lists the addresses of the Windows servers that you migrate. Set it before you migrate Windows servers. The Windows backup manager adds only these addresses to WinRM TrustedHosts, and sets none when the list is empty.
- `management_source_cidrs` lists the addresses that may reach SSH, RDP and WinRM. The default is every address.

Two optional values change what you can reach. `create_floating_ips = true` gives each server a floating IP. Without it, a server has only a private address. `vcenter_hosts` maps vCenter and ESXi addresses to host names, for example `{ "10.190.75.100" = "vcenter.example.local" }`. The VMware migrator writes them into `/etc/hosts`.

## Step 3: Initialise Terraform

Download the IBM Cloud provider that the configuration needs, version 1.71 or later in the 1.x series.

```bash
terraform init
```

Check that the output says `Terraform has been successfully initialized!`.

## Step 4: Review the plan

Show what Terraform will create. The plan changes nothing.

```bash
terraform plan
```

In the plan, check for the VPC, the subnet, the public gateway, the two security groups, the Transit Gateway with its two connections, and one server and one data volume for each feature flag that is `true`. If a server is missing, check that its `deploy_...` flag is not `false`.

**If you have already deployed these servers.** The start-up script of each server is part of its user data. The IBM Cloud Terraform provider replaces a server when its user data changes. After you update these files, run `terraform plan` and look for `must be replaced` before you apply. A replaced server has a new boot disk and runs its script again. Its data volume is a separate resource and is kept.

## Step 5: Create the resources

Apply the plan. Terraform asks you to confirm.

```bash
terraform apply
```

Type `yes` when Terraform asks. Check that the command ends with the list of outputs.

## Step 6: Read the outputs

Show the addresses of the servers.

```bash
terraform output
```

The output includes `vpc_id`, `subnet_id`, a `..._private_ip` for each server and a `..._floating_ip` for each server that has one. Write down the address of the server that you open in the next tutorial.

## Next steps

- To remove everything this tutorial created, run `terraform destroy` in `terraform-vpc`. The Transit Gateway and the servers are billed while they exist.
- [Check the Wanclouds Linux backup manager agent](03-check-the-wanclouds-linux-backup-manager-agent.md)
- [Check the Wanclouds VMware migrator on IBM Cloud VPC](04-check-the-wanclouds-vmware-migrator.md)

If a command in this tutorial fails, see [Why does Terraform reject file() in a tfvars file?](troubleshooting/terraform-file-in-tfvars.md), [Why does Terraform say the BearerToken property is required?](troubleshooting/terraform-bearertoken.md) and [Why does terraform apply fail on a shell variable?](troubleshooting/terraform-templatefile-variable.md).

## Where these come from

- The files `variables.tf`, `provider.tf`, `outputs.tf` and `terraform.tfvars.example` in `terraform-vpc`, printed in [Files used in this page](#files-used-in-this-page).
- [IBM Cloud docs: About Transit Gateway](https://cloud.ibm.com/docs/transit-gateway?topic=transit-gateway-about)

## Files used in this page

The Terraform files are in the public repository [commsology/wanclouds](https://github.com/commsology/wanclouds), in the folder `terraform-vpc`. `git clone https://github.com/commsology/wanclouds.git` gives you the folder. Each file is printed in full below, so you can also create the folder by hand. Create a folder `terraform-vpc`, with a folder `templates` inside it, and save each file at the path in its heading.

<a id="f-provider-tf"></a>
### `terraform-vpc/provider.tf`

```hcl
# =============================================================================
# Terraform Configuration
# =============================================================================

terraform {
  required_version = ">= 1.5"

  required_providers {
    ibm = {
      source  = "IBM-Cloud/ibm"
      version = "~> 1.71"
    }
  }
}

# =============================================================================
# IBM Cloud Provider
# =============================================================================

provider "ibm" {
  # API key can be set via IBMCLOUD_API_KEY env var or terraform.tfvars
  ibmcloud_api_key = var.ibmcloud_api_key != "" ? var.ibmcloud_api_key : null
  region           = var.region
}
```

<a id="f-variables-tf"></a>
### `terraform-vpc/variables.tf`

```hcl
# -----------------------------------------------------------------------------
# Authentication
# -----------------------------------------------------------------------------

variable "ibmcloud_api_key" {
  description = "IBM Cloud Platform API key (can also use IBMCLOUD_API_KEY env var)"
  type        = string
  sensitive   = true
  default     = ""
}

# -----------------------------------------------------------------------------
# Region / Zone
# -----------------------------------------------------------------------------

variable "region" {
  description = "IBM Cloud VPC region"
  type        = string
  default     = "us-south"
}

variable "zone" {
  description = "IBM Cloud VPC zone"
  type        = string
  default     = "us-south-1"
}

# -----------------------------------------------------------------------------
# Naming
# -----------------------------------------------------------------------------

variable "project_prefix" {
  description = "Prefix for all resource names"
  type        = string
  default     = "wc-migration"
}

variable "resource_group_name" {
  description = "Name of the resource group to use for all resources"
  type        = string
}

# -----------------------------------------------------------------------------
# SSH Key
# -----------------------------------------------------------------------------

variable "ssh_public_key" {
  description = "SSH public key content for VSI access"
  type        = string
  default     = ""
}

locals {
  ssh_public_key = var.ssh_public_key != "" ? var.ssh_public_key : file("~/.ssh/id_rsa.pub")
}

# -----------------------------------------------------------------------------
# Network
# -----------------------------------------------------------------------------

variable "vpc_address_prefix" {
  description = "VPC address prefix CIDR"
  type        = string
  default     = "10.240.0.0/18"
}

variable "subnet_cidr" {
  description = "Migration subnet CIDR"
  type        = string
  default     = "10.240.0.0/24"
}

# -----------------------------------------------------------------------------
# VSI Specs
# -----------------------------------------------------------------------------

variable "vsi_profile" {
  description = "VSI profile for migration agents (4 vCPU, 8GB RAM)"
  type        = string
  default     = "cx2-4x8"
}

variable "linux_image_name" {
  description = "Linux image name for Backup Manager and VMware Migrator"
  type        = string
  default     = "ibm-ubuntu-24-04-3-minimal-amd64-5"
}

variable "windows_image_name" {
  description = "Windows image name for Windows Backup Manager"
  type        = string
  default     = "ibm-windows-server-2022-full-standard-amd64-33"
}

variable "windows_admin_password" {
  description = "Administrator password for Windows Backup Manager"
  type        = string
  sensitive   = true
  default     = ""
}

variable "management_source_cidrs" {
  description = "Addresses (CIDR) that may reach SSH, RDP and WinRM on the migration servers. The default is every address. Set your own, for example [\"203.0.113.10/32\"]. Traffic from 10.0.0.0/8 is allowed by separate rules."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "windows_source_server_ips" {
  description = "IP addresses of Windows source servers for WinRM TrustedHosts on the backup manager"
  type        = list(string)
  default     = []
}

# -----------------------------------------------------------------------------
# Storage
# -----------------------------------------------------------------------------

variable "data_volume_size" {
  description = "Data volume size in GB for each migrator"
  type        = number
  default     = 500
}

variable "data_volume_iops" {
  description = "IOPS for data volumes (custom profile)"
  type        = number
  default     = 3000
}

# -----------------------------------------------------------------------------
# Wanclouds Agent Configuration
# -----------------------------------------------------------------------------

variable "wanclouds_user_id" {
  description = "Wanclouds User ID for agent configuration"
  type        = string
  default     = ""
}

variable "wanclouds_agent_download_url" {
  description = "Base URL for Wanclouds agent downloads (the backup-manager folder; the VMware migrator is taken from the vmware folder beside it)"
  type        = string
  default     = "https://agents.wanclouds.net/vpc-stage/backup-manager"
}

# -----------------------------------------------------------------------------
# vCenter Configuration (for VMware Migrator)
# -----------------------------------------------------------------------------

variable "vcenter_hosts" {
  description = "Map of vCenter IP addresses to hostnames for /etc/hosts"
  type        = map(string)
  default     = {}
}

# -----------------------------------------------------------------------------
# Transit Gateway
# -----------------------------------------------------------------------------

variable "enable_transit_gateway" {
  description = "Enable Transit Gateway for Classic-to-VPC connectivity"
  type        = bool
  default     = true
}

variable "classic_connection_name" {
  description = "Name for the Classic infrastructure connection"
  type        = string
  default     = "classic-connection"
}

variable "additional_vpc_connections" {
  description = "Additional VPCs to connect to the Transit Gateway. Map of name to VPC CRN."
  type        = map(string)
  default     = {}
}

# -----------------------------------------------------------------------------
# Feature Flags
# -----------------------------------------------------------------------------

variable "deploy_linux_backup_manager" {
  description = "Deploy Linux Backup Manager VSI"
  type        = bool
  default     = true
}

variable "deploy_windows_backup_manager" {
  description = "Deploy Windows Backup Manager VSI"
  type        = bool
  default     = true
}

variable "deploy_vmware_backup_manager" {
  description = "Deploy VMware Backup Manager VSI"
  type        = bool
  default     = true
}

variable "deploy_vmware_migrator" {
  description = "Deploy VMware Migrator VSI"
  type        = bool
  default     = true
}

variable "create_floating_ips" {
  description = "Create floating IPs for VSIs (set to false if not needed)"
  type        = bool
  default     = false
}
```

<a id="f-vpc-tf"></a>
### `terraform-vpc/vpc.tf`

```hcl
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
```

<a id="f-security-groups-tf"></a>
### `terraform-vpc/security_groups.tf`

```hcl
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
  count      = length(var.management_source_cidrs)
  group      = ibm_is_security_group.backup_manager.id
  direction  = "inbound"
  remote     = var.management_source_cidrs[count.index]
  protocol   = "tcp"
  port_min   = 22
  port_max   = 22
}

# RDP access (Windows)
resource "ibm_is_security_group_rule" "backup_manager_rdp" {
  count      = length(var.management_source_cidrs)
  group      = ibm_is_security_group.backup_manager.id
  direction  = "inbound"
  remote     = var.management_source_cidrs[count.index]
  protocol   = "tcp"
  port_min   = 3389
  port_max   = 3389
}

# WinRM access (Windows remote management)
resource "ibm_is_security_group_rule" "backup_manager_winrm" {
  count      = length(var.management_source_cidrs)
  group      = ibm_is_security_group.backup_manager.id
  direction  = "inbound"
  remote     = var.management_source_cidrs[count.index]
  protocol   = "tcp"
  port_min   = 5985
  port_max   = 5986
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
  count      = length(var.management_source_cidrs)
  group      = ibm_is_security_group.vmware_migrator.id
  direction  = "inbound"
  remote     = var.management_source_cidrs[count.index]
  protocol   = "tcp"
  port_min   = 22
  port_max   = 22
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
```

<a id="f-storage-tf"></a>
### `terraform-vpc/storage.tf`

```hcl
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
```

<a id="f-backup-manager-tf"></a>
### `terraform-vpc/backup_manager.tf`

```hcl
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
```

<a id="f-vmware-migrator-tf"></a>
### `terraform-vpc/vmware_migrator.tf`

```hcl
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
```

<a id="f-transit-gateway-tf"></a>
### `terraform-vpc/transit_gateway.tf`

```hcl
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
```

<a id="f-outputs-tf"></a>
### `terraform-vpc/outputs.tf`

```hcl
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
```

<a id="f-terraform-tfvars-example"></a>
### `terraform-vpc/terraform.tfvars.example`

```hcl
# =============================================================================
# Wanclouds VPC+ Migration Infrastructure - Example Variables
# =============================================================================
# Copy this file to terraform.tfvars and fill in your values

# -----------------------------------------------------------------------------
# Authentication (REQUIRED)
# -----------------------------------------------------------------------------
# IBM Cloud Platform API key
ibmcloud_api_key = "your-ibm-cloud-api-key"

# -----------------------------------------------------------------------------
# Region / Zone
# -----------------------------------------------------------------------------
region = "us-south"
zone   = "us-south-1"

# -----------------------------------------------------------------------------
# Naming
# -----------------------------------------------------------------------------
project_prefix      = "wc-migration"
resource_group_name = "your-resource-group-name"

# -----------------------------------------------------------------------------
# SSH Key (optional)
# -----------------------------------------------------------------------------
# Paste your SSH public key content here. Leave it empty to use ~/.ssh/id_rsa.pub.
# A .tfvars file cannot call file().
ssh_public_key = ""

# -----------------------------------------------------------------------------
# Network (Optional - defaults shown)
# -----------------------------------------------------------------------------
# vpc_address_prefix = "10.240.0.0/18"
# subnet_cidr        = "10.240.0.0/24"

# -----------------------------------------------------------------------------
# VSI Specs (Optional - defaults shown)
# -----------------------------------------------------------------------------
# vsi_profile        = "cx2-4x8"    # 4 vCPU, 8GB RAM
# linux_image_name   = "ibm-ubuntu-24-04-3-minimal-amd64-5"
# windows_image_name = "ibm-windows-server-2022-full-standard-amd64-33"

# Windows Administrator password (used in agent_env_vars.txt and for SSH/RDP access)
# windows_admin_password = "YourSecurePassword123!"

# Source server IPs for WinRM TrustedHosts on the Windows backup manager
# These are the Windows VMs being migrated (Classic/VMware source IPs)
# If empty, TrustedHosts is not set. Set the addresses before you migrate Windows
# servers.
# windows_source_server_ips = ["10.163.78.10", "10.163.78.11"]

# Addresses that may reach SSH, RDP and WinRM on the migration servers. The
# default is every address.
# management_source_cidrs = ["203.0.113.10/32"]

# -----------------------------------------------------------------------------
# Storage (Optional - defaults shown)
# -----------------------------------------------------------------------------
# data_volume_size = 500   # GB per volume
# data_volume_iops = 3000  # Custom IOPS

# -----------------------------------------------------------------------------
# Wanclouds Agent Configuration (REQUIRED for agent setup)
# -----------------------------------------------------------------------------
# Your Wanclouds User ID from VPC+ console
wanclouds_user_id = "your-wanclouds-user-id"

# Agent download URL (default should work for most cases)
# wanclouds_agent_download_url = "https://agents.wanclouds.net/vpc-stage/backup-manager"

# -----------------------------------------------------------------------------
# vCenter Configuration (REQUIRED for VMware migrations)
# -----------------------------------------------------------------------------
# Map of vCenter IP addresses to hostnames for /etc/hosts
# These allow the VMware Migrator to connect to vCenter via Transit Gateway
vcenter_hosts = {
  # "10.190.75.100" = "vcenter.example.local"
  # "10.190.75.101" = "esxi-host1.example.local"
}

# -----------------------------------------------------------------------------
# Transit Gateway (Optional - enabled by default)
# -----------------------------------------------------------------------------
# enable_transit_gateway  = true
# classic_connection_name = "classic-connection"

# Additional VPCs to connect to the Transit Gateway (map of name to VPC CRN)
# additional_vpc_connections = {
#   "my-workload-vpc" = "crn:v1:bluemix:public:is:us-south:a/abc123::vpc:r006-xxxx"
# }

# -----------------------------------------------------------------------------
# Feature Flags (Optional - all enabled by default)
# -----------------------------------------------------------------------------
# Set to false to skip deploying specific components
# deploy_linux_backup_manager   = true
# deploy_windows_backup_manager = true
# deploy_vmware_backup_manager  = true
# deploy_vmware_migrator        = true
# create_floating_ips           = false
```

<a id="f-templates-linux-backup-manager-init-sh"></a>
### `terraform-vpc/templates/linux_backup_manager_init.sh`

```bash
#!/bin/bash
# =============================================================================
# Linux Backup Manager Initialization Script
# Wanclouds VPC+ Migration Infrastructure
# =============================================================================

LOG_FILE="/var/log/wanclouds-init.log"
exec > >(tee -a $LOG_FILE) 2>&1

echo "$(date '+%Y-%m-%d %H:%M:%S') - Starting Linux Backup Manager initialization..."

# -----------------------------------------------------------------------------
# System Updates
# -----------------------------------------------------------------------------
apt-get update -y
apt-get install -y curl wget jq parted

# -----------------------------------------------------------------------------
# Format and Mount Data Volume
# Find the largest unformatted/unmounted disk (the 500GB data volume)
# -----------------------------------------------------------------------------
DATA_MOUNT="/data"
DATA_DEVICE=""

# Find the data volume: look for large unformatted disks (skip vda boot disk)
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
    ssh-keygen -t rsa -b 4096 -f /root/.ssh/id_rsa -N "" -C "wanclouds-backup-manager"
fi

# -----------------------------------------------------------------------------
# Create Agent Environment Variables (per Wanclouds docs)
# -----------------------------------------------------------------------------
cat > /etc/agent_env_vars << EOF
NAME=wanclouds-backup-manager-linux
USER_ID=${wanclouds_user_id}
EOF

echo "Created /etc/agent_env_vars"

# -----------------------------------------------------------------------------
# Download and Run Backup Manager Script
# -----------------------------------------------------------------------------
cd /root

wget "${wanclouds_agent_download_url}/backup-manager-linux-script.sh" -O backup-manager-linux-script.sh || \
    wget "https://agents.wanclouds.net/vpc-stage/backup-manager/backup-manager-linux-script.sh" -O backup-manager-linux-script.sh

chmod +xrw backup-manager-linux-script.sh

echo "Running backup manager script..."
./backup-manager-linux-script.sh || echo "WARNING: backup-manager-linux-script.sh exited with code $?"

echo "$(date '+%Y-%m-%d %H:%M:%S') - Linux Backup Manager initialization complete"
echo "Check agent status: systemctl status agent"
```

<a id="f-templates-vmware-backup-manager-init-sh"></a>
### `terraform-vpc/templates/vmware_backup_manager_init.sh`

```bash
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
# Download and Run Backup Manager Script (installs the agent)
# -----------------------------------------------------------------------------
cd /root

wget "${wanclouds_agent_download_url}/backup-manager-linux-script.sh" -O backup-manager-linux-script.sh || \
    wget "https://agents.wanclouds.net/vpc-stage/backup-manager/backup-manager-linux-script.sh" -O backup-manager-linux-script.sh

chmod +xrw backup-manager-linux-script.sh

echo "Running backup manager script..."
./backup-manager-linux-script.sh || echo "WARNING: backup-manager-linux-script.sh exited with code $?"

echo "$(date '+%Y-%m-%d %H:%M:%S') - VMware Backup Manager initialization complete"
echo "Check agent status: systemctl status agent"
echo "View logs: journalctl -fu agent"
```

<a id="f-templates-vmware-migrator-init-sh"></a>
### `terraform-vpc/templates/vmware_migrator_init.sh`

```bash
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
```

<a id="f-templates-windows-backup-manager-init-ps1"></a>
### `terraform-vpc/templates/windows_backup_manager_init.ps1`

```powershell
#ps1_sysnative
# =============================================================================
# Windows Backup Manager Initialization Script
# Wanclouds VPC+ Migration Infrastructure
# =============================================================================

$ErrorActionPreference = "Continue"
$LogFile = "C:\wanclouds-init.log"

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $LogFile -Value "$timestamp - $Message"
    Write-Host "$timestamp - $Message"
}

Write-Log "Starting Windows Backup Manager initialization..."

# -----------------------------------------------------------------------------
# Set Administrator Password
# -----------------------------------------------------------------------------
%{ if windows_admin_password != "" ~}
try {
    $securePass = ConvertTo-SecureString "${windows_admin_password}" -AsPlainText -Force
    Set-LocalUser -Name "Administrator" -Password $securePass
    Write-Log "Administrator password set"
} catch {
    Write-Log "WARNING: Error setting Administrator password: $_"
}
%{ endif ~}

# -----------------------------------------------------------------------------
# Initialize Data Disk
# -----------------------------------------------------------------------------
try {
    $rawDisks = Get-Disk | Where-Object { $_.PartitionStyle -eq 'RAW' }
    foreach ($disk in $rawDisks) {
        Write-Log "Found raw disk: Disk $($disk.Number), Size: $($disk.Size / 1GB) GB"
        Initialize-Disk -Number $disk.Number -PartitionStyle GPT -Confirm:$false
        $partition = New-Partition -DiskNumber $disk.Number -UseMaximumSize -AssignDriveLetter
        Format-Volume -Partition $partition -FileSystem NTFS -NewFileSystemLabel "Data" -Confirm:$false
        Write-Log "Data disk initialized as drive $($partition.DriveLetter):"
    }
} catch {
    Write-Log "WARNING: Error initializing data disk: $_"
}

# -----------------------------------------------------------------------------
# Create Directories
# -----------------------------------------------------------------------------
$dataDrive = Get-Volume | Where-Object { $_.FileSystemLabel -eq "Data" } | Select-Object -First 1
if ($dataDrive) {
    $dataRoot = "$($dataDrive.DriveLetter):"
}

@("C:\ProgramData\Wanclouds", "C:\ProgramData\Wanclouds\logs") | ForEach-Object {
    if (-not (Test-Path $_)) { New-Item -ItemType Directory -Path $_ -Force | Out-Null }
}

# -----------------------------------------------------------------------------
# Get Private IP
# -----------------------------------------------------------------------------
$privateIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like "10.*" } | Select-Object -First 1).IPAddress
if (-not $privateIP) { $privateIP = "0.0.0.0" }
Write-Log "Private IP: $privateIP"

# -----------------------------------------------------------------------------
# Create Agent Environment Variables (per Wanclouds docs)
# -----------------------------------------------------------------------------
$envContent = @"
NAME=wanclouds-backup-manager-windows
USER_ID=${wanclouds_user_id}
USER_NAME=Administrator
BACKUP_MANAGER_IP=$privateIP
PASSWORD=${windows_admin_password}
IS_CLASSIC=false
"@

Set-Content -Path "C:\ProgramData\agent_env_vars.txt" -Value $envContent
Write-Log "Environment file created: C:\ProgramData\agent_env_vars.txt"

# -----------------------------------------------------------------------------
# Install OpenSSH Server
# -----------------------------------------------------------------------------
try {
    Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
    Start-Service sshd
    Set-Service -Name sshd -StartupType Automatic
    Write-Log "OpenSSH Server installed and started"
} catch {
    Write-Log "WARNING: Error installing OpenSSH: $_"
}

# -----------------------------------------------------------------------------
# Fix SSH Key Auth for Administrator
# Windows OpenSSH ignores ~/.ssh/authorized_keys for admin accounts and
# reads from C:\ProgramData\ssh\administrators_authorized_keys instead.
# -----------------------------------------------------------------------------
try {
    $adminKeys = "C:\ProgramData\ssh\administrators_authorized_keys"
    $userKeys = "C:\Users\Administrator\.ssh\authorized_keys"
    if (Test-Path $userKeys) {
        Copy-Item $userKeys $adminKeys -Force
        icacls $adminKeys /inheritance:r /grant "SYSTEM:(F)" /grant "BUILTIN\Administrators:(F)" | Out-Null
        Restart-Service sshd -ErrorAction SilentlyContinue
        Write-Log "SSH authorized_keys copied to administrators_authorized_keys"
    }
} catch {
    Write-Log "WARNING: Error fixing SSH key auth: $_"
}

# -----------------------------------------------------------------------------
# Enable WinRM
# -----------------------------------------------------------------------------
try {
    Enable-PSRemoting -Force -SkipNetworkProfileCheck
%{ if length(source_server_ips) > 0 ~}
    $trustedHosts = "${join(",", source_server_ips)}"
    Set-Item WSMan:\localhost\Client\TrustedHosts -Value $trustedHosts -Force
    Restart-Service WinRM
    Write-Log "WinRM configured with TrustedHosts: $trustedHosts"
%{ else ~}
    Write-Log "WARNING: windows_source_server_ips is empty, so WinRM TrustedHosts was not set. Add the source server addresses before you migrate."
%{ endif ~}
} catch {
    Write-Log "WARNING: Error configuring WinRM: $_"
}

# -----------------------------------------------------------------------------
# Configure Firewall
# -----------------------------------------------------------------------------
try {
    Enable-NetFirewallRule -DisplayGroup "Remote Desktop"
    Enable-NetFirewallRule -DisplayName "Windows Remote Management (HTTP-In)"
    New-NetFirewallRule -Name "OpenSSH-Server" -DisplayName "OpenSSH Server (sshd)" -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -ErrorAction SilentlyContinue
    Write-Log "Firewall rules configured"
} catch {
    Write-Log "WARNING: Error configuring firewall: $_"
}

# -----------------------------------------------------------------------------
# Download and Run Backup Manager Agent (per Wanclouds docs)
# backup-manager-windows.exe runs on the backup manager
# backup-manager-script.ps1 is for the SOURCE server, not here
# -----------------------------------------------------------------------------
Write-Log "Downloading Backup Manager agent..."

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$downloadPath = "C:\ProgramData\Wanclouds\backup-manager-windows.exe"

try {
    Invoke-WebRequest -Uri "${wanclouds_agent_download_url}/backup-manager-windows.exe" -OutFile $downloadPath -UseBasicParsing -ErrorAction Stop
    Write-Log "Downloaded from primary URL"
} catch {
    try {
        Invoke-WebRequest -Uri "https://agents.wanclouds.net/vpc-stage/backup-manager/backup-manager-windows.exe" -OutFile $downloadPath -UseBasicParsing -ErrorAction Stop
        Write-Log "Downloaded from fallback URL"
    } catch {
        Write-Log "WARNING: Could not download backup manager agent: $_"
    }
}

# -----------------------------------------------------------------------------
# Run Backup Manager Agent
# -----------------------------------------------------------------------------
if (Test-Path $downloadPath) {
    Write-Log "Running backup manager agent..."
    try {
        Start-Process -FilePath $downloadPath -NoNewWindow
        Write-Log "Backup manager agent started"
    } catch {
        Write-Log "WARNING: Error running backup manager agent: $_"
    }
}

Write-Log "Windows Backup Manager initialization complete"
Write-Log "Agent config: C:\ProgramData\agent_env_vars.txt"
```

