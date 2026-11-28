# Builds the extension into `build/`, and packs it into `build/build.zip`,
# ready to be uploaded to the extension stores.
$ErrorActionPreference = "Stop"

Set-Location (Join-Path $PSScriptRoot "..")

$path = "build"
If (!(Test-Path $path)) {
  New-Item -ItemType Directory -Force -Path $path | Out-Null
}

dart pub get
dart compile js --csp -O4 --no-source-maps -o build/content.dart.js web/content.dart
If ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
dart compile js --csp -O4 --no-source-maps -o build/options.dart.js web/options.dart
If ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Copy-Item -Force -Path "web/manifest.json", "web/options.html" -Destination $path
Copy-Item -Force -Path "assets/favicon.png", "assets/favicon.svg" -Destination $path

# The stores expect `manifest.json` at the root of the zip.
$compress = @{
  Path             = "build/manifest.json", "build/content.dart.js", "build/options.html", "build/options.dart.js", "build/favicon.png", "build/favicon.svg"
  CompressionLevel = "Fastest"
  DestinationPath  = "build/build.zip"
}
Compress-Archive -Force @compress

Write-Output "Built build/ and build/build.zip"
