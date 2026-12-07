# Why does Terraform reject file() in a tfvars file?

`terraform plan` fails with "Functions may not be called here" when `terraform.tfvars` calls `file()`. Put the call in a `locals` block in a `.tf` file.

![Terraform does not evaluate functions in a .tfvars file. A locals block in a .tf file calls file() instead.](../images/t07-file-in-tfvars.drawio.svg)

[Download the diagram](../images/t07-file-in-tfvars.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. The locals block reads the SSH key with file()

## Terms used on this page

- **`.tfvars` file:** a file of variable values. Terraform reads values from it and does not evaluate functions in it.
- **`locals` block:** a block in a `.tf` file that defines named values and can call functions.

## What's happening

`terraform plan` fails with:

> Functions may not be called here.

## Why it's happening

A `.tfvars` file can hold only literal values. A call to `file()` is a function call.

## How to fix it

Read the key in a `locals` block in a `.tf` file. `terraform-vpc/variables.tf` does this:

```hcl
locals {
  ssh_public_key = var.ssh_public_key != "" ? var.ssh_public_key : file("~/.ssh/id_rsa.pub")
}
```

Leave `ssh_public_key` empty in `terraform.tfvars` to use `~/.ssh/id_rsa.pub`, or paste the key text as the value.

## Where these come from

- The file `variables.tf` in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
