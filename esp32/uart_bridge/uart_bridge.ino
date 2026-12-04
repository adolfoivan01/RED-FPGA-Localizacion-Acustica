#define RXD2 16
#define TXD2 17

void setup() {
  Serial.begin(115200);
  Serial2.begin(115200, SERIAL_8N1, RXD2, TXD2);
}

void loop() {
  while (Serial2.available() > 0) {
    uint8_t b = Serial2.read();
    Serial.write(b);
  }
}
