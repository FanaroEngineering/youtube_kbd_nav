#!/bin/bash
# Builds the extension into `build/`, and packs it into
# `build/build_<version>.zip` (e.g. `build/build_1.3.2.zip`), ready to be
# uploaded to the extension stores.
set -euo pipefail

cd "$(dirname "$0")/.."

BUILD_DIR="build"
# The extension's version, as the stores see it.
VERSION="$(sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' web/manifest.json | tr -d '\r')"
if [ -z "$VERSION" ]; then
  echo "Couldn't find the version in web/manifest.json" >&2
  exit 1
fi
ZIP="build_$VERSION.zip"
FILES=(manifest.json content.dart.js options.html options.dart.js favicon.svg favicon-16.png favicon-32.png favicon.png)

mkdir -p "$BUILD_DIR"

dart pub get
dart compile js --csp -O4 --no-source-maps -o "$BUILD_DIR/content.dart.js" web/content.dart
dart compile js --csp -O4 --no-source-maps -o "$BUILD_DIR/options.dart.js" web/options.dart

cp web/manifest.json web/options.html "$BUILD_DIR"
cp assets/favicon.svg assets/favicon-16.png assets/favicon-32.png assets/favicon.png "$BUILD_DIR"

# The stores expect `manifest.json` at the root of the zip.
rm -f "$BUILD_DIR/$ZIP"
(cd "$BUILD_DIR" && zip -q "$ZIP" "${FILES[@]}")

echo "Built $BUILD_DIR/ and $BUILD_DIR/$ZIP"
