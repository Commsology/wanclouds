# Why does terraform apply fail on a shell variable?

`terraform apply` fails with "Invalid function argument" when a `templatefile()` script holds a shell variable such as `${SIZE_GB}`. Write `$${SIZE_GB}`.

![Terraform templatefile treats ${NAME} as a template variable. In a script that Terraform renders, a shell variable is written $${NAME}.](../images/t09-templatefile.drawio.svg)

[Download the diagram](../images/t09-templatefile.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. Two dollar signs keep the variable for the shell
2. The rendered script has one dollar sign

## Terms used on this page

- **`templatefile()`:** the Terraform function that fills a template file with values and returns the text.
- **Shell variable:** a variable that the shell on the server expands when the script runs.

## What's happening

`terraform apply` fails with "Invalid function argument" for a bash variable such as `${SIZE_GB}`.

## Why it's happening

`templatefile()` reads `${SIZE_GB}` as a Terraform template variable. The template has no value named `SIZE_GB`.

## How to fix it

Write two dollar signs. Terraform turns `$${SIZE_GB}` into `${SIZE_GB}` in the rendered script, and the shell on the server expands it.

```bash
echo "Found device $disk with size $${SIZE_GB}GB"
```

Variables that Terraform fills, such as `${wanclouds_user_id}`, keep one dollar sign.

## Where these come from

- The file `templates/vmware_migrator_init.sh` in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
