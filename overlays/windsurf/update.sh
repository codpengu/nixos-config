#!/usr/bin/env nix
#!nix shell --ignore-environment nixpkgs#bash nixpkgs#cacert nixpkgs#coreutils nixpkgs#curl nixpkgs#gnugrep nixpkgs#gnused nixpkgs#gnutar nixpkgs#gzip nixpkgs#jq nixpkgs#nix --command bash

set -euo pipefail

LINUX_API_URL="https://windsurf-stable.codeium.com/api/update/linux-x64/stable/latest"
DARWIN_API_URL="https://windsurf-stable.codeium.com/api/update/darwin-arm64/stable/latest"
DEFAULT_NIX="$(dirname "$0")/default.nix"

# Fetch latest version info
echo "Fetching latest version from API..."
LINUX_INFO=$(curl -s "$LINUX_API_URL")
DARWIN_INFO=$(curl -s "$DARWIN_API_URL")

# Extract fields from JSON response
LATEST_VERSION=$(echo "$LINUX_INFO" | jq -r '.windsurfVersion')
DARWIN_VERSION=$(echo "$DARWIN_INFO" | jq -r '.windsurfVersion')
LINUX_URL=$(echo "$LINUX_INFO" | jq -r '.url')
DARWIN_URL=$(echo "$DARWIN_INFO" | jq -r '.url')
LINUX_SHA256_HEX=$(echo "$LINUX_INFO" | jq -r '.sha256hash')
DARWIN_SHA256_HEX=$(echo "$DARWIN_INFO" | jq -r '.sha256hash')

if [ "$LATEST_VERSION" != "$DARWIN_VERSION" ]; then
    echo "Warning: linux ($LATEST_VERSION) and darwin ($DARWIN_VERSION) versions differ" >&2
fi

# Get current version from default.nix
CURRENT_VERSION=$(grep -E '^\s*version\s*=' "$DEFAULT_NIX" | sed -E "s/.*version\s*=\s*\"([^\"]+)\".*/\1/")
CURRENT_VSCODE_VERSION=$(grep -E '^\s*vscodeVersion\s*=' "$DEFAULT_NIX" | sed -E "s/.*vscodeVersion\s*=\s*\"([^\"]+)\".*/\1/" || true)
CURRENT_LINUX_URL=$(grep -E 'url = .*linux-x64' "$DEFAULT_NIX" | sed -E "s|.*url\s*=\s*\"([^\"]+)\".*|\1|")
CURRENT_DARWIN_URL=$(grep -E 'url = .*darwin-arm64' "$DEFAULT_NIX" | sed -E "s|.*url\s*=\s*\"([^\"]+)\".*|\1|")

echo "Current version: $CURRENT_VERSION"
echo "Latest version:  $LATEST_VERSION"

# Check if update is needed
if [ "$CURRENT_VERSION" = "$LATEST_VERSION" ] \
    && [ "$CURRENT_LINUX_URL" = "$LINUX_URL" ] \
    && [ "$CURRENT_DARWIN_URL" = "$DARWIN_URL" ] \
    && [ -n "$CURRENT_VSCODE_VERSION" ]; then
    echo "✓ Windsurf is already up to date (version $CURRENT_VERSION)"
    exit 0
fi

# Convert API-provided hashes to Nix SRI format.
echo "Computing hashes for new version..."
LINUX_SHA256_SRI=$(nix hash convert --hash-algo sha256 --to sri "$LINUX_SHA256_HEX")
DARWIN_SHA256_SRI=$(nix hash convert --hash-algo sha256 --to sri "$DARWIN_SHA256_HEX")

if [ -z "$LINUX_SHA256_SRI" ] || [ -z "$DARWIN_SHA256_SRI" ]; then
    echo "Error: Failed to compute hash" >&2
    exit 1
fi

echo "New linux hash:  $LINUX_SHA256_SRI"
echo "New darwin hash: $DARWIN_SHA256_SRI"
echo "Updating to version $LATEST_VERSION..."

echo "Fetching VS Code version from archive metadata..."
LATEST_VSCODE_VERSION=$(
    curl -fsSL "$LINUX_URL" \
        | tar -xzOf - "Devin/resources/app/product.json" \
        | jq -r '.version'
)

if [ -z "$LATEST_VSCODE_VERSION" ] || [ "$LATEST_VSCODE_VERSION" = "null" ]; then
    echo "Error: Failed to read VS Code version from archive" >&2
    exit 1
fi

# Update version
sed -i "s/version = \"[^\"]*\"/version = \"$LATEST_VERSION\"/" "$DEFAULT_NIX"

# Update embedded VS Code version
if grep -q 'vscodeVersion = ' "$DEFAULT_NIX"; then
    sed -i "s/vscodeVersion = \"[^\"]*\"/vscodeVersion = \"$LATEST_VSCODE_VERSION\"/" "$DEFAULT_NIX"
else
    sed -i "/version = /a\\  vscodeVersion = \"$LATEST_VSCODE_VERSION\";" "$DEFAULT_NIX"
fi

# Update per-platform URLs (each url line contains its platform id)
sed -i "s|url = \"https://[^\"]*linux-x64[^\"]*\"|url = \"$LINUX_URL\"|" "$DEFAULT_NIX"
sed -i "s|url = \"https://[^\"]*darwin-arm64[^\"]*\"|url = \"$DARWIN_URL\"|" "$DEFAULT_NIX"

# Update the sha256 on the line following each platform's url
sed -i "/url = .*linux-x64/,+1 s|sha256 = \"sha256-[^\"]*\"|sha256 = \"$LINUX_SHA256_SRI\"|" "$DEFAULT_NIX"
sed -i "/url = .*darwin-arm64/,+1 s|sha256 = \"sha256-[^\"]*\"|sha256 = \"$DARWIN_SHA256_SRI\"|" "$DEFAULT_NIX"

echo "✓ Successfully updated to version $LATEST_VERSION"
echo "  Linux URL:  $LINUX_URL"
echo "  Darwin URL: $DARWIN_URL"
echo "  VS Code version: $LATEST_VSCODE_VERSION"
