# Dev Container Features

A collection of [dev container Features](https://containers.dev/implementors/features/) for use with development containers.

## Features

### `bun`

Installs the [Bun](https://bun.sh/) JavaScript runtime - a fast all-in-one JavaScript runtime.

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
    "features": {
        "ghcr.io/scaryrawr/dev-feats/bun:1": {
            "version": "1.3.0"
        }
    }
}
```

#### Options

- `version` (string): Bun version to install. Defaults to latest. (example: `1.3.0`)

### `zig`

Installs the [Zig](https://ziglang.org/) programming language - a general-purpose programming language and toolchain for maintaining robust, optimal, and reusable software.

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
    "features": {
        "ghcr.io/scaryrawr/dev-feats/zig:1": {
            "version": "0.15.2"
        }
    }
}
```

#### Options

- `version` (string): Zig version to install. Defaults to master. (example: `0.15.2`)

### `rex`

Installs [Rex](https://www.superlogical.com/rex/) and starts a personal server
as the remote user whenever the dev container or Codespace starts. Supports
Debian, Ubuntu, Fedora, and RHEL. No systemd or forwarded port is required for
Codespaces. For SSH access, add either this repository's `sshd` feature or the
official one; Rex installs after whichever you choose.

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
    "features": {
        "ghcr.io/scaryrawr/dev-feats/sshd:1": {},
        "ghcr.io/scaryrawr/dev-feats/rex:3": {}
    }
}
```

#### Options

- `channel` (string): Rex release channel: `stable` (default), `preview`, or `snapshot`.

See the [Rex feature notes](src/rex/NOTES.md) for SSH connection instructions
and supported platforms.

### `sshd`

Adds an SSH server so you can use an external terminal, sftp, or SSHFS with
the container. Based on the
[upstream `sshd` feature](https://github.com/devcontainers/features/tree/main/src/sshd),
with added support for Fedora and RHEL alongside Debian and Ubuntu. Use it
instead of the upstream feature, not alongside it.

```jsonc
{
    "image": "fedora:latest",
    "features": {
        "ghcr.io/scaryrawr/dev-feats/sshd:1": {}
    }
}
```

#### Options

- `gatewayPorts` (string): Allow other hosts on the network to connect to forwarded ports: `no` (default), `yes`, or `clientspecified`.
- `version` (string): Currently unused. Defaults to `latest`.

See the [sshd feature notes](src/sshd/NOTES.md) for connection instructions.

## Usage

To use these features in your dev container:

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
    "features": {
        "ghcr.io/scaryrawr/dev-feats/bun:1": {},
        "ghcr.io/scaryrawr/dev-feats/zig:1": {}
    }
}
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
