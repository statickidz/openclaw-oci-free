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
  - /opt/openclaw-bootstrap.sh 2>&1 | tee /var/log/openclaw-bootstrap.log
