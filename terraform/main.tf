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

# Oracle Linux 9 image (compatible with E2.1.Micro and A1.Flex)
data "oci_core_images" "oracle_linux" {
  compartment_id           = local.compartment_id
  operating_system         = "Oracle Linux"
  operating_system_version = "9"
  shape                    = var.instance_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

# Ubuntu 22.04 image
data "oci_core_images" "ubuntu" {
  compartment_id           = local.compartment_id
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "22.04"
  shape                    = var.instance_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

locals {
  # Safe lookup: image list can be null when no image matches shape/OS in the region
  oracle_linux_image_id = try(data.oci_core_images.oracle_linux.images[0].id, null)
  ubuntu_image_id       = try(data.oci_core_images.ubuntu.images[0].id, null)
  # Use chosen OS image, or fall back to the other when the chosen one has no image in this region
  image_id = (
    var.os_family == "Ubuntu"
    ? (local.ubuntu_image_id != null ? local.ubuntu_image_id : local.oracle_linux_image_id)
    : (local.oracle_linux_image_id != null ? local.oracle_linux_image_id : local.ubuntu_image_id)
  )
  # SSH user matches the image actually used (Ubuntu -> ubuntu, Oracle Linux -> opc)
  ssh_user = (local.ubuntu_image_id != null && local.image_id == local.ubuntu_image_id) ? "ubuntu" : "opc"
}

# -----------------------------------------------------------------------------
# Cloud-init script (Node 22 + OpenClaw)
# -----------------------------------------------------------------------------
locals {
  cloud_init_script = var.install_openclaw ? file("${path.module}/cloud-init.yaml.tpl") : ""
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
# Security list (SSH, OpenClaw Control UI; all out)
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

  ingress_security_rules {
    protocol    = "6"
    source      = var.allowed_ui_cidr
    description = "OpenClaw Control UI"
    tcp_options {
      min = 18789
      max = 18789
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
      error_message = "No ${var.os_family} image found for shape '${var.instance_shape}' in this region. Try os_family = \"Oracle Linux\" (if you chose Ubuntu), or a different region (e.g. us-ashburn-1)."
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

  metadata = merge(
    {
      ssh_authorized_keys = var.ssh_public_key
    },
    var.install_openclaw ? { user_data = base64encode(local.cloud_init_script) } : {}
  )
}
