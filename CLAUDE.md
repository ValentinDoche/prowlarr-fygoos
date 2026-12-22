# prowlarr-fygoos

Prowlarr packaged for FygoOS (fnOS), native, no Docker. Repo https://github.com/ValentinDoche/prowlarr-fygoos, branch `main`. Follows the common package base (`../CLAUDE.md`), restated here with this project's values.

## Conventions

- English everywhere (code, commits, README, package texts). One commit per feature. No Co-Authored-By or other attribution line.
- LF line endings (scripts in CRLF break on the NAS). On Windows, Python writes with `newline='\n'`, `encoding='utf-8'`.
- Downloads of upstream releases need no confirmation. Push only when asked. Releases only through CI: push tag `v<manifest version>`; `.github/workflows/release.yml` lints, builds, runs `tests/integration.sh` and publishes `dist/prowlarr.fpk` only if everything passes (see `../CLAUDE.md`). Before the user's test on nas01, tag `v<version>-PREVIEW`: CI builds with `PREVIEW=1` (System → Status shows `3.2.1.5871 (3.2.1-1-PREVIEW)`) and publishes `prowlarr-<version>-PREVIEW.fpk` as a pre-release.
- Never change the gateway-fygoos sources from here; report what the gateway lacks.
- `.gitignore`: `dist/`, `.cache/`, `.build/` (staging), `*.fpk`.

## Manifest

- `appname=prowlarr`, `version=<Prowlarr x.y.z>-<r>` (currently `3.2.1-1`). Prowlarr's version has four parts: the full one is `PROWLARR_VERSION` in `build.sh`, which checks they match.
- `maintainer=Prowlarr`, `maintainer_url=https://prowlarr.com`, `distributor=ValentinD`.
- `checkport=false`, no `service_port`, `ctl_stop=true`, `platform=all` (one package, ARM64 + x86-64 runtimes).
- `desc`: one sentence. No reverse proxy note (no special settings needed). No category.

## Upstream binary

- `build.sh` downloads `Prowlarr.master.<version>.linux-core-{arm64,x64}.tar.gz` from the GitHub release `v<version>`, verifies each against the asset `digest` of the GitHub API (`.cache/<version>/release.json`), caches them in `.cache/<version>`. License copied to `app/licenses/Prowlarr-LICENSE`.
- Built-in updater off: `package_info` (`UpdateMethod=External`) next to the `bin` folder, plus `UpdateMechanism=External` in config and env. `/api/v1/system/status` shows `packageUpdateMechanism: external`.
- `.github/workflows/check-upstream.yml`: every 8 h from midnight Paris (`0 23,7,15 * * *`), opens an issue assigned to the owner when `Prowlarr/Prowlarr` has a newer release (deduplicated by title).

## Access: socket, port, External access, Window / New tab

- Prowlarr listens on `127.0.0.1:49696` with URL base `/app/prowlarr`. The gateway (gateway-fygoos command, pinned in `src/go.mod`, v1.1.3) listens on `${TRIM_APPDEST}/app.sock` and on the chosen port (default 9696): `127.0.0.1` when External access is off, all addresses otherwise. Settings re-read every 5 s.
- Gateway flags: `-theme`, `-csp enforce`, `-unavailable "Prowlarr is starting, try again in a few seconds."`.
- `$TRIM_PKGVAR/settings`: `port_access=`, `port=`, `open_mode=window|tab`, written by `write_settings` (`cmd/common`) from `install_callback` and `config_callback`. Port checked: 1024-65535, not 49696, free unless already held by our gateway.
- `write_entry` rewrites `${TRIM_APPDEST}/ui/config`: gateway iframe (`gatewayPrefix=/app/prowlarr`, `gatewaySocket=app.sock`) or, with External access + `open_mode=tab`, `"type":"url","protocol":"http","port":"<port>","url":"/app/prowlarr/"`. `upgrade_callback` calls it again.
- `safe_write` for every file the scripts write (temp file + `mv -f`, refuses symlinks).
- Admin-only desktop entry (`allUsers:false`, `accessPerm:readonly`).

## Forms

- `wizard/install`: short `tips`, switch `wizard_port_access`, text `wizard_port`.
- `wizard/config`: `wizard_port` ("Other apps on the NAS can use Prowlarr's API at http://127.0.0.1:<port>."), switch `wizard_port_access` ("Lets other devices reach Prowlarr on this port."), radio `wizard_open_mode` "Desktop icon opens".
- `wizard/uninstall`: keep / delete data.
- Short plain helpText, no HTML entities, no over-explaining.

