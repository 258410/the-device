#!/bin/bash
# Build Meshtastic firmware inside Docker container
# Usage: ./docker-build.sh [v2.8.0.47db0e3]

set -e

FIRMWARE_RELEASE="${1:-v2.8.0.47db0e3}"
IMAGE_NAME="meshtastic-build:latest"
CONTAINER_NAME="meshtastic-build-$(date +%s)"

echo "=================================================="
echo "Meshtastic Firmware Docker Build"
echo "=================================================="
echo "Release: $FIRMWARE_RELEASE"
echo "Image: $IMAGE_NAME"
echo ""

# Check if Docker is available
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed or not in PATH" >&2
    exit 1
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel) || exit 1

echo "Building Docker image..."
docker build -t "$IMAGE_NAME" "$script_dir" || exit 1

echo ""
echo "Running build inside container..."
echo "This may take 20-30 minutes on first run..."
echo ""

# Run the build inside Docker
docker run --rm \
    --name "$CONTAINER_NAME" \
    -v "$repo_root:/build" \
    -e FIRMWARE_RELEASE="$FIRMWARE_RELEASE" \
    "$IMAGE_NAME" -c '
    
set -e

cd /build/build

echo "Current directory: $(pwd)"
echo "Firmware release: $FIRMWARE_RELEASE"

# Run the actual build script but skip system package checks
# (they are already installed in the Docker image)
bash buildMeshtasticFirmware.sh
' || exit 1

echo ""
echo "=================================================="
echo "✅ Build completed successfully!"
echo "=================================================="
echo ""
echo "Artifacts:"
ls -lh "$script_dir"/meshtastic-firmware-*.tar.gz 2>/dev/null | tail -2 || true
