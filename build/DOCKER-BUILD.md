# Docker Build for T-Dev Meshtastic Firmware

## Why Docker?

The SCons/pioarduino platform version mismatch is difficult to resolve on the host system. Docker provides a clean, isolated environment with the exact toolchain versions needed to build successfully.

## Prerequisites

- Docker installed on your machine ([install Docker](https://docs.docker.com/get-docker/))
- 4GB+ disk space for toolchains
- 20-30 minutes for first build (faster on subsequent builds due to caching)

## Quick Start

```bash
cd build/

# Build with default firmware (v2.8.0.47db0e3)
bash docker-build.sh

# Or specify a different firmware version
bash docker-build.sh v2.8.1.8e6a88d
```

## What It Does

1. **Builds Docker image** with pre-installed tools and compatible SCons version
2. **Mounts your repository** inside the container
3. **Runs the build script** with guaranteed compatible environment
4. **Outputs firmware artifacts** to `build/meshtastic-firmware-*.tar.gz`

## Troubleshooting

### "Docker command not found"
Install Docker first: https://docs.docker.com/get-docker/

### Build is slow on first run
This is normal! The Docker image downloads ~4GB of ESP-IDF toolchains on first build. Subsequent builds are much faster because Docker caches the layers.

### Need to rebuild Docker image
```bash
docker build --no-cache -t meshtastic-build:latest build/
bash docker-build.sh v2.8.0.47db0e3
```

### Inspect container environment
```bash
docker run -it --rm -v $(pwd):/build meshtastic-build:latest bash
# Now you're inside the container, can inspect tools, run commands manually
```

## Alternative: Native Build (Raspberry Pi)

If you want to build on the Raspberry Pi without Docker:

```bash
cd ~/the-device
bash build/buildMeshtasticFirmware.sh
```

The script attempts to fix the SCons version mismatch automatically, but Docker is more reliable.
