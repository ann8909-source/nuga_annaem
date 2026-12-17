#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
# Use the native scaffold from the same latest stable Flutter SDK as the build.
flutter create --no-pub --org com.wooearth --project-name nuga_annaem --platforms=android,ios "$temp/nuga_annaem"
if [ -d android ] || [ -d ios ]; then
  echo 'Native directories already exist. Remove generated android/ and ios/ before running again.' >&2
  exit 1
fi
cp -R "$temp/nuga_annaem/android" android
cp -R "$temp/nuga_annaem/ios" ios
cp "$temp/nuga_annaem/.metadata" .metadata
python3 scripts/configure_native.py
