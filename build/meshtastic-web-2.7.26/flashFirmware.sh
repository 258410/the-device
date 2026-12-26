
esptool --chip esp32s3  -b 921600 erase_flash
esptool --chip esp32s3  -b 921600 write_flash 0x0 firmware-the-device-2.7.26.54e0d8d.factory.bin
esptool --chip esp32s3  -b 921600 write_flash 0x650000 mt-esp32s3-ota.bin
esptool --chip esp32s3  -b 921600 write_flash 0x750000 littlefs-the-device-2.7.26.54e0d8d.bin