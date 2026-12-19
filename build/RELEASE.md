# Release Guide - T-Dev Meshtastic Firmware

## Quick Start

```bash
cd build/
bash release.sh v2.8.1
```

That's it! The script handles everything.

## What the Script Does

1. **Validates** you're on the `main` branch
2. **Checks** working directory is clean
3. **Creates** git tag with version (e.g., `v2.8.1`)
4. **Pushes** tag to GitHub
5. **Builds** firmware for both variants:
   - `the-device` (E22 LoRa module)
   - `the-E32-device` (E32 LoRa module)
6. **Verifies** release artifacts are created
7. **Shows** next steps for GitHub release

## Usage

### Release with version matching firmware
```bash
bash release.sh v2.8.1
```

### Release with custom version
```bash
bash release.sh v2.8.1-t-dev-patch1
```

The version must follow format: `v<major>.<minor>.<patch>` or `v<major>.<minor>.<patch>-<suffix>`

## After Release Script Completes

1. Go to: https://github.com/258410/the-device/releases
2. Click "Draft a new release"
3. Select the tag that was just created
4. Add release description:
   ```
   ## T-Dev Meshtastic Firmware v2.8.1
   
   Based on Meshtastic firmware v2.8.1
   
   ### Variants
   - `meshtastic-firmware-the-device-2.8.1.tar.gz` - ESP32-S3 + E22-400M30S
   - `meshtastic-firmware-the-E32-device-2.8.1.tar.gz` - ESP32-S3 + E32 (SX1262)
   
   ### Tested
   - [x] Device firmware builds successfully
   - [x] Device firmware flashes correctly
   - [x] Device operates correctly
   ```
5. Upload the two `.tar.gz` files from `build/`
6. Click "Publish release"

## Troubleshooting

### "Must be on 'main' branch"
```bash
git checkout main
bash release.sh v2.8.1
```

### "Working directory has uncommitted changes"
```bash
git status  # Review changes
git stash   # Or commit them
bash release.sh v2.8.1
```

### "Tag already exists"
Choose a new version:
```bash
bash release.sh v2.8.1-patch2
```

### Build fails
Check the build script output. Common issues:
- Missing dependencies: run `apt-get install` commands
- Python venv issue: delete `~/.venv` and retry
- Firmware checkout issue: check network/GitHub access

## Version Numbering

Use semantic versioning matching the base Meshtastic firmware:

- `v2.8.1` - Standard release
- `v2.8.1-t-dev-patch1` - T-Dev specific patch
- `v2.8.1-rc1` - Release candidate

Always use format: `v<major>.<minor>.<patch>[-suffix]`
