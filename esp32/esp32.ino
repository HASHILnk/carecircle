#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>
#include <Preferences.h>
#include <Wire.h>
#include <math.h>
#include <Adafruit_BMP280.h>
#include <MAX30100_PulseOximeter.h>
#include <OneWire.h>
#include <DallasTemperature.h>
#include <TinyGPSPlus.h>

// ================= WIFI =================
const char* ssid = "ashil0000";
const char* password = "00000000";



// ================= BACKEND =================
const char* BACKEND_URL = "https://liftable-actionable-joeann.ngrok-free.dev/api/health/data";

// ================= I2C =================
#define MPU_ADDR 0x68

// ================= TEMP SENSOR =================
#define ONE_WIRE_BUS 4
OneWire oneWire(ONE_WIRE_BUS);
DallasTemperature tempSensor(&oneWire);

// ================= GPS =================
TinyGPSPlus gps;
HardwareSerial GPS(1);
#define GPS_RX 16
#define GPS_TX 17
#define GPS_PRINT_INTERVAL 5000
#define MOCK_LAT 11.259486
#define MOCK_LNG 75.874951

// ================= FALL THRESHOLDS =================
#define FREE_FALL_THRESHOLD     12000 // Lowered gap (less accurate/more sensitive)
#define IMPACT_THRESHOLD        15000 // Lowered impact required
#define STILLNESS_THRESHOLD     3000  // Higher tolerance for stillness
#define STILLNESS_TIME_MS       1000  // Lower time required
#define ALTITUDE_DROP_THRESHOLD 0.05  // 5cm drop barely required

// ================= HEART RATE =================
#define HR_LOW_THRESHOLD   45
#define HR_HIGH_THRESHOLD  120
#define HR_PRINT_INTERVAL  1000
#define TEMP_PRINT_INTERVAL 5000
#define OK_TIMEOUT_MS      30000

// ================= TASK RATES =================
#define FALL_CHECK_INTERVAL   40
#define FALL_DEBUG_INTERVAL  500
#define SEND_INTERVAL        20000   // 🔁 backend send interval

// ================= OBJECTS =================
Adafruit_BMP280 bmp;
PulseOximeter pox;
Preferences preferences;

// ================= STATE =================
unsigned int totalSteps = 0;
unsigned long lastStepTime = 0;
const float STEP_THRESHOLD = 26000.0; // Acceleration magnitude for a footfall
const unsigned long MIN_STEP_INTERVAL = 400; // Refined interval to avoid false positives

bool fallDetected = false;
bool emergencyTriggered = false;
bool impactDetected = false;
String gpsStatus = "waiting";

unsigned long freeFallTime = 0;
unsigned long impactTime  = 0;
unsigned long stillStart  = 0;
unsigned long fallTime    = 0;

unsigned long lastHRPrint = 0;
unsigned long lastTempPrint = 0;
unsigned long lastGPSPrint = 0;
unsigned long lastFallCheck = 0;
unsigned long lastFallDebugPrint = 0;
unsigned long lastSend = 0;

float lastMag = 0;
float baseAltitude = 0;

// ================= CACHED VALUES =================
float lastValidHR   = NAN;
float lastValidSpO2 = NAN;
float lastValidLat  = NAN;
float lastValidLng  = NAN;

// ================= SETUP =================
void setup() {
  Serial.begin(115200);
  delay(2000);

  Wire.begin(18, 19);
  Wire.setClock(100000);

  // WiFi
  WiFi.begin(ssid, password);
  Serial.print("Connecting WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\n✅ WiFi connected");
  Serial.print("📡 ESP32 IP: ");
  Serial.println(WiFi.localIP());

  Serial.print("🌐 Gateway: ");
  Serial.println(WiFi.gatewayIP());


  // GPS
  GPS.begin(9600, SERIAL_8N1, GPS_RX, GPS_TX);
  Serial.println("✅ GPS ready");

  // MPU
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(0x6B);
  Wire.write(0x00);
  Wire.endTransmission(true);
  Serial.println("✅ MPU ready");

  // BMP280
  if (!bmp.begin(0x76)) {
    Serial.println("❌ BMP280 not found");
    while (1);
  }
  baseAltitude = bmp.readAltitude(1013.25);
  Serial.println("✅ BMP280 ready");

  // MAX30100
  Serial.println("🔁 Initializing MAX30100...");
  if (!pox.begin()) {
    Serial.println("❌ MAX30100 init failed");
    while (1);
  }
  pox.setIRLedCurrent(MAX30100_LED_CURR_7_6MA);
  Serial.println("✅ MAX30100 ready");

  // DS18B20
  tempSensor.begin();
  Serial.println("✅ Temperature sensor ready");

  // 🧠 Recover Persistent Steps
  preferences.begin("activity", false);
  totalSteps = preferences.getUInt("steps", 0);
  Serial.print("🧠 Recovered steps: ");
  Serial.println(totalSteps);

  Serial.println("🟢 SYSTEM READY");
}

