#!/usr/bin/env bash

# current release-v2.8.3.65961e2 has blutooth issues, so let's build 2.8.1

# Release configuration - Edit this to select which firmware version to build
FIRMWARE_RELEASE="${FIRMWARE_RELEASE:-v2.8.1.8e6a88d}"

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
cd "$script_dir" || exit 1

packages=(
    cppcheck libbluetooth-dev libsdbus-c++-dev libgpiod-dev libyaml-cpp-dev
    libjsoncpp-dev lsb-release make build-essential libssl-dev zlib1g-dev
    libbz2-dev libreadline-dev libsqlite3-dev curl git libncursesw5-dev wget
    xz-utils tk-dev libxml2-dev libxmlsec1-dev libffi-dev liblzma-dev libzstd-dev
)
missing_packages=()

if ! command -v dpkg-query >/dev/null 2>&1; then
    echo "dpkg-query is required to check installed packages." >&2
    exit 1
fi

for package in "${packages[@]}"; do
    if [ "$(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null)" != "installed" ]; then
        missing_packages+=("$package")
    fi
done

if [ "${#missing_packages[@]}" -gt 0 ]; then
    sudo -A apt-get update --fix-missing || exit 1
    sudo -A apt-get install -y "${missing_packages[@]}" || exit 1
fi

fileName="$FIRMWARE_RELEASE"
firmware_dir="firmware-$fileName"

# Remove old firmware directory to force fresh clone
if [ -e "$firmware_dir" ] || [ -L "$firmware_dir" ]; then
    echo "Removing old firmware directory: $firmware_dir"
    rm -rf "$firmware_dir" || exit 1
fi

if [ ! -e "$firmware_dir" ] && [ ! -L "$firmware_dir" ]; then
    git clone --branch "$fileName" --single-branch \
        https://github.com/meshtastic/firmware.git "$firmware_dir" || exit 1
fi

if [ ! -e "$firmware_dir/.git" ]; then
    echo "Expected a firmware Git checkout at $firmware_dir." >&2
    exit 1
fi
firmware_head=$(git -C "$firmware_dir" rev-parse --verify HEAD) || exit 1
firmware_tag=$(git -C "$firmware_dir" rev-parse --verify "refs/tags/$fileName^{commit}") || exit 1
if [ "$firmware_head" != "$firmware_tag" ]; then
    echo "Firmware checkout is not at tag $fileName." >&2
    exit 1
fi

for variant in the-device the-E32-device; do
    if [ ! -d "../meshtastic/$variant" ]; then
        echo "Missing source variant: ../meshtastic/$variant" >&2
        exit 1
    fi
    if [ -e "$firmware_dir/variants/esp32s3/$variant" ] || [ -L "$firmware_dir/variants/esp32s3/$variant" ]; then
        rm -rf -- "$firmware_dir/variants/esp32s3/$variant" || exit 1
    fi
    mkdir -p "$firmware_dir/variants/esp32s3/$variant" || exit 1
    cp -r "../meshtastic/$variant/." "$firmware_dir/variants/esp32s3/$variant/" || exit 1
done

export PYENV_ROOT="${PYENV_ROOT:-$HOME/.pyenv}"

if [ ! -x "$PYENV_ROOT/bin/pyenv" ]; then
    if [ -e "$PYENV_ROOT" ]; then
        echo "Cannot install pyenv: $PYENV_ROOT already exists but has no executable pyenv." >&2
        exit 1
    fi
    git clone https://github.com/pyenv/pyenv.git "$PYENV_ROOT" || exit 1
fi

pyenv_init=$("$PYENV_ROOT/bin/pyenv" init - bash) || exit 1
eval "$pyenv_init" || exit 1
pyenv install --skip-existing 3.10.14 || exit 1
pyenv shell 3.10.14 || exit 1



if [ ! -e "$HOME/.venv" ] && [ ! -L "$HOME/.venv" ]; then
    python -m venv "$HOME/.venv" || exit 1
fi

if [ ! -f "$HOME/.venv/bin/activate" ]; then
    echo "Cannot activate virtual environment: $HOME/.venv/bin/activate is missing." >&2
    exit 1
fi
if ! "$HOME/.venv/bin/python" -c 'import sys; sys.exit(sys.version_info[:3] != (3, 10, 14))'; then
    echo "The existing virtual environment must use Python 3.10.14; replace it before continuing." >&2
    exit 1
fi
. "$HOME/.venv/bin/activate" || exit 1

cd "$firmware_dir" || exit 1

# Workaround for SCons/Fortran issue - disable unused Fortran compiler detection
export SCONS_SKIP_TOOLS="gfortran,g77,ifort,f90,f95"
export SKIP_SUBMODULES="1"

replace() {
    python - "$1" "$2" "$3" <<'PY'
import os
from pathlib import Path
import sys

path = Path(sys.argv[1])
old, new = map(os.fsencode, sys.argv[2:4])
if not old or old == new:
    sys.exit("Replacement strings must be different and the original must not be empty.")

contents = path.read_bytes()
new_count = contents.count(new)
old_count = contents.replace(new, b"").count(old)
if old_count == 0 and new_count == 1:
    print(f"Already updated: {path}")
elif old_count != 1 or new_count != 0:
    sys.exit(f"Expected one original or updated match in {path}; found {old_count} original and {new_count} updated.")
else:
    path.write_bytes(contents.replace(old, new, 1))
    print(f"Updated: {path}")
PY
}
replace 'src/mesh/RadioInterface.cpp' \
    'RDEF(UA_433, 433.0f, 434.7f, 10, 10' \
    'RDEF(UA_433, 433.0f, 434.7f, 100, 22' || exit 1

