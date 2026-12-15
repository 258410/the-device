# T-Dev

**Languages:** [English](README.en.md) | [Українська](README.md)

**T-Dev** is an easy, fast and inexpensive LoRa mesh node built from two ready-made modules: an **ESP32-S3** dev board and an **EBYTE E22-400M30S** (SX1268, 30 dBm) radio. It is intended to run **Meshtastic**, **MeshCore** and **Reticulum** firmware.

The E22 module is soldered directly on top of the ESP32-S3 board, which makes the node compact, quick to assemble and cheap.

> Variants: E22-900M30S / E22-900M33S / E22-400M33S share the footprint, so the same build should work. Use the matching antenna and regional frequency settings.

## Bill of materials

| Qty | Part | Notes |
|----|------|-------|
| 1 | E22-400M30S | LoRa SX1268, 433 MHz, 30 dBm |
| 1 | ESP32-S3 N8R16 dev board | 8 MB flash, 16 MB PSRAM, dual USB-C |
| 1 | RG178 IPEX.F – SMA.F pigtail, 5 cm | trimmed and soldered to the E22 antenna pad (see below) |
| 1 | TX433-JKD-20P antenna | 433 MHz, SMA |
| 6 | M2x10 bolt | enclosure |
| 2 | 15x2 mm magnet | mounting |
| 1 | USB Type-C – Type-C cable, 20 cm | power / flashing |
| 2 | steel plate | magnetic mounting counterpart |
| – | PETG | 3D-printed enclosure |
| – | pin header (6-pin strip + single pins), solder, flux | assembly |

## How it is built

The E22 module sits **RF side up** over the ESP32-S3 module, with its castellated edge pads soldered to pin-header legs standing in the dev board's through-holes. The power wire runs under the stacked module to reach the E22 antenna pad connection. To route 5 V from USB to the radio module, solder the IN-OUT jumper bridge next to the USB port.

### Pinout (Meshtastic firmware)

| E22 signal | ESP32-S3 GPIO | Purpose |
|-----------|----------------|---------|
| VCC (5 V) | Vin | Power to E22 PA |
| GND | GND | Ground |
| NSS | GPIO 8 | LoRa chip select |
| MOSI | GPIO 10 | SPI MOSI |
| MISO | GPIO 11 | SPI MISO |
| SCK | GPIO 9 | SPI clock |
| DIO1 | GPIO 14 | LoRa interrupt (RxDone, TxDone) |
| BUSY | GPIO 13 | LoRa busy signal |
| NRST | GPIO 12 | LoRa reset |
| RXEN | GPIO 21 | RX enable (DIO2 as RF switch) |
| TXEN | — | Not used (DIO2 handles RX/TX) |

**SPI pins are on the 6-pin header strip (GPIO 9–14 row); RXEN on a single leg at GPIO 21.**

### Additional pinout (Meshtastic)

| Function | ESP32-S3 GPIO |
|----------|----------------|
| UART TX | GPIO 43 |
| UART RX | GPIO 44 |
| I2C SCL | GPIO 1 |
| I2C SDA | GPIO 2 |

## Soldering process

Tools: soldering iron, flux, solder, wire cutters. Photos are in [img](img).

### 1. Preparation

1. Solder a 6-pin header strip to the dev board row (GPIO 9–14 area), long pins up. Add single pins at GPIO 8, GPIO 21 and the corner GND hole.
2. Keep the pins long and bend the single pins (8, 21, GND) so they reach the E22 edge pads.

![Header strip on the dev board](img/20260924_163410.jpg)
![Same board from the other side](img/20260924_163426.jpg)
![Pins bent towards the module position](img/20260924_170539.jpg)

### 2. Test-fit the E22

Lay the E22 next to the board and compare pad and pin positions. The E22 is flipped so its edge pads face the legs.

![Dev board and E22 side by side](img/20260924_170909.jpg)

### 3. Position the E22 over the ESP32-S3

1. Turn the E22 upside down and rest it on the legs, edge pads aligned.
2. The E22 shield and ESP32-S3 shield will make contact; this is by design. They should be soldered together for proper grounding and EMI shielding.

![E22 resting on the legs, side view](img/20260924_171003.jpg)

### 4. Solder the pads

