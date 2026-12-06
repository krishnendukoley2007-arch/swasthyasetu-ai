/**
 * gemini SwasthyaSetu AI - ESP32 Firmware (v3.0.0, hardware rev-B)
 *
 * Rev-B hardware: NO touch pads. 3 push buttons + 1 buzzer, OLED mounted
 * upside-down (rotated 180 deg in software).
 *
 *   GPIO12  Button 1  START / STOP   (wire button between GPIO12 and GND ONLY.
 *                                     GPIO12 is a boot-strapping pin: NEVER add
 *                                     an external pull-up on it)
 *   GPIO13  Button 2  NEXT page / HOME (physical right button)
 *   GPIO14  Button 3  BACK page / MUTE (physical left button)
 *   GPIO25  Buzzer    (passive buzzer; set BUZZER_ACTIVE 1 for an active one)
 *
 * BUTTON CONTROLS (buttons are active-LOW, internal pull-ups, 25 ms debounce):
 *   BTN1 short : start the test shown on the current page
 *                (SpO2 30 s | ECG 30 s | Temp 5 s)
 *   BTN1 hold  : idle on SpO2 page -> CONTINUOUS SpO2
 *                idle on ECG page  -> DUAL mode (ECG + SpO2 guardian)
 *                while measuring   -> STOP and save the reading
 *   BTN2 short : next page          BTN2 hold : jump to HOME
 *   BTN3 short : previous page      BTN3 hold : sound ON / OFF (remembered)
 *   Hold any button during power-up to skip the boot intro.
 *
 * SOUND (all non-blocking, own task, never touches DSP/BLE timing):
 *   power-on beeps, boot-intro cues, page click/back/home, start / stop /
 *   "reading saved" jingles, finger on/off, SpO2 LOCKED ding, lead-off warning,
 *   BLE linked/lost, low-battery warning, and a pulse-oximeter style beep on
 *   every detected heartbeat during SpO2 (pitch follows SpO2, like a real
 *   hospital oximeter). Beat beeps are OFF during ECG on purpose: buzzer
 *   current spikes on the shared 3.3 V rail would add noise to the AD8232.
 *
 * UI/animation (unchanged from v3.0.0 unless noted):
 * - Home radar ring breathes; start sting; "reading saved" celebration;
 *   low-battery badge; BLE linked/lost flash; animated lead-off prompt.
 * - Instant page switching (no slide wipe), page-position dots in a reserved
 *   footer strip, toast messages, and auto-scaled bounded OLED ECG plot.
 * No changes to DSP (dsp_pure.h/spo2_algorithm.h), BLE telemetry/waveform
 * byte layout, PROTOCOL_VERSION, battery voltage calibration, BLE MTU/PHY,
 * or OTA code.
 */
#include "dsp_pure.h" // hardware-free DSP (ECG, PPG SpO2/HR, MLX90614, battery curve)
#include <Adafruit_GFX.h>
#include <Adafruit_MLX90614.h>
#include <Adafruit_SSD1306.h>
#include <Arduino.h>
#include <BLE2902.h>
#include <BLEDevice.h>
#include <BLESecurity.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <MAX30105.h>
#include <Preferences.h> // remembers the sound ON/OFF setting (built into the ESP32 core)
#include <Wire.h>
#include <esp_adc_cal.h>
#include <esp_gap_ble_api.h>
#include <esp_task_wdt.h>
#include <esp_timer.h>
#include <math.h>
#include <string.h> // memset (native-safe; also in dsp via test)

// Uncomment + set credentials to enable WiFi OTA firmware updates
// (e.g. for clinic fleet maintenance). Off by default: BLE-only builds
// don't power the WiFi radio at all.
// #define ENABLE_CLINIC_OTA
#ifdef ENABLE_CLINIC_OTA
#include <ArduinoOTA.h>
#include <WiFi.h>
#define OTA_WIFI_SSID "clinic-iot"
#define OTA_WIFI_PASS "change-me"
#endif

// BLE telemetry protocol version the Flutter app parses at byte 1.
#define PROTOCOL_VERSION 1

// Boot animation is ON by default — a ~3.6 s branded intro on every
// power-up (title reveal + heart blips + Band-Aid cross + hardware self-test),
// now with matching sound cues. Comment this out only if you need the
// absolute fastest boot-to-ready time.
#define DEMO_BOOT

// ---------------------------------------------------------
// CROSS-CORE SHARED STATE — RACE TRANSPARENCY NOTE
// ---------------------------------------------------------
// current_hr, current_spo2, ecgHistory, ecgHead, leadOff, currentECG and
// last_rr_ms are written on Core 0 (sensor DSP) and read on Core 1
// (UI / BLE telemetry) with no lock. This is SAFE on ESP32 only because:
//   * every shared scalar is a naturally-aligned word-sized (<=32-bit)
//     type, so loads/stores are single-instruction and atomic;
//   * ecgHistory is a naturally-aligned 16-bit array written by one
//     producer (Core 0) and read by one consumer (Core 1) with a monotonic
//     head index — the worst case is one torn-vs-stale pixel column, never
//     corruption.
// DO NOT widen any of these to 64-bit / multi-word structs or add a
// second writer without either protecting with timerMux or switching to
// a queue/critical section — the invariant above is load-bearing.
//
// IMPORTANT: the atomicity argument above only holds if the compiler is
// actually forced to re-read/re-write these on every access. That
// requires `volatile` on every variable in this set, on `deviceConnected`
// (written from the BLE stack's own task context) and on `showHeartIcon`
// / `bleFrames`. All are declared volatile below; do not remove volatile.
//
// Rev-B additions follow the same rule: `soundMuted` is a single volatile
// bool (written on Core 1, read by the audio task). Everything else the
// audio/button task owns is touched ONLY by that task; other tasks talk
// to it through FreeRTOS queues (sndQueue, btnEventQueue).
// ---------------------------------------------------------

// ---------------------------------------------------------
// HARDWARE PINS
// ---------------------------------------------------------
#define I2C_SDA_PIN 21
#define I2C_SCL_PIN 22
#define I2C1_SDA_PIN 26
#define I2C1_SCL_PIN 27
#define ECG_ANALOG_PIN 36
#define ECG_LO_PLUS_PIN 39
#define ECG_LO_MINUS_PIN 34
#define ECG_SDN_PIN 18
#define BTN_START_PIN 12 // Button 1: START / STOP (to GND only, no ext. pull-up!)
#define BTN_NEXT_PIN 13  // Button 2: NEXT page / HOME (physical right button)
#define BTN_BACK_PIN 14  // Button 3: BACK page / MUTE (physical left button)
#define BUZZER_PIN 25    // Buzzer signal
#define LED_PIN 2
#define BATTERY_PIN 35
#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64
#define OLED_RESET -1
#define OLED_ADDR 0x3C

// Rev-B settings
#define OLED_ROTATION 2 // 0 = normal, 2 = rotated 180 deg (OLED mounted upside-down)
#define BUZZER_ACTIVE 0 // 0 = passive buzzer (needs a tone), 1 = active buzzer (on/off)
#define BUZZER_LEDC_CH 0       // LEDC channel (Arduino core 2.x only)
#define BUZZER_PWM_BITS 10
#define BEEP_ON_BEAT_SPO2 1 // oximeter-style beep per heartbeat during SpO2
#define BEEP_ON_BEAT_ECG 0  // keep 0: buzzer current adds noise to the ECG rail
#define LOW_BATT_BEEP 1     // repeat a warning every 60 s while battery < LOW_BATTERY_PCT (idle only)

// BLE UUIDs
#define SERVICE_UUID "6e400001-b5a3-f393-e0a9-e50e24dcca9e"
#define DEV_INFO_CHAR_UUID "6e400002-b5a3-f393-e0a9-e50e24dcca9e"
#define TELEMETRY_CHAR_UUID "6e400003-b5a3-f393-e0a9-e50e24dcca9e"
#define WAVEFORM_CHAR_UUID "6e400004-b5a3-f393-e0a9-e50e24dcca9e"
#define CONTROL_CHAR_UUID "6e400005-b5a3-f393-e0a9-e50e24dcca9e"
#define STATUS_CHAR_UUID "6e400006-b5a3-f393-e0a9-e50e24dcca9e"

// Safety & power configuration (Rev-B defaults preserve standalone bench wiring):
// Set CHG_STAT_PIN to 4 when TP4056 /CHRG open-drain output is wired to GPIO4
// per HARDWARE.md §13.2. Keeping -1 disables the pin check on boards without it.
#ifndef CHG_STAT_PIN
#define CHG_STAT_PIN -1
#endif
// Optional deep-sleep timeout after idle (0 = disabled for bench/continuous use).
#ifndef IDLE_SLEEP_TIMEOUT_MS
#define IDLE_SLEEP_TIMEOUT_MS 0UL
#endif

// ---------------------------------------------------------
// BITMAPS & ANIMATIONS
// ---------------------------------------------------------
const unsigned char bmp_heart_16[] PROGMEM = {
    0x00, 0x00, 0x1c, 0x38, 0x3e, 0x7c, 0x7f, 0xfe, 0x7f, 0xfe, 0x7f,
    0xfe, 0x7f, 0xfe, 0x3f, 0xfc, 0x1f, 0xf8, 0x0f, 0xf0, 0x07, 0xe0,
    0x03, 0xc0, 0x01, 0x80, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00};
// 16x16 Mascot
const unsigned char bmp_mascot_open[] PROGMEM = {
    0x03, 0xc0, 0x0f, 0xf0, 0x1c, 0x38, 0x30, 0x0c, 0x23, 0xc4, 0x63,
    0xc6, 0x40, 0x02, 0x40, 0x02, 0x44, 0x22, 0x48, 0x12, 0x50, 0x0a,
    0x20, 0x04, 0x30, 0x0c, 0x1c, 0x38, 0x0f, 0xf0, 0x03, 0xc0};
const unsigned char bmp_mascot_blink[] PROGMEM = {
    0x03, 0xc0, 0x0f, 0xf0, 0x1c, 0x38, 0x30, 0x0c, 0x20, 0x04, 0x63,
    0xc6, 0x40, 0x02, 0x40, 0x02, 0x44, 0x22, 0x48, 0x12, 0x50, 0x0a,
    0x20, 0x04, 0x30, 0x0c, 0x1c, 0x38, 0x0f, 0xf0, 0x03, 0xc0};

// ---------------------------------------------------------
// ARCHITECTURE ENUMS & STATE
// ---------------------------------------------------------
enum PageState { PAGE_HOME = 0, PAGE_SPO2, PAGE_ECG, PAGE_TEMP, PAGE_SYS };
#define PAGE_COUNT 5
volatile PageState currentPage = PAGE_HOME;

enum SystemState {
  SYS_IDLE = 0,
  MEASURE_SPO2,
  MEASURE_ECG,
  MEASURE_TEMP,
  MEASURE_DUAL
};
volatile SystemState sysState = SYS_IDLE;
unsigned long measurementStartTime = 0;
unsigned long measurementDuration = 0; // 0 = Continuous/Infinite streaming

TwoWire I2C_MAX(1);
Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);
MAX30105 particleSensor;
Adafruit_MLX90614 mlx = Adafruit_MLX90614();

BLEServer *pServer = NULL;
BLECharacteristic *pTelemetryChar = NULL;
BLECharacteristic *pWaveformChar = NULL;
BLECharacteristic *pStatusChar = NULL;
volatile bool deviceConnected = false;

struct BleCtrlCmd {
  uint8_t cmd;
  uint32_t durMs;
  bool hasDur;
};
QueueHandle_t bleCmdQueue = NULL;
SemaphoreHandle_t i2cMaxMutex = NULL;

QueueHandle_t ecgQueue;
hw_timer_t *timer = NULL;
portMUX_TYPE timerMux = portMUX_INITIALIZER_UNLOCKED;

TaskHandle_t Core0Task;
TaskHandle_t Core1Task;
TaskHandle_t AudioTask;

bool mlxFound = false;
bool maxFound = false;
bool bmeFound = false;
bool mpuFound = false;
uint8_t bmeI2cAddr = 0x76;
Bme280Calib bmeCalib = {};
float envTempC = NAN;
float envPressureHpa = NAN;
float envHumidityPct = NAN;
float envBaroDeltaHpa = NAN;
BaroHistoryPure baroHistory;
FallDetectorPure fallDetector;
volatile bool fallAlarmLatched = false;
volatile unsigned long lastActivityMs = 0;
volatile int16_t currentECG = 0;
volatile bool leadOff = false;
volatile uint8_t leadOffDebounceCount = 0;
volatile bool fingerPresent = false;
volatile bool ecgBaselineSeeded = false;

// Shared Vitals (Retained across mode switches)
volatile uint16_t ecg_hr = 0, spo2_hr = 0, current_hr = 0;
volatile uint16_t last_rr_ms =
    0; // last R-R interval in ms (sent in telemetry bytes 6-7)
volatile uint16_t current_spo2 = 0;
volatile uint8_t current_ecg_sqi = 0;
volatile uint8_t current_ppg_sqi = 0;
volatile uint16_t current_ptt_ms = 0;
volatile uint64_t lastEcgRPeakUs = 0;
volatile bool resetEcgSqiRequested = false;
volatile uint8_t maxLedLevel = 0x3C;
volatile DualRateConcordance current_dual_concordance = DUAL_INSUFFICIENT_DATA;
float current_temp = 0.0;
float current_battery_v = 0;
int battery_percent = 0;
// Running (EMA-smoothed) battery voltage. -1 means "not seeded yet" —
// the very first reading initializes it directly instead of blending
// with a bogus 0V starting point.
float battery_v_smoothed = -1.0f;

// Written on Core 0 (processSpO2AndHR / BLE waveform packer), read on
// Core 1 (drawPageSpO2 / drawPageECG / drawPageSys). Same single-writer,
// word-sized rule as the block above.
volatile bool showHeartIcon = false;
volatile unsigned int bleFrames = 0;

// Diagnostics: incremented from the ISR whenever the ECG sample queue is
// full and a sample has to be dropped. Declared up here so it's visible to
// onEcgTimer() below without a forward declaration.
volatile unsigned long ecgQueueDropCount = 0;

// ADC calibration: the bare (3.3/4095)*2 formula reads ~0.2 V low on typical
// boards because the ADC reference and divider are both nominal. esp_adc_cal
// removes the silicon part; BATTERY_CORRECTION_V removes the board part —
// measure once against a multimeter and set it here.
esp_adc_cal_characteristics_t adcChars;
#define BATTERY_CORRECTION_V 0.20f // adjust after first multimeter check
#define BATTERY_DIVIDER 2.0f       // R_top == R_bottom divider

// ECG DSP state moved to dsp_pure.h (shared with unit tests).
// OLED waveform ring buffer holds raw filtered counts (peak-preserving 4:1
// decimation @ 62.5 Hz -> ~2.05 s window) so drawPageECG() can auto-scale
// cleanly without clipping peaks.
volatile int16_t ecgHistory[128] = {0};
volatile uint8_t ecgHead = 0;
uint8_t ecgDecimator = 0;
int16_t ecgPeakAccum = 0;

// SpO2 DSP
long ir_avg = 0;
unsigned long last_spo2_beat = 0;

// UI State
unsigned long bootTime = 0;

// Non-blocking median-of-5 temperature sampling state (Core 1 only —
// see the note in core1TaskFunction()'s measurement-timer block for why
// this deliberately isn't moved to Core 0).
float tempSamples[5];
uint8_t tempSampleCount = 0;
unsigned long tempLastSampleTime = 0;

// ---------------------------------------------------------
// SHARED PER-PAGE ANIMATION STATE
// ---------------------------------------------------------
// UI-only timestamps/flags read and written exclusively on Core 1
// (the display/telemetry task), except where noted.
#define ANIM_STING_MS 400    // "measurement started" sting duration
#define ANIM_COMPLETE_MS 600 // "reading finalized" celebration duration
#define ANIM_BLE_MS 500      // BLE connect/disconnect flash duration
#define LOW_BATTERY_PCT 15   // battery_percent threshold for the warning overlay

// While a "burst" is active, core1TaskFunction() redraws at ~20 Hz instead
// of the normal 4 Hz so short animations (the sting, the completion pop,
// button feedback) get enough frames to read as motion.
// Outside a burst window the display stays at 4 Hz so BLE telemetry is
// never starved.
#define ANIM_BURST_FPS_MS 50
unsigned long animBurstUntil =
    0; // millis() timestamp; redraw fast until this time

unsigned long measurementStartAnimTime =
    0; // set by powerSensors() when a measurement begins
unsigned long measurementCompleteAnimTime =
    0; // set when a measurement finalizes
PageState measurementCompletePage =
    PAGE_HOME; // which page's reading just finalized (PAGE_HOME = none yet)

bool lastDeviceConnectedSeen =
    false; // Core-1-local copy, used only to detect edges
bool bleStateChangeValid = false; // prevents false "BLE LOST" banner on early boot skip
unsigned long bleStateChangeAnimTime = 0;
bool bleStateChangeWasConnect = false;

// Rev-B UI state (Core 1 only)
bool forceDisplayRedraw = false; // immediate redraw on page switch (no wipe lag)
char toastText[24] = {0};        // short on-screen message ("HOLD BTN1 TO STOP")
unsigned long toastUntil = 0;
bool sndSkipStopCue = false; // set when a finish/stop already played its own sound
bool muteDirty = false;      // sound setting changed, waiting to be saved to flash
unsigned long muteChangedAt = 0;

// ---------------------------------------------------------
// BUTTON + SOUND TYPES / DATA  (defined before any function on purpose:
// the Arduino IDE auto-generates prototypes and needs the types first)
// ---------------------------------------------------------
#define BTN_COUNT 3
#define BTN_DEBOUNCE_MS 25 // contact must be stable this long
#define BTN_LONG_MS 800    // hold time that counts as a long press
enum BtnId : uint8_t { BTNID_START = 0, BTNID_NEXT = 1, BTNID_BACK = 2 };
enum BtnEvent : uint8_t { BTNEV_NONE = 0, BTNEV_SHORT = 1, BTNEV_LONG = 2 };

struct BtnState {
  bool raw;                // last raw reading (true = pressed)
  bool stable;             // debounced state
  unsigned long rawChangedAt;
  unsigned long downAt;
  bool longFired;
  bool ignoreUntilRelease; // button was already held at power-up
};
const uint8_t btnPins[BTN_COUNT] = {BTN_START_PIN, BTN_NEXT_PIN, BTN_BACK_PIN};
BtnState btnState[BTN_COUNT];
QueueHandle_t btnEventQueue = NULL; // audio/input task -> Core 1 (1 byte: id<<4 | event)

