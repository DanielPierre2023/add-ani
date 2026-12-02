#!/usr/bin/env bash
# Repackage an ADD Ani Linux tarball as a single-file Flatpak bundle:
#
#   $DIST/add-ani-<version>-linux-<arch>.flatpak
#
# Usage: packaging/linux/flatpak-bundle.sh [--no-test] [TARBALL]
#
# TARBALL defaults to $DIST/add-ani-<version>-linux-<arch>.tar.gz from package.sh. The bundle
# is built for the host architecture (x86_64 or aarch64), which must match the tarball's.
# Needs flatpak, flatpak-builder and the SVG pixbuf loader (librsvg2-common) for the host's
# `appstreamcli compose`; the freedesktop runtime and SDK named in the manifest are
# installed per-user from Flathub. Unless --no-test, the bundle is then installed per-user and
# `add-ani-cli --version` is run inside the sandbox as a smoke test.
# Manifest: packaging/linux/flatpak/com.addindividualsolutions.add-ani.bundle.yml.
set -euo pipefail
# shellcheck source=../env.sh
. "$(dirname "${BASH_SOURCE[0]}")/../env.sh"
HERE="$ROOT/packaging/linux"
APP_ID=com.addindividualsolutions.add-ani
FLATPAK_ID="$APP_ID"
# The remote indexes both app IDs on the stable ref branch; IDs isolate installations.
FLATPAK_BRANCH=stable
if [[ "${ADD_ANI_BUILD_CHANNEL:-}" == nightly-v1 || "$VERSION" == *-nightly* ]]; then
  FLATPAK_ID="$APP_ID.nightly"
fi
FLATHUB=https://dl.flathub.org/repo/flathub.flatpakrepo

TEST=1
OCI=0
TARBALL=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-test) TEST=0; shift ;;
    --oci) OCI=1; shift ;;
    -h | --help) sed -n '2,14p' "$0"; exit 0 ;;
    -*) echo "unknown argument: $1" >&2; exit 2 ;;
    *) TARBALL="$1"; shift ;;
  esac
done

ARCH="$(uname -m)"
case "$ARCH" in
  x86_64) ;;
  aarch64 | arm64) ARCH=aarch64 ;;
  *) echo "unsupported architecture $ARCH" >&2; exit 2 ;;
esac
BASENAME="add-ani-$VERSION-linux-$ARCH"
TARBALL="${TARBALL:-$DIST/$BASENAME.tar.gz}"
[[ -f "$TARBALL" ]] || { echo "error: $TARBALL not found (run packaging/linux/package.sh --formats tar first)" >&2; exit 1; }
for tool in flatpak flatpak-builder; do
  command -v "$tool" >/dev/null || { echo "error: $tool not found (apt install flatpak flatpak-builder librsvg2-common)" >&2; exit 1; }
done

echo "==> ADD Ani $VERSION Flatpak bundle for $ARCH from $(basename "$TARBALL")"

