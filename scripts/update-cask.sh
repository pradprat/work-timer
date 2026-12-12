#!/usr/bin/env bash
# Points Casks/work-timer.rb at a published GitHub release.
# Usage: scripts/update-cask.sh 0.2.0
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:?usage: scripts/update-cask.sh <version>}"
REPO="pradprat/work-timer"
URL="https://github.com/$REPO/releases/download/v$VERSION/WorkTimer-$VERSION.zip"

SHA="$(curl -fsSL "$URL" | shasum -a 256 | cut -d' ' -f1)"
sed -i '' -E \
  -e "s/^  version \".*\"/  version \"$VERSION\"/" \
  -e "s/^  sha256 \".*\"/  sha256 \"$SHA\"/" \
  Casks/work-timer.rb
echo "Casks/work-timer.rb -> $VERSION ($SHA)"
