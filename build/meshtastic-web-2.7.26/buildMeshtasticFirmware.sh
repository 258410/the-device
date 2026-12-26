#!/usr/bin/env bash

FIRMWARE_RELEASE="${FIRMWARE_RELEASE:-v2.7.26.54e0d8d}"

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
cd "$script_dir" || exit 1

# Setup logging
LOG_FILE="$script_dir/buildMeshtasticFirmware-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$LOG_FILE")
exec 2>&1
echo "Build started at $(date)"
echo "Log file: $LOG_FILE"
echo "================================"

packages=(
    cppcheck libbluetooth-dev libgpiod-dev libyaml-cpp-dev lsb-release
)
missing_packages=()

# Skip package checks if running in Docker (dpkg-query won't be needed)
if ! command -v dpkg-query >/dev/null 2>&1; then
    echo "dpkg-query is required to check installed packages." >&2
    exit 1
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
    if [ ! -d "$variant" ]; then
        echo "Missing source variant: $script_dir/$variant" >&2
        exit 1
    fi
    if [ -e "$firmware_dir/variants/esp32s3/$variant" ] || [ -L "$firmware_dir/variants/esp32s3/$variant" ]; then
        rm -rf -- "$firmware_dir/variants/esp32s3/$variant" || exit 1
    fi
    mkdir -p "$firmware_dir/variants/esp32s3/$variant" || exit 1
    cp -r "$variant/." "$firmware_dir/variants/esp32s3/$variant/" || exit 1
done

export PYENV_ROOT="${PYENV_ROOT:-$HOME/.pyenv}"

if [ ! -x "$PYENV_ROOT/bin/pyenv" ]; then
    if [ -e "$PYENV_ROOT" ]; then
        echo "Cannot install pyenv: $PYENV_ROOT already exists but has no executable pyenv." >&2
        exit 1
    fi
    git clone https://github.com/pyenv/pyenv.git "$PYENV_ROOT" || exit 1
fi

export PATH="$PYENV_ROOT/bin:$PATH"
pyenv_init=$("$PYENV_ROOT/bin/pyenv" init - bash) || exit 1
eval "$pyenv_init" || exit 1
pyenv install --skip-existing 3.11 || exit 1
pyenv shell 3.11 || exit 1



if [ ! -e "$HOME/.venv" ] && [ ! -L "$HOME/.venv" ]; then
    python -m venv "$HOME/.venv" || exit 1
fi

if [ ! -f "$HOME/.venv/bin/activate" ]; then
    echo "Cannot activate virtual environment: $HOME/.venv/bin/activate is missing." >&2
    exit 1
fi
if ! "$HOME/.venv/bin/python" -c 'import sys; sys.exit(sys.version_info[:2] != (3, 11))'; then
    echo "The existing virtual environment must use Python 3.11; replace it before continuing." >&2
    exit 1
fi
. "$HOME/.venv/bin/activate" || exit 1

cd "$firmware_dir" || exit 1

# Install PlatformIO with no build isolation
python -m pip install --upgrade pip setuptools || exit 1
pip install -U --no-build-isolation --no-cache-dir "setuptools<72" || exit 1
pip install -U platformio adafruit-nrfutil --no-build-isolation || exit 1
pip install -U poetry --no-build-isolation || exit 1
pip install -U meshtastic --pre --no-build-isolation || exit 1

# Upgrade PlatformIO
pio upgrade || exit 1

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
# replace 'src/mesh/RadioInterface.cpp' \
#     'RDEF(UA_433, 433.0f, 434.7f, 10, 10' \
#     'RDEF(UA_433, 433.0f, 434.7f, 100, 22' || exit 1
replace 'src/mesh/RadioInterface.cpp' \
    'RDEF(UA_433, 433.0f, 434.7f, 10, 0, 10' \
    'RDEF(UA_433, 433.0f, 434.7f, 100, 0, 22' || exit 1
replace 'src/mesh/RadioInterface.cpp' \
    'RDEF(UA_868, 868.0f, 868.6f, 1, 0, 14' \
    'RDEF(UA_868, 868.0f, 868.6f, 100, 0, 22' || exit 1

# The web server route "/*" matches a single path segment, so files in subfolders
# (translations, device images) return 404. Send unmatched paths to the static handler too.
replace 'src/mesh/http/ContentHandler.cpp' \
    '    insecureServer->registerNode(nodeRoot); // This has to be last' \
    '    insecureServer->registerNode(nodeRoot); // This has to be last
    secureServer->setDefaultNode(nodeRoot);
    insecureServer->setDefaultNode(nodeRoot);' || exit 1
