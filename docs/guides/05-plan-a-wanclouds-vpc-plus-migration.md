# Plan a Wanclouds VPC+ migration from IBM Cloud Classic

<!-- evidence: cited -->

IBM documents what to prepare before VPC+ Cloud Migration moves Classic servers to VPC: limits, access, credentials, a storage bucket, a Transit Gateway.

This page describes the design that IBM documents. Each fact links to the IBM page that states it.

![The Wanclouds VPC+ Cloud Migration tool reads a Classic account with a Classic API key, uses an Object Storage bucket to hold images, and provisions resources in a VPC with an IBM Cloud API key.](images/05-plan.drawio.svg)

[Download the diagram](images/05-plan.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. The migration tool: discovers Classic resources and provisions VPC resources
2. Object Storage bucket: holds images and volumes during the migration
3. VPC: receives the migrated resources

## Terms used in this guide

- **VPC+ Cloud Migration:** the IBM Cloud name for the Wanclouds VPC+ migration tool. It discovers Classic resources and provisions them in VPC. [IBM Cloud docs: Getting started](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-getting-started-tutorial)
- **Classic API key:** a key for IBM Cloud Classic infrastructure. The tool uses it to discover your Classic environment.
- **IBM Cloud API key:** a key for your IBM Cloud account. The tool uses it to create resources in VPC.
- **Object Storage bucket:** a bucket in IBM Cloud Object Storage. The tool stores images and volumes in it during the migration.
- **VRA configuration file:** a Vyatta 5600 `set` command file in `txt` format. It is optional.

## What to review first

IBM lists four review tasks. [IBM Cloud docs: Planning for migration](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-planning-for-migration)

- Check that the Classic components you migrate are within the VPC quotas and service limits.
- Read the migration considerations for specific infrastructure components.
- Compare the Classic and VPC environments. IBM names dedicated virtual servers, available server profiles and IPv6 addressing as components that differ between Classic and VPC.
- Read the VPC pricing. IBM links it because Classic and VPC prices can differ.

## Permissions and service access

- Ask your account administrator for permissions for Classic and VPC.
- To migrate boot volumes, secondary volumes and images from Classic, grant access between VPC Image Services and IBM Cloud Object Storage. [IBM Cloud docs: Granting access between services](https://cloud.ibm.com/docs/vpc?topic=vpc-object-storage-prereq)

## Credentials to gather

IBM lists these items. [IBM Cloud docs: Planning for migration](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-planning-for-migration)

| Item | What IBM says |
|---|---|
| Username | Create a user for VPC+ Cloud Migration only, so that you can delete it afterwards. |
| Classic API key | Required. |
| IBM Cloud API key | Create one for VPC+ Cloud Migration. It needs Reader and Writer access. |
| Object Storage bucket and resource instance ID | The bucket holds images and volumes during the migration. The resource instance ID lets the tool access Object Storage and import images. |
| VRA configuration file | Optional. It adds access control lists, VPN gateways and public gateways to discovery. JSON format is not supported. |

## Connecting Classic and VPC

IBM states that resources in VPC can still need to reach resources in Classic. A Transit Gateway bridges the two environments. The tool can create the gateway, or you can create it in IBM Cloud. [IBM Cloud docs: Planning for migration](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-planning-for-migration) The Terraform in guide 2 creates a gateway with a VPC connection and a Classic connection. See [Understand the Wanclouds VPC+ migration setup on IBM Cloud](01-understand-the-wanclouds-vpc-plus-migration-setup.md).

## Getting access to the tool

IBM documents these steps. [IBM Cloud docs: Getting started with VPC+ Cloud Migration](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-getting-started-tutorial)

1. Open the IBM Cloud catalog and search for "Custom Migration DR and Management as a Service".
2. Select the **Custom Migration Request** pricing plan and click **Create**.
3. Fill out the form that opens after the instance is created.
4. In the tool, click **Cloud Accounts**. On the **IBM Cloud Classic** tab, enter the Classic account information. On the **IBM Cloud VPC** tab, enter the VPC account information.

IBM states that step 4 onward is completed with assistance from the Wanclouds team.

Step 4 gives the tool access to your account. When the migration is finished, delete the IBM Cloud API key, the Classic API key and the user that you created for the tool. See [step 5 of the next guide](06-run-a-wanclouds-vpc-plus-migration.md#step-5-plan-the-cutover).

## Next steps

- [Run a Wanclouds VPC+ migration and validate the result](06-run-a-wanclouds-vpc-plus-migration.md)

## Where these come from

- [IBM Cloud docs: Planning for migration](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-planning-for-migration)
- [IBM Cloud docs: Getting started with VPC+ Cloud Migration](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-getting-started-tutorial)
- [IBM Cloud docs: Granting access between services](https://cloud.ibm.com/docs/vpc?topic=vpc-object-storage-prereq)
