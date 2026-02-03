#cloud-config
# OpenClaw bootstrap: Node.js 22 + OpenClaw (optional)
# OS: ${os_family}, install method: ${openclaw_install_method}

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
      echo "OpenClaw bootstrap: installing Node.js 22 and OpenClaw..."

      if command -v node &>/dev/null && [ "$(node -v | cut -d. -f1 | tr -d v)" -ge 22 ]; then
        echo "Node.js 22+ already present."
      else
        # Install Node.js 22 (NodeSource)
        if [ -f /etc/oracle-release ] || [ -f /etc/redhat-release ]; then
          curl -fsSL https://rpm.nodesource.com/setup_22.x | bash -
          dnf install -y nodejs || yum install -y nodejs
        else
          curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
          apt-get install -y nodejs
        fi
      fi

      node -v
      npm -v

      if [ "${openclaw_install_method}" = "script" ]; then
        curl -fsSL https://openclaw.ai/install.sh | bash
      else
        npm install -g openclaw@latest
      fi

      echo "OpenClaw bootstrap finished. Run 'openclaw onboard' after SSH login to configure."

runcmd:
  - /opt/openclaw-bootstrap.sh 2>&1 | tee /var/log/openclaw-bootstrap.log