WORK="$CARGO_TARGET_DIR/flatpak-bundle"
rm -rf "$WORK"
mkdir -p "$WORK/stage"
tar -xzf "$TARBALL" -C "$WORK/stage" --strip-components=1
[[ -x "$WORK/stage/bin/add-ani" ]] || { echo "error: $TARBALL has no bin/add-ani" >&2; exit 1; }
if [[ "$FLATPAK_ID" != "$APP_ID" ]]; then
  sed -e "s#^Exec=add-ani\([[:space:]]\|$\)#Exec=add-ani-nightly\1#" \
      -e "s|^TryExec=add-ani$|TryExec=add-ani-nightly|" \
      -e "s|^Icon=$APP_ID$|Icon=$FLATPAK_ID|" \
      -e "s|^Name=ADD Ani$|Name=ADD Ani Nightly|" \
      -e 's|^StartupWMClass=.*|StartupWMClass=com.addindividualsolutions.add-ani.nightly-v1|' \
      -e '/^MimeType=/d' \
      "$WORK/stage/share/applications/$APP_ID.desktop" >"$WORK/stage/share/applications/$FLATPAK_ID.desktop"
  rm -f "$WORK/stage/share/applications/$APP_ID.desktop"
  sed -e "s|<id>$APP_ID</id>|<id>$FLATPAK_ID</id>|g" \
      -e "s|<name>ADD Ani</name>|<name>ADD Ani Nightly</name>|g" \
      -e "s|<launchable type=\"desktop-id\">$APP_ID.desktop</launchable>|<launchable type=\"desktop-id\">$FLATPAK_ID.desktop</launchable>|g" \
      -e "s|<icon type=\"stock\">$APP_ID</icon>|<icon type=\"stock\">$FLATPAK_ID</icon>|g" \
      -e "s|<binary>add-ani</binary>|<binary>add-ani-nightly</binary>|g" \
      -e '/<mediatype>/d' \
      "$WORK/stage/share/metainfo/$APP_ID.metainfo.xml" >"$WORK/stage/share/metainfo/$FLATPAK_ID.metainfo.xml"
  rm -f "$WORK/stage/share/metainfo/$APP_ID.metainfo.xml"
  # Nightly registers no file associations (its desktop entry drops MimeType= too).
  rm -rf "$WORK/stage/share/mime"
  NIGHTLY_ICON="$ROOT/assets/app-icon/add-ani-nightly.png"
  if [[ ! -f "$NIGHTLY_ICON" ]]; then
    NIGHTLY_ICON="$ROOT/assets/app-icon/hicolor/256x256/apps/$APP_ID.png"
  fi
  rm -rf "$WORK/stage/share/icons/hicolor"
  install -Dm644 "$NIGHTLY_ICON" \
    "$WORK/stage/share/icons/hicolor/256x256/apps/$FLATPAK_ID.png"
  # The sandbox keeps its own home, but the program still needs the flavor's profile protocol: the
  # bundle runs the same launcher every distro format installs (packaging/linux/nightly-package-launch.sh).
  install -Dm755 "$HERE/nightly-package-launch.sh" "$WORK/stage/bin/add-ani-nightly"
  # The sandbox installs the GUI as `add-ani-bin`, the name the launcher looks for: a stable
  # program called `add-ani` is never a candidate, in the sandbox or anywhere else.
  sed -e "s|com\.addindividualsolutions\.add-ani|$FLATPAK_ID|g" \
      -e "s|^command: add-ani$|command: add-ani-nightly|" \
      -e "s|^      - install -Dm755 bin/add-ani /app/bin/add-ani$|      - install -Dm755 bin/add-ani /app/bin/add-ani-bin\\n      - install -Dm755 bin/add-ani-nightly /app/bin/add-ani-nightly|" \
      -e '/install -Dm644 share\/mime\/packages\//d' \
      "$HERE/flatpak/$APP_ID.bundle.yml" >"$WORK/$FLATPAK_ID.yml"
else
  cp "$HERE/flatpak/$APP_ID.bundle.yml" "$WORK/$FLATPAK_ID.yml"
fi

flatpak remote-add --user --if-not-exists flathub "$FLATHUB"
# --disable-rofiles-fuse: no FUSE in containers and CI runners.
flatpak-builder --user --install-deps-from=flathub --disable-rofiles-fuse --force-clean \
  --default-branch="$FLATPAK_BRANCH" --repo="$WORK/repo" --state-dir="$WORK/state" "$WORK/build" "$WORK/$FLATPAK_ID.yml"

OUT="$DIST/$BASENAME.flatpak"
# --runtime-repo lets `flatpak install` fetch the freedesktop runtime from Flathub if missing.
flatpak build-bundle --runtime-repo="$FLATHUB" "$WORK/repo" "$OUT" "$FLATPAK_ID" "$FLATPAK_BRANCH"
echo "wrote $OUT"
if [[ "$OCI" = 1 ]]; then
  OUT_OCI="$DIST/$BASENAME-oci"
  rm -rf "$OUT_OCI"
  flatpak build-bundle --oci "$WORK/repo" "$OUT_OCI" "$FLATPAK_ID" "$FLATPAK_BRANCH"
  echo "wrote OCI layout to $OUT_OCI"
fi

if [[ "$TEST" = 1 ]]; then
  flatpak install --user -y --noninteractive --reinstall "$OUT"
  flatpak info --user "$FLATPAK_ID"
  flatpak run --command=add-ani-cli "$FLATPAK_ID" --version
  SHARE_PATHS='/app/share/applications /app/share/metainfo /app/share/icons/hicolor/*/apps'
  if [[ "$FLATPAK_ID" = "$APP_ID" ]]; then
    SHARE_PATHS='/app/share/applications /app/share/metainfo /app/share/mime/packages /app/share/icons/hicolor/*/apps'
  else
    # Nightly ships no MIME database (its metadata declares no association), so asking for that
    # folder would end the run under `set -e`; the launcher answers its version query instead.
    flatpak run --command=add-ani-nightly "$FLATPAK_ID" --version | grep -qxF "ADD Ani $VERSION (nightly-v1)"
  fi
  flatpak run --command=sh "$FLATPAK_ID" -c "ls $SHARE_PATHS"
fi
echo "==> done"
ls -lh "$OUT"
