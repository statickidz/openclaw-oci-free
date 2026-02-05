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

  - path: /opt/install-openclaw-as-user.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      set -e
      export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:$PATH"
      npm config set prefix "$HOME/.local"
      npm install -g openclaw@latest

  - path: /opt/openclaw-bootstrap.sh
    permissions: '0755'
    content: |
      #!/bin/bash
      set -e
      export DEBIAN_FRONTEND=noninteractive
      export HOME="${HOME:-/root}"
      export USER="${USER:-root}"
      export TMPDIR="${TMPDIR:-/tmp}"
      OC_USER=ubuntu
      OC_HOME=/home/$OC_USER

      echo "OpenClaw bootstrap: installing Node (system) and OpenClaw for user $OC_USER..."

      # Install Node.js system-wide so it's available for all users
      curl -fsSL https://openclaw.ai/install.sh | bash

      # Install OpenClaw for the ubuntu user so the CLI runs fast (no root global bin as non-root)
      if id "$OC_USER" &>/dev/null; then
        mkdir -p "$OC_HOME/.local/bin"
        su - "$OC_USER" -c /opt/install-openclaw-as-user.sh
        PROFILE="$OC_HOME/.profile"
        if ! grep -q '.local/bin' "$PROFILE" 2>/dev/null; then
          echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$PROFILE"
          chown "$OC_USER:$OC_USER" "$PROFILE"
        fi
        chown -R "$OC_USER:$OC_USER" "$OC_HOME/.local" "$OC_HOME/.npm" 2>/dev/null || true
        echo "OpenClaw installed for user $OC_USER. Use 'openclaw onboard' after SSH login."
      else
        echo "User $OC_USER not found; openclaw installed globally only."
      fi

runcmd:
  - /opt/setup-swap.sh
  - /opt/openclaw-bootstrap.sh 2>&1 | tee /var/log/openclaw-bootstrap.log
