# MCPHub LXC Helper Script

Beta Proxmox VE LXC helper script for [MCPHub](https://github.com/samanhappy/mcphub), structured for eventual submission to the [Community Scripts development repository](https://github.com/community-scripts/ProxmoxVED).

The helper creates an unprivileged Debian 13 container and deploys MCPHub from its published npm package. It installs the standard runtime tooling used by MCPHub—Node.js 22, npm, pnpm, Python 3.13, uv/uvx, Git, build tools, and `mcp-server-fetch`—without compiling MCPHub from source or installing Docker inside the LXC.

## Beta installation

Run this command in the Proxmox VE shell:

```bash
COMMUNITY_SCRIPTS_URL="https://raw.githubusercontent.com/donselkirk/mcphub-lxc/main" bash -c "$(curl -fsSL https://raw.githubusercontent.com/donselkirk/mcphub-lxc/main/ct/mcphub.sh)"
```

The installer generates a secure admin password unless `var_admin_pass` is supplied. It prints the dashboard URL and credentials when installation completes.

To provide the password in advance:

```bash
var_admin_pass="choose-a-strong-password" COMMUNITY_SCRIPTS_URL="https://raw.githubusercontent.com/donselkirk/mcphub-lxc/main" bash -c "$(curl -fsSL https://raw.githubusercontent.com/donselkirk/mcphub-lxc/main/ct/mcphub.sh)"
```

## Installed layout

| Path | Purpose |
| --- | --- |
| `/opt/mcphub` | MCPHub package and runtime environment |
| `/opt/mcphub/data/mcp_settings.json` | MCP server and application configuration |
| `/opt/mcphub/mcphub.env` | Service environment and persistent secrets |
| `/etc/systemd/system/mcphub.service` | systemd service |

The dashboard listens on port `3000`. MCPHub runs as the `mcphub.service` system service and starts automatically with the container.

## Updating

Run the beta installation command again from inside the MCPHub container. The helper checks the latest MCPHub GitHub release, preserves the configuration and service environment, updates the published npm package, and restarts the service.

## Testing status

This repository is for beta testing. The scripts pass syntax and metadata validation, but a full installation still needs to be exercised on a real Proxmox VE host before submission to Community Scripts.

Please report installation and update results in [the dedicated beta-feedback issue](https://github.com/donselkirk/mcphub-lxc/issues/1), including the Proxmox VE version, CPU architecture, and relevant service logs. Do not include passwords, tokens, or MCP server secrets.

## Community submission layout

The contribution-ready files are:

- `ct/mcphub.sh`
- `install/mcphub-install.sh`
- `json/mcphub.json`

They follow the current ProxmoxVED bare-metal deployment conventions. The beta command sets `COMMUNITY_SCRIPTS_URL` externally, so the scripts themselves do not contain a personal repository URL that must be removed before submission.

## License

MIT