// ================= LOOP =================
void loop() {
  unsigned long now = millis();

  // ⚠️ MUST always run
  pox.update();

  // GPS parsing must never stop
  while (GPS.available()) {
    gps.encode(GPS.read());
  }

  // ===== CACHE HEART RATE & SpO2 =====
  float hr = pox.getHeartRate();
  float spo2 = pox.getSpO2();

  static int stableCount = 0;

// if (hr > 50 && hr < 120) {
//   stableCount++;
//   if (stableCount >= 5) {   // require 5 consecutive valid readings
//     lastValidHR = hr;
//   }
// } else {
//   stableCount = 0;
// }
// ===== HEART RATE (NO STABILITY FILTER) =====
if (hr > 0) {          // accept any positive value
  lastValidHR = hr;    // update immediately
}

  if (spo2 > 0) lastValidSpO2 = spo2;

  // ===== CACHE GPS =====
  if (gps.location.isValid()) {
    lastValidLat = gps.location.lat();
    lastValidLng = gps.location.lng();
    gpsStatus = "real";
  } else {
    gpsStatus = "mock";
  }

  // ❤️ Heart Rate (Serial only)
  if (now - lastHRPrint >= HR_PRINT_INTERVAL) {
    Serial.print("❤️ BPM: ");
    Serial.print(hr);
    Serial.print(" | SpO2: ");
    Serial.println(spo2);
    lastHRPrint = now;
  }

  // 🌡️ Temperature (Serial only)
  if (now - lastTempPrint >= TEMP_PRINT_INTERVAL) {
    tempSensor.requestTemperatures();
    float tempC = tempSensor.getTempCByIndex(0);
    if (tempC != DEVICE_DISCONNECTED_C) {
      Serial.print("🌡️ Temp: ");
      Serial.print(tempC);
      Serial.println(" °C");
    }
    lastTempPrint = now;
  }

  // 📍 GPS (Serial only)
  if (now - lastGPSPrint >= GPS_PRINT_INTERVAL) {
    if (gps.location.isValid()) {
      Serial.print("📍 GPS: ");
      Serial.print(lastValidLat, 6);
      Serial.print(", ");
      Serial.println(lastValidLng, 6);
    } else {
      Serial.print("📡 GPS waiting | Satellites: ");
      Serial.println(gps.satellites.value());
    }
    lastGPSPrint = now;
  }

  // 🌀 ACCEL READ
  float mag = readAccelMagnitude();

  // 🧠 Fall detection
  if (now - lastFallCheck >= FALL_CHECK_INTERVAL) {
    checkFall(mag); // Pass mag to avoid double reading
    lastFallCheck = now;
  }

  // 👣 Step Tracking
  checkSteps(mag);

  // 📡 SEND TO BACKEND
  if ((now - lastSend >= SEND_INTERVAL) || fallDetected) {
    sendToBackend();
    lastSend = now;
    fallDetected = false;
  }
}

// ================= STEP TRACKING =================
void checkSteps(float mag) {
  unsigned long now = millis();
  if (mag > STEP_THRESHOLD && (now - lastStepTime > MIN_STEP_INTERVAL)) {
    totalSteps++;
    lastStepTime = now;
    Serial.print("👣 Step detected! Total: ");
    Serial.println(totalSteps);
    
    // 💾 Save every 10 steps to reduce flash wear
    if (totalSteps % 10 == 0) {
      preferences.putUInt("steps", totalSteps);
      Serial.println("💾 Saved 10-step increment");
    }
  }
}

