# Why does mkfs fail or format the wrong disk on a VPC server?

`mkfs.ext4` fails or formats the wrong disk on a VPC server when a script hard-codes `/dev/vdc`. Find the data volume by its size instead.

![A VPC virtual server has several disks. The data volume is not always /dev/vdc, so a script finds it by size.](../images/t05-wrong-disk.drawio.svg)

[Download the diagram](../images/t05-wrong-disk.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. The device name changes between servers
2. The script selects the first disk of 100 GB or more

## Terms used on this page

- **`mkfs.ext4`:** the command that creates an ext4 file system on a disk.
- **Data volume:** the 500 GB block volume that holds migration data.
- **`/dev/vdb`, `/dev/vdc`:** device names for disks on a VPC server.

## What's happening

`mkfs.ext4` reports "Not enough space", or the script formats a disk that is not the data volume.

## Why it's happening

The script names `/dev/vdc` as the data volume. The disk layout of a VPC server varies, so `/dev/vdc` can be a small configuration disk and not the 500 GB data volume.

## How to fix it

Select the data volume by size. This loop picks the first disk of 100 GB or more. The init scripts in `terraform-vpc/templates` use it.

```bash
for disk in /dev/vdb /dev/vdc /dev/vdd /dev/vde; do
    if [ -b "$disk" ]; then
        SIZE_GB=$(lsblk -b -dn -o SIZE "$disk" 2>/dev/null | awk '{printf "%d", $1/1073741824}')
        if [ "$SIZE_GB" -ge 100 ]; then
            DATA_DEVICE="$disk"
            break
        fi
    fi
done
```

If you put this loop in a Terraform template, write `$${SIZE_GB}` where the script uses `${SIZE_GB}`. See [Why does terraform apply fail on a shell variable?](terraform-templatefile-variable.md).

## Where these come from

- The file `templates/vmware_migrator_init.sh` in `terraform-vpc`, printed in [Deploy the Wanclouds migration servers with Terraform](../02-deploy-the-wanclouds-migration-servers-with-terraform.md#files-used-in-this-page).
