#!/usr/bin/env bash
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")

# Copyright (c) 2021-2026 community-scripts ORG
# Author: Don Selkirk (donselkirk)
# License: MIT | https://github.com/community-scripts/ProxmoxVED/raw/main/LICENSE
# Source: https://github.com/samanhappy/mcphub

APP="MCPHub"
var_tags="${var_tags:-ai;mcp;development}"
var_cpu="${var_cpu:-2}"
var_ram="${var_ram:-2048}"
var_disk="${var_disk:-8}"
var_os="${var_os:-debian}"
var_version="${var_version:-13}"
#var_arm64="${var_arm64:-no}" # unset = ask the user; set yes/no only when verified
var_unprivileged="${var_unprivileged:-1}"
var_testurl="${var_testurl:-https://github.com/donselkirk/mcphub-lxc/issues/1}"

header_info "$APP"
variables
color
catch_errors

if [[ -z "${var_admin_pass:-}" ]]; then
  var_admin_pass="$(openssl rand -hex 16)"
fi
if [[ "$var_admin_pass" == *$'\n'* || "$var_admin_pass" == *"'"* ]]; then
  msg_error "The MCPHub admin password cannot contain a newline or single quote."
  exit 1
fi
export var_admin_pass

function update_script() {
  header_info
  check_container_storage
  check_container_resources

  if [[ ! -f /opt/mcphub/package.json ]]; then
    msg_error "No ${APP} Installation Found!"
    exit
  fi

  if check_for_gh_release "mcphub" "samanhappy/mcphub"; then
    msg_info "Stopping Service"
    systemctl stop mcphub
    msg_ok "Stopped Service"

    create_backup /opt/mcphub/data /opt/mcphub/mcphub.env

    MCPHUB_VERSION=$(get_latest_github_release "samanhappy/mcphub")
    MCPHUB_VERSION="${MCPHUB_VERSION#v}"
    msg_info "Updating MCPHub to ${MCPHUB_VERSION}"
    cd /opt/mcphub
    $STD npm install --omit=dev --no-audit --no-fund "@samanhappy/mcphub@${MCPHUB_VERSION}"
    cat <<EOF >~/.mcphub
${MCPHUB_VERSION}
EOF
    msg_ok "Updated MCPHub to ${MCPHUB_VERSION}"

    restore_backup

    msg_info "Starting Service"
    systemctl start mcphub
    msg_ok "Started Service"
    msg_ok "Updated successfully!"
  fi
  exit
}

start
build_container
description

msg_ok "Completed Successfully!\n"
echo -e "${CREATING}${GN}${APP} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}http://${IP}:3000${CL}"
echo -e "${INFO}${YW}Username: ${BGN}admin${CL}"
echo -e "${INFO}${YW}Password: ${BGN}${var_admin_pass}${CL}"