1. Solder the 5 V power wire (Vin → E22 VCC).
2. Solder the pin-header legs, bending the side pins to fit the E22 edge pads.
3. Press the ESP32-S3 against the E22, solder the shields together, then solder the remaining legs and power.

![Legs and wires soldered to E22 pads](img/20260924_171231.jpg)
![Module fixed](img/20260924_171244.jpg)

![Power connection](img/20260924_171355.jpg)
![Power routed under the module](img/20260924_171408.jpg)

![Trimmed legs and finished joints](img/20260924_172031.jpg)
![Finished assembly](img/20260924_172043.jpg)

### 5. Checks before power-up

- No short between VCC and GND; no bridges between signal pads.
- Attach the antenna **before** powering: transmitting at 30 dBm without an antenna can destroy the PA.
- Power only via USB-C (5 V).

## Enclosure

T-Dev is housed in a 3D-printed PETG case with two parts: a main box and a hinged top. The design accommodates the stacked module assembly with internal magnet pockets for mounting.

**3D files** (in [3d/](3d)):
- `box.stl` / `box.3mf` — main enclosure box (bottom + side walls)
- `tap.stl` / `tap.3mf` — hinged top cover
- `theDevice.f3d` — Fusion 360 source file for modifications

**Assembly:**
- Print both parts in PETG (supports optional for the hinge).
- Press-fit two **15×2 mm magnets** into the pockets molded on the inside of the main box.
- Insert the soldered ESP32-S3 + E22 assembly into the box.
- Close with the hinged cover and secure with 6 × **M2×10 bolts** (3 on each side or as designed).
- The SMA antenna connector exits through the case wall; the USB-C cable (20 cm) plugs into the dev board's USB port.

**Mounting:**
- Two **steel plates** stick to the embedded magnets, allowing the node to mount on any flat metallic surface (vehicle, antenna pole, metallic enclosure, etc.).

**Print settings:**
- Layer height: 0.2 mm
- Wall thickness: 2–3 mm
- Infill: 15–20%
- Supports: minimal or tree supports for the hinge
- No brim needed; use a textured build plate or adhesive for PETG

---

**Case photos:**

![Case closed, overview](3d/20260920_114449.jpg)
![Top cover and magnets](3d/20260920_114509.jpg)
![Case internals and mounting](3d/20260920_114528.jpg)

## Firmware

### Meshtastic

T-Dev is fully configured for [Meshtastic](https://meshtastic.org) with the PlatformIO variant in `meshtastic/`.

**For T-Dev (E22 module):**

```bash
cd meshtastic
platformio run -e the-device
platformio run -e the-device --target upload
```

The variant includes:
- **SX1268 radio driver** (SX126X class)
- **DIO2 as RF switch**: RXEN on GPIO 21; TXEN not used (DIO2 handles RX/TX switching)
- **SPI on GPIO 9–14**: NSS (8), MOSI (10), MISO (11), SCK (9)
- **Control signals**: DIO1 (14), BUSY (13), NRST (12)
- **Power**: 5 V via Vin to E22 VCC; max 22 dBm (adjust if needed)
- **TCXO**: optional 1.8 V temperature-compensated oscillator on the E22
- **UART**: GPIO 43/44 for serial (logging, flashing via serial)
- **I2C**: GPIO 1/2 (not currently used but available)

**For E32 variant (alternative SX1262 module):**

An alternative configuration is available for the **EBYTE E32** (SX1262, 22 dBm) in `meshtastic/the-E32-device/`.

```bash
platformio run -e the-E32-device
platformio run -e the-E32-device --target upload
```

**E32 pinout:**
- **SPI**: SCK (9), MOSI (10), MISO (11), CS (8)
- **Control signals**: RESET (12), BUSY (13), DIO1 (14)
- **RF switch**: RXEN (48), TXEN (47)
- **UART**: GPIO 43/44
- **I2C**: GPIO 1/2

### MeshCore and Reticulum (RNode)

Firmware configurations for MeshCore and Reticulum (RNode) are planned.

## Safety and legal

- 30 dBm (1 W) output: keep the antenna away from the body while transmitting.
- Follow local regulations for the 433 / 868 / 915 MHz bands (power, duty cycle).

## License

See [LICENSE](LICENSE).
