# Why does my Wanclouds agent not appear in the VPC+ console?

The `agent` service on a Wanclouds backup manager is active, but the VPC+ console does not list the server. A wrong `USER_ID` causes it.

![The agent on the backup manager reads USER_ID from /etc/agent_env_vars and registers with the Wanclouds VPC+ console. A wrong USER_ID leaves the console list empty.](../images/t01-agent-not-in-console.drawio.svg)

[Download the diagram](../images/t01-agent-not-in-console.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. USER_ID in the file must match your account
2. The list shows the backup manager only when USER_ID matches

## Terms used on this page

- **`USER_ID`:** the identifier of your Wanclouds VPC+ account. The agent sends it so that the console lists the server under your account.
- **`/etc/agent_env_vars`:** the file on a Linux backup manager that holds `NAME` and `USER_ID`.

## What's happening

`systemctl status agent` shows the service as active. In the VPC+ console, **Disaster Recovery**, **Virtual Servers**, **Backup Managers** does not list the backup manager.

## Why it's happening

The `USER_ID` in `/etc/agent_env_vars` does not match your account. The agent runs, but the console does not show it under your account. A `USER_ID` is a short identifier, a 32-character string of letters and digits. It is not a compound UUID.

## How to fix it

1. Copy your User ID from the VPC+ console.
2. Write the file on the backup manager. Replace `<your-correct-user-id>` with the ID. Keep the `NAME` line, because the command replaces the whole file.

   ```bash
   cat > /etc/agent_env_vars << EOF
   NAME=wanclouds-backup-manager-linux
   USER_ID=<your-correct-user-id>
   EOF
   ```

3. Restart the agent.

   ```bash
   systemctl restart agent
   ```

4. Refresh the Backup Managers list in the console. The backup manager appears.

If you deployed with Terraform, also correct `wanclouds_user_id` in `terraform.tfvars`, so that a rebuilt server gets the right value.

## Where these come from

- The files `templates/linux_backup_manager_init.sh` in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
