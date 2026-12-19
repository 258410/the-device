#!/usr/bin/env bash

# Release helper script for T-Dev Meshtastic firmware
# Usage: ./release.sh v2.8.1
# This script creates a git tag and builds firmware for release

set -e

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel) || exit 1

# Validate arguments
if [ $# -eq 0 ]; then
    echo "Usage: $0 <version>" >&2
    echo "Example: $0 v2.8.1" >&2
    exit 1
fi

VERSION="$1"
FIRMWARE_VERSION="${VERSION#v}"  # Remove leading 'v' if present

# Validate version format (should be v2.8.1 or similar)
if ! [[ "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+ ]]; then
    echo "Error: Invalid version format. Expected: v2.8.1, got: $VERSION" >&2
    exit 1
fi

echo "════════════════════════════════════════════════"
echo "T-Dev Meshtastic Firmware Release"
echo "════════════════════════════════════════════════"
echo "Version: $VERSION"
echo "Repository: $repo_root"
echo ""

# Check if on main branch
current_branch=$(git -C "$repo_root" rev-parse --abbrev-ref HEAD)
if [ "$current_branch" != "main" ]; then
    echo "Error: Must be on 'main' branch to create a release. Currently on: $current_branch" >&2
    exit 1
fi

# Check if tag already exists
if git -C "$repo_root" rev-parse "$VERSION" >/dev/null 2>&1; then
    echo "Error: Tag $VERSION already exists." >&2
    exit 1
fi

# Check if working directory is clean
if ! git -C "$repo_root" diff-index --quiet HEAD --; then
    echo "Error: Working directory has uncommitted changes. Commit or stash before releasing." >&2
    exit 1
fi

# Confirm release
echo "This will:"
echo "  1. Create git tag: $VERSION"
echo "  2. Push tag to origin"
echo "  3. Build firmware for both device variants"
echo "  4. Create release artifacts"
echo ""
read -p "Continue? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    exit 1
fi

echo ""
echo "════════════════════════════════════════════════"
echo "Step 1: Creating git tag"
echo "════════════════════════════════════════════════"
git -C "$repo_root" tag -a "$VERSION" -m "Release $VERSION - T-Dev Meshtastic Firmware" || exit 1
echo "✓ Tag created: $VERSION"

echo ""
echo "════════════════════════════════════════════════"
echo "Step 2: Pushing tag to origin"
echo "════════════════════════════════════════════════"
git -C "$repo_root" push origin "$VERSION" || exit 1
echo "✓ Tag pushed to origin"

echo ""
echo "════════════════════════════════════════════════"
echo "Step 3: Building firmware"
echo "════════════════════════════════════════════════"
cd "$script_dir"
bash buildMeshtasticFirmware.sh || exit 1

echo ""
echo "════════════════════════════════════════════════"
echo "Step 4: Verifying release artifacts"
echo "════════════════════════════════════════════════"

artifacts_dir="$script_dir"
device_artifact="$artifacts_dir/meshtastic-firmware-the-device-${FIRMWARE_VERSION}.tar.gz"
e32_artifact="$artifacts_dir/meshtastic-firmware-the-E32-device-${FIRMWARE_VERSION}.tar.gz"

if [ ! -f "$device_artifact" ]; then
    echo "Error: Device artifact not found: $device_artifact" >&2
    exit 1
fi

if [ ! -f "$e32_artifact" ]; then
    echo "Error: E32 device artifact not found: $e32_artifact" >&2
    exit 1
fi

device_size=$(du -h "$device_artifact" | cut -f1)
e32_size=$(du -h "$e32_artifact" | cut -f1)

echo "✓ Device artifact: $device_artifact ($device_size)"
echo "✓ E32 device artifact: $e32_artifact ($e32_size)"

echo ""
echo "════════════════════════════════════════════════"
echo "✅ Release $VERSION Complete!"
echo "════════════════════════════════════════════════"
echo ""
echo "Next steps:"
echo "  1. Go to: https://github.com/258410/the-device/releases"
echo "  2. Click 'Draft a new release'"
echo "  3. Select tag: $VERSION"
echo "  4. Add description and upload artifacts:"
echo "     - $device_artifact"
echo "     - $e32_artifact"
echo ""
echo "Release artifacts:"
ls -lh "$artifacts_dir"/meshtastic-firmware-*.tar.gz 2>/dev/null | tail -2 || true
