# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------
output "instance_id" {
  description = "OCID of the compute instance."
  value       = oci_core_instance.main.id
}

output "instance_public_ip" {
  description = "Public IP address of the instance (use for SSH)."
  value       = oci_core_instance.main.public_ip
}

output "ssh_command" {
  description = "Example SSH command to connect to the instance."
  value       = "ssh ${local.ssh_user}@${oci_core_instance.main.public_ip}"
}

output "openclaw_next_steps" {
  description = "Next steps after deploy when OpenClaw install was enabled."
  value       = var.install_openclaw ? "SSH to the instance and run 'openclaw onboard' to configure your assistant. Log: /var/log/openclaw-bootstrap.log" : null
}
