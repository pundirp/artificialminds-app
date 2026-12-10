#!/bin/sh
# Installs the pinned XcodeGen (tools/xcodegen-version) from its GitHub release into ./.tools/bin.
# Used by GitHub Actions and Xcode Cloud; on the owner's Mac `brew install xcodegen` is fine too.
set -eu
HERE="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(cat "$HERE/tools/xcodegen-version")"
DEST="$HERE/.tools"
if [ -x "$DEST/xcodegen/bin/xcodegen" ] && "$DEST/xcodegen/bin/xcodegen" --version | grep -q "$VERSION"; then
  echo "$DEST/xcodegen/bin"; exit 0
fi
rm -rf "$DEST" && mkdir -p "$DEST"
curl -fsSL -o "$DEST/xcodegen.zip" "https://github.com/yonaskolb/XcodeGen/releases/download/$VERSION/xcodegen.zip"
unzip -q "$DEST/xcodegen.zip" -d "$DEST"
"$DEST/xcodegen/bin/xcodegen" --version >&2
echo "$DEST/xcodegen/bin"
