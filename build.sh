#!/bin/bash
# Build one Prowlarr package for ARM64 and x86-64:
#   1. download the Prowlarr releases matching package/manifest's version
#      (checked against the SHA-256 that GitHub publishes for each asset),
#   2. compile the shared gateway (gateway-fygoos, pinned in src/go.mod),
#   3. pack with fnpack, then fix file modes (fnpack on Windows packs scripts
#      as 0666).
#   FNPACK=/path/to/fnpack ./build.sh   ->  dist/prowlarr.fpk
set -e
cd "$(dirname "$0")"
FNPACK="${FNPACK:-fnpack}"
FNPACK="$(command -v "$FNPACK" || realpath "$FNPACK")"

# Prowlarr's own version has four parts; fnpack allows three (x.y.z-r), so the
# manifest carries the first three and this file the full one.
PROWLARR_VERSION=3.2.1.5871
PKG_VERSION="$(sed -n 's/^version=//p' package/manifest)"
[ "${PKG_VERSION%-*}" = "${PROWLARR_VERSION%.*}" ] \
  || { echo "manifest version $PKG_VERSION does not match Prowlarr $PROWLARR_VERSION" >&2; exit 1; }
VERSION="$PROWLARR_VERSION"
# PREVIEW=1 (set by CI for a v<version>-PREVIEW tag) marks the version shown in the app.
SHOWN_VERSION="$PKG_VERSION${PREVIEW:+-PREVIEW}"
CACHE=".cache/$VERSION"
mkdir -p "$CACHE" dist

[ -f "$CACHE/release.json" ] || curl -fsSL \
  "https://api.github.com/repos/Prowlarr/Prowlarr/releases/tags/v$VERSION" -o "$CACHE/release.json"

stage=".build"
rm -rf "$stage" && mkdir -p "$stage"
cp -r package/. "$stage/"
mkdir -p "$stage/app/bin" "$stage/app/licenses"

for pair in arm64:arm64 x64:amd64; do
  upstream="${pair%%:*}" arch="${pair##*:}"
  file="Prowlarr.master.$VERSION.linux-core-$upstream.tar.gz"

  if [ ! -f "$CACHE/$file" ]; then
    curl -fsSL "https://github.com/Prowlarr/Prowlarr/releases/download/v$VERSION/$file" -o "$CACHE/$file.part"
    mv "$CACHE/$file.part" "$CACHE/$file"
  fi
  digest="$(python -I - "$CACHE/release.json" "$file" <<'PY'
import json, sys
for a in json.load(open(sys.argv[1], encoding="utf-8"))["assets"]:
    if a["name"] == sys.argv[2]:
        print(a["digest"].split(":", 1)[1])
PY
)"
  [ -n "$digest" ] || { echo "No digest for $file" >&2; exit 1; }
  echo "$digest  $CACHE/$file" | sha256sum -c --quiet -

  # Prowlarr reads ../package_info only when it runs from a folder named bin.
  dir="$stage/app/prowlarr-$arch"
  mkdir -p "$dir"
  tar -xzf "$CACHE/$file" -C "$dir"
  mv "$dir/Prowlarr" "$dir/bin"
  # Prowlarr shows this instead of its own updater.
  cat > "$dir/package_info" <<INFO
PackageVersion=$VERSION ($SHOWN_VERSION)
PackageAuthor=[ValentinD](https://github.com/ValentinDoche/prowlarr-fygoos)
UpdateMethod=External
UpdateMethodMessage=Updates come with new versions of the FygoOS package in the App Center.
Branch=master
INFO
  cp "$dir/bin/LICENSE" "$stage/app/licenses/Prowlarr-LICENSE"

  (cd src && CGO_ENABLED=0 GOOS=linux GOARCH=$arch \
    go build -trimpath -ldflags="-s -w" -o "../$stage/app/bin/gateway-$arch" \
    github.com/ValentinDoche/gateway-fygoos/cmd/gateway)
done

(cd "$stage" && "$FNPACK" build --nosign)
mv "$stage"/*.fpk dist/prowlarr.fpk
python -I tools/fixperms.py dist/prowlarr.fpk
rm -rf "$stage"
echo "Built dist/prowlarr.fpk (Prowlarr $VERSION, package $SHOWN_VERSION)"
