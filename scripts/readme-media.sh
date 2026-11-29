#!/bin/bash
# Regenerates the README screenshots and demo video in assets/ from the real views with sample clips.
# Usage: scripts/readme-media.sh      Needs: xcodegen, ffmpeg.
set -euo pipefail
cd "$(dirname "$0")/.."
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

TEST_RUNNER_WIKLAB_SCREENSHOTS="$WORK" xcodebuild -project Wiklab.xcodeproj -scheme Wiklab \
  -destination 'platform=macOS' -allowProvisioningUpdates -quiet test -only-testing:WiklabTests/ScreenshotTests

mkdir -p assets/screenshots
cp "$WORK"/*.png assets/screenshots/

# Demo video: MP4 for download, GIF so it plays inline on GitHub.
(cd "$WORK" && ffmpeg -loglevel error -y -f concat -i frames.txt \
  -vf "scale=720:-2:flags=lanczos,format=yuv420p" -r 30 -movflags +faststart demo.mp4)
(cd "$WORK" && ffmpeg -loglevel error -y -f concat -i frames.txt \
  -vf "fps=12,scale=540:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=none" demo.gif)
cp "$WORK/demo.mp4" "$WORK/demo.gif" assets/
ls -lh assets/demo.* assets/screenshots
