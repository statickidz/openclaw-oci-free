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

output "openclaw_control_ui_url" {
  description = "OpenClaw Control UI (ensure OpenClaw is running and listening on 0.0.0.0, or use SSH port forward)."
  value       = "http://${oci_core_instance.main.public_ip}:18789/"
}

output "openclaw_next_steps" {
  description = "Next steps after deploy when OpenClaw install was enabled."
  value       = var.install_openclaw ? "SSH and run 'openclaw onboard'. Control UI: http://${oci_core_instance.main.public_ip}:18789/ (or use SSH -L 18789:127.0.0.1:18789). Log: /var/log/openclaw-bootstrap.log" : null
}
