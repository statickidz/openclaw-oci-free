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
  description = "SSH as ubuntu user."
  value       = "ssh ${local.ssh_user}@${oci_core_instance.main.public_ip}"
}

output "ssh_command_root" {
  description = "SSH as root (recommended for faster openclaw; same key as ubuntu)."
  value       = "ssh root@${oci_core_instance.main.public_ip}"
}

output "openclaw_next_steps" {
  description = "Next steps after deploy: run openclaw onboard to configure."
  value       = "SSH to the instance (use root for faster openclaw) and run 'openclaw onboard'. Log: /var/log/openclaw-bootstrap.log"
}

output "watch_install_log" {
  description = "Command to watch OpenClaw bootstrap progress (run after SSH)."
  value       = "tail -f /var/log/openclaw-bootstrap.log"
}
