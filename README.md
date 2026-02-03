# OpenClaw on OCI (Always Free)

Deploy [OpenClaw](https://openclaw.ai/) on Oracle Cloud Infrastructure using a single compute instance that stays within **Oracle Always Free** tier.

## Architecture

```mermaid
flowchart LR
  subgraph config[Deploy-time config]
    Vars[variables.tf]
    Schema[schema.yaml optional]
  end
  subgraph net[Network]
    VCN[VCN]
    IGW[IGW]
    Subnet[Public Subnet]
    SL[Security List]
  end
  subgraph compute[Compute]
    VM[Instance]
  end
  config --> net
  config --> compute
  VCN --> Subnet
  IGW --> Subnet
  Subnet --> SL
  Subnet --> VM
```

Deploy-time variables and optional Resource Manager schema drive a VCN with an Internet Gateway and public subnet; the compute instance is created in that subnet with a public IP and optional cloud-init to install Node.js and OpenClaw.

## Quick start

- **OCI Resource Manager**: Create a stack from the [`terraform/`](terraform/) directory (zip or Git), configure variables (compartment, SSH key, optional shape and install options), then Plan and Apply. See [terraform/README.md](terraform/README.md).
- **Local Terraform**: `cd terraform`, copy `terraform.tfvars.example` to `terraform.tfvars`, set `compartment_id` (or `compartment_ocid`) and `ssh_public_key`, then `terraform init && terraform plan && terraform apply`.

## What’s in this repo

| Path | Description |
|------|--------------|
| [terraform/](terraform/) | OCI Resource Manager–compatible Terraform stack: VCN, public subnet, one compute instance, optional cloud-init for Node.js 22 and OpenClaw |
| [.claude/skills/](.claude/skills/) | OCI and OpenClaw-related skills and references |

## Always Free shapes

- **VM.Standard.E2.1.Micro**: 1/8 OCPU, 1 GB RAM (up to 2 per tenancy).
- **VM.Standard.A1.Flex**: 1–4 OCPUs, up to 24 GB total (e.g. 1 OCPU / 6 GB is a good choice for OpenClaw).

After deploy, SSH to the instance and run `openclaw onboard` if you enabled the OpenClaw install at boot. The **Control UI** is at `http://<instance-public-ip>:18789/` (port 18789 is opened by the stack). If OpenClaw only listens on 127.0.0.1, use SSH port forwarding: `ssh -L 18789:127.0.0.1:18789 <user>@<instance-ip>` then open http://127.0.0.1:18789/ locally.
