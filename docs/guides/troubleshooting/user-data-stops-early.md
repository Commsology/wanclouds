# Why is the agent missing after my user_data script runs?

The VPC server boots without the Wanclouds agent and with no visible error. A `set -e` line in the `user_data` script stops it at the first failed command.

![A user_data script that starts with set -e stops at its first failing command. Later steps, including the agent install, do not run.](../images/t04-user-data-set-e.drawio.svg)

[Download the diagram](../images/t04-user-data-set-e.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. The script ends at the first failed command
2. The server boots without the agent

## Terms used on this page

- **`user_data`:** the script that a server receives at creation and runs on first boot.
- **`set -e`:** a shell setting that ends the script when any command fails.

## What's happening

The server boots. The agent is not installed. No error appears.

## Why it's happening

With `set -e`, one failed command ends the whole script. Every step after it, including the agent install, does not run.

## How to fix it

1. Remove `set -e` from the script.
2. Mark each command that can fail with a warning instead. For example:

   ```bash
   ./backup-manager-linux-script.sh || echo "WARNING: backup-manager-linux-script.sh exited with code $?"
   ```

3. Read `/var/log/wanclouds-init.log` for the warnings. The init scripts in `terraform-vpc/templates` use this pattern.

## Where these come from

- The file `templates/linux_backup_manager_init.sh` in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
