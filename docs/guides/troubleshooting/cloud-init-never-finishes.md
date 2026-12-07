# Why does cloud-init never finish on my VPC server?

Cloud-init keeps running when a `user_data` script calls `cloud-init status --wait`. Each waits for the other to end. Remove the call from the script.

![A user_data script runs under cloud-init. If the script calls cloud-init status --wait, cloud-init waits for the script and the script waits for cloud-init.](../images/t03-cloud-init-deadlock.drawio.svg)

[Download the diagram](../images/t03-cloud-init-deadlock.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. cloud-init runs the script and waits for it to end
2. The script waits for cloud-init to end

## Terms used on this page

- **cloud-init:** the program that runs first-boot setup on a cloud server.
- **`user_data`:** the script that a server receives at creation and runs through cloud-init.

## What's happening

Cloud-init never completes. `ps aux` shows `cloud-init status --wait` running.

## Why it's happening

Cloud-init waits for the `user_data` script to finish. The script calls `cloud-init status --wait`, which waits for cloud-init to finish. Neither can end.

## How to fix it

Remove `cloud-init status --wait` from the `user_data` script. Then rebuild the server.

## Where these come from

- The init scripts in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
