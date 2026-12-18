
# Rex (rex)

Installs Rex, prepares Codespaces shell environments, and starts a personal server whenever the dev container starts

## Example Usage

```json
"features": {
    "ghcr.io/scaryrawr/dev-feats/rex:3": {}
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| channel | Rex release channel to install. | string | stable |

## Server startup

This feature installs the Rex binary into `/usr/local/bin` using the
[official installer](https://www.superlogical.com/rex/docs/linux/installation)
with `--tarball`. It does not install or require systemd services.

The feature's `postStartCommand` runs `rex server start` as the dev container's
remote user on every start, including when a Codespace resumes. This starts a
persistent personal server; calling it again leaves an already-running server
alone. No server is started during the image build.

Run `rex server status` to check the server or `rex server logs --follow` to
view its logs. Stopping a Codespace stops the server and its running processes.
Rebuild the container to install the latest release from the selected channel.

## Codespaces environment

The feature installs startup hooks for Bash login shells, Zsh, and Fish.
Inside Rex terminals, these read the current Codespaces-managed environment
from `/workspaces/.codespaces/shared/.env-secrets`, just as Codespaces' SSH
integration does. This provides GitHub authentication and the credentials
used by Codespaces' Git commit-signing helper without copying local tokens,
storing credential values in configuration, or disabling Git signing.

The hooks are installed system-wide at image build time, so they also work
for non-root remote users and with custom `ZDOTDIR` or `XDG_CONFIG_HOME`.
They do nothing outside Rex or when the Codespaces environment file is absent.
Each new shell reads fresh values; existing terminals need a new shell.
Fish-managed PATH entries retain their priority.

No login shell, account, sudo policy, or personal shell startup file is changed.
Other shells are not currently integrated. Commands launched with
`--shell=none` bypass shell startup and these hooks. Passing credentials to
the server at startup alone would not refresh them for later terminals.

## Connecting to a Codespace

Rex does not install an SSH server itself, so you can choose one. Add either
SSH server feature alongside Rex; Rex installs after whichever you use:

- [`ghcr.io/scaryrawr/dev-feats/sshd:1`](https://github.com/scaryrawr/dev-feats/tree/main/src/sshd)
  supports Debian, Ubuntu, Fedora, and RHEL.
- [`ghcr.io/devcontainers/features/sshd:1`](https://github.com/devcontainers/features/tree/main/src/sshd)
  supports Debian and Ubuntu.

```json
"features": {
    "ghcr.io/scaryrawr/dev-feats/sshd:1": {},
    "ghcr.io/scaryrawr/dev-feats/rex:3": {}
}
```

If no SSH server is installed, the build prints a warning. Rex still works
inside the container, but you cannot connect to it over SSH.

The Rex server listens only on a local Unix socket. It does not expose a TCP port
or allow anonymous network access. Use Rex's
[recommended SSH transport](https://www.superlogical.com/rex/docs/linux/remote-access#ssh)
to connect.

On your local machine, install Rex and GitHub CLI, authenticate with `gh auth login`,
then add the Codespace to your SSH configuration:

```sh
gh codespace ssh --config >> ~/.ssh/config
```

Use the `Host` alias for your Codespace from that configuration:

```sh
rex -S ssh://CODESPACE_SSH_ALIAS ls
```

In Rex for Mac, choose **Add Remote Host...** and enter
`ssh://CODESPACE_SSH_ALIAS`. No forwarded ports, systemd setup, or
`rex server install` command are needed.

## Supported platforms

Debian, Ubuntu, Fedora, and RHEL on x86-64 or ARM64, with glibc 2.26 or later.
Version 2 automatically installed the official `sshd` feature and supported
only Debian and Ubuntu. Starting with version 3, add an SSH server feature
yourself, as shown above.


---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/scaryrawr/dev-feats/blob/main/src/rex/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
