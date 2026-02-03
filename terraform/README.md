# OpenClaw on OCI (Always Free) – Terraform Stack

This stack provisions a single Oracle Cloud Infrastructure (OCI) compute instance suitable for running [OpenClaw](https://openclaw.ai/), within **Oracle Always Free** tier limits.

## What gets created

- **VCN** with one public subnet and an Internet Gateway
- **One compute instance** with a public IP, in the public subnet
- **Optional**: Cloud-init installs Node.js 22 and OpenClaw at first boot

## Always Free tier

- **AMD**: Up to 2× `VM.Standard.E2.1.Micro` (1/8 OCPU, 1 GB RAM each) per tenancy
- **Arm**: Up to 4 OCPUs of `VM.Standard.A1.Flex` (e.g. 1×4 OCPU or 4×1 OCPU, up to 24 GB total) per tenancy
- **Block storage**: 200 GB total (e.g. 2× ~100 GB boot volumes)

**Recommendation**: For OpenClaw, `VM.Standard.A1.Flex` with 1 OCPU and 6 GB RAM is more comfortable than E2.1.Micro (1 GB may be tight for Node.js + OpenClaw).

## Deploy via Resource Manager (Console)

1. In OCI Console go to **Resource Manager** → **Stacks** → **Create Stack**.
2. Choose **Zip file** or **Git** and point to this Terraform configuration (e.g. zip the `terraform/` directory or use a repo URL and set working directory to `terraform/`).
3. Select the **compartment** and click **Next**.
4. Review variables (schema groups: Placement, Compute, Network, OpenClaw install). Set at least:
   - **Compartment** (or use the one chosen in step 3)
   - **SSH public key**
   - Optionally change **Instance shape** to `VM.Standard.A1.Flex` and set OCPUs/memory.
5. **Plan** → **Apply** (auto-approved or manual as desired).
6. After apply, use the outputs **instance_public_ip** and **ssh_command** to connect.

## Deploy with local Terraform

1. Install [Terraform](https://www.terraform.io/downloads) (>= 1.0) and configure [OCI provider authentication](https://registry.terraform.io/providers/oracle/oci/latest/docs).
2. Copy the example and set required variables:

   ```bash
   cd terraform
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars: compartment_id (or compartment_ocid), ssh_public_key, and optionally tenancy_ocid, user_ocid, fingerprint, private_key_path, region
   ```

3. Run:

   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

4. Use the output `ssh_command` to SSH; if **Install OpenClaw at boot** was enabled, run `openclaw onboard` after first login.

## Required variables (local Terraform)

| Variable | Description |
|----------|-------------|
| `compartment_id` or `compartment_ocid` | Compartment OCID where resources are created |
| `ssh_public_key` | SSH public key for instance access |

When using Resource Manager, `compartment_ocid` and `region` are often provided by the Console.

## Optional variables

- **Placement**: `region`, `availability_domain_index`
- **Compute**: `instance_shape` (default: `VM.Standard.E2.1.Micro`), `instance_ocpus`, `instance_memory_gbs` (for A1.Flex), `instance_display_name`, `os_family` (Oracle Linux / Ubuntu), `boot_volume_size_gbs`
- **Network**: `vcn_cidr`, `public_subnet_cidr`, `allowed_ssh_cidr`
- **OpenClaw**: `install_openclaw`, `openclaw_install_method` (`npm` or `script`)

## Post-deploy

1. SSH using the output `ssh_command` (e.g. `ssh opc@<instance_public_ip>` for Oracle Linux).
2. If OpenClaw was installed by cloud-init, run:
   ```bash
   openclaw onboard
   ```
   Follow the prompts to configure channels and API keys.
3. Bootstrap log (if install was enabled): `/var/log/openclaw-bootstrap.log`.

## Destroy

- **Resource Manager**: Use **Destroy** from the stack page.
- **Local**: `terraform destroy` in the `terraform/` directory.

## Files

| File | Purpose |
|------|--------|
| `provider.tf` | OCI provider and version |
| `variables.tf` | Input variables and validation |
| `main.tf` | VCN, subnet, security list, instance, cloud-init |
| `outputs.tf` | instance_id, instance_public_ip, ssh_command, openclaw_next_steps |
| `cloud-init.yaml.tpl` | Cloud-init template for Node 22 + OpenClaw |
| `schema.yaml` | Resource Manager Console variable groups and labels |