struct ToneNote {
  uint16_t freq; // Hz, 0 = rest
  uint16_t ms;
};
struct ToneMelody {
  const ToneNote *notes;
  uint8_t len;
  uint8_t prio; // higher priority interrupts lower; lower is dropped while busy
};
struct SndReq {
  uint8_t id;
  uint16_t arg; // SND_BEAT: pitch in Hz
};

enum SoundId : uint8_t {
  SND_POWER_ON = 0,
  SND_READY,
  SND_TICK,
  SND_LOGO,
  SND_CLICK,
  SND_BACK,
  SND_HOME,
  SND_START,
  SND_STOP,
  SND_COMPLETE,
  SND_FINGER_ON,
  SND_FINGER_OFF,
  SND_LOCKED,
  SND_LEAD_OFF,
  SND_LEAD_OK,
  SND_BLE_ON,
  SND_BLE_OFF,
  SND_LOW_BATT,
  SND_DENIED,
  SND_MUTE,
  SND_UNMUTE,
  SND_BEAT,
  SND_STARTUP_SONG,
  SND_COUNT,
  SND_CMD_STOP = 250 // not a sound: silence the buzzer and flush the queue
};

// Passive buzzers are loudest around 2-4 kHz, so every melody lives in the
// C6..G7 range (1 kHz - 3.1 kHz). Gaps are {0, ms} rests.
const ToneNote M_POWER_ON[] = {{1319, 70}, {0, 90}, {1568, 70}, {0, 90}, {2093, 90}};
// Calm, lyrical C-major startup melody (~4.0 s total) paced to accompany
// the boot visuals continuously from the first title reveal through
// diagnostics without rushed rapid-fire chirps.
const ToneNote M_STARTUP_SONG[] = {
    {1047, 190}, {0, 40},   // C6 — warm open
    {1319, 190}, {0, 40},   // E6
    {1568, 220}, {0, 45},   // G6
    {2093, 380}, {0, 140},  // C7 — phrase 1 hold
    {1760, 190}, {0, 40},   // A6 — gentle step
    {1568, 190}, {0, 40},   // G6
    {1319, 210}, {0, 45},   // E6
    {1568, 380}, {0, 160},  // G6 — phrase 2 settle
    {1397, 180}, {0, 35},   // F6 — reassuring resolve
    {1319, 180}, {0, 35},   // E6
    {1175, 200}, {0, 40},   // D6
    {1568, 220}, {0, 45},   // G6
    {2093, 560}             // C7 — sustained resolve
};
const ToneNote M_READY[] = {{1568, 70}, {0, 15}, {2093, 70}, {0, 15},
                            {2637, 70}, {0, 15}, {3136, 220}};
const ToneNote M_TICK[] = {{2093, 22}};
const ToneNote M_LOGO[] = {{2093, 40}, {0, 10}, {2637, 90}};
const ToneNote M_CLICK[] = {{2400, 18}};
const ToneNote M_BACK[] = {{1800, 18}};
const ToneNote M_HOME[] = {{2093, 28}, {0, 12}, {1568, 45}};
const ToneNote M_START[] = {{1568, 55}, {0, 10}, {2093, 55}, {0, 10}, {2637, 110}};
const ToneNote M_STOP[] = {{2093, 65}, {0, 10}, {1568, 65}, {0, 10}, {1175, 140}};
const ToneNote M_COMPLETE[] = {{1568, 80}, {0, 15}, {2093, 80}, {0, 15},
                               {2637, 80}, {0, 15}, {3136, 280}};
const ToneNote M_FINGER_ON[] = {{2093, 35}, {0, 20}, {2637, 45}};
const ToneNote M_FINGER_OFF[] = {{2637, 35}, {0, 20}, {1760, 60}};
const ToneNote M_LOCKED[] = {{2349, 50}, {0, 15}, {3136, 150}};
const ToneNote M_LEAD_OFF[] = {{1760, 90}, {0, 70}, {1760, 90}, {0, 70}, {1760, 90}};
const ToneNote M_LEAD_OK[] = {{2349, 40}};
const ToneNote M_BLE_ON[] = {{1760, 40}, {0, 25}, {2349, 70}};
const ToneNote M_BLE_OFF[] = {{2349, 40}, {0, 25}, {1319, 90}};
const ToneNote M_LOW_BATT[] = {{1760, 100}, {0, 60}, {1319, 100}, {0, 60}, {988, 220}};
const ToneNote M_DENIED[] = {{1100, 60}, {0, 35}, {1100, 60}};
const ToneNote M_MUTE[] = {{2093, 40}, {0, 10}, {1319, 90}};
const ToneNote M_UNMUTE[] = {{1319, 40}, {0, 10}, {2093, 90}};

#define MEL(a, p) {a, (uint8_t)(sizeof(a) / sizeof(a[0])), p}
// ORDER MUST MATCH enum SoundId.
const ToneMelody MELODIES[SND_COUNT] = {
    MEL(M_POWER_ON, 5),   // SND_POWER_ON
    MEL(M_READY, 5),      // SND_READY
    MEL(M_TICK, 3),       // SND_TICK
    MEL(M_LOGO, 3),       // SND_LOGO
    MEL(M_CLICK, 2),      // SND_CLICK
    MEL(M_BACK, 2),       // SND_BACK
    MEL(M_HOME, 2),       // SND_HOME
    MEL(M_START, 4),      // SND_START
    MEL(M_STOP, 4),       // SND_STOP
    MEL(M_COMPLETE, 4),   // SND_COMPLETE
    MEL(M_FINGER_ON, 3),  // SND_FINGER_ON
    MEL(M_FINGER_OFF, 3), // SND_FINGER_OFF
    MEL(M_LOCKED, 3),     // SND_LOCKED
    MEL(M_LEAD_OFF, 3),   // SND_LEAD_OFF
    MEL(M_LEAD_OK, 3),    // SND_LEAD_OK
    MEL(M_BLE_ON, 3),     // SND_BLE_ON
    MEL(M_BLE_OFF, 3),    // SND_BLE_OFF
    MEL(M_LOW_BATT, 3),   // SND_LOW_BATT
    MEL(M_DENIED, 3),     // SND_DENIED
    MEL(M_MUTE, 4),       // SND_MUTE
    MEL(M_UNMUTE, 4),     // SND_UNMUTE
    {nullptr, 0, 1},      // SND_BEAT (built on the fly, pitch comes from the request)
    MEL(M_STARTUP_SONG, 5)// SND_STARTUP_SONG (startup song)
};

QueueHandle_t sndQueue = NULL; // anyone -> audio task
volatile bool soundMuted = false;
Preferences prefs;

// Audio-task-private playback state (never touched from another task)
ToneNote beatNote = {2200, 18};
const ToneNote *pNotes = nullptr;
uint8_t pLen = 0, pIdx = 0, pPrio = 0;
bool pActive = false;
unsigned long pNoteEnd = 0;

// Forward decls (explicit, so the sketch also builds outside the Arduino IDE)
float easeOutCubic(float t);
void drawBootCheck(int x, int y);
void powerSensors(SystemState targetMode);
void startSession(SystemState mode, PageState page, unsigned long durMs);
bool isChargerConnected();
void resetPpgDsp();
void resetEcgHistory();
void resetEcgWaveformPacker(); // defined near core0TaskFunction, used by powerSensors()
void sndPlay(uint8_t id);
void sndPlayArg(uint8_t id, uint16_t arg);
void sndStop();

#ifdef ENABLE_BENCH_SIM
volatile uint16_t simHrBpm = 74;
volatile uint8_t simSpo2Pct = 98;
volatile uint8_t simProfile = SIM_ECG_NSR;
volatile bool simLeadOff = false;
volatile bool simFingerPresent = true;
volatile bool simLowPerfusion = false;
float simBodyTempC = 36.8f;
uint8_t simBatteryPct = 88;

static void handleSimSerialCommand() {
  if (!Serial.available())
    return;
  char buf[48];
  size_t n = Serial.readBytesUntil('\n', buf, sizeof(buf) - 1);
  buf[n] = '\0';
  if (strncmp(buf, "SIM ", 4) != 0)
    return;
  const char *arg = buf + 4;
  if (strncmp(arg, "HR=", 3) == 0) {
    simHrBpm = (uint16_t)constrain(atoi(arg + 3), 40, 190);
  } else if (strncmp(arg, "SPO2=", 5) == 0) {
    simSpo2Pct = (uint8_t)constrain(atoi(arg + 5), 70, 100);
  } else if (strncmp(arg, "TEMP=", 5) == 0) {
    simBodyTempC = constrain((float)atof(arg + 5), 32.0f, 42.0f);
  } else if (strncmp(arg, "PROFILE=", 8) == 0) {
    simProfile = (uint8_t)constrain(atoi(arg + 8), 0, 4);
  } else if (strncmp(arg, "LEADOFF=", 8) == 0) {
    simLeadOff = (atoi(arg + 8) != 0);
  } else if (strncmp(arg, "FINGER=", 7) == 0) {
    simFingerPresent = (atoi(arg + 7) != 0);
  } else if (strncmp(arg, "LOWPERF=", 8) == 0) {
    simLowPerfusion = (atoi(arg + 8) != 0);
  } else if (strncmp(arg, "BATT=", 5) == 0) {
    simBatteryPct = (uint8_t)constrain(atoi(arg + 5), 5, 100);
  } else if (strncmp(arg, "FALL", 4) == 0) {
    uint32_t now = millis();
    fallDetector.feedSample(1.2f, now);
    fallDetector.feedSample(1.2f, now + 110);
    fallDetector.feedSample(32.0f, now + 220);
    fallAlarmLatched = true;
  } else if (strncmp(arg, "STORM=", 6) == 0) {
    envBaroDeltaHpa = (float)atof(arg + 6);
  }
  Serial.printf("[SIM] HR=%u SpO2=%u Temp=%.1f LeadOff=%d Finger=%d Storm=%.2f\n",
                simHrBpm, simSpo2Pct, simBodyTempC, (int)simLeadOff,
                (int)simFingerPresent, isnan(envBaroDeltaHpa) ? 0.0f : envBaroDeltaHpa);
}
#endif

// ---------------------------------------------------------
// WIRE REGISTER HELPERS + MPU6050 / BME280 / SAFETY INTERLOCKS (Core 1 only)
// ---------------------------------------------------------
static bool wireWriteReg(uint8_t addr, uint8_t reg, uint8_t val) {
  Wire.beginTransmission(addr);
  Wire.write(reg);
  Wire.write(val);
  return Wire.endTransmission(true) == 0;
}

static bool wireReadBytes(uint8_t addr, uint8_t startReg, uint8_t *buf,
                          uint8_t len) {
  Wire.beginTransmission(addr);
  Wire.write(startReg);
  if (Wire.endTransmission(true) != 0)
    return false;
  uint8_t got = Wire.requestFrom(addr, len);
  if (got != len)
    return false;
  for (uint8_t i = 0; i < len; i++) {
    buf[i] = (uint8_t)Wire.read();
  }
  return true;
}

bool isChargerConnected() {
  if (CHG_STAT_PIN < 0)
    return false;
  return digitalRead(CHG_STAT_PIN) == LOW;
}

void enterSafeDeepSleep() {
#if IDLE_SLEEP_TIMEOUT_MS > 0
  powerSensors(SYS_IDLE);
  if (display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDR)) {
    display.ssd1306_command(SSD1306_DISPLAYOFF);
  }
  // Wake active-LOW on BTN_NEXT_PIN (GPIO13 / RTC_GPIO14). Never enable an RTC
  // pull-up on GPIO12 (MTDI flash-voltage strap) across deep sleep.
  esp_sleep_enable_ext0_wakeup((gpio_num_t)BTN_NEXT_PIN, 0);
  esp_deep_sleep_start();
#endif
}

bool mpuInit() {
  uint8_t who = 0;
  if (!wireReadBytes(0x68, 0x75, &who, 1))
    return false;
  // Standard MPU6050 = 0x68, MPU6500/9250/clones = 0x70/0x71/0x73/0x98
  if ((who & 0x7E) != 0x68 && who != 0x70 && who != 0x71 && who != 0x73) {
    Serial.printf("[IMU] Unexpected WHO_AM_I=0x%02X at 0x68\n", who);
    return false;
  }
  if (!wireWriteReg(0x68, 0x6B, 0x00)) // PWR_MGMT_1: wake up
    return false;
  delay(5);
  if (!wireWriteReg(0x68, 0x1C, 0x10)) // ACCEL_CONFIG: AFS_SEL=2 (+-8g, 4096 LSB/g)
    return false;
  fallDetector.reset();
  Serial.printf("[IMU] MPU initialized (WHO_AM_I=0x%02X, +-8g)\n", who);
  return true;
}

void mpuPoll(unsigned long nowMs) {
  if (!mpuFound)
    return;
  uint8_t raw[6];
  if (!wireReadBytes(0x68, 0x3B, raw, 6))
    return;
  int16_t ax = (int16_t)((raw[0] << 8) | raw[1]);
  int16_t ay = (int16_t)((raw[2] << 8) | raw[3]);
  int16_t az = (int16_t)((raw[4] << 8) | raw[5]);
  float mag = accelMagnitudeMs2(ax, ay, az, 4096.0f);
  if (fallDetector.feedSample(mag, (uint32_t)nowMs)) {
    lastActivityMs = nowMs;
    Serial.printf("[FALL] Impact detected! Peak=%.2f m/s^2\n",
                  fallDetector.peakMagnitudeMs2);
  }
  fallAlarmLatched = fallDetector.isFallLatched((uint32_t)nowMs);
}

bool bmeInit(uint8_t addr) {
  uint8_t chipId = 0;
  if (!wireReadBytes(addr, 0xD0, &chipId, 1))
    return false;
  if (chipId != 0x60 && chipId != 0x58) {
    Serial.printf("[ENV] Unexpected chipId=0x%02X at 0x%02X\n", chipId, addr);
    return false;
  }
  memset(&bmeCalib, 0, sizeof(bmeCalib));
  bmeCalib.hasHumidity = (chipId == 0x60);

  uint8_t tp[26];
  if (!wireReadBytes(addr, 0x88, tp, 26))
    return false;
  bmeCalib.dig_T1 = (uint16_t)(tp[0] | (tp[1] << 8));
  bmeCalib.dig_T2 = (int16_t)(tp[2] | (tp[3] << 8));
  bmeCalib.dig_T3 = (int16_t)(tp[4] | (tp[5] << 8));
  bmeCalib.dig_P1 = (uint16_t)(tp[6] | (tp[7] << 8));
  bmeCalib.dig_P2 = (int16_t)(tp[8] | (tp[9] << 8));
  bmeCalib.dig_P3 = (int16_t)(tp[10] | (tp[11] << 8));
  bmeCalib.dig_P4 = (int16_t)(tp[12] | (tp[13] << 8));
  bmeCalib.dig_P5 = (int16_t)(tp[14] | (tp[15] << 8));
  bmeCalib.dig_P6 = (int16_t)(tp[16] | (tp[17] << 8));
  bmeCalib.dig_P7 = (int16_t)(tp[18] | (tp[19] << 8));
  bmeCalib.dig_P8 = (int16_t)(tp[20] | (tp[21] << 8));
  bmeCalib.dig_P9 = (int16_t)(tp[22] | (tp[23] << 8));
  bmeCalib.dig_H1 = tp[25]; // register 0xA1

  if (bmeCalib.hasHumidity) {
    uint8_t hc[7];
    if (!wireReadBytes(addr, 0xE1, hc, 7))
      return false;
    bmeCalib.dig_H2 = (int16_t)(hc[0] | (hc[1] << 8));
    bmeCalib.dig_H3 = hc[2];
    bmeCalib.dig_H4 = (int16_t)((((int8_t)hc[3]) << 4) | (hc[4] & 0x0F));
    bmeCalib.dig_H5 = (int16_t)((((int8_t)hc[5]) << 4) | (hc[4] >> 4));
    bmeCalib.dig_H6 = (int8_t)hc[6];
    wireWriteReg(addr, 0xF2, 0x01); // ctrl_hum: osrs_h x1 (must precede ctrl_meas)
  }
  wireWriteReg(addr, 0xF5, 0xA0); // config: 1000ms standby, filter off
  wireWriteReg(addr, 0xF4, 0x27); // ctrl_meas: osrs_t x1, osrs_p x1, normal mode
  baroHistory.reset();
  Serial.printf("[ENV] %s initialized at 0x%02X\n",
                bmeCalib.hasHumidity ? "BME280" : "BMP280", addr);
  return true;
}

void bmePoll(unsigned long nowMs) {
  if (!bmeFound)
    return;
  uint8_t raw[8];
  if (!wireReadBytes(bmeI2cAddr, 0xF7, raw, 8))
    return;
  int32_t adcP = ((int32_t)raw[0] << 12) | ((int32_t)raw[1] << 4) | (raw[2] >> 4);
  int32_t adcT = ((int32_t)raw[3] << 12) | ((int32_t)raw[4] << 4) | (raw[5] >> 4);
  int32_t adcH = ((int32_t)raw[6] << 8) | raw[7];
  Bme280Reading r = compensateBme280(bmeCalib, adcT, adcP, adcH);
  if (!r.valid)
    return;
  envTempC = r.tempC;
  envPressureHpa = r.pressureHpa;
  envHumidityPct = r.hasHumidity ? r.humidityPct : NAN;
  baroHistory.addSample(r.pressureHpa, (uint32_t)nowMs);
  envBaroDeltaHpa = baroHistory.delta3hHpa((uint32_t)nowMs);
}

/// eFuse-calibrated battery read: 8-sample average against the calibrated
/// ADC, divider reversed, then the board correction applied. Returns volts.
/// Samples are spaced ~1 ms apart (instead of back-to-back) since the
/// ESP32 ADC is noisiest when hammered with zero settling time between
/// reads on a high-impedance divider source.
float readBatteryVoltage() {
  uint32_t raw = 0;
  for (int i = 0; i < 8; i++) {
    raw += analogRead(BATTERY_PIN);
    delayMicroseconds(1000);
  }
  raw /= 8;
  float v = esp_adc_cal_raw_to_voltage(raw, &adcChars) / 1000.0f; // mV -> V
  return v * BATTERY_DIVIDER + BATTERY_CORRECTION_V;
}