// ================= FALL LOGIC =================
void checkFall(float mag) {
  float altitude = bmp.readAltitude(1013.25);
  float altitudeDrop = baseAltitude - altitude;
  unsigned long now = millis();

  if (now - lastFallDebugPrint > FALL_DEBUG_INTERVAL) {
    Serial.print("🧠 A-mag: ");
    Serial.print(mag);
    Serial.print(" | AltDrop: ");
    Serial.println(altitudeDrop);
    lastFallDebugPrint = now;
  }

  if (altitudeDrop < 0) {
    resetPartial();
    return;
  }

  if (mag < FREE_FALL_THRESHOLD && freeFallTime == 0) {
    freeFallTime = now;
    Serial.println("⚠️ Free fall detected");
  }

  if (freeFallTime > 0 && mag > IMPACT_THRESHOLD && !impactDetected) {
    impactTime = now;
    impactDetected = true;
    Serial.println("💥 Impact detected");
  }

  if (impactDetected) {
    if (abs(mag - lastMag) < STILLNESS_THRESHOLD) {
      if (stillStart == 0) stillStart = now;
      if (now - stillStart > STILLNESS_TIME_MS &&
          altitudeDrop > ALTITUDE_DROP_THRESHOLD) {
        fallDetected = true;
        Serial.println("🚨 FALL CONFIRMED");
      }
    } else stillStart = 0;
  }

  if (freeFallTime > 0 && now - freeFallTime > 1500 && !impactDetected) {
    resetPartial();
  }

  lastMag = mag;
}

// ================= BACKEND =================
void sendToBackend() {
  if (WiFi.status() != WL_CONNECTED) return;

  tempSensor.requestTemperatures();
  float tempC = tempSensor.getTempCByIndex(0);

  StaticJsonDocument<512> doc;

  doc["fall_detected"] = fallDetected;

  if (!isnan(lastValidHR)) {
    doc["heart_rate"] = lastValidHR;

  }

  if (!isnan(lastValidSpO2)) {
    doc["blood_oxygen"] = lastValidSpO2;
  }

  if (tempC > 20 && tempC < 45) {
    doc["body_temperature"] = tempC;
  }

  if (!isnan(lastValidLat) && !isnan(lastValidLng) && gpsStatus == "real") {
    doc["latitude"] = lastValidLat;
    doc["longitude"] = lastValidLng;
    doc["gps_status"] = "real";
  } else {
    doc["latitude"] = MOCK_LAT;
    doc["longitude"] = MOCK_LNG;
    doc["gps_status"] = "mock";
    Serial.println("📡 Using MOCK GPS location");
  }

  doc["step_count"] = totalSteps;
  preferences.putUInt("steps", totalSteps); // Periodic backup

  String payload;
  serializeJson(doc, payload);

  Serial.println("📦 JSON Payload:");
  Serial.println(payload);
  Serial.print("📦 JSON Size: ");
  Serial.println(payload.length());

  WiFiClientSecure client;
  client.setInsecure(); // Skip certificate verification for testing
  HTTPClient http;
  
  http.begin(client, BACKEND_URL);
  http.addHeader("Content-Type", "application/json");
  http.addHeader("ngrok-skip-browser-warning", "any_value"); // Bypass ngrok landing page
  http.addHeader("X-Device-ID", "ESP32_ABC123");
  http.addHeader("X-API-Key", "esp32_sNq6CqEiur6uQFBmv65ajJkeZyum2Jdk");

  int res = http.POST(payload);
  Serial.print("📡 HTTP response: ");
  Serial.println(res);

  http.end();
}



// ================= ACCEL =================
float readAccelMagnitude() {
  int16_t ax, ay, az;
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(0x3B);
  Wire.endTransmission(false);
  Wire.requestFrom(MPU_ADDR, 6, true);
  ax = Wire.read() << 8 | Wire.read();
  ay = Wire.read() << 8 | Wire.read();
  az = Wire.read() << 8 | Wire.read();
  return sqrt((float)ax * ax + (float)ay * ay + (float)az * az);
}

// ================= HELPERS =================
bool isHeartRateAbnormal(float bpm) {
  return (bpm <= 0 || bpm < HR_LOW_THRESHOLD || bpm > HR_HIGH_THRESHOLD);
}

void triggerEmergency() {
  Serial.println("🚨🚨 EMERGENCY ALERT 🚨🚨");
}

void resetPartial() {
  freeFallTime = 0;
  impactTime = 0;
  stillStart = 0;
  impactDetected = false;
}

void resetSystem() {
  resetPartial();
  fallDetected = false;
  emergencyTriggered = false;
  baseAltitude = bmp.readAltitude(1013.25);
}
