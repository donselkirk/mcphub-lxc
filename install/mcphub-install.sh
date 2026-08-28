#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts ORG
# Author: Don Selkirk (donselkirk)
# License: MIT | https://github.com/community-scripts/ProxmoxVED/raw/main/LICENSE
# Source: https://github.com/samanhappy/mcphub

source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

msg_info "Installing Dependencies"
$STD apt install -y \
  build-essential \
  git \
  procps
msg_ok "Installed Dependencies"

NODE_VERSION="22" NODE_MODULE="pnpm@^10" setup_nodejs
USE_UVX="YES" PYTHON_VERSION="3.13" setup_uv

msg_info "Installing MCP Server Fetch"
$STD uv tool install mcp-server-fetch
msg_ok "Installed MCP Server Fetch"

MCPHUB_VERSION=$(get_latest_github_release "samanhappy/mcphub")
MCPHUB_VERSION="${MCPHUB_VERSION#v}"

msg_info "Installing MCPHub ${MCPHUB_VERSION}"
mkdir -p /opt/mcphub/data
cat <<EOF >/opt/mcphub/package.json
{
  "name": "mcphub-lxc",
  "private": true,
  "dependencies": {
    "@samanhappy/mcphub": "${MCPHUB_VERSION}"
  }
}
EOF
cd /opt/mcphub
$STD npm install --omit=dev --no-audit --no-fund
cat <<EOF >~/.mcphub
${MCPHUB_VERSION}
EOF
msg_ok "Installed MCPHub ${MCPHUB_VERSION}"

msg_info "Configuring MCPHub"
cat <<EOF >/opt/mcphub/data/mcp_settings.json
{
  "mcpServers": {},
  "users": [],
  "systemConfig": {},
  "bearerKeys": [],
  "prompts": [],
  "resources": []
}
EOF
cat <<EOF >/opt/mcphub/mcphub.env
NODE_ENV=production
PORT=3000
MCPHUB_SETTING_PATH=/opt/mcphub/data/mcp_settings.json
ADMIN_PASSWORD='${var_admin_pass}'
JWT_SECRET=$(openssl rand -hex 32)
PATH=/usr/local/bin:/usr/bin:/bin
EOF
chmod 600 /opt/mcphub/mcphub.env
msg_ok "Configured MCPHub"

msg_info "Creating Service"
cat <<EOF >/etc/systemd/system/mcphub.service
[Unit]
Description=MCPHub Service
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/mcphub/data
EnvironmentFile=/opt/mcphub/mcphub.env
ExecStart=/opt/mcphub/node_modules/.bin/mcphub
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
systemctl enable -q --now mcphub
msg_ok "Created Service"

motd_ssh
customize
cleanup_lxc