// ---------------------------------------------------------
// STATUS LED (single on-board LED, LED_PIN) — priority order:
//   1) During an active measurement (SpO2/ECG), the LED pulses in sync
//      with each detected heartbeat (mirrors showHeartIcon exactly).
//   2) Otherwise, a short blink pattern plays once right after a BLE
//      connect/disconnect edge — 2 quick blinks for "connected", 4 for
//      "disconnected".
//   3) Otherwise the LED stays off (idle -> saves power on a wearable).
// Driven from timestamps checked every core1TaskFunction() loop pass —
// no delay()s here, so it can never stall the display or BLE telemetry.
// ---------------------------------------------------------
#define LED_BLE_BLINK_ON_MS 120
#define LED_BLE_BLINK_OFF_MS 120
unsigned long ledBleBlinkStartTime = 0;
int ledBleBlinkPulsesLeft =
    0; // 0 = no pattern playing; set to 2 (connect) or 4 (disconnect)
unsigned long ledButtonFlashUntil = 0; // tactile optical feedback on button click

// Called once per core1TaskFunction() loop iteration.
void updateStatusLed(unsigned long ms) {
  // 1) Active measurement: heartbeat pulse
  if (sysState == MEASURE_SPO2 || sysState == MEASURE_ECG ||
      sysState == MEASURE_DUAL) {
    digitalWrite(LED_PIN, showHeartIcon ? HIGH : LOW);
    return;
  }
  // 2) Button press flash (35 ms tactile optical confirmation)
  if (ms < ledButtonFlashUntil) {
    digitalWrite(LED_PIN, HIGH);
    return;
  }
  // 3) BLE connect/disconnect pulse pattern
  if (ledBleBlinkPulsesLeft > 0) {
    unsigned long elapsed = ms - ledBleBlinkStartTime;
    const unsigned long cycleMs = LED_BLE_BLINK_ON_MS + LED_BLE_BLINK_OFF_MS;
    unsigned long totalMs = (unsigned long)ledBleBlinkPulsesLeft * cycleMs;
    if (elapsed >= totalMs) {
      ledBleBlinkPulsesLeft = 0;
      digitalWrite(LED_PIN, LOW);
      return;
    }
    digitalWrite(LED_PIN,
                 (elapsed % cycleMs) < LED_BLE_BLINK_ON_MS ? HIGH : LOW);
    return;
  }
  // 4) Idle heartbeat beacon: soft 25 ms flash every 2.5 seconds
  // so the user easily sees the wearable is powered and active in the dark
  unsigned long idlePhase = ms % 2500;
  if (idlePhase < 25) {
    digitalWrite(LED_PIN, HIGH);
    return;
  }
  digitalWrite(LED_PIN, LOW);
}

// Smooth 0..1 "breathing" value from a sine wave with the given period (ms).
// Shared by the home-page idle ring, the low-battery pulse and the
// lead-off prompt so they all read as the same animation language.
float breathe01(unsigned long ms, unsigned long periodMs) {
  return (sinf(2.0f * PI * (float)(ms % periodMs) / (float)periodMs) + 1.0f) *
         0.5f;
}

// True while ANY of the three buttons is held (active-LOW) — used only to
// let the boot animation be skipped early; normal operation goes through the
// debounced button task further down.
inline bool bootSkipRequested() {
  return digitalRead(BTN_START_PIN) == LOW || digitalRead(BTN_NEXT_PIN) == LOW ||
         digitalRead(BTN_BACK_PIN) == LOW;
}

// ---------------------------------------------------------
// BUZZER DRIVER + SOUND ENGINE + BUTTON POLLING (one small task)
// ---------------------------------------------------------
// WHY A SEPARATE TASK: display.display() blocks Core 1 for ~25 ms per frame.
// Polling buttons / ending beeps from that loop would stretch every note
// and could miss quick taps. This task wakes every 5 ms, so notes are
// timed accurately and a tap of ~40 ms is never missed — and it works
// during the (delay()-based) boot animation too.
// Priority 2 on Core 1, ~3 digitalReads per wake-up: negligible CPU.

void buzzerBegin() {
#if BUZZER_ACTIVE
  pinMode(BUZZER_PIN, OUTPUT);
  digitalWrite(BUZZER_PIN, LOW);
#elif ESP_ARDUINO_VERSION_MAJOR >= 3
  ledcAttach(BUZZER_PIN, 2000, BUZZER_PWM_BITS);
  ledcWriteTone(BUZZER_PIN, 0);
#else
  ledcSetup(BUZZER_LEDC_CH, 2000, BUZZER_PWM_BITS);
  ledcAttachPin(BUZZER_PIN, BUZZER_LEDC_CH);
  ledcWriteTone(BUZZER_LEDC_CH, 0);
#endif
}

// freq > 0: sound that pitch (50% duty = loudest); 0: silence (pin idles LOW).
void buzzerHw(uint16_t freq) {
#if BUZZER_ACTIVE
  digitalWrite(BUZZER_PIN, freq ? HIGH : LOW);
#elif ESP_ARDUINO_VERSION_MAJOR >= 3
  ledcWriteTone(BUZZER_PIN, freq);
#else
  ledcWriteTone(BUZZER_LEDC_CH, freq);
#endif
}

// ---- public sound API: safe from any task (non-blocking, drops if queue full)
void sndPlayArg(uint8_t id, uint16_t arg) {
  if (sndQueue == NULL)
    return;
  SndReq r;
  r.id = id;
  r.arg = arg;
  xQueueSend(sndQueue, &r, 0);
}
void sndPlay(uint8_t id) { sndPlayArg(id, 0); }
void sndStop() { sndPlayArg(SND_CMD_STOP, 0); }

// ---- everything below runs ONLY inside the audio/input task
void audioApplyNote() {
  buzzerHw(pNotes[pIdx].freq);
}

void audioSilence() {
  buzzerHw(0);
  pActive = false;
}

void audioHandleRequest(const SndReq &r, unsigned long now) {
  if (r.id == SND_CMD_STOP) {
    audioSilence();
    if (sndQueue)
      xQueueReset(sndQueue);
    return;
  }
  if (r.id >= SND_COUNT)
    return;
  if (soundMuted && r.id != SND_MUTE)
    return; // muted: only the "muted" confirmation cue is allowed
  const ToneNote *notes;
  uint8_t len, prio;
  if (r.id == SND_BEAT) {
    beatNote.freq = r.arg ? r.arg : 2200;
    beatNote.ms = 18;
    notes = &beatNote;
    len = 1;
    prio = MELODIES[SND_BEAT].prio;
  } else {
    notes = MELODIES[r.id].notes;
    len = MELODIES[r.id].len;
    prio = MELODIES[r.id].prio;
  }
  if (pActive && prio < pPrio)
    return; // something more important is playing — drop this one
  pNotes = notes;
  pLen = len;
  pIdx = 0;
  pPrio = prio;
  pActive = true;
  pNoteEnd = now + notes[0].ms;
  audioApplyNote();
}

void audioService(unsigned long now) {
  if (!pActive)
    return;
  if ((int32_t)(now - pNoteEnd) < 0)
    return;
  pIdx++;
  if (pIdx >= pLen) {
    audioSilence();
    return;
  }
  pNoteEnd += pNotes[pIdx].ms; // accumulate from the planned end: no drift
  audioApplyNote();
}

void pushBtnEvent(uint8_t id, uint8_t ev) {
  if (btnEventQueue == NULL)
    return;
  uint8_t code = (uint8_t)((id << 4) | (ev & 0x0F));
  xQueueSend(btnEventQueue, &code, 0);
}

void btnInit() {
  for (uint8_t i = 0; i < BTN_COUNT; i++) {
    bool pressed = (digitalRead(btnPins[i]) == LOW);
    btnState[i].raw = pressed;
    btnState[i].stable = pressed;
    btnState[i].rawChangedAt = millis();
    btnState[i].downAt = millis();
    btnState[i].longFired = false;
    // A button that is already held when the task starts (e.g. the user is
    // holding it to skip the boot intro) must not turn into an action.
    btnState[i].ignoreUntilRelease = pressed;
  }
}

// Level-based debounce: a change must stay put for BTN_DEBOUNCE_MS.
// Short press fires on RELEASE (so a long press never also fires a short
// one); long press fires the moment BTN_LONG_MS is reached while held.
void btnPoll(unsigned long now) {
  for (uint8_t i = 0; i < BTN_COUNT; i++) {
    BtnState &b = btnState[i];
    bool raw = (digitalRead(btnPins[i]) == LOW);
    if (raw != b.raw) {
      b.raw = raw;
      b.rawChangedAt = now;
    }
    if (raw != b.stable && (now - b.rawChangedAt) >= BTN_DEBOUNCE_MS) {
      b.stable = raw;
      if (raw) {
        b.downAt = now;
        b.longFired = false;
      } else {
        if (b.ignoreUntilRelease)
          b.ignoreUntilRelease = false;
        else if (!b.longFired)
          pushBtnEvent(i, BTNEV_SHORT);
      }
    }
    if (b.stable && !b.longFired && !b.ignoreUntilRelease &&
        (now - b.downAt) >= BTN_LONG_MS) {
      b.longFired = true;
      pushBtnEvent(i, BTNEV_LONG);
    }
  }
}

void audioInputTaskFunction(void *pvParameters) {
  btnInit();
  TickType_t period = pdMS_TO_TICKS(5);
  if (period < 1)
    period = 1;
  TickType_t lastWake = xTaskGetTickCount();
  for (;;) {
    unsigned long now = millis();
    SndReq r;
    while (sndQueue != NULL && xQueueReceive(sndQueue, &r, 0) == pdTRUE)
      audioHandleRequest(r, now);
    audioService(now);
    btnPoll(now);
    vTaskDelayUntil(&lastWake, period);
  }
}

// ---------------------------------------------------------
// ANIMATION / UI HELPERS (Core 1)
// ---------------------------------------------------------

// Ask the display loop for a quick redraw burst so a button press feels
// instant instead of waiting for the next 4 Hz refresh.
void uiKick(unsigned long now) {
  unsigned long until = now + 150;
  if (until > animBurstUntil)
    animBurstUntil = until;
}

void showToast(const char *msg, unsigned long durMs, unsigned long now) {
  strncpy(toastText, msg, sizeof(toastText) - 1);
  toastText[sizeof(toastText) - 1] = 0;
  toastUntil = now + durMs;
  uiKick(now);
}

void changePage(int dir, unsigned long now) {
  int p = ((int)currentPage + dir + PAGE_COUNT) % PAGE_COUNT;
  currentPage = (PageState)p;
  toastUntil = 0; // clear any old toast so page dots show cleanly on new page
  toastText[0] = 0;
  forceDisplayRedraw = true;
  uiKick(now);
}

void goHome(unsigned long now) {
  currentPage = PAGE_HOME;
  toastUntil = 0;
  toastText[0] = 0;
  forceDisplayRedraw = true;
  uiKick(now);
}

// Small radial "powering on" sting shown for ANIM_STING_MS right after a
// measurement starts — bounded strictly inside the body zone (y=12..53) so
// it never touches headers or the bottom bar.
void drawStartSting(unsigned long ms, const char *label) {
  float t = (float)(ms - measurementStartAnimTime) / (float)ANIM_STING_MS;
  if (t > 1.0f)
    t = 1.0f;
  int r = 4 + (int)(easeOutCubic(t) * 14); // max r=18 -> y=14..50
  display.drawCircle(64, 32, r, SSD1306_WHITE);
  if (r > 4)
    display.drawCircle(64, 32, r - 4, SSD1306_WHITE);
  // Pulsing inner fill: a smaller filled circle that throbs while expanding
  int innerR = (int)(r * 0.25f + breathe01(ms, 200) * r * 0.12f);
  if (innerR > 1 && innerR < r - 5)
    display.fillCircle(64, 32, innerR, SSD1306_WHITE);
  // Corner sparkle dots that stay inside y=12..52
  if (r > 8) {
    int sparkR = r + 2;
    display.drawPixel(64 + sparkR, 32, SSD1306_WHITE);
    display.drawPixel(64 - sparkR, 32, SSD1306_WHITE);
    display.drawPixel(64, 32 + sparkR, SSD1306_WHITE);
    display.drawPixel(64, 32 - sparkR, SSD1306_WHITE);
  }
  display.setTextSize(1);
  int16_t bx, by;
  uint16_t bw, bh;
  display.getTextBounds(label, 0, 0, &bx, &by, &bw, &bh);
  display.fillRect(64 - bw / 2 - 2, 28, bw + 4, 10, SSD1306_BLACK);
  display.setCursor(64 - bw / 2, 29);
  display.print(label);
}

// True while a "reading finalized" celebration should be shown instead
// of (or on top of) a page's normal idle/summary view.
bool justCompleted(PageState page, unsigned long ms) {
  return measurementCompletePage == page &&
         (ms - measurementCompleteAnimTime) < ANIM_COMPLETE_MS;
}

// Quick checkmark + pop-ring flash, bounded inside y=14..50 so it never
// collides with the header or bottom page dots.
void drawCompleteCelebration(unsigned long ms) {
  float t = (float)(ms - measurementCompleteAnimTime) / (float)ANIM_COMPLETE_MS;
  if (t > 1.0f)
    t = 1.0f;
  float pop = 1.0f - fabsf(t - 0.3f) * 1.6f;
  if (pop < 0.35f)
    pop = 0.35f;
  int r = (int)(10 * pop);
  display.drawCircle(64, 24, r, SSD1306_WHITE);
  drawBootCheck(60, 21);
  display.setTextSize(1);
  display.setCursor(25, 42);
  display.print("READING SAVED");
}

// Pulsing "reattach electrode" prompt for the ECG page's leads-off
// state — bounded inside body zone y=12..53.
void drawLeadOffPrompt(unsigned long ms) {
  float p = breathe01(ms, 900);
  int r = 6 + (int)(p * 4); // max r=10 -> top line min y=12
  display.drawCircle(64, 26, r, SSD1306_WHITE);
  display.drawLine(61, 26 - r - 4, 61, 26 - r + 1, SSD1306_WHITE);
  display.drawLine(67, 26 - r - 4, 67, 26 - r + 1, SSD1306_WHITE);
  display.setTextSize(1);
  const char *msg = "REATTACH ELECTRODE";
  int16_t bx, by;
  uint16_t bw, bh;
  display.getTextBounds(msg, 0, 0, &bx, &by, &bw, &bh);
  display.setCursor(64 - bw / 2, 43);
  display.print(msg);
}

// Small pulsing warning badge, top-right corner (x=112..127, y=1..7), drawn on
// top of whichever page is active once battery_percent drops below
// LOW_BATTERY_PCT. Every page header stops at x<=109 so it never overlaps.
void drawLowBatteryOverlay(unsigned long ms) {
  if (battery_percent >= LOW_BATTERY_PCT)
    return;
  if (breathe01(ms, 1000) < 0.5f)
    return; // blink: visible ~half the cycle
  display.drawRect(112, 1, 14, 7, SSD1306_WHITE);
  display.fillRect(126, 3, 2, 3, SSD1306_WHITE); // terminal nub
  display.fillRect(113, 2, 3, 5, SSD1306_WHITE); // low fill = warning look
}

// Brief "LINKED"/"LOST" banner in the reserved footer (y=54..63), clearing the
// entire footer row first so page dots or progress bars never peek through.
void drawBleStateChangeOverlay(unsigned long ms) {
  if (!bleStateChangeValid || (ms - bleStateChangeAnimTime >= ANIM_BLE_MS))
    return;
  const char *msg = bleStateChangeWasConnect ? "BLE LINKED" : "BLE LOST";
  display.fillRect(0, 54, 128, 10, SSD1306_BLACK);
  display.setTextSize(1);
  int16_t bx, by;
  uint16_t bw, bh;
  display.getTextBounds(msg, 0, 0, &bx, &by, &bw, &bh);
  int x = 64 - bw / 2;
  display.drawRect(x - 4, 54, bw + 8, 10, SSD1306_WHITE);
  display.setCursor(x, 55);
  display.print(msg);
}

// Short message box in the reserved footer (y=54..63), clearing the entire
// footer strip first so page dots/progress bars never collide on the sides.
void drawToastOverlay(unsigned long ms) {
  if (ms >= toastUntil || toastText[0] == 0)
    return;
  if (bleStateChangeValid && (ms - bleStateChangeAnimTime < ANIM_BLE_MS))
    return;
  display.fillRect(0, 54, 128, 10, SSD1306_BLACK);
  display.setTextSize(1);
  int16_t bx, by;
  uint16_t bw, bh;
  display.getTextBounds(toastText, 0, 0, &bx, &by, &bw, &bh);
  int x = 64 - bw / 2;
  display.drawRect(x - 4, 54, bw + 8, 10, SSD1306_WHITE);
  display.setCursor(x, 55);
  display.print(toastText);
}

// Five clearly separated indicators in the reserved footer (y=55..63).
// Only drawn while idle: during a measurement the progress bar owns that row.
// Every page body ends at y<=52 so there is always >= 5 px gap above the dots.
void drawPageDots() {
  if (sysState != SYS_IDLE)
    return;
  for (int i = 0; i < PAGE_COUNT; i++) {
    int x = 40 + i * 12; // 12 px pitch: >= 6 px clear gap between indicators
    if (i == (int)currentPage)
      display.fillRect(x - 3, 58, 7, 3, SSD1306_WHITE);
    else
      display.fillRect(x - 1, 59, 3, 2, SSD1306_WHITE);
  }
}

// ---------------------------------------------------------
// BLE CALLBACKS
// ---------------------------------------------------------
class MyServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *pServer) { deviceConnected = true; }
  void onDisconnect(BLEServer *pServer) {
    deviceConnected = false;
    BLEDevice::startAdvertising();
  }
};

class MyControlCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *pCharacteristic) {
    // Read into a fixed stack buffer instead of Arduino String: this
    // callback fires from the BLE stack's own task for the lifetime
    // of the device, and String's heap alloc/free on every write is
    // a slow, avoidable source of heap fragmentation on a long-running
    // field unit.
    // Protocol specification:
    //   data[0] = Command (0x01=SpO2, 0x02=ECG, 0x03=Temp, 0x00=Idle/Stop)
    //   data[1..2] (optional uint16 LE) = Duration in seconds:
    //              0 = Continuous / Infinite Streaming
    //              30 = 30 seconds (default)
    //              120 = 2 minutes
    //              300 = 5 minutes
    uint8_t *data = pCharacteristic->getData();
    size_t len = pCharacteristic->getLength();
    if (len == 0 || data == nullptr)
      return;
    uint8_t cmd = data[0];
    uint32_t targetDurationMs = 30000; // default for 1-byte legacy commands
    if (len >= 3) {
      uint16_t durSec = (uint16_t)data[1] | ((uint16_t)data[2] << 8);
      targetDurationMs = (uint32_t)durSec * 1000UL; // 0 = Infinite/Continuous!
    } else if (len == 2) {
      targetDurationMs = (uint32_t)data[1] * 1000UL;
    }

