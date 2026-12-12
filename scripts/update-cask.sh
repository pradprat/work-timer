#!/usr/bin/env bash
# Points the work-timer cask in the pradprat/homebrew-tap repo at a published
# GitHub release, and commits the change there (push it yourself).
# Usage: scripts/update-cask.sh 0.2.0
# TAP_DIR defaults to a homebrew-tap checkout next to this repo.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:?usage: scripts/update-cask.sh <version>}"
TAP_DIR="${TAP_DIR:-../homebrew-tap}"
CASK="$TAP_DIR/Casks/work-timer.rb"
URL="https://github.com/pradprat/work-timer/releases/download/v$VERSION/WorkTimer-$VERSION.zip"

[[ -f "$CASK" ]] || { echo "No cask at $CASK (clone pradprat/homebrew-tap or set TAP_DIR)" >&2; exit 1; }
git -C "$TAP_DIR" pull --ff-only --quiet

SHA="$(curl -fsSL "$URL" | shasum -a 256 | cut -d' ' -f1)"
sed -i '' -E \
  -e "s/^  version \".*\"/  version \"$VERSION\"/" \
  -e "s/^  sha256 \".*\"/  sha256 \"$SHA\"/" \
  "$CASK"
git -C "$TAP_DIR" commit --quiet -m "work-timer $VERSION" -- Casks/work-timer.rb
echo "Committed work-timer $VERSION ($SHA) in $TAP_DIR. Push it to publish."
