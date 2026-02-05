# 🦞 OpenClaw on OCI (Always Free)

<p align="center">
  <a href="https://openclaw.ai/"><img src="https://raw.githubusercontent.com/openclaw/openclaw/main/docs/assets/openclaw-logo-text-dark.png" alt="OpenClaw" height="48"/></a>
  &nbsp;&nbsp;
  <a href="https://www.oracle.com/cloud/"><img src="https://avatars.githubusercontent.com/u/42632225?s=200&v=4" alt="Oracle Cloud" height="48"/></a>
</p>

**Deploy and run [OpenClaw](https://openclaw.ai/) (formerly ClawDBot, MoltBot) on Oracle Cloud Infrastructure (OCI) with one click—fully within the Always Free tier. Self-host OpenClaw on free cloud compute.**

OpenClaw—the open-source AI coding assistant (previously known as ClawDBot and MoltBot)—runs on a single Ubuntu instance with optional one-touch OpenClaw install and zero ongoing cost. Use AMD (E2.1.Micro) or Arm (A1.Flex), deploy from the OCI console or Terraform, then SSH in and run `openclaw onboard`.

---

<p align="center">
  <a href="https://cloud.oracle.com/resourcemanager/stacks/create?zipUrl=https://github.com/statickidz/openclaw-oci-free/archive/refs/heads/main.zip">
    <img src="https://oci-resourcemanager-plugin.plugins.oci.oraclecloud.com/latest/deploy-to-oracle-cloud.svg" alt="Deploy OpenClaw to Oracle Cloud (OCI Always Free)" width="200"/>
  </a>
</p>

<p align="center">
  <em>Click the button above → sign in to OCI → pick a compartment and your SSH key → Create. Then SSH in and run <code>openclaw onboard</code>.</em>
</p>

> **Using a fork?** Edit the deploy link in this README and set <code>zipUrl</code> to your repo’s archive (e.g. <code>https://github.com/YOUR_ORG/openclaw-oci-free/archive/refs/heads/main.zip</code>).

---

## About OpenClaw on Oracle Cloud

This repository provides **Infrastructure as Code (Terraform)** to run **OpenClaw** (formerly **ClawDBot**, **MoltBot**) on **Oracle Cloud Always Free**—ideal for self-hosting an AI coding assistant on free-tier VMs. Keywords: *OpenClaw, ClawDBot, MoltBot, OCI, Oracle Cloud, Always Free, Terraform, deploy OpenClaw, self-host OpenClaw.*

---

## What you get

- **Single compute instance** — Ubuntu 22.04, public IP, SSH access
- **Always Free–eligible** — VM.Standard.E2.1.Micro (1 GB) or VM.Standard.A1.Flex (1–4 OCPUs, up to 24 GB)
- **Optional bootstrap** — Cloud-init can install Node.js 22 and OpenClaw at first boot
- **Minimal network** — VCN, Internet Gateway, one public subnet, security list (SSH in, all out)
- **Resource Manager–ready** — Use the **Deploy to Oracle Cloud** button or create a stack from the `terraform/` folder

## Architecture

```mermaid
flowchart LR
  subgraph config[Deploy-time config]
    Vars[variables.tf]
    Schema[schema.yaml]
  end
  subgraph net[Network]
    VCN[VCN]
    IGW[IGW]
    Subnet[Public Subnet]
    SL[Security List]
  end
  subgraph compute[Compute]
    VM[Ubuntu 22.04]
  end
  config --> net
  config --> compute
  VCN --> Subnet
  IGW --> Subnet
  Subnet --> SL
  Subnet --> VM
```

Variables (and optional Resource Manager schema) drive a VCN with an Internet Gateway and public subnet; the instance is created there with a public IP and optional cloud-init for Node.js and OpenClaw.

## Quick start: Deploy OpenClaw on OCI

### Getting your SSH public key

You’ll need an SSH public key when creating the stack. If you don’t have one yet:

- **Linux / macOS / WSL:** Run `ssh-keygen -t ed25519 -C you@example.com` (or `ssh-keygen -t rsa -b 4096`), accept the default path, then paste the **contents** of `~/.ssh/id_ed25519.pub` (or `~/.ssh/id_rsa.pub`) into the stack’s **SSH public key** field.
- **Windows (PowerShell):** Run `ssh-keygen -t ed25519 -C you@example.com`; the public key is in `$env:USERPROFILE\.ssh\id_ed25519.pub`. Open that file and copy its contents into the stack.

Use only the single line from the `.pub` file (starts with `ssh-ed25519` or `ssh-rsa`).

### Option 1: Deploy to Oracle Cloud button

1. Click **[Deploy to Oracle Cloud](https://cloud.oracle.com/resourcemanager/stacks/create?zipUrl=https://github.com/statickidz/openclaw-oci-free/archive/refs/heads/main.zip)** above.
2. Sign in to Oracle Cloud if prompted.
3. Name the stack, choose a **compartment**, and (if asked) set **Terraform working directory** to `terraform` so the stack uses the correct folder from the repo zip.
4. Click **Next**, set **SSH public key** and any other variables (shape, region, etc.), then **Next** → **Create**.
5. If you left **Run apply** enabled, the job will run automatically; otherwise run **Apply** from the stack page.
6. After apply, use the stack outputs for **Instance public IP** and **SSH (ubuntu)** (or **SSH as root**). Then:
   ```bash
   ssh ubuntu@<public-ip>   # or  ssh root@<public-ip>  (openclaw runs faster as root)
   # Optional: watch the OpenClaw install progress (if cloud-init is still running)
   tail -f /var/log/openclaw-bootstrap.log
   # When install is done, configure OpenClaw
   openclaw onboard
   ```
   OpenClaw runs faster when executed as root; prefer `ssh root@<public-ip>` if you can.

### Option 2: OCI Resource Manager (manual stack)

1. In OCI Console: **Resource Manager** → **Stacks** → **Create Stack**.
2. Choose **My configuration** → **Zip file**, and provide a zip of the **terraform** directory (or use the repo zip and set working directory to `terraform`).
3. Configure variables (compartment, SSH key, shape, region, etc.), then **Plan** and **Apply**.
4. Use the outputs for SSH and run `openclaw onboard` on the instance.

### Option 3: Local Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars: set compartment_id (or compartment_ocid) and ssh_public_key
terraform init
terraform plan
terraform apply
```

Then SSH to the instance and run `openclaw onboard`.

## Always Free shapes

| Shape | Type | Specs | Notes |
|-------|------|--------|--------|
| **VM.Standard.E2.1.Micro** | AMD | 1/8 OCPU, 1 GB RAM | Up to 2 per tenancy |
| **VM.Standard.A1.Flex** | Arm | 1–4 OCPUs, up to 24 GB total | e.g. 1 OCPU / 6 GB is a good default for OpenClaw |

Free tier also includes 200 GB total block storage; the default boot volume is 50 GB.

### OCI Free Tier overview

Oracle Cloud Infrastructure (OCI) offers a **Free Tier** with resources ideal for light workloads, such as the VM.Standard.E2.1.Micro instance. These resources are free as long as usage remains within the limits.

For detailed information about the free tier, see [OCI Free Tier](https://www.oracle.com/cloud/free/).

> **Note:** Free Tier instances are subject to availability, and you might encounter "Out of Capacity" errors. To bypass this, upgrade to a paid account. This keeps your free-tier benefits but removes the capacity limitations, ensuring access to higher-tier resources if needed.

## After deploy

- **SSH**: Use the `ssh_command` or `ssh_command_root` output (e.g. `ssh ubuntu@<ip>` or `ssh root@<ip>`). Root is recommended for running OpenClaw.
- **OpenClaw**: If cloud-init ran the install, SSH in and run:
  ```bash
  openclaw onboard
  ```
- **Bootstrap log**: `/var/log/openclaw-bootstrap.log` on the instance.

## Configuration

Key variables (see `terraform/variables.tf` and `terraform/terraform.tfvars.example`):

| Variable | Description | Default |
|----------|-------------|---------|
| `compartment_id` / `compartment_ocid` | Compartment for resources | (required) |
| `region` | OCI region | `us-ashburn-1` |
| `instance_shape` | `VM.Standard.E2.1.Micro` or `VM.Standard.A1.Flex` | `VM.Standard.E2.1.Micro` |
| `instance_ocpus` | OCPUs for A1.Flex (1–4) | `1` |
| `instance_memory_gbs` | Memory for A1.Flex (GB) | `6` |
| `ssh_public_key` | SSH public key for `ubuntu` (and root) | (required) |
| `allowed_ssh_cidr` | CIDR allowed for SSH | `0.0.0.0/0` (restrict in production) |

Resource Manager uses `schema.yaml` to group and validate variables in the console.

**If you see** *"No Ubuntu 22.04 image found for shape ... in this region"*: set **region** to one that supports your shape (e.g. `us-ashburn-1`) in your stack variables or `terraform.tfvars`. For VM.Standard.A1.Flex, `us-ashburn-1` is a known-working region.

## What’s in this repo

| Path | Description |
|------|-------------|
| [terraform/](terraform/) | Terraform stack for OpenClaw on OCI: VCN, public subnet, one compute instance, optional cloud-init (Node.js 22 + OpenClaw) |
| [terraform/schema.yaml](terraform/schema.yaml) | OCI Resource Manager schema for the stack UI |
| [.agents/skills/](.agents/skills/) | OCI and OpenClaw-related skills and references |

## Requirements

- **OCI**: Tenancy with permission to create VCNs, subnets, and compute instances in the chosen compartment
- **Terraform**: >= 1.0 and [OCI provider](https://registry.terraform.io/providers/oracle/oci/latest) ~> 5.0 (for local runs)
- **SSH key**: A key pair for instance access (public key in variables, private key on your machine)

## License

See [LICENSE](LICENSE) in this repository (if present). The Terraform code and docs here are provided as-is for use with [OpenClaw](https://openclaw.ai/) (ClawDBot / MoltBot) and Oracle Cloud Infrastructure Always Free.
