# Wanclouds VPC+ Migration Infrastructure

Terraform configuration for deploying Wanclouds VPC+ migration infrastructure in IBM Cloud VPC. This deploys the migration agents required to migrate workloads from IBM Cloud Classic and VMware environments to IBM Cloud VPC.

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         IBM Cloud VPC (us-south-1)                       │
│  ┌─────────────────────────────────────────────────────────────────┐    │
│  │                    Migration Subnet (10.240.0.0/24)              │    │
│  │                                                                   │    │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐   │    │
│  │  │Linux Backup  │  │Windows Backup│  │  VMware Migrator     │   │    │
│  │  │Manager       │  │Manager       │  │                      │   │    │
│  │  │cx2-4x8       │  │cx2-4x8       │  │  cx2-4x8             │   │    │
│  │  │+500GB data   │  │+500GB data   │  │  +500GB data         │   │    │
│  │  └──────────────┘  └──────────────┘  └──────────────────────┘   │    │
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
| VMware Migrator | Migrates VMs from VMware vSphere | SSH (port 22) |
| Transit Gateway | Enables connectivity between VPC and Classic | - |
| Data Volumes | 500GB storage per migrator for staging | - |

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
# Required: ibmcloud_api_key, ssh_public_key, wanclouds_user_id

# 4. Initialize Terraform
terraform init

# 5. Review the plan
terraform plan

# 6. Deploy
terraform apply
```

## Configuration

### Required Variables

| Variable | Description |
|----------|-------------|
| `ibmcloud_api_key` | IBM Cloud Platform API key |
| `ssh_public_key` | SSH public key for VSI access |
| `wanclouds_user_id` | Wanclouds User ID from VPC+ console |

### Optional Variables

| Variable | Default | Description |
|----------|---------|-------------|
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

### Linux Backup Manager

1. SSH to the instance:
   ```bash
   ssh root@<floating-ip>
   ```

2. Configure the agent:
   ```bash
   vi /etc/agent_env_vars
   ```

3. Run the installation script:
   ```bash
   /opt/wanclouds/backup-manager-linux-script.sh
   ```

4. Verify the agent:
   ```bash
   systemctl status wanclouds-agent
   ```

### Windows Backup Manager

1. RDP to the instance using the floating IP
2. Retrieve the Administrator password from IBM Cloud console
3. Configure `C:\ProgramData\Wanclouds\agent_env_vars.txt`
4. Run the PowerShell installation script:
   ```powershell
   C:\ProgramData\Wanclouds\backup-manager-script.ps1
   ```

### VMware Migrator

1. SSH to the instance:
   ```bash
   ssh root@<floating-ip>
   ```

2. Verify vCenter connectivity:
   ```bash
   ping vcenter.example.local
   ```

3. Configure the agent:
   ```bash
   vi /etc/agent_env_vars
   ```

4. Start the migrator:
   ```bash
   systemctl start vmware-migrator
   systemctl status vmware-migrator
   ```

## Outputs

After deployment, Terraform outputs include:

- `vpc_id` - VPC resource ID
- `linux_backup_manager_floating_ip` - SSH access IP
- `windows_backup_manager_floating_ip` - RDP access IP
- `vmware_migrator_floating_ip` - SSH access IP
- `transit_gateway_id` - Transit Gateway ID
- `ssh_commands` - Ready-to-use SSH commands

## Security Groups

### Backup Manager Security Group
- Inbound: SSH (22), RDP (3389), WinRM (5985-5986)
- Inbound: All traffic from 10.0.0.0/8 (Classic network)
- Outbound: All traffic

### VMware Migrator Security Group
- Inbound: SSH (22)
- Inbound: All traffic from 10.0.0.0/8 (Classic network)
- Outbound: All traffic

## Cleanup

```bash
terraform destroy
```

## Cost Estimate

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
