# Why can't I connect over SSH to the Windows backup manager?

SSH to the Windows backup manager is refused soon after deployment while OpenSSH Server installs. Wait 5 to 10 minutes, then connect as `Administrator`.

![The Windows backup manager takes longer than a Linux server to install OpenSSH. Connect as Administrator on port 22 after the install, or use RDP on port 3389.](../images/t06-windows-ssh.drawio.svg)

[Download the diagram](../images/t06-windows-ssh.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. Windows backup manager: allows SSH 22 and RDP 3389 from `management_source_cidrs`

## Terms used on this page

- **Windows backup manager:** the Windows Server that Terraform creates to migrate Windows servers.
- **OpenSSH Server:** the Windows feature that accepts SSH connections. The init script installs it.
- **RDP:** the Remote Desktop Protocol, on TCP port 3389.

## What's happening

An SSH connection to the Windows backup manager is refused.

## Why it's happening

The init script installs OpenSSH Server on first boot. Windows first-boot setup takes longer than Linux, 5 to 10 minutes, so the SSH service is not ready at first.

## How to fix it

1. Wait 5 to 10 minutes after the deployment finishes.
2. Connect as `Administrator`, not `root`.

   ```bash
   ssh -i ~/.ssh/id_rsa Administrator@<windows-ip>
   ```

3. If SSH still fails, connect with RDP on port 3389. The backup manager security group allows port 3389. Check `C:\wanclouds-init.log` on the server for the result of each setup step.

## Where these come from

- The files `templates/windows_backup_manager_init.ps1` and `security_groups.tf` in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
