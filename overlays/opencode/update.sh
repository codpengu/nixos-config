#!/usr/bin/env nix
#!nix shell --ignore-environment nixpkgs#bash nixpkgs#cacert nixpkgs#coreutils nixpkgs#gnugrep nixpkgs#gnused nixpkgs#nodejs --command bash

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
DEFAULT_NIX="$SCRIPT_DIR/default.nix"

echo "Fetching latest @opencode/cli from npm registry..."
LATEST_VERSION=$(npm view @opencode/cli version)

CURRENT_VERSION=$(grep -E '^\s*version\s*=' "$DEFAULT_NIX" | sed -E 's/.*version\s*=\s*"([^"]+)".*/\1/')

echo "Current version: $CURRENT_VERSION"
echo "Latest version:  $LATEST_VERSION"

if [ "$CURRENT_VERSION" = "$LATEST_VERSION" ]; then
  echo "opencode is already up to date (version $CURRENT_VERSION)"
  exit 0
fi

packages=(
  "cli-linux-x64"
  "cli-linux-arm64"
  "cli-darwin-x64"
  "cli-darwin-arm64"
)

declare -A hashes

for package in "${packages[@]}"; do
  echo "Fetching integrity hash for @opencode/$package ..."
  sri_hash=$(npm view "@opencode/${package}@${LATEST_VERSION}" dist.integrity)

  if [[ ! "$sri_hash" =~ ^sha512- ]]; then
    echo "Error: Failed to fetch a sha512 integrity hash for @opencode/$package" >&2
    exit 1
  fi

  echo "  @opencode/$package: $sri_hash"
  hashes["$package"]="$sri_hash"
done

echo "Updating default.nix: $CURRENT_VERSION -> $LATEST_VERSION"
sed -i "s/version = \"[^\"]*\";/version = \"$LATEST_VERSION\";/" "$DEFAULT_NIX"

for package in "${packages[@]}"; do
  sed -i "/package = \"${package}\";/,/[}];/{s|hash = \"sha512-[^\"]*\";|hash = \"${hashes[$package]}\";|}" "$DEFAULT_NIX"
done

echo "Successfully updated opencode to version $LATEST_VERSION"
