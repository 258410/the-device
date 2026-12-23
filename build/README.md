# Quick Start: Flash Meshtastic with Web Client

> **Outdated:** release archives now contain only `release/` with the firmware binaries. `flashFirmware.sh` and `FLASHING.md` are no longer included, so the flashing steps below do not work.

## 🚀 TL;DR - Flash in 3 Steps

### Step 1: Extract Archive
```bash
tar -xzf meshtastic-firmware-the-device-*.tar.gz
cd meshtastic-firmware-the-device-*/
```

### Step 2: Connect Device
- Plug ESP32-S3 device into USB port
- Device will appear in script auto-detection

### Step 3: Run Flash Script
```bash
bash flashFirmware.sh
```

The script will:
✓ Detect your device automatically  
✓ Show you available variants  
✓ Flash the firmware  
✓ Guide you to web interface  

---

## 📋 Archive Contents

```
meshtastic-firmware-the-device-*.tar.gz
├── flashFirmware.sh           ← Run this to flash
├── FLASHING.md                ← Full documentation
└── release/
    ├── firmware-*.factory.bin ← Flashing image
    ├── firmware-*.ota.bin     ← OTA updates
    └── mt-esp32s3-ota.bin     ← Bootloader
```

---

## 🌐 After Flashing

1. **Device boots** (30-60 seconds)
2. **Connect to WiFi**: `meshtastic` network
3. **Open web client**: 
   - http://meshtastic.local
   - or http://192.168.42.1

---

## ⚙️ Advanced Options

```bash
# Manual device selection
./flashFirmware.sh --variant the-E32-device --device /dev/ttyUSB0

# Skip verification
./flashFirmware.sh --no-verify

# Full help
./flashFirmware.sh --help
```

---

## 🔧 Troubleshooting

| Issue | Solution |
|-------|----------|
| **No USB detected** | Check USB cable (data not power-only), try different port |
| **Flashing timeout** | Manual reset: Hold BOOT + press RESET, release BOOT |
| **Web not loading** | Wait 60 seconds after boot, check WiFi network list |
| **Driver missing** | Windows: Install CP210x drivers from Silicon Labs |

---

## 📚 For More Info
See `FLASHING.md` in this archive for complete documentation.

---

**Firmware**: v2.7.26 (stable)  
**Web UI**: v2.8.2  
**Devices**: Heltec V4.1, Heltec E32
