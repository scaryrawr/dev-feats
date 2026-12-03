
# Rex (rex)

Installs Rex and starts a personal server whenever the dev container starts

## Example Usage

```json
"features": {
    "ghcr.io/scaryrawr/dev-feats/rex:1": {}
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

## Connecting to a Codespace

The server listens only on a local Unix socket. It does not expose a TCP port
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

Debian, Ubuntu, Fedora, RHEL, and Alpine Linux on x86-64 or ARM64.
Rex requires glibc 2.26 or later, or musl on Alpine 3.21 or later.


---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/scaryrawr/dev-feats/blob/main/src/rex/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
