# Check the Wanclouds VMware migrator on IBM Cloud VPC

<!-- evidence: blocked reason="the checks are read from the init script and a recorded OVFTool failure; no recorded session on a deployed migrator" -->

Confirm that the VMware migrator has OVFTool, your vCenter host names and a running `vmware-migrator` program, and start the program by hand if it is not.

By the end of this tutorial you will have:

- OVFTool installed on the VMware migrator;
- your vCenter host names in `/etc/hosts`;
- a running `vmware-migrator` program that listens on port 5055.

![The VMware migrator server in the VPC runs the vmware-migrator binary and OVFTool. It reaches vCenter in the VMware environment through the Transit Gateway.](images/04-vmware-migrator.drawio.svg)

[Download the diagram](images/04-vmware-migrator.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. VMware migrator: runs the vmware-migrator binary
2. OVFTool: VMware tool the migrator needs before it starts
3. Console: receives the migrator by User ID

## Before you begin

- You ran [Deploy the Wanclouds migration servers with Terraform](02-deploy-the-wanclouds-migration-servers-with-terraform.md) with `deploy_vmware_migrator` left at `true`. For the vCenter host names, set `vcenter_hosts` as well.
- Your vCenter has a private route from the VPC. The design in these guides uses the Transit Gateway for that route.
- You have the address of the VMware migrator from `terraform output`, and your Wanclouds `USER_ID`.

The steps use `<MIGRATOR_IP>` for the address of the VMware migrator and `<VCENTER_HOSTNAME>` for the vCenter host name. Replace each once and keep the value.

## Terms used in this tutorial

- **VMware migrator:** the server that runs `vmware-migrator`, the Wanclouds program that reads virtual machines from vCenter.
- **vCenter:** the VMware management server. The migrator uses it to find and export virtual machines.
- **OVFTool:** a VMware command-line tool that exports virtual machines in OVF format. `vmware-migrator` needs it.
- **`/etc/hosts`:** the file that maps host names to addresses before DNS is asked.

## Step 1: Connect to the VMware migrator

Connect over SSH.

```bash
ssh root@<MIGRATOR_IP>
```

The migrator security group allows port 22 from any address and all traffic from `10.0.0.0/8`.

## Step 2: Check the vCenter host names

The init script appends each `vcenter_hosts` entry to `/etc/hosts`. Look for your host name.

```bash
grep <VCENTER_HOSTNAME> /etc/hosts
```

The output shows the vCenter address followed by the host name. If nothing prints, the entry was not in `vcenter_hosts` when Terraform ran.

## Step 3: Check OVFTool

The init script installs OVFTool 4.6.3 from a zip file before it starts the migrator. Check the version.

```bash
ovftool --version
```

The output is `VMware ovftool 4.6.3 (build-24031167)`. If the command is not found, see [Why does the VMware migrator fail to install OVFTool?](troubleshooting/ovftool-install-fails.md).

## Step 4: Read the migrator log

The init script starts `vmware-migrator` in the background and writes its output to `/var/log/vmware-migrator.log`. Read the log.

```bash
tail -n 20 /var/log/vmware-migrator.log
```

The log shows `OVFTool is already installed` and `executing migrator on ip: 0.0.0.0, port: 5055`. Port 5055 is the port that the migrator listens on.

## Step 5: Start the migrator by hand if it is not running

If the log is empty or the program is not running, start it. `USER_ID` identifies your Wanclouds account.

```bash
sudo USER_ID=<your-user-id> ./vmware-migrator
```

Run the command in the folder that holds the `vmware-migrator` file. The init script downloads it to `/root`. OVFTool must already be installed, because the program tries to install its own copy otherwise.

## Next steps

- [Plan a Wanclouds VPC+ migration from IBM Cloud Classic](05-plan-a-wanclouds-vpc-plus-migration.md)
- To register the migrator and your vCenter as a source, follow Wanclouds' instructions at [docs.wanclouds.net](https://docs.wanclouds.net). Use port 5055, the port in the log.

## Where these come from

- The file `templates/vmware_migrator_init.sh` and `security_groups.tf` in `terraform-vpc`.
- [Wanclouds documentation](https://docs.wanclouds.net)
