# Flashing Meshtastic Firmware with Web Client

This guide explains how to flash the Meshtastic firmware with the web client enabled to your ESP32-S3 device.

## Overview

The firmware includes:
- **Web Client v2.8.2** - Full web-based interface for configuration
- **Radio Configuration** - Regional presets for 433 MHz (100 mW) and 868 MHz (100 mW)
- **Device Variants**:
  - **the-device**: Heltec V4.1 with 2.4" color display
  - **the-E32-device**: Heltec E32 with 2.13" e-ink display

## Requirements

### Hardware
- ESP32-S3 device (Heltec V4.1 or E32)
- USB-C cable (data cable, not power-only)
- Computer running Linux, macOS, or Windows

### Software
- Python 3.9 or later
- `esptool` (installed automatically if missing)

## Installation Methods

### Method 1: Using the Flash Script (Recommended)

```bash
cd ~/the-device/build
bash flashFirmware.sh
```

The script will:
1. ✓ Check dependencies
2. ✓ Auto-detect available USB devices
3. ✓ Prompt you to select the device variant
4. ✓ Flash the firmware automatically
5. ✓ Guide you to access the web client

**Advanced options:**
```bash
# Flash to specific device
./flashFirmware.sh --variant the-device --device /dev/ttyUSB0

# Flash without verification step
./flashFirmware.sh --variant the-E32-device --no-verify

# Show all options
./flashFirmware.sh --help
```

### Method 2: Manual Flashing with esptool

If you prefer manual control:

```bash
# Install esptool
python3 -m pip install esptool

# Extract firmware
tar -xzf meshtastic-firmware-the-device-*.tar.gz

# Flash firmware
python3 -m esptool \
  --chip esp32-s3 \
  --port /dev/ttyUSB0 \
  --baud 921600 \
  --before=default_reset \
  --after=hard_reset \
  write_flash -z \
  --flash_mode dio \
  --flash_freq 80m \
  --flash_size keep \
  0x0 release/firmware-the-device-*.factory.bin
```

Replace `/dev/ttyUSB0` with:
- Linux: `/dev/ttyUSB0`, `/dev/ttyACM0`, etc.
- macOS: `/dev/tty.usbserial-*` or `/dev/tty.usbmodem*`
- Windows: `COM3`, `COM4`, etc.

## Troubleshooting

### "No USB serial ports detected"

**Solution:**
1. Check USB cable is properly connected (use data cable, not power-only)
2. Try a different USB port on your computer
3. Install CH340 or CP210x drivers:
   - **Windows**: Download from Silicon Labs or WCH
   - **macOS**: `brew install ch340g-ch34x-vcp` or use Silicon Labs driver
   - **Linux**: Usually detected automatically

### "Flashing failed" or "esptool timeout"

**Solution:**
1. Manually reset the device:
   - Hold the **BOOT** button
   - Press **RESET** while holding BOOT
   - Release BOOT
   - Run the flash command again

2. Try lower baud rate:
   ```bash
   ./flashFirmware.sh --device /dev/ttyUSB0
   # Edit the script and change 921600 to 115200
   ```

3. Check device is in bootloader mode:
   - Device should not show any LED activity
   - Try the BOOT+RESET sequence again

### "Web client not loading" (after flashing)

**Solution:**
1. Device takes 30-60 seconds to boot and start WiFi
2. Look for 'meshtastic' WiFi network
3. Connect to it, then open:
   - `http://meshtastic.local` (preferred)
   - `http://192.168.42.1` (fallback)
4. If still not working:
   - Check in Meshtastic Android/iOS app if device is connected
   - Reboot device (power off 10 seconds, then back on)

## After Flashing

### First Boot
1. Device will reboot automatically
2. Wait 30-60 seconds for WiFi to start
3. Connect to 'meshtastic' WiFi network
4. Open web client in browser

### Web Client Access
- **Primary**: http://meshtastic.local
- **Fallback**: http://192.168.42.1
- **Username**: admin (if authentication enabled)
- **Password**: Check device or Meshtastic app

### Configuration
1. Go to Settings → Radio
2. Select region: Ukraine (433 MHz) or Europe (868 MHz)
3. Set TX power and other parameters
4. Save configuration
5. Reboot device

## Web Client Features

The web interface provides:
- **Device Info**: Firmware version, hardware details
- **Radio Settings**: Frequency, TX power, modem presets
- **Network**: WiFi and mesh network status
- **Messages**: View mesh messages
- **Maps**: Track devices on map (if enabled)
- **Admin**: Device management and updates

## Building Custom Firmware

If you need to modify the firmware:

```bash
cd ~/the-device
bash build/buildMeshtasticFirmware.sh
```

This will:
1. Clone Meshtastic firmware v2.7.26
2. Apply regional radio settings
3. Download and include web client v2.8.2
4. Build both device variants
5. Create release archives in `build/`

## Firmware Files in Release Archive

The `.tar.gz` contains:

```
release/
├── firmware-{device}-*.factory.bin       # First-time flash (full chip)
├── firmware-{device}-*.ota.bin           # Over-the-air update
├── mt-esp32s3-ota.bin                   # Bootloader (for recovery)
└── [assets]                             # Additional files if any
```

## Reverting to Standard Firmware

If you need to go back to unmodified Meshtastic:

```bash
# Download official firmware from https://meshtastic.org/docs/developers/protobufs/
# Then flash using esptool with the official binary

python3 -m esptool --chip esp32-s3 --port /dev/ttyUSB0 \
  write_flash 0x0 official-firmware.bin
```

## Support

- **Meshtastic Docs**: https://meshtastic.org
- **Issue Tracker**: https://github.com/meshtastic/firmware/issues
- **Device Docs**: https://meshtastic.org/docs/hardware/

---

**Version**: 2.7.26.54e0d8d  
**Web Client**: v2.8.2  
**Last Updated**: 2026-12-20
