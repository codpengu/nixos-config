#!/usr/bin/env nix
#!nix shell --ignore-environment nixpkgs#bash nixpkgs#cacert nixpkgs#coreutils nixpkgs#gnugrep nixpkgs#gnused nixpkgs#nodejs nixpkgs#curl nixpkgs#jq --command bash

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
DEFAULT_NIX="$SCRIPT_DIR/default.nix"

echo "Fetching latest pi release from GitHub..."
LATEST_VERSION=$(curl -sL "https://api.github.com/repos/earendil-works/pi/releases/latest" | jq -r '.tag_name' | sed 's/^v//')

CURRENT_VERSION=$(grep -E '^\s*version\s*=' "$DEFAULT_NIX" | sed -E 's/.*version\s*=\s*"([^"]+)".*/\1/')

echo "Current version: $CURRENT_VERSION"
echo "Latest version:  $LATEST_VERSION"

if [ "$CURRENT_VERSION" = "$LATEST_VERSION" ]; then
  echo "pi-coding-agent is already up to date (version $CURRENT_VERSION)"
  exit 0
fi

echo "Fetching integrity hash for @earendil-works/pi-coding-agent ..."
sri_hash=$(npm view "@earendil-works/pi-coding-agent@${LATEST_VERSION}" dist.integrity)

if [[ ! "$sri_hash" =~ ^sha512- ]]; then
  echo "Error: Failed to fetch a sha512 integrity hash for @earendil-works/pi-coding-agent" >&2
  echo "The npm release may lag the GitHub release - try again later." >&2
  exit 1
fi

echo "  @earendil-works/pi-coding-agent: $sri_hash"

echo "Updating default.nix: $CURRENT_VERSION -> $LATEST_VERSION"
sed -i "s/version = \"[^\"]*\";/version = \"$LATEST_VERSION\";/" "$DEFAULT_NIX"
sed -i "s|hash = \"sha512-[^\"]*\";|hash = \"$sri_hash\";|" "$DEFAULT_NIX"

echo "Successfully updated pi-coding-agent to version $LATEST_VERSION"
