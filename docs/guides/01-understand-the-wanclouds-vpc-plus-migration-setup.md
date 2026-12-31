# Understand the Wanclouds VPC+ migration setup on IBM Cloud

The Terraform in `terraform-vpc` builds a VPC in `us-south-1` with four migration servers and a Transit Gateway to Classic. This page lists each resource.

![A VPC in us-south-1 with one subnet, a public gateway and four servers, each with a 500 GB data volume. A Transit Gateway connects the VPC to IBM Cloud Classic.](images/01-architecture.drawio.svg)

[Download the diagram](images/01-architecture.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. Public gateway: lets the servers reach the internet to download agents
2. The four migration servers, each with a 500 GB data volume
3. Two security groups: one for the backup managers, one for the migrator
4. Transit Gateway: joins the VPC and IBM Cloud Classic

## Terms used in this guide

- **VPC:** a Virtual Private Cloud, your own isolated network in an IBM Cloud region.
- **Address prefix:** the range of addresses that a zone of a VPC can use. Subnets must fit inside it.
- **Subnet:** a range of addresses inside one zone. Servers get their private address from it.
- **Public gateway:** a resource that lets servers in a subnet start connections to the internet. It does not accept connections from the internet.
- **Security group:** a set of rules that allow traffic to or from a server. Anything not allowed is dropped.
- **Transit Gateway:** an IBM Cloud service that connects VPCs and IBM Cloud Classic. A VPC connection and a Classic connection on one gateway let their servers reach each other on private addresses. [IBM Cloud docs: About Transit Gateway](https://cloud.ibm.com/docs/transit-gateway?topic=transit-gateway-about)
- **Backup manager and VMware migrator:** servers that run Wanclouds software. The backup manager copies data from a source server. The VMware migrator reads virtual machines from vCenter.
- **`USER_ID`:** the identifier of your Wanclouds VPC+ account. The agents send it so that the console shows them in your account.

## What the Terraform creates

| Resource | Setting | Where it is set |
|---|---|---|
| VPC | Address prefix `10.240.0.0/18` in zone `us-south-1` | `vpc_address_prefix`, `zone` |
| Subnet | `10.240.0.0/24`, attached to the public gateway | `subnet_cidr` |
| Public gateway | One, in the zone | `vpc.tf` |
| Linux backup manager | Profile `cx2-4x8` (4 vCPU, 8 GB), image `ibm-ubuntu-24-04-3-minimal-amd64-5` | `linux_image_name`, `vsi_profile` |
| VMware backup manager | Same profile and Linux image | `deploy_vmware_backup_manager` |
| Windows backup manager | Profile `cx2-4x8`, image `ibm-windows-server-2022-full-standard-amd64-33` | `windows_image_name` |
| VMware migrator | Profile `cx2-4x8`, Linux image | `deploy_vmware_migrator` |
| Data volumes | One 500 GB volume, profile `custom`, 3000 IOPS, per server | `data_volume_size`, `data_volume_iops` |
| Floating IPs | None by default. One per server when `create_floating_ips` is `true` | `create_floating_ips` |
| Transit Gateway | Local (not global), with a VPC connection and a Classic connection named `classic-connection` | `enable_transit_gateway`, `classic_connection_name` |

Each feature flag (`deploy_linux_backup_manager`, `deploy_windows_backup_manager`, `deploy_vmware_backup_manager`, `deploy_vmware_migrator`) defaults to `true`. Set a flag to `false` to leave that server out.

## Security groups

Two security groups protect the servers. The Linux, Windows and VMware backup managers share the first one.

| Rule | Backup manager group | VMware migrator group |
|---|---|---|
| Inbound TCP 22 (SSH) | From `management_source_cidrs` | From `management_source_cidrs` |
| Inbound TCP 3389 (RDP) | From `management_source_cidrs` | Not allowed |
| Inbound TCP 5985 to 5986 (WinRM) | From `management_source_cidrs` | Not allowed |
| Inbound, all protocols | From `10.0.0.0/8` (Classic private network) | From `10.0.0.0/8` |
| Outbound, all protocols | To `0.0.0.0/0` | To `0.0.0.0/0` |

`management_source_cidrs` defaults to `0.0.0.0/0`, so any address on the internet can try to connect to a server that has a floating IP. Set it to your own addresses in `terraform.tfvars`.

## How the servers start

Each server receives a `user_data` script from Terraform. The script runs when the server first boots. On the Linux servers it formats the data volume, mounts it at `/data`, and downloads the Wanclouds program. The scripts write a log to `/var/log/wanclouds-init.log`. The Linux and VMware backup managers write `/etc/agent_env_vars` with `NAME=wanclouds-backup-manager-linux` and the `USER_ID` from `terraform.tfvars`, then run the Wanclouds backup manager script. The VMware migrator installs OVFTool, then starts `vmware-migrator` and writes its output to `/var/log/vmware-migrator.log`. The Windows backup manager initialises its data disk as NTFS, writes its log to `C:\wanclouds-init.log`, writes `C:\ProgramData\agent_env_vars.txt`, installs OpenSSH Server and, when `windows_source_server_ips` is set, sets WinRM trusted hosts.

## What the migration moves

IBM describes the background work that VPC+ Cloud Migration does during provisioning: it captures images, exports them to IBM Cloud Object Storage, converts them to the required VPC format, and imports them into VPC. [IBM Cloud docs: Provisioning your resources in VPC](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-provision) The role that each server in this setup plays in those steps is described by Wanclouds. Check Wanclouds' documentation at [docs.wanclouds.net](https://docs.wanclouds.net) for it.

## Next steps

- [Deploy the Wanclouds migration servers with Terraform](02-deploy-the-wanclouds-migration-servers-with-terraform.md)

## Where these come from

- The files `vpc.tf`, `security_groups.tf`, `storage.tf`, `backup_manager.tf`, `vmware_migrator.tf`, `transit_gateway.tf`, `variables.tf` and `templates/` in `terraform-vpc`.
- [IBM Cloud docs: About Transit Gateway](https://cloud.ibm.com/docs/transit-gateway?topic=transit-gateway-about)
- [IBM Cloud docs: Provisioning your resources in VPC](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-provision)
