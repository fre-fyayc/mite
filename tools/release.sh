#!/bin/bash
# Builds the app, zips it, tags v<VERSION>, and publishes a GitHub release with the zip.
# The notes are the "## <VERSION>" section of CHANGELOG.md, plus how to open a downloaded copy.
# Usage: tools/release.sh            (needs a clean, pushed main and the gh command, logged in)
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$(tr -d '[:space:]' < VERSION)"
TAG="v$VERSION"
ZIP="dist/Mite-Menu-$VERSION.zip"

[[ -z "$(git status --porcelain --untracked-files=no)" ]] || { echo "Commit your changes first."; exit 1; }
git fetch -q origin
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || { echo "Push main first."; exit 1; }
! gh release view "$TAG" >/dev/null 2>&1 || { echo "$TAG is already released. Raise VERSION first."; exit 1; }

tools/make_app.sh "dist/Mite Menu.app"
rm -f "$ZIP"
ditto -c -k --keepParent "dist/Mite Menu.app" "$ZIP"

NOTES="dist/notes-$VERSION.md"
awk -v head="## $VERSION" '
  $0 == head { on = 1; next }
  on && /^## / { exit }
  on { print }
' CHANGELOG.md > "$NOTES"
grep -q . "$NOTES" || { echo "CHANGELOG.md has no \"## $VERSION\" section."; exit 1; }
cat >> "$NOTES" << 'EOF'

## Install

1. Download **Mite-Menu-VERSION.zip** below and double-click it.
2. Move **Mite Menu** to the Applications folder.
3. The app is not notarized by Apple, so the first start is blocked. Open **System Settings → Privacy & Security**, scroll to the message about Mite Menu, and choose **Open Anyway**. Or run this once in Terminal:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/Mite Menu.app"
   ```

Needs macOS 14 or later on Apple silicon.
EOF
sed -i '' "s/VERSION.zip/$VERSION.zip/" "$NOTES"

git tag -a "$TAG" -m "Mite Menu $VERSION"
git push -q origin "$TAG"
gh release create "$TAG" "$ZIP" --title "Mite Menu $VERSION" --notes-file "$NOTES"
