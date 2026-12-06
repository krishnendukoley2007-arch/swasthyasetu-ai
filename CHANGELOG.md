# Changelog

All notable changes to SwasthyaSetu AI are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.5.1] — 2026-12-06

### Fixed
- **Reproducible CI ESP32 firmware build:** Pinned `platform = espressif32 @ 6.13.0` in `firmware/SSAI_SENSE_final/platformio.ini` (`[env:esp32dev]` and `[env:esp32dev_sim]`) so GitHub Actions matches the tested Arduino-ESP32 toolchain instead of pulling Core 4 (`9.0.0`) where `<BLE2902.h>` failed to resolve.
- **Release version bump:** Updated `pubspec.yaml`, `AppConstants`, `README.md`, and `website/index.html` to `1.5.1+8` for clean automated APK + `ssai_sense_firmware.bin` release publishing.

## [1.5.0] — 2026-12-06

### Added
- **ESP32 Hardware Rev-B & Sensor Fusion (`SSAI_SENSE_final`, `v3.0.0`)** — 3 push buttons (`BTN1=GPIO12`, `BTN2=GPIO13`, `BTN3=GPIO14`), piezo buzzer (`GPIO25`), 180° rotated 128×64 OLED UI (`OLED_ROTATION 2`), ~4.2 s C-major `M_STARTUP_SONG` synced with `DEMO_BOOT` animation, MPU6050 fall detection, BME280 barometric compensation, ECG/PPG Signal Quality Index (`SQI`), dual HR concordance, `[env:esp32dev_sim]` simulation target, and 22 native unit tests in `firmware/SSAI_SENSE_final/test/test_dsp.cpp`.
- **Interactive Virtual Hardware Twin** — `VirtualHardwareBoard` (`lib/domain/simulator/virtual_hardware_board.dart`) and `VirtualHardwareScreen` (`lib/features/devices/screens/virtual_hardware_screen.dart`) generating `isDemo: true` binary BLE frames directly in the app.
- **Clinical Web Workstation & 3D Hardware Studio** — Added `website/app.html` with Web Bluetooth telemetry client (`ble-client.js`), clinical engine (`clinical-engine.js`), interactive 3D hardware twin (`hardware3d.js`), and mirrored OLED twin (`oled-twin.js`), plus upgraded `tools/ecg_dashboard.html` and `tools/oled_simulator.html`.
- **On-Device AI, Fall Coordination & Multilingual Coverage** — Updated 1D-CNN ECG autoencoder weights (`assets/models/ecg_autoencoder_weights.json`, `tools/train_ecg_autoencoder.py`), patient profile context grounding, `FallAlarmCoordinator`, offline explainer & PDF clinical report enhancements, and full 359/359 ARB key parity across English, Hindi, and Bengali.

### Fixed
- Guarded byte-15 BLE telemetry overload in `ble_protocol.dart` so unmeasured BP stays `EXPERIMENTAL` instead of reading `sysState` as BP confidence, plus ECG sequence/race fixes and status channel wiring.
- Removed Flutter UI imports from `lib/domain/` so all domain rules remain pure Dart, and eliminated synthetic data fallback when live Edge AI stream capture has fewer than 128 samples.
- Synced glucose screening rules into `website/risk-engine.js` and updated `build` / CI / release workflows (`release.yml` APK & firmware builds, `ci.yml` ARB/JS/PlatformIO checks).

### Verified
- `flutter analyze`: 0 issues; `flutter test`: 642/642 passing.
- `pio test -d firmware/SSAI_SENSE_final -e native`: 22/22 passing; `pio run -d firmware/SSAI_SENSE_final -e esp32dev`: compiled (`RAM: 12.9%`, `Flash: 93.7%`).
- Human clinical reference validation (`validation/VALIDATION.md`) remains pre-registered / pending.

## [1.4.1] — 2026-08-31

### Fixed
- **Hazardous air was never announced** — the AQI 300+ ("Hazardous"/"Severe" on
  the CPCB and US-EPA scales) advisory was unreachable: every lower band matched
  first, so a Delhi-winter reading of 350 showed the same "Unhealthy air — avoid
  outdoor exercise" copy as 151. The severe band is now checked first, carries
  its own `danger` level, and no longer collides with the warning advisory's id.
- **Shared device and emergency screens no longer wear the patient tab bar** —
  `/devices/scan`, `/devices/connect`, `/devices/diagnostics` and
  `/emergency/contacts` are reached from clinician and demo surfaces too, but sat
  inside the patient shell. A clinician tapping "Connect device" on Home got the
  patient bottom bar, and tapping one of its tabs bounced them back to Home. They
  are top-level routes again; the patient keeps dedicated `/my-device` and
  `/my-help` tabs, which clinician and demo sessions are guarded away from.
- Re-tapping the current bottom-bar tab now pops that branch back to its root
  instead of doing nothing.

### Changed
- Version bumped to `1.4.1+6`

## [1.4.0] — 2026-08-31

### Added
- **Product design assets** — `hardware/design/`: 3D enclosure render, top-view
  enclosure layout with labelled sensor arms, and the full EasyEDA circuit schematic
- **Interactive README** — collapsible sections, Mermaid architecture and triage
  diagrams, image galleries, anchor table of contents, download table for every
  built APK variant
- **Modular firmware** — `SSAI_SENSE_01` split into `BLEHandler`, `DisplayHandler`,
  `EcgSensor`, `TouchHandler`, `State` and `Config.h`, plus a `platformio.ini`
- `tools/ecg_dashboard.html` — Web-Bluetooth laptop dashboard for demos and hardware checks
- Diagnostics screen: measures the *actual* achieved BLE sample rate, not the advertised one
- Environmental advisories screen and disaster advisory corpus
- Screening step indicator widget
- `SECURITY.md`

### Fixed
- BLE connection stability and reconnect handling
- Live vitals no longer display a misleading `0` — unavailable values now render as `—`
- README pin map corrected to match `firmware/SSAI_SENSE_01/Config.h`
  (GPIO 36/39/34/18 for the AD8232, 4 for touch, 21/22 for I²C, 35 for battery sense)
- Navigation and advisory flow polish

### Changed
- Version bumped to `1.4.0+5`

### Tests
- **428/428 passing** (`flutter test`)

## [1.3.0]

### Added
- Offline map with bundled MBTiles tile pack
- 30-day personal baselines and trends
- Environment (heat / air-quality) advisories
- Emergency SOS via SMS
- Fall detection