    if (cmd <= 0x04 && bleCmdQueue != NULL) {
      BleCtrlCmd ctrl = {cmd, targetDurationMs, len >= 2};
      xQueueSend(bleCmdQueue, &ctrl, 0);
    }
  }
};

// Re-assert full Red+IR active mode on every wake-up so a prior shutdown or
// I2C read-modify-write glitch never leaves the MAX30102 LEDs disabled on the
// first click.
static void wakeMaxSensor() {
  if (!maxFound || !i2cMaxMutex ||
      xSemaphoreTake(i2cMaxMutex, pdMS_TO_TICKS(150)) != pdTRUE) {
    return;
  }
  particleSensor.wakeUp();
  particleSensor.setLEDMode(0x03); // Red + IR active mode (MAX30105_MODE_REDIRONLY)
  particleSensor.enableFIFORollover();
  maxLedLevel = 0x3C;
  particleSensor.setPulseAmplitudeRed(maxLedLevel);
  particleSensor.setPulseAmplitudeIR(maxLedLevel);
  delay(5);
  particleSensor.clearFIFO();
  xSemaphoreGive(i2cMaxMutex);
}

// ---------------------------------------------------------
// MUTUALLY EXCLUSIVE POWER MANAGEMENT
// ---------------------------------------------------------
void powerSensors(SystemState targetMode) {
  // Pause sampling into queues/filters while resetting DSP state so Core 0
  // and the 250 Hz ISR cannot read half-cleared buffers across a transition.
  sysState = SYS_IDLE;
  // Yield briefly so an in-flight Core 0 pass exits its sysState branch
  // before Core 1 zeroes shared DSP buffers and counters.
  delay(5);

  if (targetMode == MEASURE_DUAL) {
    current_hr = 0;
    last_rr_ms = 0;
    current_ecg_sqi = 0;
    current_ptt_ms = 0;
    lastEcgRPeakUs = 0;
    current_dual_concordance = DUAL_INSUFFICIENT_DATA;
    resetEcgSqiRequested = true;
    digitalWrite(ECG_SDN_PIN, HIGH); // AD8232 ON
    wakeMaxSensor();
    resetEcgDsp();
    resetPpgDsp();
    leadOffDebounceCount = 0;
    leadOff = false;
    ecgBaselineSeeded = false;
    xQueueReset(ecgQueue);
    resetEcgHistory();
    resetEcgWaveformPacker();
  } else if (targetMode == MEASURE_ECG) {
    current_hr = 0;
    last_rr_ms = 0;
    current_ecg_sqi = 0;
    current_ptt_ms = 0;
    lastEcgRPeakUs = 0;
    current_dual_concordance = DUAL_INSUFFICIENT_DATA;
    resetEcgSqiRequested = true;
    digitalWrite(ECG_SDN_PIN, HIGH); // AD8232 ON
    if (maxFound && i2cMaxMutex &&
        xSemaphoreTake(i2cMaxMutex, pdMS_TO_TICKS(150)) == pdTRUE) {
      particleSensor.shutDown(); // MAX OFF
      xSemaphoreGive(i2cMaxMutex);
    }
    resetEcgDsp();               // Fresh filters/threshold per session
    leadOffDebounceCount = 0;
    leadOff = false;
    ecgBaselineSeeded = false;
    // Drop any stale samples left in the queue from the tail end of a
    // previous ECG session so the new session's trace never opens with
    // old data.
    xQueueReset(ecgQueue);
    resetEcgHistory();
    // Also reset the BLE waveform packer's partial-frame byte count so a
    // session that ended mid-frame can't splice leftovers onto the next one.
    resetEcgWaveformPacker();
  } else if (targetMode == MEASURE_SPO2) {
    current_ptt_ms = 0;
    current_dual_concordance = DUAL_INSUFFICIENT_DATA;
    digitalWrite(ECG_SDN_PIN, LOW); // AD8232 OFF
    wakeMaxSensor();
    resetPpgDsp();              // Drop stale finger-off window
  } else if (targetMode == MEASURE_TEMP) {
    current_ptt_ms = 0;
    current_dual_concordance = DUAL_INSUFFICIENT_DATA;
    digitalWrite(ECG_SDN_PIN, LOW); // AD8232 OFF
    if (maxFound && i2cMaxMutex &&
        xSemaphoreTake(i2cMaxMutex, pdMS_TO_TICKS(150)) == pdTRUE) {
      particleSensor.shutDown(); // MAX OFF
      xSemaphoreGive(i2cMaxMutex);
    }
    // Fresh median-of-5 window for this session.
    tempSampleCount = 0;
    tempLastSampleTime = millis();
  } else {
    // SYS_IDLE
    digitalWrite(ECG_SDN_PIN, LOW);
    if (maxFound && i2cMaxMutex &&
        xSemaphoreTake(i2cMaxMutex, pdMS_TO_TICKS(150)) == pdTRUE) {
      particleSensor.shutDown();
      xSemaphoreGive(i2cMaxMutex);
    }
  }
  sysState = targetMode;
  forceDisplayRedraw = true;
  measurementStartTime = millis();
  lastActivityMs = measurementStartTime;
  if (targetMode != SYS_IDLE) {
    measurementStartAnimTime =
        measurementStartTime; // triggers the brief "powering on" sting
    // Kick off a short fast-redraw burst so the sting/celebration
    // animations get enough frames to read as motion, without permanently
    // raising the display refresh rate (which would starve BLE).
    animBurstUntil = measurementStartTime + ANIM_STING_MS + 50;
  }
}

// ---------------------------------------------------------
// HARDWARE TIMER (ECG SAMPLING)
// ---------------------------------------------------------
// 75 samples @ 250Hz = 300ms sustained high.
// Dry stainless-steel electrodes experience momentary contact impedance shifts
// (100-200ms) from micro-movements. 300ms filters out contact noise while
// promptly detecting true electrode detachment. For clinical recordings,
// 3M Red Dot adhesive gel electrodes are recommended.
#define ECG_LEAD_OFF_THRESHOLD 75

void IRAM_ATTR onEcgTimer() {
  BaseType_t xHigherPriorityTaskWoken = pdFALSE;
  portENTER_CRITICAL_ISR(&timerMux);
  if (sysState == MEASURE_ECG || sysState == MEASURE_DUAL) {
    // Debounce LO+/LO- with hysteresis so single-sample noise spikes or
    // momentary skin contact impedance shifts don't cause rapid leads-off
    // flickering.
    bool rawLo = (digitalRead(ECG_LO_PLUS_PIN) != 0) ||
                 (digitalRead(ECG_LO_MINUS_PIN) != 0);
    int rawAdc = analogRead(ECG_ANALOG_PIN);
    currentECG = rawAdc;

    if (rawLo) {
      // If dry-finger contact on 2 leads is present without 3rd lead,
      // but active biopotential signal is clearly in valid range (350..3800),
      // do not falsely latch leads-off disconnect!
      if (rawAdc > 350 && rawAdc < 3800) {
        if (leadOffDebounceCount > 0)
          leadOffDebounceCount--;
      } else {
        if (leadOffDebounceCount < ECG_LEAD_OFF_THRESHOLD + 10) {
          leadOffDebounceCount++;
        }
      }
      if (leadOffDebounceCount >= ECG_LEAD_OFF_THRESHOLD) {
        leadOff = true;
      }
    } else {
      if (leadOffDebounceCount > 0) {
        leadOffDebounceCount--;
      }
      if (leadOffDebounceCount == 0) {
        leadOff = false;
      }
    }
  }
  portEXIT_CRITICAL_ISR(&timerMux);
  // Queue send outside the critical section; yield immediately if a
  // higher-priority task (the Core 0 consumer) was woken so the 250 Hz
  // sample stream doesn't overrun the queue between ISRs.
  if (sysState == MEASURE_ECG || sysState == MEASURE_DUAL) {
    int16_t sample = currentECG;
    if (xQueueSendFromISR(ecgQueue, (void *)&sample,
                          &xHigherPriorityTaskWoken) != pdTRUE) {
      // Queue is full (Core 0 is stalled/behind) — count the drop
      // instead of silently losing the sample with no visibility.
      ecgQueueDropCount++;
    }
    portYIELD_FROM_ISR(xHigherPriorityTaskWoken);
  }
}

// ---------------------------------------------------------
// DSP LOGIC — lives in dsp_pure.h (ecgConditioningApply,
// processECG_BaselineRemoval, detectRPeak, resetEcgDsp,
// medianOf5, batteryPercentFromVoltage) so the native test
// env can exercise the exact same code as the firmware.
// ---------------------------------------------------------

#define PPG_BUFFER_SIZE 100 // 4 s at the 25 sps effective rate
uint32_t redBuffer[PPG_BUFFER_SIZE] = {0};
uint32_t irBuffer[PPG_BUFFER_SIZE] = {0};
uint8_t ppgHead = 0;
uint8_t ppgSamples = 0; // how many slots hold real data

// Calibrated optical thresholds:
// Dual-channel validation rejects false finger-presence triggers caused by ambient
// infrared lighting (e.g. halogen/incandescent bulbs) by requiring both channels.
#define FINGER_THRESHOLD_IR 22000
#define FINGER_THRESHOLD_RED 10000
uint8_t fingerOffCounter = 0;
float smoothed_hr = 0.0f;
float smoothed_spo2 = 0.0f;

// ---- Accuracy upgrades ----------------------------------------------
// 1) Warm-up discard: the first PPG_WARMUP_READS Maxim outputs run on
//    data contaminated by finger-insertion transients. They are still
//    computed (icon/UX works) but never enter the smoothed value or the
//    result history (kills the "140 -> 130 -> 90 -> settle" staircase).
// 2) Perfusion-Index (PI) gate: windows whose IR AC/DC ratio is below
//    PI_MIN_PERCENT carry almost no pulsatile information — rejected.
// 3) Stability lock: 3 consecutive accepted readings within +/-2 SpO2
//    points unlock a "stabilized" flag (OLED + BLE flags bit 0x10).
// 4) Median-of-last-5 final result instead of whatever the EMA is at
//    t=30s — outlier windows (motion spikes) can't sway the stored result.
#define PPG_WARMUP_READS 1 // ~1 s of buffer-fresh windows after fill
#define PPG_HISTORY_LEN 5
#define PI_MIN_PERCENT 0.10f // AC/DC < 0.1% = useless pulsatile signal
uint8_t ppgAlgoCount = 0;    // Maxim calls since measurement start
bool ppgLowSignal = false;   // last window failed the PI gate
int32_t spo2Hist[PPG_HISTORY_LEN];
uint8_t nSpo2Hist = 0, spo2HistIdx = 0;
int32_t hrHist[PPG_HISTORY_LEN];
uint8_t nHrHist = 0, hrHistIdx = 0;
int32_t prevSpo2 = 0, prevHr = 0;
uint8_t stableRun = 0;
bool spo2Locked = false;

static int32_t medianOfI32(const int32_t *vals, uint8_t n) {
  int32_t tmp[PPG_HISTORY_LEN];
  memcpy(tmp, vals, n * sizeof(int32_t));
  for (uint8_t i = 1; i < n; i++) {
    int32_t key = tmp[i];
    int8_t j = (int8_t)i - 1;
    while (j >= 0 && tmp[j] > key) {
      tmp[j + 1] = tmp[j];
      j--;
    }
    tmp[j + 1] = key;
  }
  return tmp[n / 2];
}

// Reset the PPG pipeline — called on every SpO2 measurement start so a
// stale finger-off window can't contaminate the new reading.
void resetPpgDsp() {
  memset(redBuffer, 0, sizeof(redBuffer));
  memset(irBuffer, 0, sizeof(irBuffer));
  ppgHead = 0;
  ppgSamples = 0;
  ir_avg = 0;
  last_spo2_beat = 0;
  fingerPresent = false;
  fingerOffCounter = 0;
  smoothed_hr = 0.0f;
  smoothed_spo2 = 0.0f;
  ppgAlgoCount = 0;
  ppgLowSignal = false;
  nSpo2Hist = 0;
  spo2HistIdx = 0;
  nHrHist = 0;
  hrHistIdx = 0;
  prevSpo2 = 0;
  prevHr = 0;
  stableRun = 0;
  spo2Locked = false;
  maxLedLevel = 0x3C;
  // Zero telemetry-packed outputs so stale values from a previous session
  // are never sent before the new measurement's first valid reading.
  current_spo2 = 0;
  spo2_hr = 0;
  current_ppg_sqi = 0;
  current_ptt_ms = 0;
  current_dual_concordance = DUAL_INSUFFICIENT_DATA;
  // Only clear current_hr when not in DUAL mode (ECG may own it).
  if (sysState != MEASURE_DUAL) {
    current_hr = 0;
  }
}

void processSpO2AndHR(uint32_t redValue, uint32_t irValue, unsigned long t_n) {
  if (irValue < FINGER_THRESHOLD_IR || redValue < FINGER_THRESHOLD_RED) {
    // Debounce finger removal (~300ms = 8 samples @ 25sps)
    if (fingerOffCounter < 15)
      fingerOffCounter++;
    if (fingerOffCounter >= 8) {
      fingerPresent = false;
      current_spo2 = 0;
      spo2_hr = 0;
      current_ppg_sqi = 0;
      current_dual_concordance = DUAL_INSUFFICIENT_DATA;
      if (sysState != MEASURE_DUAL || ecg_hr == 0) {
        current_hr = 0;
      }
      showHeartIcon = false;
      ppgSamples = 0;
      ppgHead = 0;
      smoothed_hr = 0.0f;
      smoothed_spo2 = 0.0f;
      ppgAlgoCount = 0;
      ppgLowSignal = false;
      nSpo2Hist = 0;
      spo2HistIdx = 0;
      nHrHist = 0;
      hrHistIdx = 0;
      prevSpo2 = 0;
      prevHr = 0;
      stableRun = 0;
      spo2Locked = false;
      current_ptt_ms = 0;
      if (maxLedLevel != 0x3C) {
        maxLedLevel = 0x3C;
#ifndef ENABLE_BENCH_SIM
        if (maxFound && i2cMaxMutex &&
            xSemaphoreTake(i2cMaxMutex, pdMS_TO_TICKS(15)) == pdTRUE) {
          particleSensor.setPulseAmplitudeRed(0x3C);
          particleSensor.setPulseAmplitudeIR(0x3C);
          xSemaphoreGive(i2cMaxMutex);
        }
#endif
      }
    }
    return;
  }

  fingerOffCounter = 0;
  fingerPresent = true;

  // Store in rolling PPG buffer
  redBuffer[ppgHead] = redValue;
  irBuffer[ppgHead] = irValue;
  ppgHead = (ppgHead + 1) % PPG_BUFFER_SIZE;

  // Track fill level for the Maxim algorithm window
  if (ppgSamples < PPG_BUFFER_SIZE)
    ppgSamples++;

  // Detect Pulse Peak on IR channel with noise suppression (icon only;
  // HR/SpO2 values now come from the Maxim reference algorithm below)
  if (ir_avg == 0)
    ir_avg = irValue;
  ir_avg = (ir_avg * 0.96) + (irValue * 0.04);

  if (irValue < ir_avg - 1800) {
    if (t_n - last_spo2_beat > 320) { // Refractory period: ~187 BPM ceiling
      last_spo2_beat = t_n;
      showHeartIcon = true;
      if (sysState == MEASURE_DUAL) {
        uint16_t ptt = computePttMs(lastEcgRPeakUs, (uint64_t)esp_timer_get_time());
        if (ptt > 0)
          current_ptt_ms = ptt;
      }
    }
  } else {
    if (t_n - last_spo2_beat > 150)
      showHeartIcon = false;
  }

  // Every ~1s of new data (25 samples @ 25 sps), run the Maxim
  // reference algorithm over the full 4-second buffer.
  // CRITICAL: Maxim's algorithm requires chronologically linearized
  // arrays (t=0..99). Passing the circular buffer directly introduces a
  // massive step discontinuity at ppgHead that ruins peak detection
  // and causes erroneous SpO2 ratios (72-87%) and erratic HR (40-200 BPM).
  if (ppgSamples >= PPG_BUFFER_SIZE && (ppgHead % 25) == 0) {
    uint32_t lin_ir[PPG_BUFFER_SIZE];
    uint32_t lin_red[PPG_BUFFER_SIZE];
    uint32_t irMin = 0xFFFFFFFF, irMax = 0;
    uint64_t irSum = 0, redSum = 0;
    for (int i = 0; i < PPG_BUFFER_SIZE; i++) {
      int idx = (ppgHead + i) % PPG_BUFFER_SIZE;
      lin_ir[i] = irBuffer[idx];
      lin_red[i] = redBuffer[idx];
      if (lin_ir[i] < irMin)
        irMin = lin_ir[i];
      if (lin_ir[i] > irMax)
        irMax = lin_ir[i];
      irSum += lin_ir[i];
      redSum += lin_red[i];
    }

    // Perfusion Index: AC peak-to-peak / DC mean on the IR channel.
    // Below PI_MIN_PERCENT the window carries almost no pulsatile
    // information — any Maxim output from it would be noise-shaped, so
    // the window is accepted for nothing (display keeps last value).
    float irDc = (float)irSum / PPG_BUFFER_SIZE;
    float redDc = (float)redSum / PPG_BUFFER_SIZE;
    ppgLowSignal = (irDc <= 0.0f) ||
                   (((float)(irMax - irMin) / irDc) * 100.0f < PI_MIN_PERCENT);

    int32_t spo2Val = 0, hrVal = 0, ratioVal = 0;
    int8_t spo2Valid = 0, hrValid = 0;
    swasthya_calculate_spo2_and_hr(lin_ir, PPG_BUFFER_SIZE, lin_red,
                                   &spo2Val, &spo2Valid, &hrVal,
                                   &hrValid, &ratioVal);
    ppgAlgoCount++;

    current_ppg_sqi = computePpgSqi(irDc, (float)(irMax - irMin), (uint16_t)hrVal, ppgLowSignal, fingerPresent);

#ifndef ENABLE_BENCH_SIM
    if (maxFound && i2cMaxMutex) {
      uint8_t nextLed = computePpgAgcLedLevel(irDc, redDc, maxLedLevel);
      if (nextLed != maxLedLevel &&
          xSemaphoreTake(i2cMaxMutex, pdMS_TO_TICKS(15)) == pdTRUE) {
        maxLedLevel = nextLed;
        particleSensor.setPulseAmplitudeRed(maxLedLevel);
        particleSensor.setPulseAmplitudeIR(maxLedLevel);
        xSemaphoreGive(i2cMaxMutex);
      }
    }
#endif

    Serial.printf("[PPG] HR: %d bpm (valid=%d) | SpO2: %d%% (valid=%d) | R*100: %d | RedDC: %.0f | IrDC: %.0f | SQI: %u\n",
                  (int)hrVal, (int)hrValid, (int)spo2Val, (int)spo2Valid, (int)ratioVal, redDc, irDc, current_ppg_sqi);

    // WARM-UP DISCARD: the first PPG_WARMUP_READS windows after buffer
    // fill straddle the finger-insertion transient. Their outputs are
    // deliberately NOT fed to the smoother below.
    bool warmup = ppgAlgoCount <= PPG_WARMUP_READS;

    if (warmup || ppgLowSignal) {
      // No update to smoothed values / history / lock this window.
      // (Lock state decays under sustained bad signal.)
      if (ppgLowSignal && stableRun > 0)
        stableRun--;
      if (stableRun == 0)
        spo2Locked = false;
      return;
    }

    // Physiological smoothing and slew-rate limiting for Heart Rate
    bool hrAccepted = false;
    if (hrValid && hrVal >= 45 && hrVal <= 180) {
      if (smoothed_hr < 30.0f) {
        smoothed_hr = (float)hrVal;
      } else {
        float delta = (float)hrVal - smoothed_hr;
        if (fabs(delta) > 20.0f) {
          delta = (delta > 0) ? 20.0f : -20.0f;
        }
        smoothed_hr += delta * 0.35f;
      }
      spo2_hr = (uint16_t)(smoothed_hr + 0.5f);
      // In Dual Guardian mode prefer ECG HR when clean; fall back to PPG HR
      // only if ECG has not locked a valid rate yet.
      if (sysState != MEASURE_DUAL || ecg_hr == 0 || current_ecg_sqi < 40) {
        current_hr = spo2_hr;
      }
      hrHist[hrHistIdx] = hrVal;
      hrHistIdx = (hrHistIdx + 1) % PPG_HISTORY_LEN;
      if (nHrHist < PPG_HISTORY_LEN)
        nHrHist++;
      hrAccepted = true;

      if (ecg_hr > 0 && spo2_hr > 0) {
        current_dual_concordance = verifyDualHeartRate(ecg_hr, spo2_hr, current_ecg_sqi, current_ppg_sqi);
      }
    }

    // Physiological smoothing and slew-rate limiting for SpO2
    bool spo2Accepted = false;
    if (spo2Valid && spo2Val >= 80 && spo2Val <= 100) {
      if (smoothed_spo2 < 70.0f) {
        smoothed_spo2 = (float)spo2Val;
      } else {
        float delta = (float)spo2Val - smoothed_spo2;
        if (fabs(delta) > 3.0f) {
          delta = (delta > 0) ? 3.0f : -3.0f;
        }
        smoothed_spo2 += delta * 0.30f;
      }
      current_spo2 = (uint16_t)(smoothed_spo2 + 0.5f);
      spo2Hist[spo2HistIdx] = spo2Val;
      spo2HistIdx = (spo2HistIdx + 1) % PPG_HISTORY_LEN;
      if (nSpo2Hist < PPG_HISTORY_LEN)
        nSpo2Hist++;
      spo2Accepted = true;
    }

    // Stability lock: 3 consecutive windows where BOTH channels move
    // little means the reading has converged and can be shown as such.
    if (hrAccepted && spo2Accepted) {
      if (prevSpo2 > 0 && prevHr > 0 && abs(spo2Val - prevSpo2) <= 2 &&
          abs(hrVal - prevHr) <= 5) {
        if (stableRun < 255)
          stableRun++;
      } else {
        stableRun = 0;
      }
      prevSpo2 = spo2Val;
      prevHr = hrVal;
      spo2Locked = (stableRun >= 3);
    }
  }
}

