# Wanclouds VPC+ Migration Infrastructure

Terraform configuration for deploying Wanclouds VPC+ migration infrastructure in IBM Cloud VPC. This deploys the migration agents required to migrate workloads from IBM Cloud Classic and VMware environments to IBM Cloud VPC.

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         IBM Cloud VPC (us-south-1)                       │
│  ┌─────────────────────────────────────────────────────────────────┐    │
│  │                    Migration Subnet (10.240.0.0/24)              │    │
│  │                                                                   │    │
│  │  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌───────────┐  │    │
│  │  │Linux Backup │ │Windows      │ │VMware Backup│ │VMware     │  │    │
│  │  │Manager      │ │Backup Mgr   │ │Manager      │ │Migrator   │  │    │
│  │  │cx2-4x8      │ │cx2-4x8      │ │cx2-4x8      │ │cx2-4x8    │  │    │
│  │  │+500GB data  │ │+500GB data  │ │+500GB data  │ │+500GB data│  │    │
│  │  └─────────────┘ └─────────────┘ └─────────────┘ └───────────┘  │    │
│  └─────────────────────────────────────────────────────────────────┘    │
│                                    │                                      │
│                         ┌──────────┴──────────┐                          │
│                         │   Transit Gateway    │                          │
│                         └──────────┬──────────┘                          │
└────────────────────────────────────┼────────────────────────────────────┘
                                     │
                    ┌────────────────┴────────────────┐
                    │     IBM Cloud Classic (dal13)   │
                    │  Classic VSIs / VMware VMs      │
                    └─────────────────────────────────┘
```

## Components

| Component | Description | Access |
|-----------|-------------|--------|
| Linux Backup Manager | Migrates Linux workloads from Classic | SSH (port 22) |
| Windows Backup Manager | Migrates Windows workloads from Classic | RDP (port 3389) |
| VMware Backup Manager | Backup manager for VMware sources | SSH (port 22) |
| VMware Migrator | Migrates VMs from VMware vSphere | SSH (port 22) |
| Transit Gateway | Enables connectivity between VPC and Classic | - |
| Data Volumes | 500GB storage per server for staging | - |

## Prerequisites

1. IBM Cloud account with VPC infrastructure access
2. IBM Cloud API key with permissions for:
   - VPC Infrastructure (is.*)
   - Transit Gateway (tg.*)
   - Resource Groups
3. SSH key pair for VSI access
4. Wanclouds VPC+ account and User ID

## Quick Start

```bash
# 1. Clone and navigate to the directory
cd terraform-vpc

# 2. Create your variables file
cp terraform.tfvars.example terraform.tfvars

# 3. Edit terraform.tfvars with your values
# Set: ibmcloud_api_key, resource_group_name, wanclouds_user_id

# 4. Initialize Terraform
terraform init

# 5. Review the plan
terraform plan

