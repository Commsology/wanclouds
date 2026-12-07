# Run a Wanclouds VPC+ migration and validate the result

<!-- evidence: cited -->

IBM documents how VPC+ Cloud Migration discovers Classic resources, provisions them in VPC, and what to validate before you make the VPC live.

This page describes the design that IBM documents. Each fact links to the IBM page that states it.

![During provisioning, an image of each Classic server is captured, exported to Object Storage, converted to a VPC format and imported as a VPC image. A VPC server is then created from it and validated in the IBM Cloud console.](images/06-run.drawio.svg)

[Download the diagram](images/06-run.drawio.svg) to open and edit it in draw.io. Bold labels show what this page covers. Grey labels show context outside it.

1. Object Storage: holds the exported image
2. VPC custom image: the imported, converted image
3. VPC virtual server: created from the image
4. Validation of network, compute and operating system

## Terms used in this guide

- **Discovery:** the step in which the tool reads your Classic account to find its components.
- **Workspace:** the editable copy of the discovered environment, shown as a VPC design.
- **Provisioning:** the step in which the tool creates the workspace's resources in IBM Cloud VPC.
- **Custom image:** a VPC image that is imported from an exported server image.

## Step 1: Discover your Classic resources

Select **Migrate Infrastructure** in the tool. Discovery uses the account credentials you provided and finds subnets, virtual server instances, load balancers, security groups, SSH keys, placement groups, dedicated hosts and Kubernetes clusters. With a VRA file it also finds access control lists, VPN gateways and public gateways. [IBM Cloud docs: Discovering your IBM Cloud classic infrastructure](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-discovery)

## Step 2: Edit the workspace

The tool creates a workspace after discovery. In the workspace you can add, delete or edit any section of your VPC. Select **Manage VPCs**, then your **Cloud Account** and **Region**. A tabular view and a graphical view are available. [IBM Cloud docs: Editing your discovered resources](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-edit-resources)

## Step 3: Provision

You can provision the whole VPC or only some components. To choose, enable **Select for Provisioning**, pick the components and click **Continue**. Then click **Provision**. [IBM Cloud docs: Provisioning your resources in VPC](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-provision)

In the background the tool captures the images, exports them to IBM Cloud Object Storage, converts them to the required VPC format and imports them into VPC. IBM states that provisioning can take a significant amount of time, depending on the size of your instances and images. The tool shows a success message when it finishes. [IBM Cloud docs: Provisioning your resources in VPC](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-provision)

IBM's FAQ states that the migration restarts your virtual server instances when it takes a snapshot of an image. It advises a dedicated migration window. It also advises that you do not delete resources, such as Object Storage and image templates, during the migration. [IBM Cloud docs: FAQs for Wanclouds VPC+](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-wanclouds-vpc-plus-faqs)

## Step 4: Validate in the IBM Cloud console

Validate the VPC before you make it live. IBM gives a starting list. [IBM Cloud docs: Validating your resources in VPC](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-validate)

| Area | What IBM lists |
|---|---|
| Network | Number of subnets and the addressing scheme, subnet gateways, firewall rules, security groups, load balancers, VPN parameters |
| Compute | Security groups applied, SSH keys moved or created, servers in the right subnet and reachable, access denied where it must be, primary and secondary volumes |
| Operating system | IP addresses, route tables, IP filters, user access |
| Applications | Application configuration files |

## Step 5: Plan the cutover

IBM lists tasks for making the VPC live. [IBM Cloud docs: Validating your resources in VPC](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-validate)

- Update your DNS server.
- If data syncs between Classic and VPC, resync it after provisioning.
- VPC+ Cloud Migration does not shut down or delete the migrated resources, so two environments stay active. Close the Classic resources yourself.
- Move any active traffic from Classic to VPC.
- If an instance has a public interface, attach a floating IP in VPC. The tool does not do it.
- When you finish, delete the user and API key that you created for the tool.

## Next steps

- IBM states that migration does not remove the Classic environment and that VPC is billed separately from Classic. [IBM Cloud docs: FAQs for Wanclouds VPC+](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-wanclouds-vpc-plus-faqs)
- To tear down the migration servers, run `terraform destroy` in `terraform-vpc`.

## Where these come from

- [IBM Cloud docs: Discovering your IBM Cloud classic infrastructure](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-discovery)
- [IBM Cloud docs: Editing your discovered resources](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-edit-resources)
- [IBM Cloud docs: Provisioning your resources in VPC](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-provision)
- [IBM Cloud docs: Validating your resources in VPC](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-migrate-validate)
- [IBM Cloud docs: FAQs for Wanclouds VPC+](https://cloud.ibm.com/docs/wanclouds-vpc-plus?topic=wanclouds-vpc-plus-wanclouds-vpc-plus-faqs)
