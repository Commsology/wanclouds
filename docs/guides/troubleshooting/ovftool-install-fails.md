# Why does the VMware migrator fail to install OVFTool?

`vmware-migrator` exits at start because its bundled OVFTool installer fails on Ubuntu 22.04. Install OVFTool from the zip file, then start it.

![The vmware-migrator binary tries to install OVFTool at start. The install fails and the migrator exits. Installing OVFTool from the zip file first lets the migrator start.](../images/t02-ovftool.drawio.svg)

[Download the diagram](../images/t02-ovftool.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. The migrator exits when its bundled installer fails
2. Pre-installed OVFTool: the migrator finds it and starts

## Terms used on this page

- **OVFTool:** a VMware command-line tool that exports virtual machines in OVF format. `vmware-migrator` needs it.
- **`vmware-migrator`:** the Wanclouds program on the VMware migrator server that reads virtual machines from vCenter.

## What's happening

`vmware-migrator` stops at start with this log:

```
level=error msg="OVFTool is not installed"
level=info msg="installing OVFtool in your system"
level=info msg="ovftool is being installed now"
Extracting VMware Installer...done.
Installation was unsuccessful.
level=error msg="Unable to install OVFtool. Error: failed to execute ovftool binary: exit status 1."
panic: Exiting program because prerequisites are not installed
```

This happened on Ubuntu 22.04 on an IBM Cloud VPC server with kernel 5.15.0-1092-ibm. The Terraform in guide 2 starts the migrator on Ubuntu 24.04, and no failure is recorded on that image.

## Why it's happening

The `vmware-migrator` binary bundles an OVFTool installer, VMware VMIS build 14928104. On Ubuntu 22.04 the installer starts and does not complete. Its log is at `/tmp/vmware-root/vmware-vmis-*.log`.

## How to fix it

1. To diagnose, read the installer log, check whether OVFTool exists, and read the migrator log.

   ```bash
   cat /tmp/vmware-root/vmware-vmis-*.log
   which ovftool
   cat /var/log/vmware-migrator.log
   ```

2. Install OVFTool from the zip distribution. The zip needs no licence prompt. The file comes from the third-party GitHub repository `rgl/ovftool-binaries`, not from VMware.

   ```bash
   wget "https://github.com/rgl/ovftool-binaries/raw/main/archive/VMware-ovftool-4.6.3-24031167-lin.x86_64.zip" -O ovftool.zip
   unzip -o ovftool.zip -d /usr/lib/
   ln -sf /usr/lib/ovftool/ovftool /usr/local/bin/ovftool
   chmod +x /usr/local/bin/ovftool
   ```

3. Check the version. The output is `VMware ovftool 4.6.3 (build-24031167)`.

   ```bash
   ovftool --version
   ```

4. Start the migrator. Replace `<your-user-id>` with your Wanclouds `USER_ID`.

   ```bash
   sudo USER_ID=<your-user-id> ./vmware-migrator
   ```

The log then shows these lines, and the migrator starts:

```
level=info msg="checking ovftool" package=third_party
level=info msg="OVFTool is already installed" package=third_party
level=info msg="executing migrator on ip: 0.0.0.0, port: 5055"
```

The Terraform template `templates/vmware_migrator_init.sh` in `terraform-vpc` installs OVFTool this way before it starts the migrator.

## Related

The script `backup-manager-prerequisite-setup.sh` prepares source servers for a migration to IBM Cloud VPC. It installs cloud-init, kernel command-line options, the NoCloud datasource, `nofail` for secondary drives in `fstab`, and virtio drivers. It does not install OVFTool or any VMware migrator prerequisite.

## Where these come from

- The file `templates/vmware_migrator_init.sh` in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
- [rgl/ovftool-binaries on GitHub](https://github.com/rgl/ovftool-binaries)
