# -----------------------------------------------------------------------------
# Locals
# -----------------------------------------------------------------------------
locals {
  compartment_id = var.compartment_id != "" ? var.compartment_id : var.compartment_ocid
  prefix         = "openclaw"
}

# -----------------------------------------------------------------------------
# Data sources
# -----------------------------------------------------------------------------
data "oci_identity_availability_domains" "ads" {
  compartment_id = local.compartment_id

  lifecycle {
    precondition {
      condition     = local.compartment_id != ""
      error_message = "At least one of compartment_id or compartment_ocid must be set."
    }
  }
}

# Ubuntu 22.04 image (query tenancy root so platform images are visible; fallback to compartment when tenancy_ocid not set)
data "oci_core_images" "ubuntu" {
  compartment_id           = var.tenancy_ocid != "" ? var.tenancy_ocid : local.compartment_id
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "22.04"
  shape                    = var.instance_shape
  state                    = "AVAILABLE"
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

locals {
  image_id  = try(data.oci_core_images.ubuntu.images[0].id, null)
  ssh_user  = "ubuntu"
}

# -----------------------------------------------------------------------------
# Cloud-init script (Node 22 + OpenClaw)
# -----------------------------------------------------------------------------
locals {
  cloud_init_script = file("${path.module}/cloud-init.yaml.tpl")
}

# -----------------------------------------------------------------------------
# VCN
# -----------------------------------------------------------------------------
resource "oci_core_vcn" "main" {
  compartment_id = local.compartment_id
  cidr_blocks    = [var.vcn_cidr]
  display_name   = "${local.prefix}-vcn"
  dns_label      = "openclawvcn"
}

resource "oci_core_internet_gateway" "main" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${local.prefix}-igw"
}

# -----------------------------------------------------------------------------
# Route table (public subnet -> IGW)
# -----------------------------------------------------------------------------
resource "oci_core_route_table" "public" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${local.prefix}-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.main.id
  }
}

# -----------------------------------------------------------------------------
# Security list (SSH in, all out)
# -----------------------------------------------------------------------------
resource "oci_core_security_list" "public" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${local.prefix}-public-sl"

  ingress_security_rules {
    protocol    = "6"
    source      = var.allowed_ssh_cidr
    description = "SSH"
    tcp_options {
      min = 22
      max = 22
    }
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
    description = "Allow all egress"
  }
}

# -----------------------------------------------------------------------------
# Public subnet
# -----------------------------------------------------------------------------
resource "oci_core_subnet" "public" {
  compartment_id             = local.compartment_id
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = var.public_subnet_cidr
  display_name               = "${local.prefix}-public-subnet"
  dns_label                  = "public"
  route_table_id             = oci_core_route_table.public.id
  security_list_ids          = [oci_core_security_list.public.id]
  prohibit_public_ip_on_vnic = false
}

# -----------------------------------------------------------------------------
# Compute instance
# -----------------------------------------------------------------------------
resource "oci_core_instance" "main" {
  compartment_id      = local.compartment_id
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[var.availability_domain_index].name
  shape               = var.instance_shape
  display_name        = var.instance_display_name

  lifecycle {
    precondition {
      condition     = local.image_id != null
      error_message = "No Ubuntu 22.04 image found for shape '${var.instance_shape}' in this region. Set region to one that supports this shape (e.g. region = \"us-ashburn-1\") in terraform.tfvars or your stack variables, or try availability_domain_index 0, 1, or 2."
    }
  }

  dynamic "shape_config" {
    for_each = var.instance_shape == "VM.Standard.A1.Flex" ? [1] : []
    content {
      ocpus         = var.instance_ocpus
      memory_in_gbs = var.instance_memory_gbs
    }
  }

  create_vnic_details {
    subnet_id              = oci_core_subnet.public.id
    assign_public_ip       = true
    hostname_label         = var.instance_display_name
    display_name           = "${var.instance_display_name}-vnic"
    nsg_ids                = []
    private_ip             = null
    skip_source_dest_check = false
  }

  source_details {
    source_type             = "image"
    source_id               = local.image_id
    boot_volume_size_in_gbs = var.boot_volume_size_gbs
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data          = base64encode(local.cloud_init_script)
  }
}
