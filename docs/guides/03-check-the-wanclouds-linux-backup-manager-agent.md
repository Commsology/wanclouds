# Check the Wanclouds Linux backup manager agent

<!-- evidence: blocked reason="the checks are read from the init script; no recorded session on a deployed backup manager" -->

Confirm that the Linux backup manager mounted its data volume, wrote its agent configuration, runs the agent service and appears in the VPC+ console.

By the end of this tutorial you will have:

- a mounted `/data` volume on the Linux backup manager;
- an `/etc/agent_env_vars` file with your `USER_ID`;
- a running `agent` service;
- the backup manager listed in the VPC+ console.

![The Linux backup manager server holds a 500 GB data volume and runs the agent service. The agent registers with the Wanclouds VPC+ console by User ID. Classic servers are reached through the Transit Gateway.](images/03-linux-agent.drawio.svg)

[Download the diagram](images/03-linux-agent.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. Linux backup manager: runs the agent service named agent
2. Data volume: staging space for migration data
3. Console: lists the backup manager after the agent registers

## Before you begin

- You ran [Deploy the Wanclouds migration servers with Terraform](02-deploy-the-wanclouds-migration-servers-with-terraform.md) with `wanclouds_user_id` set.
- You have the address of the Linux backup manager from `terraform output`. A floating IP exists only if you set `create_floating_ips = true`. Without one, connect from a host that can reach the private address, for example over the Transit Gateway.
- You have the private key that matches the public key you gave Terraform.

The steps use `<LINUX_BM_IP>` for the address of the Linux backup manager. Replace it once and keep the value.

## Terms used in this tutorial

- **Backup manager:** the server that runs the Wanclouds agent and copies data from source servers.
- **Agent:** the `agent` systemd service on the backup manager. It registers the server with the Wanclouds VPC+ console.
- **`/etc/agent_env_vars`:** the file that the agent reads. `NAME` is the agent type and `USER_ID` identifies your Wanclouds account.
- **Data volume:** a 500 GB block volume that holds migration data. The init script mounts it at `/data`.

## Step 1: Connect to the backup manager

Connect over SSH. The repository's deployment notes connect as `root`.

```bash
ssh root@<LINUX_BM_IP>
```

If the connection is refused, check that the security group allows port 22 from your address. The backup manager security group allows port 22 from any address.

## Step 2: Read the initialisation log

The init script that Terraform passed as `user_data` writes a log. Read the end of it.

```bash
tail -n 20 /var/log/wanclouds-init.log
```

The script ends by writing `Linux Backup Manager initialization complete`. If the line is missing, the script is still running or stopped early. See [Why is the agent missing after my user_data script runs?](troubleshooting/user-data-stops-early.md).

## Step 3: Check the data volume

The script mounts the 500 GB data volume at `/data`. Check it.

```bash
df -h /data
```

Look at the `Size` column. It shows about 500 GB. If `/data` is on the boot disk, the script did not find the volume. See [Why does mkfs fail or format the wrong disk on a VPC server?](troubleshooting/mkfs-wrong-disk.md).

## Step 4: Check the agent configuration

The script wrote the agent configuration from your `terraform.tfvars`. Read it.

```bash
cat /etc/agent_env_vars
```

The file has two lines. `NAME` is `wanclouds-backup-manager-linux`. `USER_ID` is the value that you set in `wanclouds_user_id`.

## Step 5: Check the agent service

The service is named `agent`. Check it.

```bash
systemctl status agent
```

The `Active` line shows `active`.

## Step 6: Find the backup manager in the console

In the Wanclouds VPC+ console, open **Disaster Recovery**, then **Virtual Servers**, then **Backup Managers**. The Linux backup manager is in the list. If the service is active and the list is empty, see [Why does my Wanclouds agent not appear in the VPC+ console?](troubleshooting/agent-not-in-console.md).

## Step 7: Find the backup manager's SSH key

The script creates an SSH key pair at `/root/.ssh/id_rsa`. The backup manager uses it to connect to source servers. Print the public key.

```bash
cat /root/.ssh/id_rsa.pub
```

The output is one line that starts with `ssh-rsa`. Wanclouds' agent instructions describe adding the backup manager's public key to each source server. Follow Wanclouds' instructions for your source operating system at [docs.wanclouds.net](https://docs.wanclouds.net).

## The VMware backup manager and the Windows backup manager

The VMware backup manager writes the same `NAME` as the Linux backup manager and runs the same Wanclouds backup manager script, after the Wanclouds prerequisite setup script. Steps 1 to 6 apply to it, except that its log contains `VMware Backup Manager initialization complete`. The Windows backup manager uses `C:\ProgramData\agent_env_vars.txt` and connects as `Administrator`. This tutorial does not cover it. After the Windows server boots, check `C:\wanclouds-init.log` for the result of each setup step.

## Next steps

- [Plan a Wanclouds VPC+ migration from IBM Cloud Classic](05-plan-a-wanclouds-vpc-plus-migration.md)
- To remove the servers, run `terraform destroy` in `terraform-vpc`.

## Where these come from

- The files `templates/linux_backup_manager_init.sh`, `templates/vmware_backup_manager_init.sh`, `templates/windows_backup_manager_init.ps1` and `security_groups.tf` in `terraform-vpc`.
- [Wanclouds documentation](https://docs.wanclouds.net)