# 6. Deploy
terraform apply
```

**If you have already deployed these servers.** The start-up script of each server is part of its user data. The IBM Cloud Terraform provider replaces a server when its user data changes. After you update these files, run `terraform plan` and look for `must be replaced` before you apply. A replaced server has a new boot disk and runs its script again. Its data volume is a separate resource and is kept.

## Configuration

### Required Variables

| Variable | Description |
|----------|-------------|
| `resource_group_name` | Resource group for the new resources. It has no default |
| `ibmcloud_api_key` | IBM Cloud Platform API key. Can be left unset if `IBMCLOUD_API_KEY` is exported |
| `wanclouds_user_id` | Wanclouds User ID from the VPC+ console. The agents need it |

### Optional Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `ssh_public_key` | contents of `~/.ssh/id_rsa.pub` | SSH public key for VSI access |
| `create_floating_ips` | false | Give each server a floating IP |
| `management_source_cidrs` | every address | Addresses that may reach SSH, RDP and WinRM |
| `windows_source_server_ips` | empty | Windows servers that you migrate. Set it before a Windows migration, because WinRM TrustedHosts is not set when it is empty |
| `windows_admin_password` | empty | If set, becomes the Windows Administrator password and is written to `agent_env_vars.txt` |
| `region` | us-south | IBM Cloud VPC region |
| `zone` | us-south-1 | IBM Cloud VPC zone |
| `project_prefix` | wc-migration | Prefix for resource names |
| `vsi_profile` | cx2-4x8 | VSI profile (4 vCPU, 8GB) |
| `data_volume_size` | 500 | Data volume size in GB |
| `enable_transit_gateway` | true | Deploy Transit Gateway |

### Feature Flags

Control which components are deployed:

```hcl
deploy_linux_backup_manager   = true   # Linux Backup Manager
deploy_windows_backup_manager = true   # Windows Backup Manager
deploy_vmware_backup_manager  = true   # VMware Backup Manager
deploy_vmware_migrator        = true   # VMware Migrator
```

### vCenter Configuration

For VMware migrations, configure vCenter hosts for /etc/hosts resolution:

```hcl
vcenter_hosts = {
  "10.190.75.100" = "vcenter.example.local"
  "10.190.75.101" = "esxi-host1.example.local"
}
```

## Post-Deployment

Each server runs its setup script from `templates/` when it first boots. The script downloads the Wanclouds program, writes the agent settings from `terraform.tfvars` and starts the program. There is no installation step to run by hand.

| Server | Agent settings | Setup log | How the program runs |
|---|---|---|---|
| Linux and VMware backup managers | `/etc/agent_env_vars` | `/var/log/wanclouds-init.log` | `systemd` service `agent` |
| Windows backup manager | `C:\ProgramData\agent_env_vars.txt` | `C:\wanclouds-init.log` | `backup-manager-windows.exe` in `C:\ProgramData\Wanclouds` |
| VMware migrator | `USER_ID` passed when the program starts | `/var/log/wanclouds-init.log` (setup), `/var/log/vmware-migrator.log` (program output) | background process `vmware-migrator`, not a `systemd` service |

To check a server, follow [Check the Wanclouds Linux backup manager agent](../docs/guides/03-check-the-wanclouds-linux-backup-manager-agent.md) or [Check the Wanclouds VMware migrator](../docs/guides/04-check-the-wanclouds-vmware-migrator.md).

## Outputs

After deployment, Terraform outputs include:

- `vpc_id` - VPC resource ID
- `..._private_ip` for each server
- `linux_backup_manager_floating_ip` - SSH access IP (empty unless `create_floating_ips = true`, as for the other floating IPs)
- `windows_backup_manager_floating_ip` - RDP access IP
- `vmware_backup_manager_floating_ip` - SSH access IP
- `vmware_migrator_floating_ip` - SSH access IP
- `transit_gateway_id` - Transit Gateway ID
- `ssh_commands` - Ready-to-use SSH commands

## Security Groups

### Backup Manager Security Group
- Inbound: SSH (22), RDP (3389), WinRM (5985-5986), from `management_source_cidrs` (default: every address)
- Inbound: All traffic from 10.0.0.0/8 (Classic network)
- Outbound: All traffic

### VMware Migrator Security Group
- Inbound: SSH (22), from `management_source_cidrs`
- Inbound: All traffic from 10.0.0.0/8 (Classic network)
- Outbound: All traffic

## Cleanup

```bash
terraform destroy
```

`terraform destroy` removes the servers. It does not remove the access you gave to VPC+. When you finish the migration, delete the IBM Cloud API key, the Classic API key and the user that you created for VPC+.

## Cost Estimate

This estimate was written for three servers with floating IPs. The default is now four servers without floating IPs, so expect more for servers and volumes. Check current IBM Cloud pricing.

| Resource | Hourly Cost |
|----------|-------------|
| 3x cx2-4x8 VSI | ~$0.36 |
| 3x 500GB custom volume | ~$0.15 |
| 3x Floating IP | ~$0.03 |
| Transit Gateway | ~$0.04 |
| **Total** | **~$0.58/hr (~$14/day)** |

## Troubleshooting

### Transit Gateway not connecting

1. Verify Classic infrastructure is in the same region
2. Check Transit Gateway connections in IBM Cloud console
3. Ensure security groups allow traffic from 10.0.0.0/8

### Agent not downloading

1. Check internet connectivity via public gateway
2. Verify the agent download URL is accessible
3. Check `/var/log/wanclouds-init.log` for errors

### vCenter unreachable from VMware Migrator

1. Verify vCenter hosts in `/etc/hosts`
2. Check Transit Gateway connectivity
3. Verify firewall rules on vCenter side

## Related Documentation

- [Understand the Wanclouds VPC+ migration setup on IBM Cloud](../docs/guides/01-understand-the-wanclouds-vpc-plus-migration-setup.md)
- [Deploy the Wanclouds migration servers with Terraform](../docs/guides/02-deploy-the-wanclouds-migration-servers-with-terraform.md)
- [Run a Wanclouds VPC+ migration and validate the result](../docs/guides/06-run-a-wanclouds-vpc-plus-migration.md)