# The default node has no path parameter, so take the path from the URL.
replace 'src/mesh/http/ContentHandler.cpp' \
    '    if (params->getPathParameter(0, parameter1)) {' \
    '    const std::string url = req->getRequestString();
    parameter1 = urlDecode(url.substr(0, url.find('\''?'\'')).erase(0, 1));
    if (req->getMethod() == "GET" && parameter1.find("..") == std::string::npos) {' || exit 1
replace 'src/mesh/http/ContentHandler.cpp' \
    '        LOG_ERROR("This should not have happened");
        res->println("ERROR: This should not have happened");' \
    '        res->setStatusCode(404);
        res->println("404 Not Found");' || exit 1



git submodule update --init --recursive || exit 1

python -m pip install --upgrade pip setuptools wheel || exit 1

pio pkg install -e the-device || exit 1
pio pkg install -e the-E32-device || exit 1

rm -rf -- release || exit 1
mkdir -p release || exit 1
build_output_dir=$(mktemp -d ../.meshtastic-firmware-build.XXXXXX) || exit 1
trap 'rm -rf -- "$build_output_dir"' EXIT
mkdir -p "$build_output_dir/the-device/release" "$build_output_dir/the-E32-device/release" || exit 1

if [ ! -f build.tar ]; then
    echo "Downloading web UI v2.8.3..."
    wget -O build.tar "https://github.com/meshtastic/web/releases/download/v2.8.3/build.tar" || exit 1
    if [ ! -s build.tar ]; then
        echo "Downloaded web UI is empty." >&2
        rm -f build.tar
        exit 1
    fi
    echo "Extracting web UI to data/static..."
    tar -xf build.tar -C data/static || exit 1
    rm -f build.tar
fi

# PlatformIO's mklittlefs rejects file names over 32 characters, which web UI v2.8.2 exceeds.
# Rebuild the same version with the firmware's limit of 64.
mklittlefs_src="$build_output_dir/mklittlefs"
git clone https://github.com/earlephilhower/mklittlefs.git "$mklittlefs_src" || exit 1
git -C "$mklittlefs_src" checkout -q 943d2f76736eef6630edd4933e42c3016194770b || exit 1
git -C "$mklittlefs_src" submodule update --init || exit 1
# main.cpp redefines the limit, which would disagree with the one lfs.c is built with.
sed -i '/^#define LFS_NAME_MAX 32$/d' "$mklittlefs_src/main.cpp" || exit 1
make -C "$mklittlefs_src" CPPFLAGS='-ULFS_NAME_MAX -DLFS_NAME_MAX=64' || exit 1

mklittlefs_replaced=0
for package_dir in "${PLATFORMIO_CORE_DIR:-$HOME/.platformio}"/packages/tool-mklittlefs*; do
    if grep -q '"version": *"1\.203\.210628"' "$package_dir/package.json" 2>/dev/null; then
        cp "$mklittlefs_src/mklittlefs" "$package_dir/mklittlefs" || exit 1
        mklittlefs_replaced=1
    fi
done
if [ "$mklittlefs_replaced" != 1 ]; then
    echo "PlatformIO package tool-mklittlefs 1.203.210628 was not found." >&2
    exit 1
fi

# mklittlefs exits successfully even when it cannot add a file, so check its output.
build_variant() {
    local build_log="$build_output_dir/$1.log"
    ./bin/build-esp32.sh "$1" 2>&1 | tee "$build_log"
    [ "${PIPESTATUS[0]}" -eq 0 ] || exit 1
    if grep -q 'error adding file' "$build_log"; then
        echo "The $1 filesystem image is missing files." >&2
        exit 1
    fi
}

build_variant the-device
if ! compgen -G 'release/firmware-the-device-*.factory.bin' >/dev/null; then
    echo "The build did not produce the-device factory firmware." >&2
    exit 1
fi

cp -a release/. "$build_output_dir/the-device/release/" || exit 1

build_variant the-E32-device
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

echo ""
echo "✓ Firmware build complete!"
echo "Release archives:"
echo "  - meshtastic-firmware-the-device-${fileName#v}.tar.gz"
echo "  - meshtastic-firmware-the-E32-device-${fileName#v}.tar.gz"
echo ""
echo "Build finished at $(date)"
echo "Log file: $LOG_FILE"



# git fetch origin
# git branch -u origin/build-stable-meshtastic-firmware
# cd ~/the-device && git fetch origin && git checkout build-stable-meshtastic-firmware && git pull
# git branch -u origin/build-stable-meshtastic-firmware
# rm -rf ~/.platformio
# rm -rf ~/.pio-build-*
# rm -rf ~/.venv
# rm -rf ~/the-device/build/meshtastic-web-2.7.26/firmware-*
# cd ~/the-device
# git pull
# bash build/meshtastic-web-2.7.26/buildMeshtasticFirmware.sh
