#cloud-config
# OpenClaw bootstrap via install script (install script handles Node.js if needed)

package_update: true
package_upgrade: true

packages:
  - curl
  - ca-certificates
  - gnupg
  - git

write_files:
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
  - /opt/openclaw-bootstrap.sh 2>&1 | tee /var/log/openclaw-bootstrap.log
