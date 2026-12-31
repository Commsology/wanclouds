# Wanclouds VPC+ migration on IBM Cloud VPC: guides and Terraform

This repository holds a set of guides and the Terraform that builds the migration servers they describe. The guides show how to deploy the Wanclouds VPC+ migration servers on IBM Cloud VPC, check the Linux backup manager agent and the VMware migrator, plan and run a migration from IBM Cloud Classic, and fix nine problems that the setup meets.

This is not an IBM product and not a Wanclouds product. IBM does not support it, and Wanclouds does not support it. Wanclouds VPC+ is a migration service from Wanclouds that IBM Cloud sells as VPC+ Cloud Migration. The Terraform downloads the Wanclouds agent programs from the addresses that Wanclouds publishes. This repository contains none of the Wanclouds software.

## Status

As of 28 December 2026 the guides are written. Guides 2 to 4 are not yet checked by a recorded run: no recorded `terraform apply` of `terraform-vpc`, and no recorded session on a deployed backup manager or migrator. Guides 5 and 6 repeat what the IBM Cloud documentation says, and cite it. Read the guides with that in mind and try the Terraform in a test account first.

## Requirements

- An IBM Cloud account that can create a VPC, a Transit Gateway, virtual servers and block storage, and an IBM Cloud API key.
- A Wanclouds VPC+ user ID, from the VPC+ console.
- Terraform 1.5 or later and the IBM Cloud provider. The provider version is pinned in `terraform-vpc/.terraform.lock.hcl`.
- An SSH key pair.

## Use

```
git clone https://github.com/commsology/wanclouds.git
cd wanclouds/terraform-vpc
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`: set your API key, resource group, public SSH key and Wanclouds user ID. Never commit this file. Then run:

```
terraform init
terraform plan
terraform apply
```

Guide 2 explains each value and each output. By default the security group rules accept SSH, RDP and WinRM from any address, so set `management_source_cidrs` before you give a server a floating IP.

If you give VPC+ access to your account, remove it when you finish: delete the IBM Cloud API key, the Classic API key and the user that you created for it. `terraform destroy` does not do this.

## Guides

The guides are at <https://www.commsology.com/guides/wanclouds/>. Their source is in `docs/guides`.

## Licence

Apache License 2.0. See `LICENSE`.

## Contributions

This repository is published from a private source repository, and each publish replaces its files. Pull requests and issues are not accepted here. To contact the author, use the contact details on <https://www.commsology.com>.
