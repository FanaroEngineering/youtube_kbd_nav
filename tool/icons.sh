#!/bin/bash
# Renders the extension's PNG icons from `assets/favicon.svg`, since Chrome
# doesn't take SVG icons. Needs `rsvg-convert`, from librsvg (e.g.
# `brew install librsvg`, or `apt install librsvg2-bin`).
set -euo pipefail

cd "$(dirname "$0")/.."

SVG="assets/favicon.svg"

# The toolbar's icons fill their whole square, or they look tiny next to the
# other extensions'.
rsvg-convert -w 16 -h 16 "$SVG" -o assets/favicon-16.png
rsvg-convert -w 32 -h 32 "$SVG" -o assets/favicon-32.png

# The extensions page's, the install dialog's and the stores' leave 16 pixels
# around a 96 pixels logo, as Chrome recommends.
rsvg-convert -w 96 -h 96 --page-width 128 --page-height 128 --left 16 --top 16 \
  "$SVG" -o assets/favicon.png

echo "Rendered assets/favicon-16.png, assets/favicon-32.png and assets/favicon.png"