## Data

- Shared folder `Prowlarr` (`config/resource` `data-share`, rw for `prowlarr`): `config.xml`, `prowlarr.db`, logs, backups, `Definitions`. `data_dir` splits `TRIM_DATA_SHARE_PATHS` with `IFS=: read -ra`, falls back to `TRIM_PKGVAR`.
- `TRIM_PKGVAR`: `settings`, PID files, `gateway.log`, `prowlarr.out`.
- No access to user folders (no `disable_authorization_path`).

## Build

```bash
FNPACK=/d/Projects/NAS/fpk/tools/fnpack.exe bash build.sh
```

Output `dist/prowlarr.fpk` (~200 MB). `tools/fixperms.py` sets root owner, 0755 for `cmd/*` and `bin/`, 0644 otherwise, strips CRLF from `cmd/*`.

## Tests

- `tests/integration.sh [fpk]` (default `dist/prowlarr.fpk`; `APP=prowlarr PREFIX=/app/prowlarr PORT=19696 SHARE=Prowlarr OK="200|302"`). Run it in WSL before tagging: `MSYS_NO_PATHCONV=1 wsl -d Debian --cd /mnt/d/Projects/NAS/fpk/prowlarr-fygoos -- bash tests/integration.sh`. CI runs it too.
- CI runs `tests/integration.sh` on x86-64 and on a native ARM64 runner (`ubuntu-24.04-arm`, job `test-arm64` in `release.yml`); both must pass before a release.
- Manual checks: `/app/prowlarr/api/v1/system/status` (API key from `config.xml`) shows `urlBase: /app/prowlarr`, `packageUpdateMechanism: external`; `ss -ltn` shows Prowlarr on `127.0.0.1:49696` only.
- CSP: test pages in headless Chrome from Windows on the WSL port, first with `-csp report`, and look for `csp` lines in `gateway.log`.
- `curl -m 5` everywhere; `pkill -x`, never `pkill -f` with a pattern contained in the command. Clean up processes you start.
- Final test on nas01 by the user before a release.

## README

Written for the person who installs the app: plain words, one idea per point, what they see and do first, technical details only under "For developers". Icon, title, one paragraph, release badge only. Screenshots in `docs/screenshots/` are provided by the user (rename the file when a screenshot changes). Sections: Features, Install, Who can open Prowlarr, Updates, For developers (Build, How it works), Credits.

## Project specifics

- **Layout**: one package with both runtimes, `app/prowlarr-{arm64,amd64}/bin/` (the release's `Prowlarr/` folder renamed) and `app/prowlarr-<arch>/package_info`, gateways `app/bin/gateway-{arm64,amd64}`. `cmd/common` picks with `arch()` (`uname -m`); `pid_of` checks `/proc/<pid>/exe` against the right binary.
- **Runs from a folder named `bin`**: Prowlarr reads `../package_info` only then, which sets the external update mechanism and the package version shown in System → Status.
- **Env vars** (prefix `PROWLARR__`, like Sonarr's; `Prowlarr:Server` and `Prowlarr:Update` sections in the binaries; port, bind address and URL base verified at runtime): `PROWLARR__SERVER__BINDADDRESS=127.0.0.1`, `PROWLARR__SERVER__PORT=49696`, `PROWLARR__SERVER__URLBASE=/app/prowlarr`, `PROWLARR__APP__LAUNCHBROWSER=false`, `PROWLARR__UPDATE__MECHANISM=External`, `PROWLARR__UPDATE__AUTOMATICALLY=false`. Started with `-nobrowser -data=<share>`.
- **First `config.xml`** (seeded with `safe_write` if missing): `LaunchBrowser=False`, `UpdateMechanism=External`, `AnalyticsEnabled=False`. .NET runs in invariant globalization mode when ICU is missing.
- **CSP**: `-csp enforce` without `-csp-extra`; no violation on the main pages in report mode (Prowlarr uses no blob worker, unlike Sonarr).
- **API v1** (not v3 like Sonarr). Prowlarr v3 asks for an authentication method on first launch; its `AllowedHosts` setting, if filled, must include every host used (FygoOS host for the window, `127.0.0.1` for the other apps).
- **Update procedure**: set `PROWLARR_VERSION` in `build.sh` and `version=<first three parts>-1`, build (downloads and verifies), test in WSL, user test on nas01, release.
