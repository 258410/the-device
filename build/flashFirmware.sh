$port = 'COM5'
python -m esptool --chip esp32s3 -p $port -b 921600 read_flash 0 0x1000000 ..\backup.bin
python -m esptool --chip esp32s3 -p $port -b 921600 erase_flash
python -m esptool --chip esp32s3 -p $port -b 921600 write_flash `
  0x0      firmware-the-device-2.7.26.54e0d8d.factory.bin `
  0x650000 mt-esp32s3-ota.bin `
  0x750000 littlefs-the-device-2.7.26.54e0d8d.bin