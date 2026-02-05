#cloud-config
# OpenClaw bootstrap; 2GB swap; root SSH allowed (disable_root: false so cloud-init does not add "login as ubuntu" restriction to root)

disable_root: false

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
      # Wait for cloud-init to finish injecting ubuntu's keys (disable_root: false set above)
      for i in 1 2 3 4 5 6 7 8 9 10; do
        [ -f /home/ubuntu/.ssh/authorized_keys ] && break
        sleep 3
      done
      mkdir -p /root/.ssh
      if [ -f /home/ubuntu/.ssh/authorized_keys ]; then
        cp /home/ubuntu/.ssh/authorized_keys /root/.ssh/
        chown root:root /root/.ssh/authorized_keys
        chmod 600 /root/.ssh/authorized_keys
      fi
      echo "ubuntu ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/90-ubuntu-nopasswd
      chmod 440 /etc/sudoers.d/90-ubuntu-nopasswd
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
