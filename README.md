<div align="center">

<img src="package/ICON_256.PNG" width="96" alt="Prowlarr icon">

# Prowlarr for FygoOS

[Prowlarr](https://prowlarr.com), the indexer manager for the *arr apps, packaged natively for the FygoOS (fnOS) App Center.

[![Release](https://img.shields.io/github/v/release/ValentinDoche/prowlarr-fygoos?include_prereleases&label=release)](../../releases/latest)

</div>

## Features

- **Opens in a FygoOS window** through the system gateway: no port to open, FygoOS login required, then Prowlarr's own login.
- **API for other apps on the NAS** at `http://127.0.0.1:<port>/app/prowlarr`, always on: Sonarr, Radarr and the other *arr apps sync with Prowlarr there.
- **Optional external access** on the same port, for other devices, remote access or a reverse proxy, and the choice to open the desktop icon in a FygoOS window or a new browser tab. Changes apply within 5 seconds.
- **No Docker**: the official Prowlarr release plus the shared FygoOS gateway. One package for ARM64 and x86-64.
- **Follows the FygoOS theme** when Prowlarr's theme is on **Auto** (the default).
- **Data in a `Prowlarr` shared folder**, visible in Files.
- **Updates through the package**: Prowlarr's built-in updater is replaced by the App Center. New Prowlarr releases are detected automatically and shipped as new packages.
- **Admin-only** desktop entry.

## Install

1. Download `prowlarr.fpk` from the [latest release](../../releases/latest), or [build it](#build).
2. In FygoOS, open **App Center → Manual install** and pick the file. The package is unsigned, so FygoOS shows a warning.
3. Open **Prowlarr** from the desktop and set up a login.

## Port and external access

The desktop window uses the FygoOS gateway at `/app/prowlarr/`, so it needs no port. Prowlarr also has a port (default 9696), set in **App Settings → Settings → Edit**:

- **External access off**: the port only answers on the NAS itself. Other apps on the NAS use Prowlarr at `http://127.0.0.1:<port>/app/prowlarr`. In Prowlarr's **Settings → Apps**, use `http://127.0.0.1:<port>/app/prowlarr` as Prowlarr server and, for Sonarr for FygoOS, `http://127.0.0.1:<Sonarr port>/app/sonarr`.
- **External access on**: other devices, remote access or a reverse proxy can reach Prowlarr on the port. You can then choose whether the desktop icon opens a FygoOS window or a new browser tab.

Prowlarr's URL base is `/app/prowlarr`; requests without it get it added, so `http://<NAS IP>:<port>/` works too.

### Security

- The FygoOS window runs on the FygoOS origin: a flaw in Prowlarr's web UI could act with your FygoOS session. Prowlarr shows third-party content (indexer results), so a separate origin is safer: turn on External access and open Prowlarr in a new browser tab, or use a reverse proxy on its own subdomain with HTTPS. The gateway also enforces a Content-Security-Policy that blocks injected scripts, which reduces but does not remove the risk.
- The new browser tab is plain HTTP. Beyond your LAN, put HTTPS in front with a reverse proxy.
- Prowlarr's `config.xml` (with its API key), database and indexer credentials are in the `Prowlarr` shared folder: anyone who can open that folder in Files can read them.

## Updates

Prowlarr normally updates itself. Here the package sets the update mechanism to external, so Prowlarr shows that updates come from the App Center. A GitHub workflow checks for new Prowlarr releases every 8 hours and opens an issue when one is out.

## Build

Requirements: Go, Python 3, curl and [fnpack](https://developer.fnnas.com/docs/cli/fnpack/).

```bash
FNPACK=/path/to/fnpack ./build.sh
```

The script downloads the Prowlarr releases set in `build.sh` (`PROWLARR_VERSION`; the manifest holds its first three parts, as fnpack requires), checks each archive against the SHA-256 published by GitHub, compiles the gateway and packs `dist/prowlarr.fpk` (unsigned, for local install).

## How it works

Prowlarr can't listen on a Unix socket, which the FygoOS gateway needs. So Prowlarr listens on `127.0.0.1:49696` with URL base `/app/prowlarr`, and the shared gateway ([gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos)) forwards to it from the gateway socket and from the chosen port. Prowlarr itself is never exposed directly. The package holds both runtimes (`prowlarr-arm64/`, `prowlarr-amd64/`) and starts the one for the NAS.

| Path | Content |
|---|---|
| `src/go.mod` | Pins the [gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos) version that `build.sh` compiles. |
| `package/manifest` | App metadata. |
| `package/cmd/` | Lifecycle scripts. `main` starts, stops and checks Prowlarr and the gateway; the callbacks save the settings; uninstall can delete Prowlarr's data. |
| `package/wizard/` | Install, settings and uninstall forms. |
| `package/app/ui/config` | Desktop entry using the FygoOS gateway (`/app/prowlarr`). |
| `tests/integration.sh` | Installs and runs the built package, then checks the socket, port, External access and desktop entry. |
| `tools/fixperms.py` | Sets file owners and modes in the `.fpk` (needed when building on Windows). |

## Credits

[Prowlarr](https://github.com/Prowlarr/Prowlarr) by the Prowlarr team, GPL-3.0. This package ships the unmodified official release; its source is at https://github.com/Prowlarr/Prowlarr. The icon is Prowlarr's. This repository adds the FygoOS packaging.
