# Why does Terraform say the BearerToken property is required?

`terraform apply` fails with a BearerToken error when no IBM Cloud API key is set. Set `IBMCLOUD_API_KEY` or `ibmcloud_api_key`.

![The IBM Cloud provider needs an API key. Without IBMCLOUD_API_KEY set, apply stops with a BearerToken error.](../images/t08-bearertoken.drawio.svg)

[Download the diagram](../images/t08-bearertoken.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. The API key variable must be set in the shell

## Terms used on this page

- **API key:** the credential that the IBM Cloud provider uses to get a token from IBM Cloud IAM.
- **`IBMCLOUD_API_KEY`:** the environment variable that the provider reads for the key.

## What's happening

`terraform apply` fails with:

> The BearerToken property is required but was not specified.

## Why it's happening

The provider has no API key, so it cannot get a token. `provider.tf` in `terraform-vpc` reads `ibmcloud_api_key` from the variable, or the provider reads `IBMCLOUD_API_KEY` from the environment.

## How to fix it

Set the key in the shell that runs Terraform. If you keep it in a file that exports `IBMCLOUD_API_KEY`, load that file:

```bash
source <path-to-env-file>
```

Or set `ibmcloud_api_key` in `terraform.tfvars`. Then run `terraform apply` again.

## Where these come from

- The file `provider.tf` in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
