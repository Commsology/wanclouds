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
