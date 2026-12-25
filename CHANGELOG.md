# Changelog

## 3.2.1-5

Prowlarr 3.2.1.5871 ([upstream release notes](https://github.com/Prowlarr/Prowlarr/releases/tag/v3.2.1.5871)).

### Fixes

- The "Desktop icon opens" option is removed: FygoOS did not apply its changes. The icon opens the FygoOS window; with External access on, the address with the port still works in a browser ([issue 7](https://github.com/ValentinDoche/prowlarr-fygoos/issues/7)). ([bb2df48](https://github.com/ValentinDoche/prowlarr-fygoos/commit/bb2df48))

### Core

- Shared gateway updated: gateway-fygoos v1.4.1. ([fd56a2a](https://github.com/ValentinDoche/prowlarr-fygoos/commit/fd56a2a))

## 3.2.1-4

Prowlarr 3.2.1.5871 ([upstream release notes](https://github.com/Prowlarr/Prowlarr/releases/tag/v3.2.1.5871)).

### Features

- New option in the app settings and the install form: use HTTP/1.1 for outgoing requests, on by default. Prowlarr restarts when it changes. ([f68f3d0](https://github.com/ValentinDoche/prowlarr-fygoos/commit/f68f3d0))

### Fixes

- Indexers behind Cloudflare no longer fail at random with an HTTP/2 `COMPRESSION_ERROR`: with this option on, Prowlarr uses HTTP/1.1 for all its outgoing requests, until .NET is fixed ([issue 5](https://github.com/ValentinDoche/prowlarr-fygoos/issues/5)). ([f68f3d0](https://github.com/ValentinDoche/prowlarr-fygoos/commit/f68f3d0))

### Core

- Shared gateway updated: gateway-fygoos v1.3.0. ([d6a534e](https://github.com/ValentinDoche/prowlarr-fygoos/commit/d6a534e))

## 3.2.1-3

Prowlarr 3.2.1.5871 ([upstream release notes](https://github.com/Prowlarr/Prowlarr/releases/tag/v3.2.1.5871)).

### Features

- The install, settings and uninstall forms explain their choices more clearly. ([8cd74de](https://github.com/ValentinDoche/prowlarr-fygoos/commit/8cd74de))
- Clearer messages when Prowlarr is starting, not responding or cannot start: they say what to do or where to look. ([ca891c1](https://github.com/ValentinDoche/prowlarr-fygoos/commit/ca891c1), [3211908](https://github.com/ValentinDoche/prowlarr-fygoos/commit/3211908))

### Fixes

- A start that takes more than a minute is no longer reported as failed: the Prowlarr window shows a waiting message until Prowlarr is ready. ([7920ef8](https://github.com/ValentinDoche/prowlarr-fygoos/commit/7920ef8))
- When its shared folder is missing (lost disk, unmounted volume), Prowlarr no longer starts with an empty database: it refuses to start and says what to check. ([f32a584](https://github.com/ValentinDoche/prowlarr-fygoos/commit/f32a584))
- Uninstalling with the choice to delete the data also works when the data folder is a symbolic link. ([f623266](https://github.com/ValentinDoche/prowlarr-fygoos/commit/f623266))

### Core

- Security update of the shared gateway: gateway-fygoos v1.2.1. ([2d1ec19](https://github.com/ValentinDoche/prowlarr-fygoos/commit/2d1ec19))

### CI/CD

- The integration test also covers upgrades, refused ports, a restart from Prowlarr and uninstalling. ([50fa285](https://github.com/ValentinDoche/prowlarr-fygoos/commit/50fa285))
- A release that fails several times is reported in a single issue, and a failure of the screenshots alone has its own title. ([b249689](https://github.com/ValentinDoche/prowlarr-fygoos/commit/b249689))
- The FygoOS test and the automatic gateway update come from the shared ci-fygoos repository. ([f2e7ad3](https://github.com/ValentinDoche/prowlarr-fygoos/commit/f2e7ad3))

## 3.2.1-2

Prowlarr 3.2.1.5871 ([upstream release notes](https://github.com/Prowlarr/Prowlarr/releases/tag/v3.2.1.5871)).

### Fixes

- Installation on FygoOS 1.2.1010, which refused the package. ([037a3c5](https://github.com/ValentinDoche/prowlarr-fygoos/commit/037a3c5))
- External access is shown as off in the install form when it is off. ([037a3c5](https://github.com/ValentinDoche/prowlarr-fygoos/commit/037a3c5))
- The login page opens in the FygoOS window when FygoOS is reached through another port. ([0c2129d](https://github.com/ValentinDoche/prowlarr-fygoos/commit/0c2129d))

### CI/CD

- Releases are published only after an install, an upgrade and a new install on FygoOS. ([a50ae9e](https://github.com/ValentinDoche/prowlarr-fygoos/commit/a50ae9e))
- Preview releases are replaced by direct releases. ([a50ae9e](https://github.com/ValentinDoche/prowlarr-fygoos/commit/a50ae9e))
- gateway-fygoos is pinned and kept up to date automatically. ([a50ae9e](https://github.com/ValentinDoche/prowlarr-fygoos/commit/a50ae9e))
