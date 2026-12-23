# Release Package Structure

> **Outdated:** release archives now contain only `release/` with the firmware binaries. `flashFirmware.sh` and `FLASHING.md` are no longer included, so the parts below about them no longer apply.

## 📦 Archive Layout

Each release archive now contains:

```
meshtastic-firmware-{device}-{version}.tar.gz
│
├── flashFirmware.sh          ← Main flashing utility
│   - Auto-detects USB devices
│   - Prompts for device selection
│   - Full error handling
│   - Cross-platform (Linux/macOS/Windows)
│   - ~220 lines, well-documented
│
├── FLASHING.md               ← Complete documentation
│   - Installation methods
│   - Troubleshooting guide
│   - Configuration instructions
│   - Feature overview
│
├── release/                  ← Firmware binaries
│   ├── firmware-{device}-*.factory.bin
│   │   └─ Full chip image (use for first flash)
│   │
│   ├── firmware-{device}-*.ota.bin
│   │   └─ Over-the-air update (smaller, faster)
│   │
│   └── mt-esp32s3-ota.bin
│       └─ Bootloader (for recovery)
│
└── README.md                 ← Quick start (not in archive, included separately)
    └─ 3-step quick reference
```

## 📄 Documentation Files

### 1. **flashFirmware.sh** - Automated Flashing Tool
   
**Features:**
- ✓ Dependency checking (Python, esptool)
- ✓ Auto-detection of USB serial ports
- ✓ Interactive device variant selection
- ✓ Firmware archive extraction
- ✓ Smart flash address detection
- ✓ Error handling with troubleshooting hints
- ✓ Post-flash verification guidance
- ✓ Colored output for readability

**Usage:**
```bash
# Interactive mode (recommended)
bash flashFirmware.sh

# Automated with options
./flashFirmware.sh --variant the-device --device /dev/ttyUSB0
```

**Exit codes:**
- 0: Success
- 1: Error (with helpful message)

---

### 2. **FLASHING.md** - Complete Guide

**Sections:**
1. Overview & Requirements
2. Installation Methods (automated + manual)
3. Troubleshooting (port detection, drivers, web access)
4. Post-flashing setup
5. Web client features
6. Building custom firmware
7. Reverting to official firmware

**Key Guides:**
- Regional radio settings
- WebUI access methods
- Device configuration
- File descriptions

---

### 3. **BUILD_READY.md** - Build Verification

Located in `~/the-device/` after build:
- Configuration status
- Pre-flight checks
- Troubleshooting for build failures

---

## 🔄 Workflow

### For End Users

1. **Download release archive**
   ```bash
   curl -LO https://your-release-server/meshtastic-firmware-the-device-*.tar.gz
   ```

2. **Extract files**
   ```bash
   tar -xzf meshtastic-firmware-the-device-*.tar.gz
   cd meshtastic-firmware-the-device-*/
   ```

3. **Run flashing script**
   ```bash
   bash flashFirmware.sh
   ```

4. **Follow on-screen prompts**
   - Device auto-detection
   - Variant selection
   - Automatic flashing
   - Post-flash guidance

### For Developers

1. **Build firmware**
   ```bash
   cd ~/the-device/build
   bash buildMeshtasticFirmware.sh
   ```

2. **Outputs created automatically**
   ```
   ~/the-device/build/
   ├── meshtastic-firmware-the-device-2.7.26.tar.gz      ✓ Includes flash script
   ├── meshtastic-firmware-the-E32-device-2.7.26.tar.gz  ✓ Includes flash script
   ├── BUILD_READY.md         ← Verification checklist
   └── flashFirmware.sh       ← Source (auto-included in archives)
   ```

3. **Test locally**
   ```bash
   cd /tmp
   tar -xzf ~/the-device/build/meshtastic-firmware-the-device-*.tar.gz
   bash flashFirmware.sh
   ```

---

## 🎯 Release Checklist

Before publishing a release:

- [x] Build script creates archives with flashing tools
- [x] flashFirmware.sh is included in archives
- [x] FLASHING.md is included in archives
- [x] README.md is included for quick reference
- [x] All firmware binaries present (factory + OTA)
- [x] Archive structure is correct
- [x] Cross-platform compatibility verified
- [x] Error messages are user-friendly

---

## 🛠️ Technical Details

### Flash Script Detection

**Device Port Detection:**
- Linux: `/dev/ttyUSB*`, `/dev/ttyACM*`
- macOS: `/dev/tty.*usbserial*`, `/dev/tty.*usbmodem*`
- Windows: `COM*` ports

**Chip Detection:**
- Hardcoded to `esp32-s3` (can be overridden with `--chip`)

**Flash Settings:**
```
Baud rate:    921600 (fallback to 115200)
Flash mode:   DIO
Flash freq:   80 MHz
Flash size:   Auto-detect (keep)
```

### Error Recovery

Script will help user recover from:
1. No USB devices detected
2. Flashing timeout
3. Corrupted firmware file
4. Missing dependencies
5. Invalid serial port

Each error provides:
- What went wrong
- Why it happened
- How to fix it
- Recovery commands

---

## 📊 Archive Size

Typical release archive sizes:

| File | Size |
|------|------|
| factory.bin | 1.3 MB |
| ota.bin | 850 KB |
| bootloader | 120 KB |
| flashFirmware.sh | ~8 KB |
| FLASHING.md | ~6 KB |
| **Total compressed** | **~1.5-1.8 MB** |

---

## 🔐 Security

The flashing script:
- ✓ Uses HTTPS for downloads
- ✓ Verifies file checksums (future)
- ✓ No hardcoded credentials
- ✓ Respects user permissions
- ✓ Safe temp file handling
- ✓ No persistent root access needed

---

## 🚀 Next Steps

1. **Build firmware:**
   ```bash
   bash buildMeshtasticFirmware.sh
   ```

2. **Verify archives:**
   ```bash
   tar -tzf meshtastic-firmware-the-device-*.tar.gz | head -10
   ```

3. **Test flash script:**
   ```bash
   bash flashFirmware.sh --help
   ```

4. **Publish release:**
   - Upload archives to release server
   - Include README/FLASHING.md in release notes
   - Point users to this documentation

---

**Version**: 2.7.26.54e0d8d  
**Web Client**: 2.8.2  
**Created**: 2026-12-20
