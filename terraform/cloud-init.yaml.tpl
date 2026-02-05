#cloud-config
# OpenClaw bootstrap via install script; 2GB swap file

package_update: true
package_upgrade: true

packages:
  - curl
  - ca-certificates
  - gnupg
  - git

write_files:
  - path: /opt/setup-swap.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      set -e
      SWAPFILE=/swapfile
      SWAP_MB=2048
      if [ ! -f "$SWAPFILE" ]; then
        echo "Creating ${SWAP_MB}MB swap file at $SWAPFILE..."
        dd if=/dev/zero of=$SWAPFILE bs=1M count=$SWAP_MB status=progress
        chmod 600 $SWAPFILE
        mkswap $SWAPFILE
        swapon $SWAPFILE
        grep -q "^$SWAPFILE " /etc/fstab || echo "$SWAPFILE none swap sw 0 0" >> /etc/fstab
        echo "Swap enabled."
      fi

  - path: /opt/setup-root-ssh.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      set -e
      # Add ubuntu SSH authorized keys to root so root login works with the same key
      mkdir -p /root/.ssh
      if [ -f /home/ubuntu/.ssh/authorized_keys ]; then
        cp /home/ubuntu/.ssh/authorized_keys /root/.ssh/
        chown root:root /root/.ssh/authorized_keys
        chmod 600 /root/.ssh/authorized_keys
      fi
      # Ubuntu user can sudo without password (openclaw runs faster as root)
      echo "ubuntu ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/90-ubuntu-nopasswd
      chmod 440 /etc/sudoers.d/90-ubuntu-nopasswd
      # Ensure OpenSSH server is installed and permit root login
      apt-get install -y openssh-server
      sed -i 's/^#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
      systemctl restart ssh

  - path: /opt/openclaw-bootstrap.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      set -e
      export DEBIAN_FRONTEND=noninteractive
      export HOME="${HOME:-/root}"
      export USER="${USER:-root}"
      export TMPDIR="${TMPDIR:-/tmp}"
      
      echo "OpenClaw bootstrap: running install script..."

      curl -fsSL https://openclaw.ai/install.sh | bash

      echo "OpenClaw bootstrap finished. Run 'openclaw onboard' after SSH login to configure."

runcmd:
  - /opt/setup-swap.sh
  - /opt/setup-root-ssh.sh
  - /opt/openclaw-bootstrap.sh 2>&1 | tee /var/log/openclaw-bootstrap.log
