#!/bin/bash
# Builds the extension into `build/`, and packs it into `build/build.zip`,
# ready to be uploaded to the extension stores.
set -euo pipefail

cd "$(dirname "$0")/.."

BUILD_DIR="build"
FILES=(manifest.json content.dart.js options.html options.dart.js favicon.svg favicon-16.png favicon-32.png favicon.png)

mkdir -p "$BUILD_DIR"

dart pub get
dart compile js --csp -O4 --no-source-maps -o "$BUILD_DIR/content.dart.js" web/content.dart
dart compile js --csp -O4 --no-source-maps -o "$BUILD_DIR/options.dart.js" web/options.dart

cp web/manifest.json web/options.html "$BUILD_DIR"
cp assets/favicon.svg assets/favicon-16.png assets/favicon-32.png assets/favicon.png "$BUILD_DIR"

# The stores expect `manifest.json` at the root of the zip.
rm -f "$BUILD_DIR/build.zip"
(cd "$BUILD_DIR" && zip -q build.zip "${FILES[@]}")

echo "Built $BUILD_DIR/ and $BUILD_DIR/build.zip"
