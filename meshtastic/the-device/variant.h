// #define NO_GPS 1
// #define HAS_GPS 0
// #undef GPS_RX_PIN
// #undef GPS_TX_PIN

#define UART_TX 43
#define UART_RX 44

#define I2C_SCL SCL
#define I2C_SDA SDA

// E22
#define E22_DIO1 14
#define E22_BUSY 13
#define E22_NRST 12
#define E22_MISO MISO // 11
#define E22_MOSI MOSI // 10
#define E22_SCK  SCK  // 9
#define E22_NSS  SS   // 8
#define E22_RXEN 21
#define SX126X_CS    E22_NSS
#define LORA_SCK     E22_SCK
#define LORA_MOSI    E22_MOSI
#define LORA_MISO    E22_MISO
#define SX126X_RESET E22_NRST
#define SX126X_BUSY  E22_BUSY
#define SX126X_DIO1  E22_DIO1
#define SX126X_RXEN  E22_RXEN
#define SX126X_DIO2_AS_RF_SWITCH
#define SX126X_TXEN RADIOLIB_NC
#define SX126X_MAX_POWER 22
#define USE_SX1268
#define USE_SX1262
#define SX126X_DIO3_TCXO_VOLTAGE 1.8
#define TCXO_OPTIONAL
#define LORA_CS SX126X_CS
#define LORA_DIO1 SX126X_DIO1
