#!/usr/bin/env bash

# Meshtastic Firmware Flash Script
# Flashes the-device or the-E32-device firmware with web client enabled
# Usage: ./flashFirmware.sh [--device <serial_port>] [--chip <esp32-s3>] [--help]

set -e

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

usage() {
    cat <<EOF
${BLUE}Meshtastic Firmware Flash Utility${NC}

${YELLOW}Usage:${NC}
  ./flashFirmware.sh [OPTIONS]

${YELLOW}Options:${NC}
  --device <port>      Serial port or device path (e.g., /dev/ttyUSB0, COM3)
                       If not provided, will auto-detect available ports
  --chip <chip>        Target chip: esp32-s3 (default: esp32-s3)
  --variant <name>     Device variant: the-device or the-E32-device
                       If not provided, will prompt to choose
  --no-verify          Skip verification after flashing
  --help              Show this help message

${YELLOW}Examples:${NC}
  ./flashFirmware.sh --variant the-device --device /dev/ttyUSB0
  ./flashFirmware.sh --variant the-E32-device
  ./flashFirmware.sh --help

${YELLOW}Requirements:${NC}
  - Python 3.9+ with pip
  - esptool (python -m pip install esptool)
  - USB connection to ESP32-S3 device

EOF
    exit 0
}

# Parse arguments
DEVICE=""
CHIP="esp32-s3"
VARIANT=""
VERIFY=true

while [[ $# -gt 0 ]]; do
    case $1 in
        --device)
            DEVICE="$2"
            shift 2
            ;;
        --chip)
            CHIP="$2"
            shift 2
            ;;
        --variant)
            VARIANT="$2"
            shift 2
            ;;
        --no-verify)
            VERIFY=false
            shift
            ;;
        --help)
            usage
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            usage
            ;;
    esac
done

# Get script directory
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1

echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Meshtastic Firmware Flash with Web Client (v2.8.2)           ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"

# Check Python and esptool
echo -e "\n${YELLOW}[1/6]${NC} Checking dependencies..."
if ! command -v python3 &> /dev/null; then
    echo -e "${RED}✗ Python 3 not found. Install Python 3.9+ and retry.${NC}"
    exit 1
fi

PYTHON_VERSION=$(python3 --version 2>&1 | awk '{print $2}')
echo -e "${GREEN}✓${NC} Python $PYTHON_VERSION found"

if ! python3 -c "import esptool" 2>/dev/null; then
    echo -e "${YELLOW}Installing esptool...${NC}"
    python3 -m pip install --upgrade esptool > /dev/null || exit 1
fi
echo -e "${GREEN}✓${NC} esptool available"

# Select variant if not provided
if [ -z "$VARIANT" ]; then
    echo -e "\n${YELLOW}[2/6]${NC} Select device variant:"
    echo "  1) the-device (Heltec V4.1 with 2.4\" display)"
    echo "  2) the-E32-device (Heltec E32 with 2.13\" e-ink display)"
    read -p "Enter choice (1 or 2): " choice
    case $choice in
        1) VARIANT="the-device" ;;
        2) VARIANT="the-E32-device" ;;
        *) 
            echo -e "${RED}Invalid choice${NC}"
            exit 1
            ;;
    esac
fi

echo -e "${GREEN}✓${NC} Using variant: $VARIANT"

# Find firmware files
echo -e "\n${YELLOW}[2/6]${NC} Locating firmware files..."
FIRMWARE_ARCHIVE=$(ls -t "$script_dir"/meshtastic-firmware-${VARIANT}-*.tar.gz 2>/dev/null | head -1)

if [ -z "$FIRMWARE_ARCHIVE" ]; then
    echo -e "${RED}✗ No firmware archive found for $VARIANT${NC}"
    echo -e "${YELLOW}Expected: $script_dir/meshtastic-firmware-${VARIANT}-*.tar.gz${NC}"
    echo -e "${YELLOW}Run buildMeshtasticFirmware.sh first to build the firmware${NC}"
    exit 1
fi

echo -e "${GREEN}✓${NC} Found firmware: $(basename "$FIRMWARE_ARCHIVE")"

# Extract firmware to temp directory
TEMP_DIR=$(mktemp -d) || exit 1
trap 'rm -rf -- "$TEMP_DIR"' EXIT

echo -e "\n${YELLOW}[3/6]${NC} Extracting firmware..."
tar -xzf "$FIRMWARE_ARCHIVE" -C "$TEMP_DIR" || exit 1
echo -e "${GREEN}✓${NC} Firmware extracted"

