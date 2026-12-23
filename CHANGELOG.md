# Changelog

## 3.2.1-3

Prowlarr 3.2.1.5871 ([upstream release notes](https://github.com/Prowlarr/Prowlarr/releases/tag/v3.2.1.5871)).

### Core

- Security update of the shared gateway: gateway-fygoos v1.2.1. ([2d1ec19](https://github.com/ValentinDoche/prowlarr-fygoos/commit/2d1ec19))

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
