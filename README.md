<div align="center">

<img src="package/ICON_256.PNG" width="96" alt="Prowlarr icon">

# Prowlarr for FygoOS

[Prowlarr](https://prowlarr.com) manages your indexers (trackers and Usenet) in one place and shares them with Sonarr, Radarr and similar apps. This package installs it on FygoOS (fnOS), without Docker.

[![Release](https://img.shields.io/github/v/release/ValentinDoche/prowlarr-fygoos?label=release)](../../releases/latest)
[![Support me on Ko-fi](https://img.shields.io/badge/Ko--fi-Support_me-2EA44F?logo=kofi&logoColor=white)](https://ko-fi.com/valentindoche/donate)

<img src="docs/screenshots/hero-3.2.1-4.png" width="860" alt="Prowlarr running in a FygoOS window">

</div>

## Features

- Opens in a window on the FygoOS desktop, for administrators.
- Closed to your network by default.
- Can be opened to other devices if you want.
- Follows the light or dark theme of FygoOS, when Prowlarr's theme is on **Auto** (the default).
- Works on ARM64 and x86-64 NAS, with the same package.
- Keeps its data in a `Prowlarr` shared folder, visible in Files.

## Install

You need **FygoOS 1.2.1010 or later** (System Settings → Device Information shows your version).

1. Download `prowlarr.fpk` from the [latest release](../../releases/latest).
2. In FygoOS, open **App Center → Manual Install** and pick the file. FygoOS shows a warning because the package is not signed.
3. In the install form, keep the default values and select **Next**. You can change them later.
4. Open **Prowlarr** from the desktop and set up a login.

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/install-3.2.1-4.png" alt="Install form"></td>
    <td width="50%"><img src="docs/screenshots/app-center-3.2.1-4.png" alt="Prowlarr in the App Center"></td>
  </tr>
  <tr>
    <td align="center"><sub>Install form</sub></td>
    <td align="center"><sub>Prowlarr in the App Center</sub></td>
  </tr>
</table>

## Who can open Prowlarr

After the install, only FygoOS administrators can open Prowlarr, from the desktop. Nothing is open on your network.

To use Prowlarr from other devices, go to **App Center → Installed → Prowlarr → App Settings**, then **Settings → Edit**, and turn on **External access**. Then go to `http://<NAS IP>:9696`, for example `http://192.168.1.20:9696`, and sign in to Prowlarr.

| | External access off | External access on |
|---|---|---|
| FygoOS desktop | Yes | Yes |
| Other apps on the NAS (not in Docker), at `http://127.0.0.1:9696` | Yes | Yes |
| Other devices on your network | No | Yes |

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/settings-3.2.1-4.png" alt="External access and port"></td>
    <td width="50%"><img src="docs/screenshots/settings-general-3.2.1-4.png" alt="Address in FygoOS, no port"></td>
  </tr>
  <tr>
    <td align="center"><sub>External access and port</sub></td>
    <td align="center"><sub>Address in FygoOS, no port</sub></td>
  </tr>
</table>

### Other settings

You find these in the same place:

- **Port**: 9696 by default. Change it if another app already uses it.
- **Desktop icon opens**: a FygoOS window, or a new browser tab. The tab only works with External access on.
- **Use HTTP/1.1 for outgoing requests**: on by default. It avoids random failures of indexers behind Cloudflare, for example C411, caused by a bug outside this package. Turn it off once Prowlarr is fixed. Prowlarr restarts when you change it.

### Connecting Sonarr and Radarr

In Prowlarr, open **Settings → Apps** and add each app with these addresses:

| Field | Address |
|---|---|
| Prowlarr Server | `http://127.0.0.1:9696` |
| Sonarr Server | `http://127.0.0.1:8989` |
| Radarr Server | `http://127.0.0.1:7878` |

These are the default ports. Use yours if you changed them.

If Sonarr or Radarr runs in Docker, `127.0.0.1` does not work for **Prowlarr Server**. Turn on **External access** and use the IP of your NAS instead, for example `http://192.168.1.20:9696`.

### Security

- Port 9696 uses HTTP, without encryption. To use Prowlarr from the internet, put a reverse proxy with HTTPS in front of it.
- The FygoOS window shares its address with FygoOS, so a security flaw in Prowlarr could reach your FygoOS session. Prowlarr also shows content from other sites (indexer results). The package blocks injected scripts to reduce this risk. Opening Prowlarr in a new browser tab, which needs External access on, reduces it further.
- The `Prowlarr` shared folder contains Prowlarr's API key and your indexer accounts. Only share it with people you trust.

## Updates

Updates are not automatic. Download the new `prowlarr.fpk` from the [latest release](../../releases/latest) and install it the same way, over the old one: your data stays. Prowlarr's own updater is turned off.

## For developers

### Build

You need Go, Python 3, curl and [fnpack](https://developer.fnnas.com/docs/cli/fnpack/).

```bash
FNPACK=/path/to/fnpack ./build.sh
```

The result is `dist/prowlarr.fpk`. The script downloads the official Prowlarr version set in `build.sh` (`PROWLARR_VERSION`), checks it and adds the gateway.

### How it works

Two programs run on the NAS:

1. **Prowlarr**, on port 49696. This port only answers on the NAS itself, even with External access on.
2. **The gateway** ([gateway-fygoos](https://github.com/ValentinDoche/gateway-fygoos)), which receives the visits from the FygoOS window and from the Prowlarr port, and passes them to Prowlarr.

FygoOS serves the app under `/app/prowlarr`, which is set as Prowlarr's URL base. On port 9696, the gateway adds `/app/prowlarr` by itself.

A GitHub workflow checks for new Prowlarr versions every 8 hours and opens an issue for the maintainer.

| Path | Content |
|---|---|
| `package/` | What FygoOS installs: app details, start and stop scripts, settings forms, icons. |
| `src/go.mod` | The gateway version. |
| `tests/integration.sh` | Installs and runs the package, then checks it. |
| `tools/` | Scripts used by `build.sh`. |

## Credits

[Prowlarr](https://github.com/Prowlarr/Prowlarr) is made by the Prowlarr team (GPL-3.0 license), and so is the icon. This package contains the unmodified official release; its source code is at https://github.com/Prowlarr/Prowlarr. This repository only adds what FygoOS needs.