# Find factory binary
FACTORY_BIN=$(find "$TEMP_DIR" -name "firmware-${VARIANT}-*.factory.bin" | head -1)
OTA_BIN=$(find "$TEMP_DIR" -name "firmware-${VARIANT}-*.ota.bin" | head -1)

if [ -z "$FACTORY_BIN" ]; then
    echo -e "${RED}✗ Factory firmware binary not found in archive${NC}"
    exit 1
fi

echo -e "${GREEN}✓${NC} Factory binary: $(basename "$FACTORY_BIN")"
if [ -n "$OTA_BIN" ]; then
    echo -e "${GREEN}✓${NC} OTA binary: $(basename "$OTA_BIN")"
fi

# Detect or validate serial port
echo -e "\n${YELLOW}[4/6]${NC} Detecting device..."

if [ -z "$DEVICE" ]; then
    # Auto-detect available ports
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        PORTS=($(ls /dev/ttyUSB* /dev/ttyACM* 2>/dev/null || true))
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        PORTS=($(ls /dev/tty.* 2>/dev/null || true | grep -E "usbserial|usbmodem" || true))
    elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
        PORTS=($(ls COM* 2>/dev/null || true))
    else
        PORTS=()
    fi

    if [ ${#PORTS[@]} -eq 0 ]; then
        echo -e "${RED}✗ No USB serial ports detected${NC}"
        echo -e "${YELLOW}Connect the device and try again, or specify with: --device <port>${NC}"
        exit 1
    elif [ ${#PORTS[@]} -eq 1 ]; then
        DEVICE="${PORTS[0]}"
        echo -e "${GREEN}✓${NC} Auto-detected: $DEVICE"
    else
        echo -e "${YELLOW}Multiple ports detected:${NC}"
        for i in "${!PORTS[@]}"; do
            echo "  $((i+1))) ${PORTS[$i]}"
        done
        read -p "Select port (1-${#PORTS[@]}): " choice
        if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt ${#PORTS[@]} ]; then
            echo -e "${RED}Invalid selection${NC}"
            exit 1
        fi
        DEVICE="${PORTS[$((choice-1))]}"
    fi
fi

# Validate device exists
if [[ "$OSTYPE" != "msys" && "$OSTYPE" != "cygwin" ]]; then
    if [ ! -e "$DEVICE" ]; then
        echo -e "${RED}✗ Device not found: $DEVICE${NC}"
        exit 1
    fi
fi

echo -e "${GREEN}✓${NC} Using port: $DEVICE"

# Flash firmware
echo -e "\n${YELLOW}[5/6]${NC} Flashing firmware..."
echo -e "${YELLOW}Do NOT disconnect the device!${NC}\n"

esptool_cmd="python3 -m esptool --chip $CHIP --port $DEVICE --baud 921600 --before=default_reset --after=hard_reset write_flash -z --flash_mode dio --flash_freq 80m --flash_size keep"

# Default flash addresses for ESP32-S3
if [ "$CHIP" = "esp32-s3" ]; then
    esptool_cmd="$esptool_cmd \
        0x0 ${FACTORY_BIN}"
else
    echo -e "${RED}✗ Unsupported chip: $CHIP${NC}"
    exit 1
fi

if ! eval "$esptool_cmd"; then
    echo -e "${RED}✗ Flashing failed${NC}"
    echo -e "${YELLOW}Troubleshooting:${NC}"
    echo "  1. Check USB cable connection"
    echo "  2. Try a different USB port"
    echo "  3. Install CP210x drivers if on Windows"
    echo "  4. Reset device manually (press and hold RESET, then press BOOT)"
    exit 1
fi

echo -e "\n${GREEN}✓${NC} Firmware flashing completed successfully!"

# Verify web client is accessible
if [ "$VERIFY" = true ]; then
    echo -e "\n${YELLOW}[6/6]${NC} Verifying web client..."
    sleep 3  # Give device time to boot
    
    echo -e "${YELLOW}The device should appear as a WiFi access point within 30 seconds.${NC}"
    echo -e "${YELLOW}Connect to 'meshtastic' and open http://meshtastic.local in your browser.${NC}"
    echo -e "${YELLOW}Or try: http://192.168.42.1${NC}"
fi

echo -e "\n${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   ${GREEN}✓ Firmware flashing complete!${BLUE}                           ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
echo -e "\n${YELLOW}Next steps:${NC}"
echo "  1. Device will reboot automatically"
echo "  2. Watch for 'meshtastic' WiFi network (appears within 30 seconds)"
echo "  3. Connect to the network"
echo "  4. Open web client: http://meshtastic.local or http://192.168.42.1"
echo "  5. Configure radio settings in web interface"
echo ""
