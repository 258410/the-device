# T-Dev

**Languages:** [English](README.en.md) | [Українська](README.md)

**T-Dev** is a compact, fast, and inexpensive LoRa mesh node assembled from two ready-made modules: an **ESP32-S3** dev board and an **EBYTE E22-400M30S** radio module (**SX126X**, 30 dBm). The node is intended to run **Meshtastic**, **MeshCore**, and **Reticulum** firmware.

![General view](3d/1.jpg)

The E22 module is soldered directly on top of the ESP32-S3 board without a PCB, making the node compact, quick to assemble, and inexpensive.

> Variants: E22-900M30S / E22-900M33S / E22-400M33S share the same form factor, so the same construction should work. Use the appropriate antenna and regional frequency settings.

## Bill of materials

| Qty | Component | Notes |
|----|------|-------|
| 1 | E22-400M30S | LoRa SX1268, 433 MHz, 30 dBm |
| 1 | ESP32-S3 N8R16 development board | 8 MB flash, 16 MB PSRAM, dual USB-C |
| 1 | RG178 IPEX.F - SMA.F, 5 cm | pigtail |
| 1 | TX433-JKD-20P antenna | 433 MHz, SMA |
| 6 | M2x10 bolts | enclosure |
| 2 | 15x2 mm magnets | mounting |
| 1 | 20 cm USB Type-C to Type-C cable | power / flashing |
| 2 | Steel plates | magnetic mounting counterpart |
| - | PETG | 3D-printed enclosure |
| - | pin headers | assembly |

## How it is built

The E22 module is positioned upside down over the ESP32-S3 module, and its contacts are soldered to pin-header legs installed in the dev board's through-holes. To provide 5 V from USB to the radio module, solder the IN-OUT jumper near the USB port.

### Pinout (Meshtastic firmware)

| E22 signal | ESP32-S3 GPIO | Purpose |
|-----------|----------------|---------|
| VCC (5 V) | Vin | E22 PA power |
| GND | GND | Ground |
| NSS | GPIO 8 | LoRa chip select |
| MOSI | GPIO 10 | SPI MOSI |
| MISO | GPIO 11 | SPI MISO |
| SCK | GPIO 9 | SPI clock |
| DIO1 | GPIO 14 | LoRa interrupt (RxDone, TxDone) |
| BUSY | GPIO 13 | LoRa busy signal |
| NRST | GPIO 12 | LoRa reset |
| RXEN | GPIO 21 | Receive enable (DIO2 as RF switch) |
| TXEN | - | Not used (DIO2 controls RX/TX) |

**The SPI pins are located on the 6-pin header strip (GPIO 9-14 row); RXEN is on a separate pin at GPIO 21.**

### Additional pins (Meshtastic)

| Function | ESP32-S3 GPIO |
|----------|----------------|
| UART TX | GPIO 43 |
| UART RX | GPIO 44 |
| I2C SCL | GPIO 1 |
| I2C SDA | GPIO 2 |

## Soldering process

Photos are available in the [img](img) folder.

### 1. Preparation

1. Solder a 6-pin pin header to the dev board (GPIO 9-14 area), with the long pins pointing upward. Add separate pins at GPIO 8, GPIO 21, and GND in the corner.
2. Bend the separate pins (8, 21, GND) so they reach the edge contacts of the E22.

![Pins on the board module](img/1.jpg)
![The same board from the other side](img/2.jpg)
![Power and jumper](img/3.jpg)

### 3. Position the E22 above the ESP32-S3

1. Turn the E22 over with the contacts facing down and place it on the pins, aligning the edge contacts.
   ![](img/4.jpg)
2. The E22 shield and ESP32-S3 shield make contact; they must be soldered together.
   ![](img/5.jpg)
   ![](img/6.jpg)

### 4. Soldering the contacts

1. Solder the 5 V power wire (Vin to E22 VCC) and jumper.
   ![](img/9.jpg)
2. Solder the pins, bend the side pins to match the pad spacing, and trim the excess length.
   ![](img/7.jpg)
   ![](img/8.jpg)

## Enclosure

T-Dev is housed in a 3D-printed PETG enclosure with two parts: a main box and a hinged cover. The design holds the stacked module assembly and includes internal pockets for mounting magnets.

**3D files** (in [3d/](3d)):
- `box.stl` / `box.3mf` - main enclosure box (bottom + side walls)
- `tap.stl` / `tap.3mf` - hinged top cover
- `theDevice.f3d` - Fusion 360 source file for modifications

**Assembly:**
- Print the parts.
- Press-fit two **15x2 mm magnets**.
- Insert the soldered ESP32-S3 + E22 assembly into the box.
- Connect the pigtail.
- Close the cover and secure it with 6 x **M2x10 bolts**.

**Print settings:**
- Layer height: 0.2 mm
- Wall thickness: 2-3 mm
- Infill: 15-20%
- Supports: minimal

---

**Enclosure photos:**

![Enclosure, general view](3d/2.jpg)
![](3d/3.jpg)

## Firmware

Coming soon

### Meshtastic

The variant includes:
- **SX1268 radio driver** (SX126X class)
- **DIO2 as RF switch**: RXEN on GPIO 21; TXEN is not used (DIO2 controls RX/TX)
- **SPI on GPIO 9-14**: NSS (8), MOSI (10), MISO (11), SCK (9)
- **Control signals**: DIO1 (14), BUSY (13), NRST (12)
- **Power**: 5 V through Vin to E22 VCC; maximum 22 dBm (adjust as needed)
- **TCXO**: optional 1.8 V temperature-compensated oscillator on the E22
- **UART**: GPIO 43/44 for serial input/output (logging, serial flashing)
- **I2C**: GPIO 1/2 (currently unused but available)

**For the E32 variant (alternative SX1262 module):**

An alternative configuration is available for the **EBYTE E32** (SX1262, 22 dBm) in `build/meshtastic-web-2.7.26/the-E32-device/`.

**E32 pinout:**
- **SPI**: SCK (9), MOSI (10), MISO (11), CS (8)
- **Control signals**: RESET (12), BUSY (13), DIO1 (14)
- **RF switch**: RXEN (48), TXEN (47)
- **UART**: GPIO 43/44
- **I2C**: GPIO 1/2

### MeshCore and Reticulum (RNode)

Firmware configurations for MeshCore and Reticulum (RNode) are planned.

## Safety and regulations

- 30 dBm (1 W) output: keep the antenna away from the body while transmitting.
- Follow local regulations for the 433 / 868 / 915 MHz bands (power, duty cycle).

## License

See [LICENSE](LICENSE).
