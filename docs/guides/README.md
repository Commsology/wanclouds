# Wanclouds VPC+ migration guides for IBM Cloud VPC

Set up and run the Wanclouds VPC+ migration servers on IBM Cloud VPC with Terraform, and fix the problems that setup meets. Start with guide 1.

![IBM Cloud Classic servers on the left connect through a Transit Gateway to a VPC that holds four Wanclouds migration servers. The servers report to the Wanclouds VPC+ console.](images/overview.drawio.svg)

[Download the diagram](images/overview.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. Wanclouds VPC+ console: the agents report to it by User ID
2. Transit Gateway: connects the VPC and Classic
3. Four migration servers created by the Terraform in terraform-vpc

## Terms used in these guides

- **Wanclouds VPC+:** a migration and management service from Wanclouds. IBM Cloud sells it as VPC+ Cloud Migration. It discovers servers in IBM Cloud Classic or VMware and moves them to IBM Cloud VPC. [IBM Cloud docs: Getting started with VPC+ Cloud Migration](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-getting-started-tutorial)
- **Backup manager:** a server in your VPC that runs a Wanclouds agent. It copies data from a source server during a migration.
- **VMware migrator:** a server in your VPC that runs the Wanclouds `vmware-migrator` program. It reads virtual machines from vCenter.
- **Transit Gateway:** an IBM Cloud service that connects a VPC to IBM Cloud Classic or to other VPCs. [IBM Cloud docs: About Transit Gateway](https://cloud.ibm.com/docs/transit-gateway?topic=transit-gateway-about)

## Guides, in reading order

1. [Understand the Wanclouds VPC+ migration setup on IBM Cloud](01-understand-the-wanclouds-vpc-plus-migration-setup.md): what the Terraform in `terraform-vpc` builds and why.
2. [Deploy the Wanclouds migration servers with Terraform](02-deploy-the-wanclouds-migration-servers-with-terraform.md): create the VPC, the Transit Gateway and the servers.
3. [Check the Wanclouds Linux backup manager agent](03-check-the-wanclouds-linux-backup-manager-agent.md): confirm the agent runs and appears in the console.
4. [Check the Wanclouds VMware migrator on IBM Cloud VPC](04-check-the-wanclouds-vmware-migrator.md): confirm OVFTool and the migrator run.
5. [Plan a Wanclouds VPC+ migration from IBM Cloud Classic](05-plan-a-wanclouds-vpc-plus-migration.md): what IBM documents before you start.
6. [Run a Wanclouds VPC+ migration and validate the result](06-run-a-wanclouds-vpc-plus-migration.md): what IBM documents for discovery, provisioning and validation.

## Troubleshooting, one page per problem

- [Why does my Wanclouds agent not appear in the VPC+ console?](troubleshooting/agent-not-in-console.md)
- [Why does the VMware migrator fail to install OVFTool?](troubleshooting/ovftool-install-fails.md)
- [Why does cloud-init never finish on my VPC server?](troubleshooting/cloud-init-never-finishes.md)
- [Why is the agent missing after my user_data script runs?](troubleshooting/user-data-stops-early.md)
- [Why does mkfs fail or format the wrong disk on a VPC server?](troubleshooting/mkfs-wrong-disk.md)
- [Why can't I connect over SSH to the Windows backup manager?](troubleshooting/windows-backup-manager-ssh.md)
- [Why does Terraform reject file() in a tfvars file?](troubleshooting/terraform-file-in-tfvars.md)
- [Why does Terraform say the BearerToken property is required?](troubleshooting/terraform-bearertoken.md)
- [Why does terraform apply fail on a shell variable?](troubleshooting/terraform-templatefile-variable.md)

## Where these come from

- [IBM Cloud docs: VPC+ Cloud Migration](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-getting-started-tutorial)
- The Terraform files in the folder `terraform-vpc` of the public repository [commsology/wanclouds](https://github.com/commsology/wanclouds), also printed in [Deploy the Wanclouds migration servers with Terraform](02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