// ---------------------------------------------------------
// CORE 0: ISOLATED SENSOR POLLING
// ---------------------------------------------------------

// BLE waveform packer state — file scope so powerSensors() can reset it
// cleanly via resetEcgWaveformPacker() whenever a new ECG session starts.
uint8_t ecgBleBuffer[16];
uint8_t ecgBleBufferIdx = 0;
volatile uint16_t ecgBleSeq = 0;
void resetEcgWaveformPacker() {
  ecgBleBufferIdx = 0;
  ecgBleSeq = 0;
}
void resetEcgHistory() {
  for (int i = 0; i < 128; i++)
    ecgHistory[i] = 0;
  ecgHead = 0;
  ecgDecimator = 0;
  ecgPeakAccum = 0;
}

void core0TaskFunction(void *pvParameters) {
  int16_t raw_sample;
  int16_t ecgSqiBuf[128] = {0};
  uint8_t ecgSqiIdx = 0;
  uint8_t ecgSqiCount = 0;
#ifdef ENABLE_BENCH_SIM
  unsigned long last_sim_ecg_ms = 0;
  unsigned long last_sim_ppg_ms = 0;
#endif

  // This task must also prove liveness to the watchdog: a locked I2C
  // bus (MAX30102/MLX90614) or a stuck queue receive here previously had
  // nothing to catch it, since only Core 1 registered with the TWDT.
  esp_task_wdt_add(NULL);

  for (;;) {
    esp_task_wdt_reset();
    unsigned long current_time = millis();

    if (sysState == MEASURE_ECG || sysState == MEASURE_DUAL) {
      if (resetEcgSqiRequested) {
        resetEcgSqiRequested = false;
        ecgSqiIdx = 0;
        ecgSqiCount = 0;
        memset(ecgSqiBuf, 0, sizeof(ecgSqiBuf));
      }
#ifdef ENABLE_BENCH_SIM
      bool gotEcgSample = false;
      if (current_time - last_sim_ecg_ms >= 4) {
        last_sim_ecg_ms = current_time;
        leadOff = simLeadOff;
        raw_sample = simGenerateEcgAdcSample((uint32_t)current_time, simHrBpm,
                                             simProfile, simLeadOff);
        currentECG = raw_sample;
        gotEcgSample = true;
      } else {
        vTaskDelay(pdMS_TO_TICKS(1));
      }
      if (gotEcgSample) {
#else
      if (xQueueReceive(ecgQueue, &raw_sample,
                        pdMS_TO_TICKS(sysState == MEASURE_DUAL ? 3 : 10))) {
#endif
        // LEADS-OFF GATE:
        // Only suppress if voltage is completely railed/detached (noise)
        if (leadOff && (raw_sample <= 200 || raw_sample >= 3900)) {
          ecgBaselineSeeded = false;
          current_ecg_sqi = 0;
        } else {
          // 50 Hz notch -> 40 Hz LP
          double clean = ecgConditioningApply((double)raw_sample);

          // Fast baseline acquisition and anti-saturation tracking:
          // Wait for the AD8232 op-amp to power up (> 500 counts) before
          // seeding baseline. If a baseline shift (motion/touch) moves clean by
          // > 150 counts from b_n, adapt rapidly (tau ~ 80ms) so the trace
          // never gets stuck at the screen edge as a flat line!
          if (!ecgBaselineSeeded) {
            if (clean > 500.0) {
              b_n = clean;
              f_fast = clean;
              f_slow = clean;
              ecgBaselineSeeded = true;
            }
          } else {
            double offset = fabs(clean - b_n);
            if (offset > 150.0) {
              b_n = b_n * 0.95 + clean * 0.05;
            }
          }

          double filtered = processECG_BaselineRemoval(clean);
          bool prevBeatIcon = showHeartIcon;
          detectRPeak(filtered, current_time);
          if (showHeartIcon && !prevBeatIcon) {
            lastEcgRPeakUs = (uint64_t)esp_timer_get_time();
          }

          long s16Clamped = lround(filtered);
          if (s16Clamped > 32767) s16Clamped = 32767;
          if (s16Clamped < -32767) s16Clamped = -32767;
          ecgSqiBuf[ecgSqiIdx] = (int16_t)s16Clamped;
          ecgSqiIdx = (ecgSqiIdx + 1) & 127;
          if (ecgSqiCount < 128) ecgSqiCount++;

          static uint8_t sqiDecimator = 0;
          if (++sqiDecimator >= 25) { // ~10 Hz update
            sqiDecimator = 0;
            current_ecg_sqi = computeEcgKurtosisSqi(
                ecgSqiBuf, (int)ecgSqiCount, fabs(f_fast - f_slow),
                last_peak_amp, last_rr_ms, leadOff);
            if (ecg_hr > 0 && spo2_hr > 0) {
              current_dual_concordance = verifyDualHeartRate(ecg_hr, spo2_hr, current_ecg_sqi, current_ppg_sqi);
            }
          }

          // Sweep speed decimation: peak-preserving 4:1 (250 Hz -> 62.5 Hz)
          // so the 128-pixel OLED shows ~2.05 seconds (2-3 cardiac cycles)
          // while preserving full R-peak and S-wave heights for auto-scaling.
          long clamped = lround(filtered);
          if (clamped > 32767)
            clamped = 32767;
          if (clamped < -32767)
            clamped = -32767;
          int16_t s16 = (int16_t)clamped;
          if (ecgDecimator == 0 || abs((int)s16) > abs((int)ecgPeakAccum)) {
            ecgPeakAccum = s16;
          }
          if (++ecgDecimator >= 4) {
            ecgHistory[ecgHead] = ecgPeakAccum;
            ecgHead = (ecgHead + 1) % 128;
            ecgDecimator = 0;
            ecgPeakAccum = 0;
          }

          if (deviceConnected) {
            double bleClamped = filtered;
            if (bleClamped > 32767.0)
              bleClamped = 32767.0;
            if (bleClamped < -32768.0)
              bleClamped = -32768.0;
            int16_t transmit_val = (int16_t)lround(bleClamped);
            ecgBleBuffer[ecgBleBufferIdx++] = (transmit_val & 0xFF);
            ecgBleBuffer[ecgBleBufferIdx++] = (transmit_val >> 8) & 0xFF;
            if (ecgBleBufferIdx >= 16) {
              uint8_t tx_frame[20];
              packEcgFrame(tx_frame, PROTOCOL_VERSION, ecgBleSeq, ecgBleBuffer);
              pWaveformChar->setValue(tx_frame, 20);
              pWaveformChar->notify();
              ecgBleSeq++;
              ecgBleBufferIdx = 0;
              bleFrames++;
            }
          }
        }
      }
    }

    if (sysState == MEASURE_SPO2 || sysState == MEASURE_DUAL) {
#ifdef ENABLE_BENCH_SIM
      if (current_time - last_sim_ppg_ms >= 40) {
        last_sim_ppg_ms = current_time;
        uint32_t simRed = 0, simIr = 0;
        simGeneratePpgSample((uint32_t)current_time, simHrBpm, simSpo2Pct,
                             simLowPerfusion, simFingerPresent, &simRed,
                             &simIr);
        processSpO2AndHR(simRed, simIr, current_time);
      }
      if (sysState == MEASURE_SPO2) {
        vTaskDelay(pdMS_TO_TICKS(10));
      }
#else
      if (maxFound && i2cMaxMutex) {
        uint32_t redBatch[16];
        uint32_t irBatch[16];
        uint8_t nBatch = 0;
        if (xSemaphoreTake(i2cMaxMutex, pdMS_TO_TICKS(15)) == pdTRUE) {
          particleSensor.check();
          while (particleSensor.available() && nBatch < 16) {
            redBatch[nBatch] = particleSensor.getFIFORed();
            irBatch[nBatch] = particleSensor.getFIFOIR();
            particleSensor.nextSample();
            nBatch++;
          }
          xSemaphoreGive(i2cMaxMutex);
        }
        for (uint8_t i = 0; i < nBatch; i++) {
          unsigned long sampleTimeMs =
              current_time - (unsigned long)(nBatch - 1 - i) * 40UL;
          processSpO2AndHR(redBatch[i], irBatch[i], sampleTimeMs);
        }
      }
      if (sysState == MEASURE_SPO2) {
        vTaskDelay(pdMS_TO_TICKS(10));
      }
#endif
    } else if (sysState != MEASURE_ECG) {
      vTaskDelay(pdMS_TO_TICKS(50)); // Idle power savings
    }
  }
}

// ---------------------------------------------------------
// DRAWING ROUTINES (5 PAGES)
// ---------------------------------------------------------
void drawProgressBar(int y, unsigned long elapsed, unsigned long total) {
  display.drawRect(14, y, 100, 6, SSD1306_WHITE);
  if (total == 0) {
    // Continuous / Infinite mode: dynamic scanning radar marquee
    int scanPos = (int)((elapsed / 25) % 88);
    display.fillRect(16 + scanPos, y + 1, 10, 4, SSD1306_WHITE);
    return;
  }
  int fill = (int)((elapsed * 96) / total);
  if (fill > 96)
    fill = 96;
  if (fill < 0)
    fill = 0;
  display.fillRect(16, y + 1, fill, 4, SSD1306_WHITE);
}

void drawPageHome(unsigned long ms) {
  // Zone 1 — Header (y=0..10): stops well before x=112 low-battery badge
  display.setTextSize(1);
  display.setCursor(2, 1);
  display.print("SWASTHYASETU AI");
  display.drawFastHLine(0, 10, 128, SSD1306_WHITE);

  // Zone 2 — Body (y=12..52): strictly above Zone 3 footer (y=55..63)
  // Center Pulsing Heart Shield
  bool pulse = (ms / 400) % 2 == 0;
  if (pulse) {
    display.fillCircle(64, 27, 6, SSD1306_WHITE);
  } else {
    display.drawCircle(64, 27, 6, SSD1306_WHITE);
  }
  int radarR = 9 + (int)(breathe01(ms, 3000) * 3); // 9..12 px (y=15..39)
  display.drawCircle(64, 27, radarR, SSD1306_WHITE);
  int angle = (ms / 12) % 360;
  int dotX = 64 + (int)(12.0 * cos(angle * 3.14159 / 180.0));
  int dotY = 27 + (int)(12.0 * sin(angle * 3.14159 / 180.0));
  display.fillRect(dotX - 1, dotY - 1, 3, 3, SSD1306_WHITE);

  // Left Side: Battery Status Meter (y=15..33)
  display.setCursor(2, 15);
  display.print(battery_percent);
  display.print("%");
  display.drawRect(2, 25, 16, 8, SSD1306_WHITE);
  display.fillRect(18, 27, 2, 4, SSD1306_WHITE); // Battery terminal
  int bFill = (battery_percent * 14) / 100;
  if (bFill > 14)
    bFill = 14;
  if (bFill < 1)
    bFill = 1;
  display.fillRect(3, 26, bFill, 6, SSD1306_WHITE);

  // Right Side: BLE Radio Status Badge ("BLE" y=14..21, waves y=26..40)
  display.setCursor(95, 14);
  display.print("BLE");
  if (deviceConnected) {
    display.fillCircle(104, 33, 2, SSD1306_WHITE);
    int wave = (ms / 300) % 3;
    if (wave >= 1)
      display.drawCircle(104, 33, 5, SSD1306_WHITE);
    if (wave >= 2)
      display.drawCircle(104, 33, 7, SSD1306_WHITE);
  } else {
    display.drawCircle(104, 33, 3, SSD1306_WHITE);
  }

  // Bottom Status Banner inside Body (y=42..52), clear of footer dots (y=58..60)
  display.drawFastHLine(0, 42, 128, SSD1306_WHITE);
  display.setCursor(4, 45);
  if (deviceConnected) {
    display.print("READY  [LINK OK]");
  } else {
    display.print("SEARCHING PHONE...");
  }
}

void drawPageSpO2(unsigned long ms) {
  display.setTextSize(1);
  display.setCursor(0, 1);
  display.print("PULSE OXIMETER");
  display.drawFastHLine(0, 10, 128, SSD1306_WHITE);

  if (sysState == MEASURE_SPO2) {
    if (ms - measurementStartAnimTime < ANIM_STING_MS) {
      drawStartSting(ms, "SpO2");
      return;
    }
    if (!fingerPresent) {
      display.setCursor(0, 18);
      display.print("PLACE FINGER...");
      display.setCursor(0, 30);
      display.print("Rest gently on glass");
    } else if (ppgSamples < PPG_BUFFER_SIZE) {
      display.setCursor(0, 18);
      display.print("CALIBRATING...");
      display.setCursor(0, 30);
      display.print("Acquiring: ");
      display.print((ppgSamples * 100) / PPG_BUFFER_SIZE);
      display.print("%");
    } else if (ppgAlgoCount <= PPG_WARMUP_READS) {
      // Warm-up windows are deliberately discarded (insertion
      // transient) — tell the user instead of showing a fake number.
      display.setCursor(0, 18);
      display.print("SETTLING...");
      display.setCursor(0, 30);
      display.print("Hold finger still");
    } else {
      display.setCursor(0, 14);
      display.print("HR:   ");
      display.print(current_hr);
      display.print(" BPM");
      display.setCursor(0, 24);
      display.print("SpO2: ");
      display.print(current_spo2);
      display.print(" %");
      display.setCursor(0, 34);
      if (ppgLowSignal) {
        display.print("Low signal - relax");
      } else if (spo2Locked) {
        display.print("[ LOCKED ]");
      } else {
        display.print("Stabilizing");
        int dots = (ms / 500) % 4;
        for (int i = 0; i < dots; i++)
          display.print(".");
      }
      if (showHeartIcon)
        display.drawBitmap(104, 15, bmp_heart_16, 16, 16, SSD1306_WHITE);
    }

    unsigned long elapsed = ms - measurementStartTime;
    if (measurementDuration == 0) {
      display.setCursor(0, 45);
      display.setTextSize(1);
      unsigned int sec = (unsigned int)(elapsed / 1000);
      char tbuf[24];
      snprintf(tbuf, sizeof(tbuf), "LIVE %02u:%02u [CONT]", sec / 60, sec % 60);
      display.print(tbuf);
    }
    drawProgressBar(57, elapsed, measurementDuration);
  } else if (justCompleted(PAGE_SPO2, ms)) {
    drawCompleteCelebration(ms);
  } else {
    display.setCursor(0, 16);
    display.print("Last: ");
    display.print(current_spo2);
    display.print("% | ");
    display.print(current_hr);
    display.print("bpm");
    display.setCursor(0, 30);
    display.print("BTN1: Start 30s");
    display.setCursor(0, 42);
    display.print("Hold BTN1: Continuous");
  }
}

void drawPageECG(unsigned long ms) {
  display.setTextSize(1);

  if (sysState == MEASURE_ECG || sysState == MEASURE_DUAL) {
    unsigned long elapsed = ms - measurementStartTime;
    if (ms - measurementStartAnimTime < ANIM_STING_MS) {
      display.setCursor(0, 1);
      display.print(sysState == MEASURE_DUAL ? "DUAL MONITOR" : "ECG MONITOR");
      display.drawFastHLine(0, 10, 128, SSD1306_WHITE);
      drawStartSting(ms, sysState == MEASURE_DUAL ? "DUAL" : "ECG");
      return;
    }

    if (leadOff) {
      display.setCursor(0, 1);
      display.print("ECG");
      if (measurementDuration == 0) {
        unsigned int sec = (unsigned int)(elapsed / 1000);
        char tbuf[12];
        snprintf(tbuf, sizeof(tbuf), "%02u:%02u[C]", sec / 60, sec % 60);
        display.setCursor(57, 1);
        display.print(tbuf);
      }
      display.drawFastHLine(0, 10, 128, SSD1306_WHITE);
      drawLeadOffPrompt(ms);
      drawProgressBar(57, elapsed, measurementDuration);
      return;
    }

    // Zone 1 — Header (y=0..10): compact values so DUAL never collides with timer or low-batt
    char hdrLeft[20];
    if (sysState == MEASURE_DUAL) {
      if (current_dual_concordance == DUAL_ELECTRICAL_NOISE ||
          current_dual_concordance == DUAL_OPTICAL_NOISE) {
        snprintf(hdrLeft, sizeof(hdrLeft), "NOISE HOLD STILL");
      } else if (current_hr > 0 && current_spo2 > 0)
        snprintf(hdrLeft, sizeof(hdrLeft), "%uB %u%%", current_hr, current_spo2);
      else if (current_hr > 0)
        snprintf(hdrLeft, sizeof(hdrLeft), "%uB --%%", current_hr);
      else if (current_spo2 > 0)
        snprintf(hdrLeft, sizeof(hdrLeft), "--B %u%%", current_spo2);
      else
        snprintf(hdrLeft, sizeof(hdrLeft), "--B --%%");
    } else {
      if (current_hr > 0)
        snprintf(hdrLeft, sizeof(hdrLeft), "%u BPM", current_hr);
      else
        snprintf(hdrLeft, sizeof(hdrLeft), "-- BPM");
    }
    display.setCursor(0, 1);
    display.print(hdrLeft);

    if (measurementDuration == 0) {
      unsigned int sec = (unsigned int)(elapsed / 1000);
      char tbuf[12];
      snprintf(tbuf, sizeof(tbuf), "%02u:%02u[C]", sec / 60, sec % 60);
      display.setCursor(57, 1);
      display.print(tbuf);
    }
    if (showHeartIcon)
      display.fillCircle(108, 4, 2, SSD1306_WHITE); // clear of x=112..127 low-batt badge
    display.drawFastHLine(0, 10, 128, SSD1306_WHITE);

    // Zone 2 — Auto-scaled ECG Graph Viewport (y=12..53), matching phone strip auto-range
    int16_t buf[128];
    uint8_t headSnap = ecgHead;
    for (int i = 0; i < 128; i++)
      buf[i] = ecgHistory[(headSnap + i) & 127];

    int32_t lo = buf[0], hi = buf[0];
    for (int i = 1; i < 128; i++) {
      if (buf[i] < lo)
        lo = buf[i];
      if (buf[i] > hi)
        hi = buf[i];
    }
    // Minimum span floor prevents idle noise from inflating across the screen
    const int32_t MIN_SPAN = 200;
    int32_t span = hi - lo;
    if (span < MIN_SPAN) {
      int32_t mid = (lo + hi) / 2;
      lo = mid - (MIN_SPAN / 2);
      hi = mid + (MIN_SPAN / 2);
      span = MIN_SPAN;
    }

    const int Y_TOP = 12;
    const int Y_BOTTOM = 53;
    const int Y_PAD = 2; // headroom inside viewport
    const int USABLE_H = (Y_BOTTOM - Y_PAD) - (Y_TOP + Y_PAD); // 37 px

    // Subtle dotted zero-baseline + top/bottom scale ticks (no solid bars crossing trace)
    int yZero = (lo <= 0 && hi >= 0)
                    ? (Y_BOTTOM - Y_PAD) - (int)(((int32_t)(0 - lo) * USABLE_H) / span)
                    : (Y_TOP + Y_BOTTOM) / 2;
    if (yZero < Y_TOP)
      yZero = Y_TOP;
    if (yZero > Y_BOTTOM)
      yZero = Y_BOTTOM;
    for (int x = 0; x < 128; x += 4)
      display.drawPixel(x, yZero, SSD1306_WHITE);
    for (int x = 0; x < 128; x += 32) {
      display.drawPixel(x, Y_TOP, SSD1306_WHITE);
      display.drawPixel(x, Y_BOTTOM, SSD1306_WHITE);
    }

    auto mapEcgY = [&](int32_t v) -> int {
      int y = (Y_BOTTOM - Y_PAD) - (int)(((v - lo) * USABLE_H) / span);
      if (y < Y_TOP)
        y = Y_TOP;
      if (y > Y_BOTTOM)
        y = Y_BOTTOM;
      return y;
    };

    int prev_y = mapEcgY(buf[0]);
    for (int x = 1; x < 128; x++) {
      int y = mapEcgY(buf[x]);
      display.drawLine(x - 1, prev_y, x, y, SSD1306_WHITE);
      prev_y = y;
    }

    // Zone 3 — Footer progress bar (y=57..62)
    drawProgressBar(57, elapsed, measurementDuration);
  } else if (justCompleted(PAGE_ECG, ms)) {
    display.setCursor(0, 1);
    display.print("ECG MONITOR");
    display.drawFastHLine(0, 10, 128, SSD1306_WHITE);
    drawCompleteCelebration(ms);
  } else {
    display.setCursor(0, 1);
    display.print("ECG MONITOR");
    display.drawFastHLine(0, 10, 128, SSD1306_WHITE);
    display.setCursor(0, 20);
    display.print("BTN1: Start 30s ECG");
    display.setCursor(0, 34);
    display.print("Hold: ECG+SpO2 Dual");
  }
}

void drawPageTemp(unsigned long ms) {
  display.setTextSize(1);
  display.setCursor(0, 1);
  display.print("BODY TEMPERATURE");
  display.drawFastHLine(0, 10, 128, SSD1306_WHITE);

  if (sysState == MEASURE_TEMP) {
    if (ms - measurementStartAnimTime < ANIM_STING_MS) {
      drawStartSting(ms, "TEMP");
      return;
    }
    // Thermometer fill animation inside Body Zone (y=13..50)
    display.drawRect(58, 13, 8, 28, SSD1306_WHITE);
    display.drawCircle(62, 45, 5, SSD1306_WHITE);

    unsigned long elapsed = ms - measurementStartTime;
    // measurementDuration == 0 (continuous, only reachable over BLE) used
    // to divide by zero here — use a looping 5 s fill instead.
    unsigned long dur = (measurementDuration > 0) ? measurementDuration : 5000UL;
    unsigned long phase = (measurementDuration > 0) ? elapsed : (elapsed % dur);
    int fillHeight = (int)((phase * 26UL) / dur);
    if (fillHeight > 26)
      fillHeight = 26;

    display.fillCircle(62, 45, 3, SSD1306_WHITE);                        // Bulb
    display.fillRect(60, 40 - fillHeight, 4, fillHeight, SSD1306_WHITE); // Stem
    drawProgressBar(57, elapsed, measurementDuration);
  } else if (justCompleted(PAGE_TEMP, ms)) {
    drawCompleteCelebration(
        ms); // median-of-5 landed — make the fresh reading obvious
  } else if (!mlxFound) {
    display.setTextSize(1);
    display.setCursor(0, 18);
    display.print("Temp: --.- C");
    display.setCursor(0, 30);
    display.print("MLX90614 NOT FITTED");
    display.setCursor(0, 42);
    display.print("Optional sensor bay");
  } else {
    display.setTextSize(2);
    display.setCursor(20, 18);
    display.print(current_temp, 1);
    display.print("C");
    display.setTextSize(1);
    display.setCursor(0, 42);
    display.print("BTN1: Start");
  }
}

void drawPageSys() {
  display.setTextSize(1);
  display.setCursor(0, 1);
  display.print("SYSTEM STATUS");
  display.setCursor(84, 1);
  display.print(soundMuted ? "SND-" : "SND+"); // sound ON / muted (BTN3 hold)
  display.drawFastHLine(0, 10, 128, SSD1306_WHITE);

  // 5 bounded lines (<=21 chars each) at y=13..52, strictly above footer (y=55..63)
  char line[22];

  snprintf(line, sizeof(line), "Bat: %d%% (%.2fV)", battery_percent,
           current_battery_v);
  display.setCursor(0, 13);
  display.print(line);

  const char *sqiTag = "";
  if (current_dual_concordance == DUAL_CONCORDANT)
    sqiTag = " [OK]";
  else if (current_dual_concordance == DUAL_PHYSIOLOGICAL_DIVERGENCE)
    sqiTag = " [DIV]";
  snprintf(line, sizeof(line), "SQI E:%u P:%u%s", current_ecg_sqi,
           current_ppg_sqi, sqiTag);
  display.setCursor(0, 21);
  display.print(line);

  snprintf(line, sizeof(line), "Sens MLX:%c MAX:%c", mlxFound ? '+' : '-',
           maxFound ? '+' : '-');
  display.setCursor(0, 29);
  display.print(line);

  snprintf(line, sizeof(line), "Aux  ENV:%c IMU:%c", bmeFound ? '+' : '-',
           mpuFound ? '+' : '-');
  display.setCursor(0, 37);
  display.print(line);

  const char *bleSt = deviceConnected ? "LINKED" : "ADV";
  if (bleFrames >= 10000U)
    snprintf(line, sizeof(line), "BLE:%s Tx:%uk", bleSt, bleFrames / 1000U);
  else
    snprintf(line, sizeof(line), "BLE:%s Tx:%u", bleSt, bleFrames);
  display.setCursor(0, 45);
  display.print(line);
}

// ---------------------------------------------------------
// MEASUREMENT CONTROL + BUTTON ACTIONS (Core 1)
// ---------------------------------------------------------

// Start a test from the buttons or BLE. Duration 0 = continuous. Duration is set
// BEFORE powerSensors() flips sysState, so the UI never sees a stale value.
void startSession(SystemState mode, PageState page, unsigned long durMs) {
  if ((mode == MEASURE_ECG || mode == MEASURE_DUAL) && isChargerConnected()) {
    unsigned long now = millis();
    showToast("UNPLUG CHARGER", 1800, now);
    sndPlay(SND_DENIED);
    return;
  }
  measurementDuration = durMs;
  currentPage = page;
  toastUntil = 0;
  toastText[0] = 0;
  powerSensors(mode);
}

// Finalize + stop the running measurement (auto-timeout OR manual stop).
// Computes the final reading exactly like the original code did, then plays
// the "reading saved" celebration + jingle. If there is nothing to save
// (e.g. stopped before any valid SpO2 window) it says so instead of
// pretending a reading was saved.
void finishMeasurement(unsigned long now) {
  bool hasReading = true;
  if (sysState == MEASURE_TEMP) {
#ifdef ENABLE_BENCH_SIM
    current_temp = simBodyTempC;
    tempSampleCount = 0;
#else
    if (mlxFound) {
      // Grab any remaining samples immediately rather than waiting out
      // the normal 100ms spacing — the reading window has already
      // elapsed (or the user stopped it), so finish up now.
      while (tempSampleCount < 5) {
        tempSamples[tempSampleCount++] = mlx.readObjectTempC();
        esp_task_wdt_reset();
      }
      // Report honest IR skin temperature (median-of-5) without a hidden +2.0 C
      // fabrication offset, and invalidate below 16 C ambient per HARDWARE.md §10.
      float amb = mlx.readAmbientTempC();
      float t = medianOf5(tempSamples);
      if (!isnan(amb) && amb < 16.0f) {
        hasReading = false;
        showToast("AMB < 16C", 1500, now);
      } else if (!isnan(t) && t >= 20.0f && t <= 45.0f) {
        current_temp = t;
      } else {
        hasReading = false;
      }
      tempSampleCount = 0;
    } else {
      hasReading = false;
    }
#endif
  } else if (sysState == MEASURE_SPO2) {
    // Final result = MEDIAN of the last PPG_HISTORY_LEN accepted windows
    // (the steady tail of the session), NOT whatever the EMA happened to
    // be at timeout. Requires >=3 accepted windows — otherwise the last
    // smoothed value (or 0 if there never was one) stands.
    if (nSpo2Hist >= 3)
      current_spo2 = (uint16_t)medianOfI32(spo2Hist, nSpo2Hist);
    if (nHrHist >= 3)
      current_hr = (uint16_t)medianOfI32(hrHist, nHrHist);
    hasReading = (current_spo2 > 0);
  } else if (sysState == MEASURE_ECG) {
    hasReading = (ecg_hr > 0);
  } else if (sysState == MEASURE_DUAL) {
    // Finalize steady-tail SpO2 median during Dual Guardian sessions too;
    // fall back to PPG median HR only if ECG has not locked a valid rate.
    if (nSpo2Hist >= 3)
      current_spo2 = (uint16_t)medianOfI32(spo2Hist, nSpo2Hist);
    if (ecg_hr == 0 && nHrHist >= 3)
      current_hr = (uint16_t)medianOfI32(hrHist, nHrHist);
    hasReading = (current_spo2 > 0 || ecg_hr > 0);
  }

  if (hasReading) {
    // Capture which page just finalized (and when) *before* powerSensors()
    // flips sysState back to idle, so the completion celebration knows
    // which page's summary view to decorate.
    measurementCompleteAnimTime = now;
    measurementCompletePage = currentPage;
    sndPlay(SND_COMPLETE);
  } else {
    measurementCompletePage = PAGE_HOME; // no celebration
    showToast("NO READING", 1500, now);
    sndPlay(SND_STOP);
  }
  sndSkipStopCue = true; // the state-edge detector must not add a 2nd "stop" sound
  powerSensors(SYS_IDLE); // Done, back to sleep
  // Extend the fast-redraw burst so the "reading saved" celebration also
  // gets enough frames.
  animBurstUntil = now + ANIM_COMPLETE_MS + 50;
}

void toggleMute(unsigned long now) {
  soundMuted = !soundMuted;
  muteDirty = true; // saved to flash later, when idle (flash writes stall the cache)
  muteChangedAt = now;
  sndPlay(soundMuted ? SND_MUTE : SND_UNMUTE);
  showToast(soundMuted ? "SOUND OFF" : "SOUND ON", 1000, now);
}

void denyAction(const char *msg, unsigned long now) {
  showToast(msg, 1200, now);
  sndPlay(SND_DENIED);
}

void handleButtonEvent(uint8_t btn, uint8_t ev, unsigned long now) {
  ledButtonFlashUntil = now + 40; // 40 ms optical feedback flash on any button tap
  bool idle = (sysState == SYS_IDLE);
  PageState pg = currentPage;

  if (btn == BTNID_START) {
    if (ev == BTNEV_SHORT) {
      if (!idle) {
        denyAction("HOLD BTN1 TO STOP", now);
        return;
      }
      if (pg == PAGE_SPO2)
        startSession(MEASURE_SPO2, PAGE_SPO2, 30000);
      else if (pg == PAGE_ECG)
        startSession(MEASURE_ECG, PAGE_ECG, 30000);
      else if (pg == PAGE_TEMP)
        startSession(MEASURE_TEMP, PAGE_TEMP, 5000);
      else
        denyAction("PICK A TEST: NEXT>", now);
    } else if (ev == BTNEV_LONG) {
      if (!idle) { // hold while measuring = STOP and save
        finishMeasurement(now);
        return;
      }
      if (pg == PAGE_SPO2)
        startSession(MEASURE_SPO2, PAGE_SPO2, 0); // continuous SpO2
      else if (pg == PAGE_ECG)
        startSession(MEASURE_DUAL, PAGE_ECG, 0); // ECG + SpO2 guardian, continuous
      else if (pg == PAGE_TEMP)
        startSession(MEASURE_TEMP, PAGE_TEMP, 5000);
      else
        denyAction("PICK A TEST: NEXT>", now);
    }
    return;
  }

  if (btn == BTNID_NEXT) {
    if (!idle) {
      denyAction("TEST RUNNING", now);
      return;
    }
    if (ev == BTNEV_SHORT) {
      changePage(+1, now);
      sndPlay(SND_CLICK);
    } else if (ev == BTNEV_LONG) {
      if (pg != PAGE_HOME) {
        goHome(now);
        sndPlay(SND_HOME);
      }
    }
    return;
  }

  if (btn == BTNID_BACK) {
    if (ev == BTNEV_LONG) { // mute works any time, even mid-measurement
      toggleMute(now);
      return;
    }
    if (!idle) {
      denyAction("TEST RUNNING", now);
      return;
    }
    changePage(-1, now);
    sndPlay(SND_BACK);
  }
}

// ---------------------------------------------------------
// CORE 1: UI & TELEMETRY
// ---------------------------------------------------------
void core1TaskFunction(void *pvParameters) {
  unsigned long last_telemetry = 0;
  unsigned long last_display = 0;
  unsigned long last_mpu_poll = 0;
  unsigned long last_bme_poll = 0;
  uint8_t telemetryTickCount = 0;

  // Per-loop edge-detection memory for the sound cues (Core 1 only)
  SystemState lastSysSeen = SYS_IDLE;
  bool lastBeatSeen = false;
  bool lastFingerSeen = false;
  bool lastLockSeen = false;
  bool lastLeadOffSeen = false;
  unsigned long lastLeadOffBeep = 0;
  unsigned long lastLowBattBeep = 0;
  bool lowBattBeeped = false;

  // Task watchdog: Core 1 (UI + BLE) must prove liveness every 5 s.
  // A hung display loop or stalled BLE stack now triggers a clean
  // reboot instead of silently freezing a clinical device.
  esp_task_wdt_add(NULL);

  for (;;) {
    esp_task_wdt_reset();
    unsigned long current_time = millis();

    // Buttons: events come from the audio/input task (debounced, 5 ms polled)
    uint8_t evCode;
    while (btnEventQueue != NULL &&
           xQueueReceive(btnEventQueue, &evCode, 0) == pdTRUE) {
      lastActivityMs = current_time;
      handleButtonEvent(evCode >> 4, evCode & 0x0F, current_time);
    }

    // Queued BLE mode commands (dispatched safely here rather than inside
    // Bluedroid's callback context so I2C / DSP transitions stay serialized).
    BleCtrlCmd bleCtrl;
    while (bleCmdQueue != NULL &&
           xQueueReceive(bleCmdQueue, &bleCtrl, 0) == pdTRUE) {
      lastActivityMs = current_time;
      if (bleCtrl.cmd == 0x01) {
        startSession(MEASURE_SPO2, PAGE_SPO2,
                     bleCtrl.hasDur ? bleCtrl.durMs : 30000);
      } else if (bleCtrl.cmd == 0x02) {
        startSession(MEASURE_ECG, PAGE_ECG,
                     bleCtrl.hasDur ? bleCtrl.durMs : 30000);
      } else if (bleCtrl.cmd == 0x03) {
        startSession(MEASURE_TEMP, PAGE_TEMP,
                     bleCtrl.hasDur ? bleCtrl.durMs : 5000);
      } else if (bleCtrl.cmd == 0x04) {
        startSession(MEASURE_DUAL, PAGE_ECG,
                     bleCtrl.hasDur ? bleCtrl.durMs : 0);
      } else if (bleCtrl.cmd == 0x00) {
        currentPage = PAGE_HOME;
        powerSensors(SYS_IDLE);
        measurementDuration = 0;
      }
    }

    // Charger interlock safety check during active ECG/Dual monitoring
    if ((sysState == MEASURE_ECG || sysState == MEASURE_DUAL) &&
        isChargerConnected()) {
      powerSensors(SYS_IDLE);
      showToast("CHARGER UNSAFE", 1800, current_time);
      sndPlay(SND_DENIED);
    }

    // Auxiliary I2C0 sensors polled exclusively on Core 1 (zero bus race with OLED/MLX)
#ifdef ENABLE_BENCH_SIM
    handleSimSerialCommand();
    battery_percent = simBatteryPct;
    current_battery_v = 3.3f + (simBatteryPct / 100.0f) * 0.9f;
    envTempC = 28.4f;
    envPressureHpa = 1013.2f;
    envHumidityPct = 58.0f;
    fallAlarmLatched = fallDetector.isFallLatched((uint32_t)current_time);
#else
    if (mpuFound && (current_time - last_mpu_poll >= 20)) {
      last_mpu_poll = current_time;
      mpuPoll(current_time);
    }
    if (bmeFound && (current_time - last_bme_poll >= 5000)) {
      last_bme_poll = current_time;
      bmePoll(current_time);
    }
#endif

    // Measurement Timer State Machine
    if (sysState != SYS_IDLE) {
      unsigned long elapsed = current_time - measurementStartTime;

      // Temperature median-of-5: sample once every ~100ms via a
      // non-blocking timestamp check instead of five sequential
      // delay(100) calls. The old blocking version froze touch
      // input, BLE telemetry and the display for ~400ms on every
      // single temp reading. This keeps the reads on Core 1
      // deliberately: the MLX90614 and the OLED share the same
      // Wire bus, so moving the reads to Core 0 would trade a 400ms
      // UI stall for a genuine two-core I2C bus race.
      if (sysState == MEASURE_TEMP && mlxFound &&
          (measurementDuration == 0 || elapsed <= measurementDuration)) {
        if (tempSampleCount < 5 && current_time - tempLastSampleTime >= 100) {
          tempSamples[tempSampleCount++] = mlx.readObjectTempC();
          tempLastSampleTime = current_time;
        }
      }

      // Only auto-finalize if measurementDuration is non-zero (0 =
      // Continuous/Infinite)
      if (measurementDuration > 0 && elapsed > measurementDuration) {
        finishMeasurement(current_time);
      }
    }

    // BLE connect/disconnect edge detection — deviceConnected is flipped
    // from the BLE stack's own callback context; polling it here (rather
    // than animating inside the callback) keeps the callback itself fast
    // and non-blocking.
    if (deviceConnected != lastDeviceConnectedSeen) {
      lastDeviceConnectedSeen = deviceConnected;
      bleStateChangeValid = true;
      bleStateChangeAnimTime = current_time;
      bleStateChangeWasConnect = deviceConnected;
      // A BLE state flip is exactly the kind of short-lived flash
      // event the burst mode exists for.
      animBurstUntil = current_time + ANIM_BLE_MS + 50;
      // Kick off the LED blink pattern for this edge: 2 quick
      // blinks for "connected", 4 for "disconnected".
      ledBleBlinkStartTime = current_time;
      ledBleBlinkPulsesLeft = deviceConnected ? 2 : 4;
      sndPlay(deviceConnected ? SND_BLE_ON : SND_BLE_OFF);
    }

    // ---- SOUND CUES (edge-detected here so they work for button AND BLE
    // ---- initiated actions, and never run inside the BLE callback) ----
    {
      SystemState sNow = sysState;
      bool ecgActive = (sNow == MEASURE_ECG || sNow == MEASURE_DUAL);
      bool spo2Active = (sNow == MEASURE_SPO2);

      if (sNow != lastSysSeen) {
        if (sNow != SYS_IDLE) {
          sndPlay(SND_START);
          lastBeatSeen = showHeartIcon;
          lastFingerSeen = false;
          lastLockSeen = false;
          lastLeadOffSeen = false;
          lastLeadOffBeep = current_time;
        } else if (sndSkipStopCue) {
          sndSkipStopCue = false; // finishMeasurement() already played its sound
        } else {
          sndPlay(SND_STOP); // stopped remotely (BLE command 0x00)
        }
        lastSysSeen = sNow;
      }

      // Heartbeat beep, pulse-oximeter style: pitch follows SpO2.
      bool beat = showHeartIcon;
      if (beat && !lastBeatSeen) {
        bool beatOk = false;
#if BEEP_ON_BEAT_SPO2
        if (spo2Active && fingerPresent && !ppgLowSignal &&
            ppgSamples >= PPG_BUFFER_SIZE)
          beatOk = true;
#endif
#if BEEP_ON_BEAT_ECG
        if (ecgActive && !leadOff)
          beatOk = true;
#endif
        if (beatOk) {
          uint16_t s = current_spo2;
          uint16_t f = 2200;
          if (s >= 80) {
            if (s > 100)
              s = 100;
            f = 1800 + (s - 80) * 40; // 80% -> 1800 Hz ... 100% -> 2600 Hz
          }
          sndPlayArg(SND_BEAT, f);
        }
      }
      lastBeatSeen = beat;

      // Finger on / off and "LOCKED" ding (SpO2 only; kept quiet during ECG)
      if (spo2Active) {
        bool fp = fingerPresent;
        if (fp != lastFingerSeen) {
          sndPlay(fp ? SND_FINGER_ON : SND_FINGER_OFF);
          lastFingerSeen = fp;
        }
        if (spo2Locked && !lastLockSeen)
          sndPlay(SND_LOCKED);
        lastLockSeen = spo2Locked;
      }

      // ECG lead-off warning: 3 beeps every 5 s once 3 s have passed since
      // the start (gives time to attach), and a tick when contact returns.
      if (ecgActive) {
        bool lo = leadOff;
        if (lo) {
          if (current_time - measurementStartTime > 3000 &&
              current_time - lastLeadOffBeep > 5000) {
            sndPlay(SND_LEAD_OFF);
            lastLeadOffBeep = current_time;
          }
        } else if (lastLeadOffSeen) {
          sndPlay(SND_LEAD_OK);
        }
        lastLeadOffSeen = lo;
      }

#if LOW_BATT_BEEP
      // Low battery: warn every 60 s, idle only (never beep over a recording).
      // Reset latched state once voltage recovers cleanly above threshold + 2%.
      if (battery_percent >= LOW_BATTERY_PCT + 2) {
        lowBattBeeped = false;
      } else if (sNow == SYS_IDLE && battery_v_smoothed >= 0.0f &&
                 current_time > 8000 && battery_percent < LOW_BATTERY_PCT &&
                 (!lowBattBeeped || current_time - lastLowBattBeep > 60000UL)) {
        sndPlay(SND_LOW_BATT);
        lastLowBattBeep = current_time;
        lowBattBeeped = true;
      }
#endif

      // Save the sound ON/OFF setting once things are quiet (flash write).
      if (muteDirty && sNow == SYS_IDLE && (current_time - muteChangedAt) > 1500) {
        prefs.putBool("mute", soundMuted);
        muteDirty = false;
      }
    }

    // Drive the status LED every pass (cheap digitalWrite, no delay) so
    // the heartbeat pulse tracks each beat as tightly as possible,
    // independent of the display's own (slower) refresh rate.
    updateStatusLed(current_time);

    // Retained Telemetry (4Hz)
    if (current_time - last_telemetry >= 250) {
      last_telemetry = current_time;

      // Raw per-call reading already averages 8 ADC samples, but that
      // alone still lets normal divider/ADC noise flip battery_percent
      // between adjacent table steps. An exponential moving average
      // across *readings* fixes that: each new sample only nudges the
      // running value by 10%. alpha=0.1 settles in a few seconds.
      bool firstBatterySample = (battery_v_smoothed < 0.0f);
      float raw_battery_v = readBatteryVoltage();
      if (firstBatterySample) {
        battery_v_smoothed = raw_battery_v; // first-ever reading: seed directly
      } else {
        battery_v_smoothed = battery_v_smoothed * 0.9f + raw_battery_v * 0.1f;
      }
      current_battery_v = battery_v_smoothed;

      // Hysteresis on top of the smoothed voltage: only adopt the new
      // percentage once it has drifted at least BATTERY_PCT_HYSTERESIS
      // points away from what's currently shown. The very first sample is
      // adopted immediately so the screen never starts at a fake 0%.
      int newBatteryPct = batteryPercentFromVoltage(current_battery_v);
      const int BATTERY_PCT_HYSTERESIS = 2;
      if (firstBatterySample ||
          abs(newBatteryPct - battery_percent) >= BATTERY_PCT_HYSTERESIS) {
        battery_percent = newBatteryPct;
      }

      if (deviceConnected) {
        // Payload retains last known values for inactive sensors.
        // Byte layout (app contract):
        //   [0]=0x01 pkt id, [1]=PROTOCOL_VERSION, [2]=HR, [3]=SpO2,
        //   [4-5]=temp x100 LE, [6-7]=last RR ms LE, [8]=ECG SQI (0 if lead-off/unmeasured),
        //   [9]=flags (bit0=beat, bit1=fall, bit2=lead-off, bit3=finger-off,
        //   bit4=SpO2 locked/stabilized, bit5=low PPG signal),
        //   [14]=battery %,
        //   [15]=sysState so the app can sync UI,
        //   [16-19]=device uptime ms (uint32 LE).
        uint8_t tx_telemetry[20] = {0x01, PROTOCOL_VERSION, (uint8_t)current_hr,
                                    (uint8_t)current_spo2};
        int16_t temp_x100 = (int16_t)(current_temp * 100);
        tx_telemetry[4] = temp_x100 & 0xFF;
        tx_telemetry[5] = (temp_x100 >> 8) & 0xFF;
        tx_telemetry[6] = last_rr_ms & 0xFF;
        tx_telemetry[7] = (last_rr_ms >> 8) & 0xFF;
        tx_telemetry[8] = leadOff ? 0 : current_ecg_sqi;
        uint8_t flags = 0;
        if (showHeartIcon)
          flags |= 0x01; // beat flash
        if (fallAlarmLatched)
          flags |= 0x02; // MPU6050 3-phase fall latched (30s)
        if (leadOff)
          flags |= 0x04; // lead-off
        if (!fingerPresent &&
            (sysState == MEASURE_SPO2 || sysState == MEASURE_DUAL))
          flags |= 0x08; // finger-off
        if (spo2Locked &&
            (sysState == MEASURE_SPO2 || sysState == MEASURE_DUAL))
          flags |= 0x10; // SpO2 reading stabilized (3 stable windows)
        if (ppgLowSignal &&
            (sysState == MEASURE_SPO2 || sysState == MEASURE_DUAL) &&
            fingerPresent)
          flags |= 0x20; // low perfusion — poor optical signal
        tx_telemetry[9] = flags;
        tx_telemetry[10] = (uint8_t)(current_ptt_ms & 0xFF);
        tx_telemetry[11] = (uint8_t)((current_ptt_ms >> 8) & 0xFF);
        tx_telemetry[14] = battery_percent;
        tx_telemetry[15] = (uint8_t)sysState;
        uint32_t up = (uint32_t)current_time;
        tx_telemetry[16] = (uint8_t)(up & 0xFF);
        tx_telemetry[17] = (uint8_t)((up >> 8) & 0xFF);
        tx_telemetry[18] = (uint8_t)((up >> 16) & 0xFF);
        tx_telemetry[19] = (uint8_t)((up >> 24) & 0xFF);
        pTelemetryChar->setValue(tx_telemetry, 20);
        pTelemetryChar->notify();

        // Notify auxiliary sensor & dual-rate concordance status at 1 Hz
        if ((telemetryTickCount++ & 0x03) == 0 && pStatusChar != NULL) {
          uint8_t sensorMask = 0;
          if (mlxFound) sensorMask |= 0x01;
          if (maxFound) sensorMask |= 0x02;
          if (bmeFound) sensorMask |= 0x04;
          if (mpuFound) sensorMask |= 0x08;
          if (fallAlarmLatched) sensorMask |= 0x10;
          if (isChargerConnected()) sensorMask |= 0x20;
          uint8_t st[16];
          packStatusFrame(st, PROTOCOL_VERSION, envTempC, envPressureHpa,
                          envHumidityPct, envBaroDeltaHpa, sensorMask,
                          (uint8_t)current_dual_concordance, current_ppg_sqi,
                          ecg_hr, spo2_hr);
          pStatusChar->setValue(st, sizeof(st));
          pStatusChar->notify();
        }
      }
    }

#if IDLE_SLEEP_TIMEOUT_MS > 0
    if (sysState == SYS_IDLE && !deviceConnected &&
        (current_time - lastActivityMs >= IDLE_SLEEP_TIMEOUT_MS)) {
      enterSafeDeepSleep();
    }
#endif

    // Display Refresh: normally ~4 Hz (250ms) to stop BLE starvation,
    // temporarily bumped to ~20 Hz (ANIM_BURST_FPS_MS) during short
    // measurement sting / celebration / BLE flash animations. Page switches
    // set forceDisplayRedraw for instant response without any wipe delay.
    bool bursting = current_time < animBurstUntil;
    unsigned long displayIntervalMs = bursting ? ANIM_BURST_FPS_MS : 250;
    if (forceDisplayRedraw || (current_time - last_display >= displayIntervalMs)) {
      forceDisplayRedraw = false;
      last_display = current_time;
      display.clearDisplay();

      switch (currentPage) {
      case PAGE_HOME:
        drawPageHome(current_time);
        break;
      case PAGE_SPO2:
        drawPageSpO2(current_time);
        break;
      case PAGE_ECG:
        drawPageECG(current_time);
        break;
      case PAGE_TEMP:
        drawPageTemp(current_time);
        break;
      case PAGE_SYS:
        drawPageSys();
        break;
      }

      // Cross-page overlays — drawn after the page content in dedicated
      // non-overlapping zones (top-right battery icon; footer y=54..63).
      drawLowBatteryOverlay(current_time);
      drawPageDots();
      drawToastOverlay(current_time);
      drawBleStateChangeOverlay(current_time);

      display.display();
    }
    vTaskDelay(pdMS_TO_TICKS(10));
  }
}

// ---------------------------------------------------------
// BOOT & SETUP
// ---------------------------------------------------------
//
// The intro is themed on the physical enclosure: a plus-shaped
// "Band-Aid" cross (see hardware/design render) with a heartbeat
// mascot that blinks awake. It is a fixed sequence of delay()-based
// frames — display + BLE + sensors haven't started their RTOS tasks yet
// at this point, so blocking here costs nothing at runtime. The buzzer
// cues are queued to the audio task, which already runs by now, so the
// sound plays in sync with the frames. Total runtime: ~3.6 s.

// Small helper: draws a checkmark glyph (two short strokes) — used by
// the diagnostic checklist so passes feel like a "tick", not just text.
void drawBootCheck(int x, int y) {
  display.drawLine(x, y + 3, x + 2, y + 5, SSD1306_WHITE);
  display.drawLine(x + 2, y + 5, x + 6, y - 1, SSD1306_WHITE);
}

// Ease-out cubic — motion starts fast and settles gently instead of
// stopping dead. t is 0..1. Used by the sweep and slide-in so those
// moves read as "designed" rather than a raw linear for-loop.
float easeOutCubic(float t) {
  float f = t - 1.0f;
  return f * f * f + 1.0f;
}

// Checked at each animation frame inside playBootAnimation(). Holding
// any button during boot clears the screen, silences the buzzer and
// returns immediately, so field restarts don't have to sit through the
// full intro every time. The pins are already INPUT_PULLUP by then.
#define BOOT_SKIP_CHECK()                                                      \
  do {                                                                         \
    if (bootSkipRequested()) {                                                 \
      sndStop();                                                               \
      display.clearDisplay();                                                  \
      display.display();                                                       \
      return;                                                                  \
    }                                                                          \
  } while (0)

void playBootAnimation() {
  display.clearDisplay();
  display.setTextColor(SSD1306_WHITE);

  // --- 0. Branded title reveal, synchronized with startup music ---
  // Music starts right as the FIRST visible text frame hits the OLED (f == 1),
  // never before, and visual frames are paced for 100 kHz I2C (~95 ms/flush)
  // so the ~4.0 s visual flow and ~4.0 s melody run continuously together.
  display.setTextSize(2);
  int line1X = 16, line1Y = 8;  // "SWASTHYA" — 8 chars * 12px = 96px
  int line2X = 22, line2Y = 26; // "SETU AI"  — 7 chars * 12px = 84px

  const int REVEAL_FRAMES = 7;
  for (int f = 1; f <= REVEAL_FRAMES; f++) {
    float t = f / (float)REVEAL_FRAMES;
    int revealX = (int)(easeOutCubic(t) * 128);
    display.clearDisplay();
    display.setCursor(line1X, line1Y);
    display.print("SWASTHYA");
    display.setCursor(line2X, line2Y);
    display.print("SETU AI");
    display.fillRect(revealX, 6, 128 - revealX, 36, SSD1306_BLACK);
    display.display();
    if (f == 1) {
      // Start melody the instant the first text appears on the OLED
      sndPlay(SND_STARTUP_SONG);
    }
    delay(6);
    BOOT_SKIP_CHECK();
  }

  // Heart blips awake cleanly below "SETU AI" (y=45..60), no competing tick sounds
  for (int i = 0; i < 2; i++) {
    display.fillRect(56, 45, 16, 16, SSD1306_BLACK);
    display.drawBitmap(56, 45, bmp_heart_16, 16, 16, SSD1306_WHITE);
    display.display();
    delay(45);
    BOOT_SKIP_CHECK();
    display.fillRect(56, 45, 16, 16, SSD1306_BLACK);
    display.display();
    delay(35);
    BOOT_SKIP_CHECK();
  }
  display.drawBitmap(56, 45, bmp_heart_16, 16, 16, SSD1306_WHITE);
  display.display();
  delay(80);
  BOOT_SKIP_CHECK();
  display.invertDisplay(true);
  delay(35);
  BOOT_SKIP_CHECK();
  display.invertDisplay(false);
  delay(45);
  BOOT_SKIP_CHECK();

  // --- 1. Plus-shaped "Band-Aid" cross draws itself, arm by arm ---
  display.clearDisplay();
  int cx = 64, cy = 30, arm = 4, armLen = 18;
  display.fillRect(cx - arm, cy - arm, arm * 2, arm * 2, SSD1306_WHITE);
  const int CROSS_FRAMES = 6;
  for (int f = 1; f <= CROSS_FRAMES; f++) {
    float t = f / (float)CROSS_FRAMES;
    int step = (int)(easeOutCubic(t) * armLen);
    display.drawRect(cx - arm, cy - arm - step, arm * 2, step,
                     SSD1306_WHITE);                                    // up
    display.drawRect(cx + arm, cy - arm, step, arm * 2, SSD1306_WHITE); // right
    display.drawRect(cx - arm, cy + arm, arm * 2, step, SSD1306_WHITE); // down
    display.drawRect(cx - arm - step, cy - arm, step, arm * 2,
                     SSD1306_WHITE); // left
    display.display();
    delay(6);
    BOOT_SKIP_CHECK();
  }
  display.setTextSize(1);
  display.setCursor(19, 55);
  display.print("SWASTHYASETU AI");
  display.display();
  delay(70);
  BOOT_SKIP_CHECK();
  display.invertDisplay(true);
  delay(40);
  BOOT_SKIP_CHECK();
  display.invertDisplay(false);
  delay(80);
  BOOT_SKIP_CHECK();

  // --- 2. Tagline card eases in smoothly ---
  const int SLIDE_FRAMES = 5;
  for (int f = 1; f <= SLIDE_FRAMES; f++) {
    float t = f / (float)SLIDE_FRAMES;
    int offset = 64 - (int)(easeOutCubic(t) * 64);
    display.clearDisplay();
    display.drawRoundRect(4 + offset, 6, 120, 52, 6, SSD1306_WHITE);
    if (t > 0.35f) {
      int textFade = offset / 2;
      display.setCursor(14 + textFade, 14);
      display.print("Record vitals.");
      display.setCursor(14 + textFade, 26);
      display.print("Get triage.");
      display.setCursor(14 + textFade, 38);
      display.print("No internet needed.");
    }
    display.display();
    delay(8);
    BOOT_SKIP_CHECK();
  }
  delay(320);
  BOOT_SKIP_CHECK();

  // --- 3. Diagnostic hardware check with ticks + smooth bar ---
  display.clearDisplay();
  display.drawRect(0, 0, 128, 64, SSD1306_WHITE);
  display.setTextSize(1);
  display.setCursor(10, 6);
  display.print("AI HARDWARE DIAG");
  display.drawLine(8, 16, 120, 16, SSD1306_WHITE);
  display.display();
  delay(40);
  BOOT_SKIP_CHECK();

  display.setCursor(10, 22);
  display.print(mlxFound ? "MLX90614 TEMP" : "[WARN] MLX MISSING");
  if (mlxFound)
    drawBootCheck(106, 22);
  display.display();
  delay(55);
  BOOT_SKIP_CHECK();

  display.setCursor(10, 33);
  display.print(maxFound ? "MAX30102 PPG" : "[WARN] MAX MISSING");
  if (maxFound)
    drawBootCheck(106, 33);
  display.display();
  delay(55);
  BOOT_SKIP_CHECK();

  display.setCursor(10, 44);
  display.print("AD8232 ECG");
  drawBootCheck(106, 44);
  display.display();
  delay(55);
  BOOT_SKIP_CHECK();

  display.drawRect(10, 55, 108, 4, SSD1306_WHITE);
  for (int w = 18; w <= 106; w += 18) {
    if (w > 106)
      w = 106;
    display.fillRect(11, 56, w, 2, SSD1306_WHITE);
    display.display();
    delay(10);
    BOOT_SKIP_CHECK();
  }
  display.fillRect(11, 56, 106, 2, SSD1306_WHITE);
  display.display();
  delay(120);
  BOOT_SKIP_CHECK();
}

void setup() {
  Serial.begin(115200);
  bootTime = millis();

  pinMode(ECG_SDN_PIN, OUTPUT);
  digitalWrite(ECG_SDN_PIN, LOW); // Start powered off (Isolation)
  pinMode(ECG_LO_PLUS_PIN, INPUT);
  pinMode(ECG_LO_MINUS_PIN, INPUT);
  pinMode(BATTERY_PIN, INPUT);
  // Calibrate the ADC from the factory eFuse values. GPIO35 is ADC1_CH7;
  // 11 dB attenuation spans ~0..3.1 V at the pin, i.e. 0..6.2 V after the
  // divider — comfortably covering a 4.2 V cell.
#if ESP_ARDUINO_VERSION_MAJOR >= 3
  analogSetPinAttenuation(BATTERY_PIN, ADC_ATTEN_DB_12);
  pinMode(ECG_ANALOG_PIN, INPUT);
  analogSetPinAttenuation(
      ECG_ANALOG_PIN, ADC_ATTEN_DB_12); // 0..3.3V full-scale for 1.65V AD8232 baseline
  esp_adc_cal_characterize(ADC_UNIT_1, ADC_ATTEN_DB_12, ADC_WIDTH_BIT_12, 1100,
                           &adcChars); // DB_11 deprecated in core 3.x
#else
  analogSetPinAttenuation(BATTERY_PIN, ADC_11db);
  pinMode(ECG_ANALOG_PIN, INPUT);
  analogSetPinAttenuation(
      ECG_ANALOG_PIN, ADC_11db); // 0..3.3V full-scale for 1.65V AD8232 baseline
  esp_adc_cal_characterize(ADC_UNIT_1, ADC_ATTEN_DB_11, ADC_WIDTH_BIT_12, 1100,
                           &adcChars);
#endif
  pinMode(LED_PIN, OUTPUT);

  // Push buttons: one leg to the GPIO, the other to GND. Internal pull-up,
  // so a press reads LOW. (GPIO12: do NOT add an external pull-up.)
  pinMode(BTN_START_PIN, INPUT_PULLUP);
  pinMode(BTN_NEXT_PIN, INPUT_PULLUP);
  pinMode(BTN_BACK_PIN, INPUT_PULLUP);

  // Saved settings (sound ON/OFF survives power cycles)
  prefs.begin("ssai", false);
  soundMuted = prefs.getBool("mute", false);

  // Buzzer + audio/button task. Started first so boot cues and button polling
  // work cleanly during setup() without blocking DSP/BLE later.
  btnEventQueue = xQueueCreate(8, sizeof(uint8_t));
  sndQueue = xQueueCreate(8, sizeof(SndReq));
  buzzerBegin();
  xTaskCreatePinnedToCore(audioInputTaskFunction, "Audio_Btn", 4096, NULL, 2,
                          &AudioTask, 1);

  // Quick optical power-on LED confirmation (keep buzzer silent until OLED
  // intro text begins so sound and visuals start together).
#ifndef DEMO_BOOT
  sndPlay(SND_POWER_ON);
#endif
  for (int i = 0; i < 3; i++) {
    digitalWrite(LED_PIN, HIGH);
    delay(45);
    digitalWrite(LED_PIN, LOW);
    delay(45);
  }

  Wire.begin(I2C_SDA_PIN, I2C_SCL_PIN);
  Wire.setClock(100000);
  // Give the Wire peripheral a bounded timeout instead of the default
  // (effectively unbounded on some cores) so a glitched/stuck I2C bus
  // -- a real risk with long sensor wires near the analog ECG front
  // end -- can't indefinitely hang whichever task calls into it.
  Wire.setTimeOut(50); // ms
  I2C_MAX.begin(I2C1_SDA_PIN, I2C1_SCL_PIN);
  I2C_MAX.setTimeOut(50);

#if CHG_STAT_PIN >= 0
  pinMode(CHG_STAT_PIN, INPUT_PULLUP);
#endif

  // Safe probing & initialization of auxiliary I2C sensors (MPU6050 and BME280/BMP280)
  mpuFound = mpuInit();

  Wire.beginTransmission(0x76); // BME280/BMP280 default
  if (Wire.endTransmission(true) == 0 && bmeInit(0x76)) {
    bmeFound = true;
    bmeI2cAddr = 0x76;
  } else {
    Wire.beginTransmission(0x77); // BME280/BMP280 alternate address
    if (Wire.endTransmission(true) == 0 && bmeInit(0x77)) {
      bmeFound = true;
      bmeI2cAddr = 0x77;
    }
  }
  if (bmeFound) {
    bmePoll(millis());
  }

  mlxFound = mlx.begin();
  maxFound = particleSensor.begin(I2C_MAX, I2C_SPEED_FAST);
#ifdef ENABLE_BENCH_SIM
  // Bench-sim build can run on a bare ESP32 DevKit with zero breakouts attached
  mlxFound = true;
  maxFound = true;
  bmeFound = true;
  mpuFound = true;
  Serial.println("[BENCH SIM] Active: synthetic waveforms routed through live DSP");
#endif
  Serial.printf("[I2C PROBE] MLX90614: %s | MAX30102: %s | BME280: %s | MPU6050: %s\n",
                mlxFound ? "FOUND" : "ABSENT",
                maxFound ? "FOUND" : "ABSENT",
                bmeFound ? "FOUND" : "ABSENT",
                mpuFound ? "FOUND" : "ABSENT");
  Serial.printf("[UI] BTN1(START)=GPIO%d BTN2(NEXT)=GPIO%d BTN3(BACK)=GPIO%d | BUZZER=GPIO%d (%s) | sound=%s\n",
                BTN_START_PIN, BTN_NEXT_PIN, BTN_BACK_PIN, BUZZER_PIN,
                BUZZER_ACTIVE ? "active" : "passive", soundMuted ? "MUTED" : "ON");
  // 100 sps / averaging 4 -> 25 sps effective over interfaces bundled
  // to work with the Maxim reference algorithm (4 s windows x 25 sps).
  // 0x3C (60, ~12mA) provides optimal tissue penetration and high SNR without
  // saturation.
  if (maxFound) {
    particleSensor.setup(0x3C, 4, 2, 100, 411, 4096);
    // Symmetric LED current: both Red and IR at 0x3C (~12 mA), matching the
    // calibration condition of Maxim's empirical SpO2 polynomial.
    particleSensor.setPulseAmplitudeRed(0x3C);
    particleSensor.setPulseAmplitudeIR(0x3C);
  }
  ecgConditioningInit();

  bool introPlayed = false;
  if (display.begin(SSD1306_SWITCHCAPVCC, OLED_ADDR)) {
    display.setRotation(OLED_ROTATION); // OLED is mounted upside-down: rotate 180 deg
    display.setTextColor(SSD1306_WHITE);
    display.setTextWrap(false); // prevent long strings from wrapping into bottom footer
    // Maximize OLED panel brightness & contrast for crisp clinical readability
    display.ssd1306_command(SSD1306_SETCONTRAST);
    display.ssd1306_command(0xFF);
#ifdef DEMO_BOOT
    playBootAnimation(); // ~4.0 s branded intro synced with startup melody
    introPlayed = true;
#endif
  }
  if (!introPlayed)
    sndPlay(SND_READY); // no animation (no OLED / DEMO_BOOT off): still say "ready"

#ifdef CONFIG_BT_BLE_50_FEATURES_SUPPORTED
  // Prefer 2M PHY once connected — halves radio airtime for the 250 Hz
  // ECG waveform stream, which is a real battery win on a wearable.
  // (Requires Bluedroid 5.0 features; silently skipped on stock config.)
  BLEDevice::setCustomGapHandler(
      [](esp_gap_ble_cb_event_t event, esp_ble_gap_cb_param_t *param) {
        if (event == ESP_GAP_BLE_UPDATE_CONN_PARAMS_EVT) {
          esp_ble_gap_set_preferred_phy(
              param->update_conn_params.bda, ESP_BLE_GAP_PHY_2M_PREF_MASK,
              ESP_BLE_GAP_PHY_2M_PREF_MASK, ESP_BLE_GAP_PHY_OPTIONS_NO_PREF);
        }
      });
#endif
  BLEDevice::init("SSAI-SENSE-01");
  BLEDevice::setMTU(
      247); // large MTU: more samples per notify, fewer transactions

  // NOTE: bonding/encryption enforcement below is DISABLED for now.
  // Full BLE Secure-Connections bonding before accepting ANY write to the
  // control characteristic makes a normal app (one that never initiates BLE
  // pairing) have its start-SpO2/ECG/Temp writes silently rejected, which
  // looks exactly like "can't connect / can't measure". Re-enable this only
  // once the companion app is confirmed to handle the OS-level BLE
  // pairing/bonding prompt.
  // BLESecurity *pSecurity = new BLESecurity();
  // pSecurity->setAuthenticationMode(ESP_LE_AUTH_REQ_SC_BOND);
  // pSecurity->setCapability(ESP_IO_CAP_NONE);
  // pSecurity->setInitEncryptionKey(ESP_BLE_ENC_KEY_MASK |
  // ESP_BLE_ID_KEY_MASK);

#ifdef ENABLE_CLINIC_OTA
  WiFi.mode(WIFI_STA);
  WiFi.begin(OTA_WIFI_SSID, OTA_WIFI_PASS);
  ArduinoOTA.setHostname("SSAI-SENSE-01");
  ArduinoOTA.begin();
#endif
  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new MyServerCallbacks());
  BLEService *pService = pServer->createService(SERVICE_UUID);

  BLECharacteristic *pDevInfoChar = pService->createCharacteristic(
      DEV_INFO_CHAR_UUID, BLECharacteristic::PROPERTY_READ);
  pDevInfoChar->setValue("3.0.0");

  pTelemetryChar = pService->createCharacteristic(
      TELEMETRY_CHAR_UUID, BLECharacteristic::PROPERTY_NOTIFY);
  pTelemetryChar->addDescriptor(new BLE2902());

  BLECharacteristic *pControlChar = pService->createCharacteristic(
      CONTROL_CHAR_UUID,
      BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_WRITE_NR);
  pControlChar->setCallbacks(new MyControlCallbacks());
  // Access permission restriction removed -- see the disabled BLESecurity
  // block above for why. Plain write, same as DEV_INFO/TELEMETRY.

  pWaveformChar = pService->createCharacteristic(
      WAVEFORM_CHAR_UUID, BLECharacteristic::PROPERTY_NOTIFY);
  pWaveformChar->addDescriptor(new BLE2902());

  pStatusChar = pService->createCharacteristic(
      STATUS_CHAR_UUID,
      BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  pStatusChar->addDescriptor(new BLE2902());
  {
    uint8_t stMask = (mlxFound ? 0x01 : 0) | (maxFound ? 0x02 : 0) |
                     (bmeFound ? 0x04 : 0) | (mpuFound ? 0x08 : 0) |
                     (isChargerConnected() ? 0x20 : 0);
    uint8_t initSt[16];
    packStatusFrame(initSt, PROTOCOL_VERSION, envTempC, envPressureHpa,
                    envHumidityPct, envBaroDeltaHpa, stMask, 0, 0, 0, 0);
    pStatusChar->setValue(initSt, sizeof(initSt));
  }
  pService->start();
  BLEAdvertising *pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(true);
  BLEDevice::startAdvertising();

  // 64-deep queue ~= 256 ms of 250 Hz samples — absorbs BLE notify
  // bursts on Core 0 that previously overflowed the 20-deep queue.
  ecgQueue = xQueueCreate(64, sizeof(int16_t));
  bleCmdQueue = xQueueCreate(8, sizeof(BleCtrlCmd));
  i2cMaxMutex = xSemaphoreCreateMutex();
  lastActivityMs = millis();

#if ESP_ARDUINO_VERSION_MAJOR >= 3
  timer = timerBegin(1000000); // 1 MHz tick
  timerAttachInterrupt(timer, &onEcgTimer);
  timerAlarm(timer, 4000, true, 0); // 250 Hz
#else
  // Core 2.x legacy timer API: timer 0, 80 -> 1 MHz, count up
  timer = timerBegin(0, 80, true);
  timerAttachInterrupt(timer, &onEcgTimer, true);
  timerAlarmWrite(timer, 4000, true); // 250 Hz
  timerAlarmEnable(timer);
#endif

  // 5 s task watchdog, fed by both Core 0 and Core 1 tasks (previously
  // only Core 1 registered — see core0TaskFunction()).
#if ESP_ARDUINO_VERSION_MAJOR >= 3
  esp_task_wdt_config_t wdt_cfg = {
      .timeout_ms = 5000, .idle_core_mask = 0, .trigger_panic = true};
  esp_task_wdt_init(&wdt_cfg);
#else
  esp_task_wdt_init(5, true);
#endif
  xTaskCreatePinnedToCore(core0TaskFunction, "Core0_DSP", 10000, NULL, 2,
                          &Core0Task, 0);
  xTaskCreatePinnedToCore(core1TaskFunction, "Core1_TLM", 10000, NULL, 1,
                          &Core1Task, 1);

  // Ensure all sensors sleep at boot
  powerSensors(SYS_IDLE);
}

void loop() {
#ifdef ENABLE_CLINIC_OTA
  ArduinoOTA.handle();
#endif
  vTaskDelay(pdMS_TO_TICKS(1000));
}
