# -----------------------------------------------------------------------------
# Authentication (Resource Manager injects these when running in OCI; set for local Terraform)
# -----------------------------------------------------------------------------
variable "tenancy_ocid" {
  type        = string
  description = "OCID of the tenancy. Leave empty when using Resource Manager (it injects this)."
  default     = ""
}

variable "user_ocid" {
  type        = string
  description = "OCID of the user. Leave empty when using Resource Manager."
  default     = ""
}

variable "fingerprint" {
  type        = string
  description = "Fingerprint of the API key. Leave empty when using Resource Manager."
  default     = ""
}

variable "private_key_path" {
  type        = string
  description = "Path to the API key private key. Leave empty when using Resource Manager."
  default     = ""
}

# -----------------------------------------------------------------------------
# Placement and identity
# -----------------------------------------------------------------------------
variable "compartment_id" {
  type        = string
  description = "OCID of the compartment where resources will be created. Not required when deploying via Resource Manager (use compartment_ocid instead)."
  default     = ""
}

variable "compartment_ocid" {
  type        = string
  description = "OCID of the compartment (Resource Manager injects this as compartment_ocid). Used when compartment_id is empty."
  default     = ""

  validation {
    condition     = var.compartment_id != "" || var.compartment_ocid != ""
    error_message = "At least one of compartment_id or compartment_ocid must be set."
  }
}

variable "region" {
  type        = string
  description = "OCI region (e.g. us-ashburn-1, us-phoenix-1)."
  default     = "us-ashburn-1"
}

variable "availability_domain_index" {
  type        = number
  description = "Index of the availability domain (0, 1, or 2) to use for the instance."
  default     = 0

  validation {
    condition     = var.availability_domain_index >= 0 && var.availability_domain_index <= 2
    error_message = "availability_domain_index must be 0, 1, or 2."
  }
}

# -----------------------------------------------------------------------------
# Compute
# -----------------------------------------------------------------------------
variable "instance_shape" {
  type        = string
  description = "Compute shape. Use VM.Standard.E2.1.Micro (Always Free AMD) or VM.Standard.A1.Flex (Always Free Arm)."
  default     = "VM.Standard.E2.1.Micro"

  validation {
    condition     = contains(["VM.Standard.E2.1.Micro", "VM.Standard.A1.Flex"], var.instance_shape)
    error_message = "instance_shape must be VM.Standard.E2.1.Micro or VM.Standard.A1.Flex."
  }
}

variable "instance_ocpus" {
  type        = number
  description = "Number of OCPUs for VM.Standard.A1.Flex (1-4 within Always Free). Ignored for E2.1.Micro."
  default     = 1

  validation {
    condition     = var.instance_ocpus >= 1 && var.instance_ocpus <= 4
    error_message = "instance_ocpus must be between 1 and 4 for Always Free."
  }
}

variable "instance_memory_gbs" {
  type        = number
  description = "Memory in GB for VM.Standard.A1.Flex (max 6 per OCPU, 24 total for free tier). Ignored for E2.1.Micro."
  default     = 6

  validation {
    condition     = var.instance_memory_gbs >= 1 && var.instance_memory_gbs <= 24
    error_message = "instance_memory_gbs must be between 1 and 24."
  }
}

variable "instance_display_name" {
  type        = string
  description = "Display name for the compute instance."
  default     = "openclaw-free"
}

variable "ssh_public_key" {
  type        = string
  description = "SSH public key for instance access (opc@ for Oracle Linux, ubuntu@ for Ubuntu)."
}

variable "os_family" {
  type        = string
  description = "OS for the instance: Oracle Linux or Ubuntu."
  default     = "Oracle Linux"

  validation {
    condition     = contains(["Oracle Linux", "Ubuntu"], var.os_family)
    error_message = "os_family must be 'Oracle Linux' or 'Ubuntu'."
  }
}

variable "boot_volume_size_gbs" {
  type        = number
  description = "Boot volume size in GB. Free tier includes 200 GB total block storage."
  default     = 50

  validation {
    condition     = var.boot_volume_size_gbs >= 50 && var.boot_volume_size_gbs <= 1024
    error_message = "boot_volume_size_gbs must be between 50 and 1024."
  }
}

# -----------------------------------------------------------------------------
# Network
# -----------------------------------------------------------------------------
variable "vcn_cidr" {
  type        = string
  description = "CIDR block for the VCN. Use /16 or larger so the VCN can be expanded later if needed."
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  type        = string
  description = "CIDR block for the public subnet."
  default     = "10.0.0.0/24"
}

variable "allowed_ssh_cidr" {
  type        = string
  description = "CIDR allowed for SSH ingress (e.g. 0.0.0.0/0 or your IP)."
  default     = "0.0.0.0/0"
}

# -----------------------------------------------------------------------------
# OpenClaw install (cloud-init)
# -----------------------------------------------------------------------------
variable "install_openclaw" {
  type        = bool
  description = "If true, cloud-init will install Node.js 22 and OpenClaw after first boot."
  default     = true
}

variable "openclaw_install_method" {
  type        = string
  description = "How to install OpenClaw when install_openclaw is true: npm (global npm install) or script (openclaw.ai install.sh)."
  default     = "npm"

  validation {
    condition     = contains(["npm", "script"], var.openclaw_install_method)
    error_message = "openclaw_install_method must be 'npm' or 'script'."
  }
}
