# AGENTS.md

## Purpose and status

This repository contains a beta Proxmox VE LXC helper for [MCPHub](https://github.com/samanhappy/mcphub). The end goal is submission to the [Community Scripts development repository](https://github.com/community-scripts/ProxmoxVED), where all new Community Scripts helpers must be tested and reviewed before promotion to ProxmoxVE.

Treat this as deployment tooling, not an MCPHub source fork. The helper installs MCPHub's published npm package and the runtimes required to operate MCPHub and common stdio MCP servers. It must not compile the MCPHub application from source.

The project is in beta until both a fresh installation and an update have been tested on a real Proxmox VE host. Collect results in [beta-feedback issue #1](https://github.com/donselkirk/mcphub-lxc/issues/1).

## Authoritative sources

- MCPHub source: `https://github.com/samanhappy/mcphub`
- MCPHub documentation: `https://docs.mcphub.app/`
- Published package: `@samanhappy/mcphub`
- Community Scripts testing repository: `https://github.com/community-scripts/ProxmoxVED`
- Community Scripts engine: `https://github.com/community-scripts/core`
- Community contribution documentation: `https://community-scripts.org/docs/contribution`

Before making a material helper change, check the current `AGENTS.md` and contribution rules in ProxmoxVED. Community conventions change, and the upstream rules take precedence over this summary when preparing a submission.

## Repository layout

| Path | Role |
| --- | --- |
| `ct/mcphub.sh` | Runs on the Proxmox host. Defines LXC defaults, creates/updates the container, exports application settings, and prints access details. |
| `install/mcphub-install.sh` | Runs inside the new LXC. Installs runtimes and the MCPHub package, writes configuration, and creates the systemd service. |
| `json/mcphub.json` | Community Scripts catalog metadata, resource defaults, application variables, paths, credentials, and user-facing notes. |
| `README.md` | Beta installation, update, testing, and handoff instructions. |
| `.github/workflows/validate.yml` | Checks Bash syntax and JSON validity on pushes and pull requests. |

The three files intended for eventual upstream submission are `ct/mcphub.sh`, `install/mcphub-install.sh`, and `json/mcphub.json`. Keep unrelated beta-repository concerns out of those files.

## Deployment design

The default target is an unprivileged Debian 13 LXC with:

- 2 CPU cores
- 2048 MiB RAM
- 8 GiB disk
- TCP port 3000 for the dashboard and MCP endpoints
- amd64 as the only advertised architecture until arm64 has been tested on real hardware

The installer deploys:

- Node.js 22 through the Community Scripts `setup_nodejs` helper
- npm and pnpm 10
- Python 3.13 through `uv`
- `uvx`
- Git, `procps`, and build tools
- `mcp-server-fetch`
- the release-matched `@samanhappy/mcphub` npm package

Build tools are runtime installation dependencies because native npm modules such as `better-sqlite3` may need a local compilation fallback. Their presence does not mean MCPHub itself should be cloned or built from source.

Do not add Docker or Docker Compose. Community Scripts requires bare-metal application installation inside the LXC. Do not add the extended MCPHub image's nested Docker daemon, Rust toolchain, or Playwright browsers to the default helper. Those are not required to run the base application and would materially change its security and resource profile.

## Installed system layout

| Path | Purpose and persistence requirement |
| --- | --- |
| `/opt/mcphub/package.json` | Local wrapper package that pins the installed MCPHub release. |
| `/opt/mcphub/node_modules` | Published MCPHub package and production dependencies. Replaceable during updates. |
| `/opt/mcphub/data/mcp_settings.json` | MCPHub users, keys, MCP servers, prompts, resources, and system configuration. Must survive updates. |
| `/opt/mcphub/mcphub.env` | Service settings, admin bootstrap password, and persistent JWT secret. Mode 0600; must survive updates. |
| `/etc/systemd/system/mcphub.service` | System service definition. |
| `/root/.mcphub` | Installed release number used by `check_for_gh_release`. Store it without a leading `v`. |

The service runs as root because MCPHub launches administrator-configured stdio MCP server subprocesses and Community Scripts LXCs conventionally run application services this way. Its working directory is `/opt/mcphub/data`, and it starts `/opt/mcphub/node_modules/.bin/mcphub`.

## Installation and update behavior

Installation must:

1. Use Community Scripts functions for container setup and language runtimes.
2. resolve the latest stable MCPHub GitHub release with `get_latest_github_release`;
3. remove a leading `v` before using the version with npm;
4. install that exact version of `@samanhappy/mcphub` rather than an untracked `latest` dependency;
5. create an empty, valid MCPHub settings file rather than shipping upstream example servers or placeholder credentials;
6. generate and persist a strong JWT secret;
7. enable and start `mcphub.service`;
8. print the dashboard URL and admin credentials.

Updates must:

1. use `check_for_gh_release "mcphub" "samanhappy/mcphub"`;
2. stop the service;
3. back up `/opt/mcphub/data` and `/opt/mcphub/mcphub.env` with `create_backup`;
4. install the npm package matching the latest stable GitHub release;
5. update `/root/.mcphub` without a leading `v`;
6. restore persistent data and environment settings;
7. restart the service;
8. end `update_script` with `exit`.

Never overwrite the settings file or regenerate credentials during an update. Do not use `git pull`, custom GitHub API calls, or hand-rolled backup logic.

## Credentials and security

`var_admin_pass` is the sole configurable application variable. It must remain consistent across all three upstream files:

- generated or read and exported by `ct/mcphub.sh`;
- consumed by `install/mcphub-install.sh`;
- declared as a secret password field in `json/mcphub.json`.

When no password is supplied, generate one on the Proxmox host before building the container so it can be passed unattended and displayed at completion. The current EnvironmentFile representation cannot safely accept a newline or a single quote; preserve that validation unless the storage format is redesigned and tested.

Never commit real passwords, JWT secrets, MCP bearer keys, API keys, OAuth credentials, database URLs, or MCP server environment secrets. Never include secrets in test logs, issue reports, generated URLs, or shareable metadata. Keep `/opt/mcphub/mcphub.env` mode 0600.

MCPHub executes commands configured by its administrator. Preserve the metadata warning telling users to install only trusted MCP servers and packages.

## Community Scripts coding rules

Follow the structure and naming used by current ProxmoxVED scripts. In particular:

- use `#!/usr/bin/env bash`;
- retain the standard copyright, author, license, and source header;
- keep filenames and slug lowercase: `mcphub`;
- use the shared functions from `community-scripts/core` instead of custom equivalents;
- keep the CT bootstrap compatible with a local core checkout and the hosted core;
- use `setup_nodejs`, `setup_uv`, `check_for_gh_release`, `get_latest_github_release`, `create_backup`, and `restore_backup` where applicable;
- do not wrap helpers that already emit status messages in extra `msg_info`/`msg_ok` blocks;
- prefix package-manager commands with `$STD`;
- use `apt`, not `apt-get`;
- do not list packages already supplied by the base LXC, including `curl`, `sudo`, `wget`, `gnupg`, `ca-certificates`, `jq`, or `mc`;
- do not create a separate application user unless Community Scripts changes its convention;
- do not use `sudo` inside the container;
- write configuration files with heredocs;
- do not use external generated shell scripts for installation steps;
- end the install script with `motd_ssh`, `customize`, and `cleanup_lxc`;
- preserve unprivileged-container operation;
- leave `var_arm64` unset until it is genuinely tested. Do not infer support from package metadata alone.

Avoid unnecessary variables and abstractions. Consistency with reviewed Community Scripts examples is more important than clever shell code.

## Metadata invariants

Whenever defaults or paths change, update the CT script and JSON metadata together. These values must agree:

| Setting | Required value |
| --- | --- |
| App name | `MCPHub` |
| Slug | `mcphub` |
| Type | `ct` |
| Category | `20` (AI / Coding & Dev-Tools) |
| Updateable | `true` while `update_script` remains functional |
| Privileged | `false` |
| Interface port | `3000` |
| Default OS | Debian 13 |
| Default CPU/RAM/disk | 2 / 2048 MiB / 8 GiB |
| Config path | `/opt/mcphub/data/mcp_settings.json` |
| Default username | `admin` |

Omit the `architectures` field while arm64 is untested, matching the unset `var_arm64` state. If arm64 is tested successfully, set `var_arm64=yes` and advertise both `amd64` and `arm64`. If it is confirmed broken, set `var_arm64=no`, document the reason beside it, and advertise only `amd64`.

The beta-only `var_testurl` points to this repository's issue #1. Reassess that URL during upstream submission: use the ProxmoxVED feedback issue requested by maintainers or remove it if no dedicated testing thread is assigned.

## Validation

Run these checks after every script or metadata change:

```bash
bash -n ct/mcphub.sh install/mcphub-install.sh
jq empty json/mcphub.json
git diff --check
```

Also verify metadata relationships when relevant:

```bash
jq -e '.slug == "mcphub" and .type == "ct" and .updateable == true and .install_methods[0].script == "ct/mcphub.sh"' json/mcphub.json
```

GitHub Actions repeats Bash syntax and JSON validation. Do not treat CI success as an LXC integration test.

The published MCPHub package was smoke-tested successfully with Node.js 22 by starting it against the same minimal settings shape and receiving a healthy response from `http://127.0.0.1:3000/health`. Repeat a package smoke test after material changes to package installation, environment variables, configuration shape, or the service command.

Before Community Scripts submission, complete and document at least:

- a fresh install on a supported Proxmox VE host;
- login with the generated password;
- dashboard availability on port 3000;
- `systemctl status mcphub` and restart behavior;
- creation and execution of at least one npm-based MCP server;
- creation and execution of at least one uvx-based MCP server;
- an update from an older MCPHub release to the current stable release;
- persistence of users, keys, MCP server configuration, JWT sessions as appropriate, and service settings across the update;
- failure/recovery behavior where practical;
- arm64 behavior before advertising arm64 support.

Never claim a real Proxmox or arm64 test that was not actually performed.

## Beta execution

The repository files intentionally do not hardcode this personal repository as the Community Scripts source. For beta testing, set the scripts root externally:

```bash
COMMUNITY_SCRIPTS_URL="https://raw.githubusercontent.com/donselkirk/mcphub-lxc/main" bash -c "$(curl -fsSL https://raw.githubusercontent.com/donselkirk/mcphub-lxc/main/ct/mcphub.sh)"
```

Do not remove the `COMMUNITY_SCRIPTS_URL` override from beta documentation; without it, the shared engine defaults to the ProxmoxVED scripts root and will not retrieve this repository's install script.

## Change and commit discipline

- Keep changes scoped to the helper and preserve unrelated user work.
- Do not commit generated logs, `.vars` files, credentials, or test data.
- Use focused conventional-style commit messages such as `fix: preserve MCPHub config during updates`.
- Keep the worktree clean after committing.
- Push to `main` only when explicitly requested or clearly part of publishing an approved repository change.
- Confirm the validation workflow succeeds after a push.

When preparing the upstream PR, copy only the three submission files into a current ProxmoxVED branch, re-read its PR template and `AGENTS.md`, disclose AI assistance as required, and use the ProxmoxVED new-script workflow rather than opening a PR directly against ProxmoxVE.