git submodule update --init --recursive || exit 1

# AGGRESSIVE CLEANUP - Remove all PlatformIO caches and environments
# This forces a complete rebuild of all tools
echo "Performing aggressive cleanup..."
rm -rf ~/.platformio || true
rm -rf ~/.pio-build-venv || true
rm -rf ~/.pio-build-core || true

# Wait a moment for filesystem sync
sleep 2

python -m pip install --upgrade pip setuptools wheel || exit 1

# Install requirements if the file exists
if [ -f ".github/actions/setup-base/requirements.txt" ]; then
    python -m pip install -r .github/actions/setup-base/requirements.txt || exit 1
fi

# Now PlatformIO will be freshly installed and will download fresh tool-scons
echo "Installing fresh PlatformIO..."
python -m pip install --upgrade platformio || exit 1

# Wait for PlatformIO to initialize
sleep 3

# After first pio run, patch the dependencies.py files
echo "First PlatformIO initialization (this downloads toolchains)..."
pio --version || true

# Now patch all dependencies.py files for SCons 4.11.1
echo "Fixing SCons version requirement in PlatformIO dependencies..."
find ~/.platformio -name "dependencies.py" -type f 2>/dev/null | while read -r deps_file; do
    echo "Patching: $deps_file"
    sed -i 's/"tool-scons": "~4\.8\.[0-9]*"/"tool-scons": "~4.11.1"/g' "$deps_file" || true
    # Also try the exact format without ~
    sed -i 's/"tool-scons": "4\.8\.[0-9]*"/"tool-scons": "4.11.1"/g' "$deps_file" || true
done

# Clear the cache again so PlatformIO re-reads the patched dependencies
echo "Clearing PlatformIO cache after patching..."
rm -rf ~/.platformio/penv || true
rm -rf ~/.platformio/.cache || true

# Additional fix: If dependencies.py still not patched, manually fix scons.py
echo "Verifying SCons installation..."
SCONS_PATH=$(find ~/.platformio -name "scons.py" -type f | head -1 | xargs dirname 2>/dev/null || echo "")
if [ -n "$SCONS_PATH" ]; then
    echo "Found SCons at: $SCONS_PATH"
    # Check if FortranCommon issue exists
    if ! python -c "from SCons.Tool import FortranCommon" 2>/dev/null; then
        echo "Warning: FortranCommon not found, SCons may need updating"
        # Try to reinstall the specific scons version
        python -m pip install --upgrade --force-reinstall 'scons>=4.11.0' || true
    fi
fi

pio pkg install -e the-device || exit 1
pio pkg install -e the-E32-device || exit 1

rm -rf -- release || exit 1
mkdir -p release || exit 1
build_output_dir=$(mktemp -d ../.meshtastic-firmware-build.XXXXXX) || exit 1
trap 'rm -rf -- "$build_output_dir"' EXIT
mkdir -p "$build_output_dir/the-device/release" "$build_output_dir/the-E32-device/release" || exit 1

./bin/build-esp32.sh the-device || exit 1
if ! compgen -G 'release/firmware-the-device-*.factory.bin' >/dev/null; then
    echo "The build did not produce the-device factory firmware." >&2
    exit 1
fi

cp -a release/. "$build_output_dir/the-device/release/" || exit 1

./bin/build-esp32.sh the-E32-device || exit 1
if ! compgen -G 'release/firmware-the-E32-device-*.factory.bin' >/dev/null; then
    echo "The build did not produce the-E32-device factory firmware." >&2
    exit 1
fi

cp -a release/. "$build_output_dir/the-E32-device/release/" || exit 1

if [ ! -s release/mt-esp32s3-ota.bin ]; then
    ota_tmp=$(mktemp release/.mt-esp32s3-ota.XXXXXX) || exit 1
    if ! wget -O "$ota_tmp" https://github.com/meshtastic/esp32-unified-ota/releases/download/v1.0.1/mt-esp32s3-ota.bin; then
        rm -f "$ota_tmp"
        exit 1
    fi
    if [ ! -s "$ota_tmp" ]; then
        echo "Downloaded OTA firmware is empty." >&2
        rm -f "$ota_tmp"
        exit 1
    fi
    if ! mv "$ota_tmp" release/mt-esp32s3-ota.bin; then
        rm -f "$ota_tmp"
        exit 1
    fi
fi

cp -a release/mt-esp32s3-ota.bin "$build_output_dir/the-device/release/" || exit 1
cp -a release/mt-esp32s3-ota.bin "$build_output_dir/the-E32-device/release/" || exit 1

tar -czf "$script_dir/meshtastic-firmware-the-device-${fileName#v}.tar.gz" \
    -C "$build_output_dir/the-device" release || exit 1
tar -czf "$script_dir/meshtastic-firmware-the-E32-device-${fileName#v}.tar.gz" \
    -C "$build_output_dir/the-E32-device" release || exit 1


# rm -rf ~/.venv
# rm -rf ~/.platformio/penv ~/.platformio/.cache
# cd ~/the-device
# git pull
# bash build/buildMeshtasticFirmware.sh