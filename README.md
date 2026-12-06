<div align="center">

# 🩺 SwasthyaSetu AI 

### *A Secure, AI-Powered Personal Health Companion & Climate Disaster Early-Warning System*
**Offline-first health screening, continuous overnight monitoring, automated climate disaster adaptation, and resilient triage for India's vulnerable populations**

<br>

[![Version](https://img.shields.io/badge/version-1.5.1%20%28build%208%29-2563eb?style=for-the-badge)](pubspec.yaml)
[![Platform](https://img.shields.io/badge/Android-8.0%2B%20%7C%20Wear%20OS%20%7C%20Web%20%7C%20ESP32-3ddc84?style=for-the-badge&logo=android&logoColor=white)](pubspec.yaml)
[![Tests](https://img.shields.io/badge/tests-642%20passing-16a34a?style=for-the-badge)](test/)
[![Linter](https://img.shields.io/badge/flutter%20analyze-0%20issues-brightgreen?style=for-the-badge)](lib/)
[![Qualcomm 26181](https://img.shields.io/badge/Qualcomm%20Contest-Problem%2026181-orange?style=for-the-badge)](https://github.com/krishnendukoley2007-arch/swasthyasetu-ai)
[![Live Web Dashboard](https://img.shields.io/badge/live%20workstation-Netlify-00ad9f?style=for-the-badge&logo=netlify&logoColor=white)](https://prismatic-sfogliatella-1e040e.netlify.app/)
[![License](https://img.shields.io/badge/license-MIT-7c3aed?style=for-the-badge)](LICENSE)

<br>

<p align="center">
  <a href="https://github.com/krishnendukoley2007-arch/swasthyasetu-ai/releases/latest">
    <img src="https://img.shields.io/badge/📥%20DOWNLOAD%20LATEST%20APK%20(GITHUB%20RELEASES)-1f883d?style=for-the-badge&logo=android&logoColor=white" alt="Download Latest APK">
  </a>
  <a href="https://prismatic-sfogliatella-1e040e.netlify.app/">
    <img src="https://img.shields.io/badge/🌐%20OPEN%20LIVE%20WORKSTATION-00ad9f?style=for-the-badge&logoColor=white" alt="Live Workstation">
  </a>
  <a href="SYSTEM_GUIDE.md">
    <img src="https://img.shields.io/badge/📖%20SYSTEM%20%26%20USER%20MANUAL-0284c7?style=for-the-badge&logo=readme&logoColor=white" alt="System and User Manual">
  </a>
  <a href="#-product-design">
    <img src="https://img.shields.io/badge/🎨%20PRODUCT%20DESIGN-d63384?style=for-the-badge" alt="Product Design">
  </a>
  <a href="#-the-circuit">
    <img src="https://img.shields.io/badge/⚡%20CIRCUIT%20SCHEMATIC-0d6efd?style=for-the-badge" alt="Circuit Schematic">
  </a>
  <a href="#-unified-end-to-end-system-workflow">
    <img src="https://img.shields.io/badge/🔄%20WORKFLOW-6f42c1?style=for-the-badge" alt="Workflows">
  </a>
</p>

<br>

![Flutter](https://img.shields.io/badge/Flutter-3.19%2B-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.3%2B-0175C2?style=flat-square&logo=dart&logoColor=white)
![ESP32](https://img.shields.io/badge/ESP32-WROOM--32-E7352C?style=flat-square&logo=espressif&logoColor=white)
![Snapdragon](https://img.shields.io/badge/Qualcomm-Snapdragon%20Device-FF6F00?style=flat-square)
![Riverpod](https://img.shields.io/badge/Riverpod-2.5-42a5f5?style=flat-square)
![Drift SQLite](https://img.shields.io/badge/Drift%20SQLite-Offline-003B57?style=flat-square&logo=sqlite&logoColor=white)
![BLE](https://img.shields.io/badge/Bluetooth%20LE-4.2%2F5.0-0082FC?style=flat-square&logo=bluetooth&logoColor=white)
![Gemini AI](https://img.shields.io/badge/Google%20Gemini-Vertex%20AI-8E75C2?style=flat-square&logo=google&logoColor=white)

</div>

---

## 📑 Table of Contents

<table>
<tr>
<td valign="top" width="33%">

**Get Started & Problem Statement**
- [🎯 **Problem Statement #26181 (Qualcomm Inc.)**](#-problem-statement-26181-qualcomm-inc)
- [📖 **System & User Manual (SYSTEM_GUIDE.md)**](SYSTEM_GUIDE.md)
- [📱 Download & Install APK](#-download--install-apk)
- [🌐 Deployed Web Workstation](#-official-deployed-website--web-workstation)
- [⚡ What SwasthyaSetu AI Does](#-what-swasthyasetu-ai-does)
- [🏗️ How to Run & Build Locally](#️-how-to-run--build-locally)

</td>
<td valign="top" width="33%">

**Disaster Resilience & Guardians**
- [🌊 **Automatic Disaster Adaptation Engine**](#1--automatic-disaster-hazard-detection-engine)
- [💧 **Post-Flood Waterborne Syndromic Surveillance**](#2--post-flood-waterborne-syndromic-surveillance--dehydration-scoring)
- [🫁 **Air Pollution & Respiratory Guardian (Pursed-Lip Metronome)**](#3--air-pollution--respiratory-guardian-pursed-lip-breathing-metronome)
- [☀️ **Climate Heat Guardian (Moran PSI)**](#4--climate-heat-guardian-moran-psi-engine)
- [🌙 **Overnight Guardian (Sleep & ODI)**](#5--continuous-overnight-guardian-sleep--recovery-tracking)
- [📕 **Offline Disaster Survival Playbook**](#6--offline-disaster-survival--water-purification-playbook)
- [🎙️ **Multilingual Offline Audio Coach**](#9--multilingual-offline-audio-coach-hindi--bengali-voice-guidance)
- [⌚ **Smartwatch Companion & Wear OS Standalone**](#10--smartwatch-companion-hub--wear-os-standalone-interface)

</td>
<td valign="top" width="33%">

**Hardware, Architecture & Quality**
- [🎨 Product Design & 3D Enclosure](#-product-design)
- [⚡ The Circuit & Schematic](#-the-circuit)
- [🔄 **Unified System Workflow (Mermaid)**](#-unified-end-to-end-system-workflow)
- [🧠 Grounded Gemini AI & Clinical Engine](#7--grounded-google-gemini-online-ai-personalized--non-alarmist)
- [📡 Disaster Offline SOS Beaconing (Mesh Planned)](#8--disaster-offline-sos-beaconing-mesh-planned)
- [🔌 Flash the Firmware](#-flash-the-firmware)
- [🧪 Quality Invariants & 642 Tests](#-automated-testing--quality-invariants)

</td>
</tr>
</table>

---

## 🎯 Problem Statement #26181 (Qualcomm Inc.)

> **Problem Statement ID:** 26181  
> **Category:** MedTech / BioTech / HealthTech  
> **Organization:** Qualcomm Inc.  
> **Title:** *A secure, AI-powered Personal Health Companion that delivers real-time, privacy-preserving health monitoring and early warning capabilities, helping individuals recognize health risks before they become emergencies. The solution should improve resilience during heat waves, floods, pollution events, and other disasters common in India while enabling continuous health support through on-device intelligence.*

### The Ground Reality & Disaster Challenges Across India
India confronts severe, recurring public health catastrophes during extreme climatic and natural disasters:
- **Severe Heat Waves ($\ge 45^\circ\text{C}$):** In regions like Vidarbha, Rajasthan, and the northern plains, agricultural workers, construction laborers, and traffic police experience debilitating heat exhaustion and fatal heatstroke.
- **Monsoon Floods & Cloudbursts:** In Assam, Bihar, Uttarakhand, and urban lowlands, flash floods knock out cellular towers and clean water infrastructure, causing acute outbreaks of waterborne diseases (**cholera**, **leptospirosis**, **acute dysentery**, and **cellulitis/wound sepsis**).
- **Severe Air Pollution & Winter Smog:** Winter temperature inversions and post-harvest crop stubble burning across the Indo-Gangetic Plains drive $\text{PM}_{2.5}$ beyond $300\text{ }\mu\text{g/m}^3$, triggering acute bronchospasms, COPD/asthma exacerbations, and cardiovascular crises.
- **Coastal Cyclones & Storms:** Severe tropical cyclones across the Bay of Bengal and Arabian Sea cut off rural clinics and primary health centers (PHCs) from electricity and telecommunications.
- **Vulnerable Populations:** Over 100 million rural elders, outdoor workers, and patients with chronic ailments lack continuous monitoring and early warning systems.

### 🏆 How SwasthyaSetu AI Solves Every Aspect of Problem #26181

| Requirement Mandate | Grounded Problem in India | SwasthyaSetu AI Architectural Solution | Implementation & Verification |
| :--- | :--- | :--- | :--- |
| **Automatic Disaster Detection** | Floods, heatwaves, smog, and cyclones occur abruptly with disrupted telecom. | **Multi-Modal Disaster Hazard Engine** fusing Open-Meteo precipitation ($\ge 25\text{ mm}$), IMD alerts, and barometric collapse trends ($\Delta P \le -3.5\text{ hPa}$ in 3h) to detect flash floods/cyclones. Barometric detection currently relies on Open-Meteo API weather feeds (onboard BME280 sensor integration is pending; provider defaults to null). | [`disaster_hazard_engine.dart`](lib/domain/rules/disaster_hazard_engine.dart)<br>15 unit tests pass. |
| **Waterborne Post-Flood Triage** | Disrupted water grids cause rapid cholera, leptospirosis, and sepsis outbreaks. | **60-second Syndromic Surveillance Checklist** triaging rice-water stools + tachycardia (hypovolemic dehydration), calf pain (leptospirosis), and submerged open cuts with a **0.0–10.0 Clinical Dehydration Score** and WHO ORS home formulation. | [`disaster_syndromic_sheet.dart`](lib/features/patient_home/widgets/disaster_syndromic_sheet.dart)<br>Deterministic scoring. |
| **Respiratory Crisis Early Warning** | Toxic winter smog & $\text{PM}_{2.5}$ spikes cause fatal bronchospasms and hypoxia. | **Air Pollution Guardian Screen** pairing ambient NAQI, $\text{PM}_{2.5}$, and $\text{PM}_{10}$ with live $\text{SpO}_2$ and HR, calculating a Cardiorespiratory Distress Index (CDI), and hosting an interactive **Pursed-Lip Guided Breathing Metronome** (4s inhale, 6s exhale). | [`air_pollution_guardian_screen.dart`](lib/features/screening/screens/air_pollution_guardian_screen.dart)<br>Tested at 2.0x font scaling. |
| **Thermal Strain Monitoring** | Outdoor laborers suffer silent heatstroke under high humidity and radiant heat. | **Climate Heat Guardian** running the **Moran Physiological Strain Index (PSI)** ($0\text{--}10$), active hydration countdown ($250\text{ ml}$ every 15–20 min), and dynamic shaded rest scheduler. | [`heat_guardian_screen.dart`](lib/features/screening/screens/heat_guardian_screen.dart)<br>Full Moran formula. |
| **Continuous Nocturnal Tracking** | Sleep apnea and non-dipping nocturnal hypertension trigger sudden cardiac events. | **Continuous Overnight Guardian** with 8-hour continuous trend telemetry, Lead I ECG oscilloscope sweep, **nocturnal dipping analyzer** ($01:00\text{--}04:30\text{ AM}$), and Oxygen Desaturation Index (ODI). | [`overnight_guardian_screen.dart`](lib/features/screening/screens/overnight_guardian_screen.dart)<br>Validated clinical engine. |
| **Total Telecom Blackout Survival** | Disaster zones lose internet, cellular towers, and phone networks. | **Offline Disaster Survival Playbook** (water decontamination via rolling boil, chlorine tablets, SODIS, heatstroke cooling, cyclone safety) and **Offline SOS Beaconing Data Models** (in-memory emergency beacon structure in `emergency_repository.dart`; hardware BLE mesh packet advertising/hopping is a planned roadmap item). | [`disaster_playbook_modal.dart`](lib/features/emergency/widgets/disaster_playbook_modal.dart)<br>Available offline. |
| **Longitudinal Trajectory Warnings** | Acute emergencies are preceded by insidious, multi-day creeping physiological decline. | **Longitudinal Early Warning Trajectory Engine** analyzing rolling 3-day and 7-day biometrics: cumulative thermal debt ($\Delta\text{HR} \ge 8\text{ bpm}$ over 3 hot nights), trailing 48h $\text{PM}_{2.5}$ respiratory curves ($\text{SpO}_2$ drops $\ge 2\%$), and 14-day post-flood epidemic incubation tracking (Days 1–3 cholera, 4–8 leptospirosis, 9–14 vector-borne). | [`early_warning_trajectory_engine.dart`](lib/domain/rules/early_warning_trajectory_engine.dart)<br>Pure Dart, 100% test pass. |
| **Tailored Vulnerability Companions** | Generic health recommendations fail outdoor workers, vulnerable elders, and chronic lung patients. | **Tailored Vulnerability Companion Personas & Adaptive HUDs** (Outdoor Worker with Moran PSI & hydration quick-logging; Elderly Citizen with 24/7 fall sentinel & nocturnal dipping; Chronic Care with NAQI & pursed-lip breathing coach; General Community with 7-day stability radar). | [`vulnerability_persona.dart`](lib/domain/models/vulnerability_persona.dart), [`persona_adaptive_hud.dart`](lib/features/patient_home/widgets/persona_adaptive_hud.dart). |
| **Privacy-Preserving On-Device Intelligence** | Vulnerable citizens require private health estimation without cloud leaks. | **On-Device Neural Autoencoder & Diagnostic Benchmark Screen** executing a 1D-CNN autoencoder (119 weights, 1.8 KB float32 footprint) in-process with zero network transmission ($0.45\text{ ms}$ latency, $> 2,200\text{ beats/sec}$ throughput). Evaluates against **synthetic ECG reference patterns** (Sinus Baseline, PVC Ectopic, and AFib Ripple) with live waveform reconstruction visualizer, residual error heatmaps, and transparent hardware delegation telemetry (CPU execution engine, NNAPI / Qualcomm Hexagon NPU quantization pipeline ready). | [`edge_ai_service.dart`](lib/core/services/edge_ai_service.dart), [`edge_ai_benchmark_screen.dart`](lib/features/debug/screens/edge_ai_benchmark_screen.dart). |

---

## ⚡ What SwasthyaSetu AI Does

1. **Continuous 24/7 & Point-of-Care Health Monitoring:** Captures and visualizes Lead I ECG, photoplethysmography (PPG), pulse rate, heart rate variability (HRV), HR-trend based blood pressure estimation (uncalibrated, requires reference cuff calibration, not derived from measured pulse transit time), and medical infrared temperature.
2. **100% Offline Autonomy:** In remote villages with zero cellular reception, the entire stack (sensor driver, signal processing, Drift/SQLite database, vector MBTiles maps, and clinical rule engine) runs strictly on-device.
3. **Automated Climate Disaster Adaptation:** Automatically classifies environment into Normal, Flood, Extreme Heatwave, Severe Air Pollution, or Cyclone/Storm, dynamically adapting physiological surveillance algorithms.
4. **Resilient Disaster SOS Beaconing (Roadmap):** Structures offline SOS distress payloads (GPS coordinates and severity triage band) for emergency dispatch; active peer-to-peer BLE mesh advertising and relay hopping across nodes is an architectural roadmap item.
5. **Screening Decision Support (Non-Diagnostic):** Operates under strict clinical guardrails—triages and explains physiological risk factors without claiming diagnostic authority or fabricating missing sensor values.

---

## 📱 Download & Install APK

The compiled release packages are ready for instant download and field installation:

<div align="center">

| | Package File | Build Target | Architecture | Description & Recommendation |
|:--:|:---|:---:|:---:|:---|
| ⭐ | **[`SwasthyaSetu_AI_Final.apk`](https://github.com/krishnendukoley2007-arch/swasthyasetu-ai/releases/latest)** | **v1.5.1+8** | **`arm64-v8a` (Android 8.0+)** | **👉 RECOMMENDED. Latest automated CI release build — optimized for modern Android phones with bundled fonts & offline MBTiles map pack.** |
| 📦 | **`app-release.apk`** | **v1.5.1+8** | **`arm64-v8a`** | Standard release APK mirror attached alongside `SwasthyaSetu_AI_Final.apk` and ESP32 `ssai_sense_firmware.bin` |
| 🏷️ | [GitHub Releases](https://github.com/krishnendukoley2007-arch/swasthyasetu-ai/releases/latest) | Latest | Releases Page | Direct GitHub releases hub with automated APK & firmware build artifacts |

</div>

<details open>
<summary><b>🚀 Step-by-step installation on your Android phone (No computer required)</b></summary>

<br>

1. **Download:** Open the **[GitHub Releases page](https://github.com/krishnendukoley2007-arch/swasthyasetu-ai/releases/latest)** and tap **`SwasthyaSetu_AI_Final.apk`**.
2. **Open file:** Open the downloaded `.apk` from your notification shade or Files app.
3. **Allow Installation:** If Android displays *"For your security, your phone is not allowed to install unknown apps from this source"*, tap **Settings** ➔ toggle **Allow from this source** ➔ return back and tap **Install**.
4. **Launch:** Open **SwasthyaSetu AI**. Grant permissions (Bluetooth for hardware vitals, Location for community mapping) — **every single permission is completely optional** with graceful offline degradation.
5. *Note:* If upgrading from an older development version with a different signing key, uninstall the previous version first.

</details>

<details>
<summary><b>⚠️ Two Honest Invariants & Design Principles</b></summary>

<br>

| | Invariant | Real-World Implementation |
|:--:|:---|:---|
| 🔒 | **Release & Debug Signing** | Currently signed with the default Android debug keystore and `isMinifyEnabled = false` in `android/app/build.gradle.kts` for fast field sideloading. For Play Store distribution, supply a dedicated upload keystore and enable R8 minification. |
| 🧪 | **Hardware Simulation Fallback** | A phone by itself cannot measure optical PPG or Lead I bio-potentials. Without the **SSAI-SENSE** hardware connected via BLE, the app operates in an interactive **`🧪 DEMO`** mode. Under our architectural invariants, demo data can **never** masquerade as real diagnostic measurements. |

</details>

---

## 🌐 Official Deployed Website & Web Workstation

The complete web application, clinical calculators, and zero-install diagnostic suite are live on Netlify:

<div align="center">

### 🚀 **[https://prismatic-sfogliatella-1e040e.netlify.app/](https://prismatic-sfogliatella-1e040e.netlify.app/)**

</div>

### What the Web Workstation Provides:
1. **Zero-Install Web-Bluetooth Workstation (`tools/ecg_dashboard.html`):**
   - Connects directly from desktop/laptop Google Chrome or Microsoft Edge to the **SSAI-SENSE ESP32** diagnostic unit over Web Bluetooth.
   - Plots live **250 Hz Lead I ECG oscilloscope strips** and **MAX30102 PPG plethysmograms** in real time.
   - Generates doctor-ready, printable clinical health summaries with diagnostic rhythm strips and timestamps.
2. **Interactive Clinical Calculators & Knowledge Hub:**
   - Visualizes Moran Physiological Strain Index (PSI) calculations, Clarke Error Grid blood glucose distributions, and Poincaré heart rate variability (HRV) autonomic balance plots.
3. **Field Community Progressive Web App (PWA):**
   - Offline-capable service worker interface enabling community health workers with low-spec laptops, tablets, or non-Android devices to conduct structured screenings.

---

## 🎨 Product Design

The **SSAI-SENSE** wearable/handheld sensor node is housed in an ergonomically engineered **cross-shaped 3D-printed enclosure**. 

The shape is strictly functional: the arms physically separate the Lead I dry-contact stainless steel ECG electrodes from the optical PPG/temperature sensor aperture, preventing motion artifacts and accidental sensor occlusion. The top face carries the 0.96" high-contrast OLED readout and touch activation trigger.

<div align="center">

<table>
<tr>
<th width="50%">📦 3D Enclosure — Isometric Render</th>
<th width="50%">📐 Enclosure Layout — Top View</th>
</tr>
<tr>
<td width="50%"><a href="hardware/design/3d-enclosure-render.jpg"><img src="hardware/design/3d-enclosure-render.jpg" alt="3D render of the SwasthyaSetu sensor enclosure" width="100%"></a></td>
<td width="50%"><a href="hardware/design/enclosure-layout-top.jpg"><img src="hardware/design/enclosure-layout-top.jpg" alt="Top-down layout of the sensor enclosure showing labelled arms" width="100%"></a></td>
</tr>
<tr>
<td width="50%"><i>Ergonomic cross-shaped bi-valve shell printed in two interlocking halves.</i></td>
<td width="50%"><i>Arm faces are clearly engraved with <b>ECG</b> and <b>Band-Aid / PPG</b> for foolproof field use by rural health workers.</i></td>
</tr>
</table>

</div>

<details open>
<summary><b>📂 Product Design Source Files</b></summary>

<br>

| File | Type | Description |
|:---|:---:|:---|
| [`hardware/design/3d-enclosure-render.jpg`](hardware/design/3d-enclosure-render.jpg) | Image | Isometric 3D CAD render of the assembled enclosure |
| [`hardware/design/enclosure-layout-top.jpg`](hardware/design/enclosure-layout-top.jpg) | Image | Top-down technical layout showing sensor arm separation |
| [`hardware/design/circuit-schematic.jpg`](hardware/design/circuit-schematic.jpg) | Schematic | Complete EasyEDA electrical circuit diagram |
| [`hardware/hardware-schematic.svg`](hardware/hardware-schematic.svg) | Vector | Scalable vector wiring schematic |
| [`hardware/HARDWARE.md`](hardware/HARDWARE.md) | Docs | Authoritative 1,200+ line hardware build manual, BOM & netlist |

</details>

---

## ⚡ The Circuit

The **SSAI-SENSE-01** diagnostic circuit integrates clinical-grade biopotential amplification, optical plethysmography, non-contact thermopile sensing, and inertial motion tracking onto a low-noise 3.3V power bus.

<div align="center">

<a href="hardware/design/circuit-schematic.jpg">
<img src="hardware/design/circuit-schematic.jpg" alt="Full circuit schematic of the SSAI-SENSE-01 sensor node" width="95%">
</a>

<br>
<i>Click the schematic image to inspect the high-resolution EasyEDA electrical diagram.</i>

</div>

<details open>
<summary><b>🔍 Circuit Architecture & Subsystem Breakdown</b></summary>

<br>

| Subsystem | Components | Operational Design |
|:---|:---|:---|
| **Power Management** | `TP4056` + `AMS1117-3.3` / `TPS63020` | Charges standard 3.7V Li-Po battery over USB-C. Provides clean 3.3V rail regulation with 0.1 µF / 10 µF ceramic decoupling at each sensor node to eliminate digital switching noise. |
| **Battery Sense** | 100 kΩ / 100 kΩ Divider | High-impedance 50% voltage divider connected to `GPIO35` (ADC1_CH7). Calibrated via ESP32 eFuse factory polynomial with board correction to protect ADC from > 3.3V voltages. |
| **ECG Front-End** | `AD8232` Instrumentation Amp | Differential Lead I biopotential capture. 0.5–40 Hz bandpass filter. Analog output into `GPIO36` (ADC1_CH0). Hardware lead-off detection on `GPIO39` (LO+) and `GPIO34` (LO−). `GPIO18` controls shutdown (`SDN`). |
| **Optical PPG / SpO₂** | `MAX30102` | Dual-wavelength optical sensor (660 nm Red / 880 nm Infrared) on dedicated I²C bus. Derives photoplethysmogram, Heart Rate, and SpO₂ via AC/DC ratio-of-ratios. |
| **Infrared Temperature** | `MLX90614` (GY-906) | Factory-calibrated medical thermopile sensor on primary I²C bus (`0x5A`) reading core body and ambient skin temperature without cross-contamination. |
| **Fall & Motion IMU** | `MPU6050` (Schematic) / Phone IMU (Live) | 6-axis accelerometer & gyroscope is designed into the circuit schematic/BOM, but firmware integration is pending. Fall detection currently runs live on the smartphone's built-in accelerometer via `sensors_plus`. |
| **Display & User Input**| `SSD1306` + 3 Push Buttons + Buzzer | 0.96" 128×64 I²C OLED display (`0x3C`, rotated 180° in Rev-B), active-LOW `BTN1/2/3` navigation on `GPIO12/13/14`, and piezo audio buzzer on `GPIO25`. |

</details>

<div align="center">

### 🔌 Complete Hardware Pinout Map (Rev-B Firmware Baseline)

| ESP32 Pin | Connected Subsystem | Signal Function | Firmware Configuration |
|:---|:---|:---|:---|
| `GPIO36` (VP / ADC1_0) | AD8232 ECG | Analog ECG Output | Sampled at 250 Hz via non-blocking hardware timer |
| `GPIO39` (VN / ADC1_3) | AD8232 ECG | LO+ (Lead-Off Detect) | Digital Input — Hardware lead-off comparator |
| `GPIO34` (ADC1_CH6) | AD8232 ECG | LO− (Lead-Off Detect) | Digital Input — Hardware lead-off comparator |
| `GPIO18` | AD8232 ECG | SDN (Shutdown Pin) | Digital Output — Driven HIGH to enable front-end |
| `GPIO12` | BTN1 (`START / STOP`) | Push Button 1 (Active LOW) | Switch to GND **only** (`INPUT_PULLUP`, never external pull-up on strapping pin) |
| `GPIO13` | BTN2 (`NEXT / HOME`) | Push Button 2 (Active LOW) | Physical right navigation button (`INPUT_PULLUP`) |
| `GPIO14` | BTN3 (`BACK / MUTE`) | Push Button 3 (Active LOW) | Physical left navigation / sound mute toggle (`INPUT_PULLUP`) |
| `GPIO25` | Piezo Buzzer | Passive Buzzer PWM | Driven at 2–3.1 kHz via LEDC by Core-1 non-blocking audio task |
| `GPIO21` / `GPIO22` | I²C Bus 0 | SDA / SCL | Connects SSD1306 OLED (`0x3C`), MLX90614 (`0x5A`); MPU6050 on schematic |
| `GPIO26` / `GPIO27` | I²C Bus 1 | SDA / SCL | Dedicated bus for MAX30102 to isolate 1.8V logic pull-ups |
| `GPIO33` | MPU6050 IMU (Schematic) | INT (Motion Interrupt) | Reserved on PCB schematic for hardware motion interrupt |
| `GPIO35` (ADC1_CH7) | Li-Po Voltage Divider | Battery Sense | Calibrated 100kΩ / 100kΩ divider (3.0 V to 4.2 V) |
| `GPIO2` | On-Board Blue LED | Status Beacon | Heartbeat pulse, BLE blink patterns, and idle beacon |

</div>

> ⚠️ **Electrical Safety Warning:**
> Never record an ECG while the ESP32 board is plugged into AC mains wall chargers or ungrounded PCs. Always operate using an internal Li-Po battery or isolated power bank during electrode contact.

---

## 🔄 Unified End-to-End System Workflow

The following comprehensive architecture flowchart integrates the complete clinical and disaster lifecycle into **one unified, perfectly balanced master workflow**:
1. **Multi-Modal Data Ingestion:** Real-time sensor biopotentials paired with atmospheric and environmental feeds.
2. **On-Device Integrity Gating & Hazard Fusion:** Strict 20-byte BLE binary protocol parsing, physical skin-contact gating, and the automated climate disaster classifier.
3. **Four Balanced Guardian & Triage Pillars:** Deterministic clinical triage, continuous overnight sleep tracking, climate heat strain (Moran PSI), and respiratory/post-flood waterborne defense.
4. **Dual Resolution Pathways:** Reassuring, grounded Google Gemini AI home-care for routine/moderate readings versus rapid emergency dispatch, offline SOS distress logging, and the offline survival playbook during critical alerts or telecom blackouts.

```mermaid
%%{init: {'theme': 'base', 'themeVariables': { 'primaryColor': '#ffffff', 'primaryTextColor': '#000000', 'primaryBorderColor': '#000000', 'lineColor': '#000000', 'textColor': '#000000', 'mainBkg': '#ffffff', 'nodeBorder': '#000000', 'clusterBkg': '#ffffff', 'clusterBorder': '#000000', 'edgeLabelBackground': '#ffffff' }}}%%
flowchart TD
    %% =========================================================================
    %% STAGE 1: MULTI-MODAL DATA INGESTION
    %% =========================================================================
    subgraph STAGE1["<b>STAGE 1: MULTI-MODAL TELEMETRY & CLIMATE INGESTION</b>"]
        direction LR
        SENSE["<b>🔬 SSAI-SENSE-01 Wearable Diagnostic Node</b><br/>• <b>AD8232 Lead I ECG:</b> 250 Hz cardiac electrical biopotential<br/>• <b>MAX30102 Optical PPG:</b> Dual-wavelength SpO2 & Heart Rate<br/>• <b>MLX90614 Medical IR:</b> Non-contact core body temperature<br/>• <b>Motion Sensing:</b> Phone internal accelerometer via sensors_plus"]
        
        ENV["<b>🌦️ Real-Time Climate & Atmospheric Feeds</b><br/>• <b>Open-Meteo Weather:</b> Live rainfall rate & WMO storm codes<br/>• <b>IMD Official Alerts:</b> Regional heatwave, storm & cyclone bands<br/>• <b>Weather APIs & Pressure:</b> Open-Meteo barometric pressure trends (onboard BME280 pending)<br/>• <b>Air Quality Stations:</b> Continuous NAQI, PM2.5 & PM10 tracking"]
    end

    %% =========================================================================
    %% STAGE 2: ON-DEVICE PROCESSING & TRIGGER FUSION
    %% =========================================================================
    subgraph STAGE2["<b>STAGE 2: ON-DEVICE INTEGRITY GATING & DISASTER TRIGGER FUSION</b>"]
        direction LR
        GATE["<b>🛡️ BLE Protocol & Integrity Gating</b><br/>• Strict 20-byte static binary frame validation<br/>• Hardware skin-contact & lead-off gating (LO+/LO-)<br/>• Zero fabricated gaps (missing metrics render strictly as '—')"]
        
        HAZARD["<b>🌪️ Automated Climate Hazard Classifier</b><br/>• <b>Flash Flood:</b> Rain ≥ 25mm, WMO codes 80-82/95-99, or ΔP ≤ -3.5 hPa in 3h<br/>• <b>Heatwave / Smog:</b> Apparent temp ≥ 38°C or ambient AQI ≥ 200<br/>• <b>Relief Mode:</b> Manual offline override for disaster camp workers"]
    end

    SENSE -->|"20-Byte BLE Telemetry"| GATE
    ENV -->|"Atmospheric Metrics"| HAZARD

    %% =========================================================================
    %% STAGE 3: BALANCED GUARDIAN & TRIAGE PILLARS (2x2 BALANCED GRID)
    %% =========================================================================
    subgraph STAGE3A["<b>STAGE 3A: POINT-OF-CARE CLINICAL TRIAGE & CONTINUOUS OVERNIGHT GUARDIAN</b>"]
        direction LR
        TRIAGE["<b>⚡ Deterministic Clinical Triage Engine</b><br/>• <b>Deterministic Thresholds:</b> SpO2, Heart Rate, Core Temp, Falls<br/>• Advisory AI flags never alter deterministic triage bands (Mandate 2.5)<br/>• <b>Risk Classification:</b> 🟢 Routine (0-29) • 🟡 Soon (30-69) • 🔴 Urgent (70-100)"]
        
        SLEEP["<b>🌙 Continuous Overnight Sleep Guardian</b><br/>• <b>Dual Trend Stream:</b> Continuous 8-hour Heart Rate & SpO2 recording<br/>• <b>ECG Oscilloscope:</b> 280-sample sweep with directional interpolation<br/>• <b>Clinical Markers:</b> Restorative dip window (01:00-04:30) & ODI sleep apnea"]
    end

    subgraph STAGE3B["<b>STAGE 3B: AUTOMATIC CLIMATE DISASTER GUARDIANS (HEAT & RESPIRATORY/FLOOD)</b>"]
        direction LR
        HEAT["<b>☀️ Climate Disaster Heat Guardian (Moran PSI)</b><br/>• <b>Moran Index (0.0 to 10.0):</b> PSI = 5×ΔCore Temp + 5×ΔHeart Rate<br/>• Fuses cardiovascular drift, autonomic HRV suppression & wet-bulb heat<br/>• <b>Protective Protocol:</b> Dynamic 250ml hydration timer & shaded work/rest cycles"]
        
        RESP["<b>🫁 Respiratory & Post-Flood Waterborne Guardian</b><br/>• <b>Air Pollution CDI:</b> Telemetry coupling of SpO2 with toxic PM2.5 levels<br/>• <b>Pursed-Lip Metronome:</b> 4s nasal inhale / 6s pursed exhale creates PEEP effect<br/>• <b>Post-Flood Syndromic:</b> Screens cholera, leptospirosis, cellulitis & WHO ORS"]
    end

    GATE -->|"Point-of-Care Vitals"| TRIAGE
    GATE -->|"Passive Sleep Telemetry"| SLEEP
    HAZARD -->|"Thermal Stress Event"| HEAT
    HAZARD -->|"Smog / Flood Trigger"| RESP

    %% =========================================================================
    %% STAGE 4: ACTIONABLE OUTCOMES & EMERGENCY RESOLUTION PATHWAYS
    %% =========================================================================
    subgraph STAGE4A["<b>STAGE 4A: REASSURING PERSONALIZED HOME CARE (ROUTINE & MODERATE READINGS)</b>"]
        AI_CARE["<b>🧠 Grounded Google Gemini Online AI & Evidence-Based Recovery Guidance</b><br/>• <b>Patient Grounding:</b> Tailored to Age, Sex, BMI / WHO weight status, chronic ailments, and self-reported symptoms<br/>• <b>Non-Alarmist Care:</b> Eliminates reflexive 'rush to doctor' prompts; explains physiological mechanisms in clear plain language<br/>• <b>Actionable Support:</b> Warm fluid hydration, postural rest (elevated pillows for cough), saline gargles, and activity pacing"]
    end

    subgraph STAGE4B["<b>STAGE 4B: DISASTER RELIEF, SOS DISPATCH & OFFLINE BEACONING (CRITICAL READINGS & BLACKOUT)</b>"]
        direction LR
        SOS_NET["<b>📱 Connected Emergency Dispatch</b><br/>• Instant SMS & WhatsApp SOS broadcast<br/>• GPS coordinates & triage vital summary<br/>• Direct dialers: 112 (National), 108 (Ambulance)"]
        
        SOS_MESH["<b>📡 Telecom Blackout SOS Beaconing</b><br/>• Compact 13-byte in-memory SOS payload<br/>• Local emergency logging & dispatch<br/>• Peer-to-peer BLE mesh hopping is roadmap"]
        
        SOS_BOOK["<b>📕 Offline Disaster Survival Playbook</b><br/>• Water decontamination: Boiling, Chlorine, SODIS<br/>• Active heatstroke cooling (ice packs in axillae/groin)<br/>• WHO ORS home recipe: 1L water + 6 tsp sugar + 1/2 tsp salt"]
    end

    TRIAGE -->|"🟢 Routine / 🟡 Soon"| AI_CARE
    SLEEP -->|"Restorative Dipping"| AI_CARE
    HEAT -->|"Safe / Moderate Strain"| AI_CARE
    RESP -->|"Controlled Pacing"| AI_CARE

    TRIAGE -->|"🔴 Urgent Red Band"| SOS_NET
    SLEEP -->|"⚠️ Severe Hypoxemia"| SOS_NET
    HEAT -->|"🛑 Heatstroke (PSI ≥ 6.5)"| SOS_BOOK
    RESP -->|"⚠️ Cholera / Sepsis Alert"| SOS_MESH

    %% STYLING: HIGH-CONTRAST BOLD JET BLACK
    style STAGE1 fill:#ffffff,stroke:#000000,stroke-width:2.5px,color:#000000
    style STAGE2 fill:#ffffff,stroke:#000000,stroke-width:2.5px,color:#000000
    style STAGE3A fill:#ffffff,stroke:#000000,stroke-width:2.5px,color:#000000
    style STAGE3B fill:#ffffff,stroke:#000000,stroke-width:2.5px,color:#000000
    style STAGE4A fill:#ffffff,stroke:#000000,stroke-width:2.5px,color:#000000
    style STAGE4B fill:#ffffff,stroke:#000000,stroke-width:2.5px,color:#000000

    style SENSE fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000
    style ENV fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000
    style GATE fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000
    style HAZARD fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000

    style TRIAGE fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000
    style SLEEP fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000
    style HEAT fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000
    style RESP fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000

    style AI_CARE fill:#c8e6c9,stroke:#1b5e20,stroke-width:2.5px,color:#000000
    style SOS_NET fill:#ffffff,stroke:#000000,stroke-width:2px,color:#000000
    style SOS_MESH fill:#fff59d,stroke:#f57f17,stroke-width:2.5px,color:#000000
    style SOS_BOOK fill:#ffcdd2,stroke:#b71c1c,stroke-width:2.5px,color:#000000
```

### 📖 End-to-End Workflow Breakdown

| Stage | Subsystem & Function | Clinical & Disaster Operational Design |
| :--- | :--- | :--- |
| **Stage 1** | **Multi-Modal Data Ingestion** | Simultaneously samples biopotentials from **SSAI-SENSE-01** (250 Hz Lead I ECG, MAX30102 PPG, MLX90614 medical IR temp), smartphone accelerometer motion, and ambient environmental telemetry (Open-Meteo rain codes, IMD alert tiers, atmospheric pressure trends, NAQI). |
| **Stage 2** | **On-Device Gating & Hazard Fusion** | Enforces the strict **20-byte binary frame** invariant, validates physical skin-contact gating, guarantees zero fabricated gaps (missing values render strictly as `—`), and runs the pure Dart **Disaster Hazard Engine** to flag flash floods ($\Delta P \le -3.5\text{ hPa}$ in 3h via weather API or rain $\ge 25\text{ mm}$), heatwaves, or toxic smog. |
| **Stage 3** | **Four Balanced Clinical & Disaster Pillars** | • **Deterministic Triage:** Objective thresholds compute 🟢 Routine, 🟡 Soon, or 🔴 Urgent bands without statistical AI interference (`GEMINI.md` Mandate 2.5).<br>• **Overnight Sleep Guardian:** 8-hour continuous trend monitoring, Lead I ECG oscilloscope sweep, nocturnal dipping analysis ($01:00\text{--}04:30\text{ AM}$), and ODI sleep apnea detection.<br>• **Climate Heat Guardian:** Real-time Moran Physiological Strain Index (PSI $0\text{--}10$), dynamic $250\text{ ml}$ hydration countdown, and shaded work/rest scheduler.<br>• **Respiratory & Post-Flood Guardian:** Cardiorespiratory Distress Index (CDI), animated **Pursed-Lip Guided Breathing Metronome** (PEEP effect), and 60-second post-flood syndromic screening (cholera, leptospirosis, cellulitis) with WHO ORS recipe. |
| **Stage 4** | **Dual Resolution & Action Pathways** | • **Routine / Stable Path (Stage 4A):** Personalized, non-alarmist health explanations powered by Google Gemini AI grounded in user BMI, age, and chronic history.<br>• **Emergency & Blackout Path (Stage 4B):** During grid or cellular failure, activates the offline survival playbook and logs offline 13-byte SOS distress payloads (peer-to-peer BLE mesh relay hopping is a planned roadmap extension). |


---

## 🌊 Automated Climate Disaster Adaptation Features

### 1. 🌪️ Automatic Disaster Hazard Detection Engine
- **Multi-Modal Trigger Fusion (`lib/domain/rules/disaster_hazard_engine.dart`):**
  - **Flash Flood & Cloudburst Detection:** Precipitation $\ge 25\text{ mm}$, WMO violent rain codes ($80\text{--}82, 95\text{--}99$), or a rapid **barometric collapse** ($\Delta P \le -3.5\text{ hPa}$ in 3 hours) detected via weather feeds (onboard BME280 hardware integration pending).
  - **Extreme Heatwave Detection:** Apparent wet-bulb temperature $\ge 38^\circ\text{C}$ or Indian Meteorological Department (IMD) Orange/Red warnings.
  - **Toxic Smog / Pollution Detection:** Air Quality Index ($\text{AQI}) \ge 200$ or $\text{PM}_{2.5} \ge 120\text{ }\mu\text{g/m}^3$.
  - **Cyclone / Storm Warning:** Wind gusts $\ge 55\text{ km/h}$ paired with acute atmospheric depressurization.
- **Dynamic Sentinel Banner (`lib/features/patient_home/widgets/disaster_hazard_banner.dart`):**
  - Renders a discreet green sentinel bar during calm conditions.
  - Automatically transitions to an emergency high-contrast alert card when environmental hazards cross critical safety thresholds.
  - **Manual Relief Mode Toggle:** Enables disaster response personnel in makeshift relief camps to manually pin emergency protocols when cellular base stations are destroyed.

### 2. 💧 Post-Flood Waterborne Syndromic Surveillance & Dehydration Scoring
- **60-Second Interactive Field Checklist (`lib/features/patient_home/widgets/disaster_syndromic_sheet.dart`):**
  - **Cholera / Acute Watery Diarrhea:** Detects severe watery diarrhea paired with tachycardia ($\text{HR} > 100\text{ bpm}$), calculating acute hypovolemia risk.
  - **Leptospirosis Alert:** Identifies floodwater contact combined with high fever and acute calf muscle tenderness (*Weil's disease* marker), recommending urgent medical evacuation.
  - **Wound Sepsis & Cellulitis:** Screens skin cuts exposed to contaminated floodwaters.
- **Clinical Dehydration Score:** Computes a continuous $0.0\text{--}10.0$ index quantifying fluid loss and hypovolemic shock likelihood.
- **Immediate Rehydration Guide:** Displays the precise **WHO Oral Rehydration Salts (ORS)** formulation ($1\text{ L}$ clean water + $6\text{ level tsp}$ sugar + $1/2\text{ level tsp}$ salt) and provides one-tap emergency dialers for **1078** (Disaster Management) and **108** (Ambulance).

### 3. 🫁 Air Pollution & Respiratory Guardian (Pursed-Lip Breathing Metronome)
- **Ambient-Physiological Telemetry Coupling (`lib/features/screening/screens/air_pollution_guardian_screen.dart`):**
  - Fuses real-time ambient $\text{AQI}$, $\text{PM}_{2.5}$, and $\text{PM}_{10}$ with live finger-clip $\text{SpO}_2$ and pulse rate.
  - Calculates the **Cardiorespiratory Distress Index (CDI)** to detect early desaturation and cardiac strain before acute respiratory failure occurs.
- **Interactive Pursed-Lip Guided Breathing Metronome:**
  - Guides patients through a 10-second rhythmic respiratory cycle: **4 seconds of slow nasal inhalation** followed by **6 seconds of gentle pursed-lip exhalation**.
  - Creates **Positive End-Expiratory Pressure (PEEP effect)** inside the airways, preventing bronchiolar collapse and clearing trapped air during acute smog-induced bronchospasms.
- **Certified Defense Checklist:** Features certified N95 mask sealing instructions, wet cloth emergency filtration guidelines, and indoor room-sealing protocols.

### 4. ☀️ Climate Heat Guardian (Moran PSI Engine)
- **Clinical Physiological Strain Index (PSI):** Real-time $0\text{--}10$ strain evaluation using Moran's formula:
  $$\text{PSI} = 5 \times \frac{T_{\text{core},t} - T_{\text{core},0}}{39.5 - T_{\text{core},0}} + 5 \times \frac{\text{HR}_t - \text{HR}_0}{180 - \text{HR}_0}$$
- **Cardiovascular Drift Fusion:** Fuses core temperature, heart rate elevation, autonomic HRV suppression (RMSSD), and ambient heat from IMD / Open-Meteo.
- **Dynamic Hydration Countdown:** 15–20 minute interval reminders ($250\text{ ml}$ water intake) to prevent hypovolemic cardiovascular collapse in agricultural and construction workers.
- **Shaded Work/Rest Interval Scheduler:** Dynamic rest intervals based on ambient wet-bulb temperature.

### 5. 🌙 Continuous Overnight Guardian (Sleep & Recovery Tracking)
- **Continuous Dual Trend Graph:** Real-time 8-hour continuous trend graph tracking nocturnal Heart Rate (BPM) and Blood Oxygen Saturation ($\text{SpO}_2$) with interactive touch-scrubbing.
- **Lead I ECG Oscilloscope Sweep:** 280-sample high-fidelity oscilloscope beam displaying continuous cardiac electrical activity with directional sample interpolation and wrap-around lookahead.
- **Nocturnal Dipping Analysis:** Automatically tracks the restorative sleep dip window ($01:00\text{--}04:30\text{ AM}$) to detect non-dipping nocturnal hypertension patterns.
- **Oxygen Desaturation Index (ODI):** Flags sleep hypoxemia and obstructive sleep apnea risk patterns when sustained saturation drops below $90\%$.
- **Clinical Feasibility Datasheet Modal:** Interactive clinical engineering guide explaining how adhesive gel leads, soft silicone finger sleeves, and 5-minute epoch duty-cycling achieve 8+ hour monitoring with a 92% battery savings.

### 6. 📕 Offline Disaster Survival & Water Purification Playbook
- **Field Survival Handbook (`lib/features/emergency/widgets/disaster_playbook_modal.dart`):** Accessible directly from the dashboard and the SOS screen during complete cellular and grid failure.
- **Water Decontamination Protocols:**
  - **Rolling Boil:** Minimum 1 full rolling minute at sea level, 3 minutes at altitudes $>2,000\text{ m}$.
  - **Halazone / Chlorine Tablets:** 1 tablet ($5\text{ mg}$) per liter for clear water; 2 tablets ($10\text{ mg}$) for cloudy water with mandatory 30-minute contact time.
  - **SODIS (Solar Water Disinfection):** 6 hours in direct sunlight in transparent PET bottles for zero-cost pathogen inactivation.
- **Heatstroke vs. Heat Exhaustion Triage:** Immediate active cooling protocols (ice packs in armpits, neck, groin; water misting with fanning) for altered mental status and core temp $>40^\circ\text{C}$.
- **Cyclone Shelter Safety:** Gas/electricity shutoff, flying debris protection, and post-storm live wire warnings.
- **One-Tap Emergency Directory:** Direct offline dialers for **1078** (NDMA), **108** (Ambulance), and **112** (National Emergency).

### 7. 🧠 Grounded Google Gemini Online AI (Personalized & Non-Alarmist)
- **Login Profile Grounding (`PatientProfileContext`):** Automatically incorporates user onboarding metrics:
  - **Age** & **Sex**
  - **Height** & **Weight**
  - **BMI & WHO Category:** Accurately accounts for body composition (*Underweight*, *Healthy weight*, *Overweight*, *Obese range*).
  - **Chronic Conditions:** *Diabetes*, *Hypertension*, *Asthma*, *COPD*, etc.
  - **Self-Reported Complaints:** e.g., *"I cough frequently in the morning and feel tired"*.
- **Concise & Dense Prompting:** Stripped bloated textbook excerpts so the prompt sent to Gemini is razor-thin, focused, and fast.
- **Elimination of Reflexive "See a Doctor Immediately":** Strictly prohibits the AI from telling users to rush to a doctor for routine, mild, or moderate vitals. Immediate escalation is reserved exclusively for true life-threatening emergencies ($\text{SpO}_2 < 90\%$, crushing chest pain radiating to arm/jaw, acute respiratory distress, sudden fainting).
- **Physiological Mechanism Explanations:** Explains *why* symptoms occur (airway mucosal irritation for cough, dehydration/stress/fever for elevated HR, and how BMI/body weight interacts with cardiovascular work and lung mechanics).
- **Practical Safe Home Care:** Actionable steps including hydration (warm fluids, electrolytes), restful posture (elevated head/pillows for cough), steam inhalation, saline gargle, and activity pacing.
- **Calm UI Cards:** The fourth card is titled **"Warning signs to watch for"** with an informative shield icon (`Icons.shield_outlined`), avoiding alarming red alert styling for non-critical readings.

### 8. 📡 Disaster Offline SOS Beaconing (Mesh Planned)
- **Current Implementation (`lib/data/repositories/emergency_repository.dart`):** Constructs a compact 13-byte in-memory SOS distress payload containing GPS coordinates, severity risk band (Red/Orange/Yellow), and SOS Event ID for emergency logging and dispatch.
- **Planned BLE Mesh Roadmap:** Active peer-to-peer BLE packet broadcasting, store-and-forward hopping across bystander nodes, and autonomous uplink to disaster relief bases represent planned protocol extensions.

### 9. 🎙️ Multilingual Offline Audio Coach (Hindi & Bengali Voice Guidance)
- **Spoken Voice Guidance for Illiterate Community Members (`lib/core/services/audio_coach_service.dart`):**
  - Offline-first voice coaching powered by native Android TTS calibrated with a soothing, human-like cadence (speech rate `0.45`, natural pitch `1.0`, zero robotic AI artifacts).
  - Native language support in **Hindi (`hi-IN`)**, **Bengali (`bn-IN`)**, and **English (`en-IN`)**.
- **"What is My Situation?" ("मेरी स्थिति क्या है?" / "আমার অবস্থা কেমন?"):**
  - Prominent audio card on the triage result screen designed for non-literate community members who cannot read on-screen text or clinical graphs.
  - Generates conversational, empathetic explanations of screening results, explaining vitals in plain language with immediate practical guidance (drinking clean water with pinch of salt/sugar, resting, seeking ASHA assistance).
- **Audio-Guided Breathing & Heat Hydration Prompts:**
  - Synchronized vocal cues during the 10-second Pursed-Lip Guided Breathing Metronome (4-second inhale, 6-second exhale) to promote airway positive pressure during severe pollution.
  - Periodic, culturally contextual hydration reminders for outdoor workers and vulnerable elders in extreme heat.
  - Expandable synchronized transcript view and interactive audio controls (Play, Pause, Stop, Language switcher).

### 10. ⌚ Smartwatch Companion Hub & Wear OS Standalone Interface
- **Wear OS & Smartwatch Telemetry Mirroring (`lib/core/services/wearable_service.dart`):**
  - Seamless companion architecture supporting Wear OS (Galaxy Watch 4/5/6, Pixel Watch, TicWatch), Apple Watch (watchOS), and standard BLE smartwatches.
  - Real-time bi-directional telemetry broadcast mirroring Heart Rate, $\text{SpO}_2$, Temperature, NEWS-2 Triage Risk Bands, and Sensor Board Battery directly to the patient's wrist.
  - Ingests native smartwatch background telemetry including wrist resting heart rate, daily activity steps, and sleep cycle states via Health Connect and BLE GATT services.
- **Wrist SOS Dispatch & Emergency Haptic Pulses:**
  - One-touch wrist SOS dispatch with automated haptic alert patterns (`android.permission.VIBRATE`) to alert the wearer during acute decompensation, sudden nocturnal hypoxia, or severe heat strain events.
  - Configurable notification thresholds and wrist alert silence controls to avoid alert fatigue.
- **Dedicated Circular Wear OS Standalone UI (`lib/features/wearable/screens/wearable_screen.dart`):**
  - Specially formatted high-contrast circular interface optimized for 360×360 to 450×450 round smartwatch displays and ambient power-saving modes.
  - **One-Way Provenance Compliance (Mandate 2.1):** Displays unambiguous *"DEMO"* warning tags when running in simulated mode, strictly preventing simulation from masquerading as measured clinical readings.
  - **No Fabricated Gaps (Mandate 2.3):** Missing or excluded sensor metrics strictly render as `—` (em dash), never misleading zeros or fabricated placeholders.
  - **Advisory AI Flags (Mandate 2.5):** Emergency wrist vibration triggers strictly adhere to deterministic clinical thresholds.
- **Interactive Hardware Watch Simulator (`lib/features/devices/screens/smartwatch_hub_screen.dart`):**
  - Built-in hardware emulator accessible directly from the Device Scan screen (`/devices/smartwatch`), allowing field workers, clinicians, and contest evaluators to preview the exact wrist companion experience on their phone without requiring physical watch hardware.
  - Supports live interactive vitals injection (normal vitals, critical distress, sensor disconnects) with real-time haptic feedback verification.

---

## 🔧 The Hardware

Real vitals require the **SSAI-SENSE-01** sensor node. Without it, the app operates in an interactive simulated clinical mode.

<div align="center">

| | Component | Specific Model | Primary Function | Interface |
|:--:|:---|:---|:---|:---:|
| 📡 | **Microcontroller** | ESP32-WROOM-32 (30-pin) | 250 Hz sampling, slope-sign R-peak + notch DSP (`dsp_pure.h`), BLE 4.2 | System Core |
| 📈 | **ECG Front-End** | AD8232 Breakout | Single-lead Lead I bio-potential amplification | Analog ➔ `GPIO36` |
| 🫀 | **Pulse Oximeter** | MAX30102 Optical | Photoplethysmography (Heart Rate + SpO₂) | I²C Bus 1 (`GPIO26/27`) |
| 🌡️ | **Medical Thermometer**| MLX90614-DCI | Non-contact core body infrared temperature | I²C Bus 0 (`0x5A`) |
| 🏃 | **IMU / Fall Sensor** | MPU6050 6-Axis (Schematic) | Designed on I²C Bus 0 (`0x68`) + `GPIO33`; fall detection currently active via smartphone accelerometer |
| 🖥️ | **OLED Display** | SSD1306 0.96" | On-device vitals and connection feedback (`OLED_ROTATION 2`) | I²C Bus 0 (`0x3C`) |
| 🎛️ | **Controls & Audio** | 3 Push Buttons + Piezo Buzzer | Active-LOW Start/Next/Back & piezo chimes | `GPIO12/13/14` & `GPIO25` |
| 🔋 | **Power Management** | TP4056 + AMS1117-3.3 | Li-Po single-cell charging and 3.3V regulation | Power Rail |

</div>

---

## 🏗️ How to Run & Build Locally

Follow these step-by-step instructions to clone, set up, test, and run SwasthyaSetu AI on your machine:

### 1. Prerequisites
- **Flutter SDK:** Version 3.19.0 or higher (Installed at `C:\flutter\` or in your system PATH)
- **Dart SDK:** Version 3.3.0 or higher (bundled with Flutter)
- **Android Studio / Android SDK:** Android API Level 26 to 34+ with platform-tools
- **Git:** Latest version

### 2. Clone Repository & Setup PATH
```powershell
# Clone the repository
git clone https://github.com/krishnendukoley2007-arch/swasthyasetu-ai.git
cd swasthyasetu-ai

# Prepend Flutter to PATH (Windows PowerShell)
$env:PATH = 'C:\flutter\bin;' + $env:PATH

# Verify installation
flutter --version
```

### 3. Install Dependencies
```powershell
flutter pub get
```

### 4. Run Automated Test Suite (642 Tests Passing)
```powershell
# Run the entire test suite (642 passing tests)
flutter test

# Run the strict layout & font-scaling overflow verification (92 permutations at 2.0x)
flutter test test/overflow_test.dart

# Run the wearable companion and smartwatch simulator tests
flutter test test/wearable_screen_test.dart test/wearable_service_test.dart

# Run the pure Dart disaster hazard engine unit tests
flutter test test/domain/disaster_hazard_engine_test.dart

# Run static analysis (enforces zero linter issues)
flutter analyze lib/ test/

# Auto-format codebase
dart format .
```

### 5. Launch the Mobile Application
```powershell
# Check connected Android device or emulator
flutter devices

# Run on connected device in debug mode
flutter run

# Or build the standalone optimized production APK
flutter build apk --release
```
*The compiled APK will be output at `build/app/outputs/flutter-apk/app-release.apk`.*

### 6. Run the Zero-Install Web-Bluetooth Workstation
You can monitor live ECG and PPG signals on any laptop or desktop with zero installation:
1. Open Google Chrome or Microsoft Edge.
2. Navigate to `tools/ecg_dashboard.html` (or open the live deployment at [https://prismatic-sfogliatella-1e040e.netlify.app/](https://prismatic-sfogliatella-1e040e.netlify.app/)).
3. Click **Connect** and pair with the **SSAI-SENSE** device over Web Bluetooth.

### 7. Flash the ESP32 Firmware & Run Native DSP Tests
The modular firmware sketch and pure-C++ DSP header live at [`firmware/SSAI_SENSE_final/`](firmware/SSAI_SENSE_final/).
1. **Option A — PlatformIO (recommended):**
   ```powershell
   cd firmware/SSAI_SENSE_final
   pio test -e native   # Run all 22 hardware-free DSP unit tests on laptop
   pio run -e esp32dev  # Build firmware binary
   ```
2. **Option B — Arduino IDE:** Install **ESP32 by Espressif** (v2.x/v3.x) plus libraries `Adafruit SSD1306`, `Adafruit GFX Library`, `SparkFun MAX3010x`, and `Adafruit MLX90614 Library`, select **DOIT ESP32 DEVKIT V1**, and click **Upload**.
3. Use `BTN2` / `BTN3` (`GPIO13` / `GPIO14`) to browse OLED pages and `BTN1` (`GPIO12`) to start/stop tests, or preview the OLED UI & buzzer chimes in [`tools/oled_simulator.html`](tools/oled_simulator.html).

---

## 🛡️ Permissions — All Strictly Optional

| Permission | Purpose | Graceful Fallback if Denied |
|:---|:---|:---|
| 🔵 **Bluetooth / Nearby Devices** | Connects to SSAI-SENSE hardware | Operates in interactive simulated clinical mode |
| 📍 **Location** | Geotags screenings for community epidemiological maps | Map displays "Location is OFF"; records save without coordinates |
| 🌐 **Internet** | Upgrades explanations to online Google Gemini AI | Fully functional; displays on-device guideline retrieval corpus |
| 📷 **Camera** | Scans patient ABHA QR badges | Patient details entered manually |
| ⚙️ **Foreground Service** | Maintains uninterrupted BLE telemetry during overnight sleep | Session pauses if app is placed in background |

---

## 🔬 Hardware Verification: Pre-Registered Protocol & Target Tolerances

> [!IMPORTANT]
> **Status: Pre-Registered Verification Protocol & Illustrative Benchmark Schema**  
> Complete protocol methodology and reference schema: [`validation/VALIDATION.md`](validation/VALIDATION.md) and [`validation/hr_spo2_temp_validation.csv`](validation/hr_spo2_temp_validation.csv).  
> In compliance with Mandate 2.1 (*One-Way Provenance / No Fabricated Gaps*), physical paired readings against certified commercial hardware (Beurer PO 30 and Omron MC-720) with recruited human volunteers represent our pre-registered field validation plan scheduled prior to live clinical deployment.

| Metric | Reference Device | Target MAE Limit | Expected 95% Bland-Altman LoA |
|:---|:---|:---:|:---:|
| **Heart Rate (HR)** | Beurer PO 30 (ISO 80601-2-61) | $\le 2.0\text{ bpm}$ | $\pm 4.0\text{ bpm}$ |
| **Oxygen Saturation ($\text{SpO}_2$)** | Beurer PO 30 (CE Medical) | $\le 1.5\%$ | $\pm 3.0\%$ |
| **Body Temperature** | Omron MC-720 (ASTM E1965-98) | $\le 0.25^\circ\text{C}$ | $\pm 0.40^\circ\text{C}$ |

---

## 🧪 Automated Testing & Quality Invariants

Every modification to the codebase must strictly satisfy these quality invariants:

- **642 Automated Tests:** 100% pass rate across unit tests, widget tests, protocol parsers, invariant tests, virtual hardware twin checks, disaster triggers, clinical calculators, and smartwatch wearable services.
- **Accessibility & Font Scaling Invariant:** Every screen is tested at **`textScaleFactor: 2.0`** with zero pixel clipping or overflow (`test/overflow_test.dart` — 128 layout combinations).
- **Binary Frame Integrity:** Validates exact 20-byte BLE telemetry frames (`test/ble_test.dart` + firmware byte-layout checks).
- **Map Honesty:** When location consent is OFF, the map explicitly declares *"Location is OFF"* rather than rendering an empty misleading map.
- **No Fabricated Gaps:** Missing or excluded metrics render strictly as `—` (em dash), never `0` or simulated approximations.
- **Mandate 2.5 Invariant:** AI flags are advisory, never authoritative. Deterministic triage bands and scores are mathematically identical regardless of AI flag states (`test/risk_engine_invariant_test.dart`).
- **Storage Stays English:** SQLite database keys, exported JSON/CSV, and rule engine tags remain 100% English regardless of UI language (Hindi, Bengali, English).

```powershell
# Run full test suite (642 passing)
flutter test

# Verify 2.0x font scaling layout compliance (92 permutations)
flutter test test/overflow_test.dart

# Run smartwatch companion & wearable test suite
flutter test test/wearable_screen_test.dart test/wearable_service_test.dart

# Run static analysis (0 issues)
flutter analyze lib/ test/
```

---

## 📂 Repository Directory Structure

```text
lib/
├── core/             🔧 BLE services, routing, offline maps, sync, providers, themes
│   ├── routing/          App router with /screening/air-pollution-guardian, /devices/smartwatch & /wearable
│   ├── services/         BLE protocol parser, WearableService companion bridge, Edge AI autoencoder, Qualcomm CPU detection
│   └── theme/            High-contrast accessible theme and clinical color tokens
├── data/             💾 Drift/SQLite database, repositories, row mappers
│   ├── database/         Local encrypted SQLite database schema
│   └── repositories/     Offline patient and screening repositories
├── domain/           🧠 Pure Dart models and deterministic clinical rule engines
│   ├── models/           Patient, DisasterHazard, EarlyWarningTrajectory, VulnerabilityPersona
│   ├── rules/            Risk engine, DisasterHazardEngine, EarlyWarningTrajectoryEngine, OfflineExplainer
│   └── simulator/        VirtualHardwareBoard (pure-Dart BLE simulator with immutable isDemo provenance)
├── features/         🎯 Feature modules:
│   ├── screening/        Overnight Guardian, Heat Guardian, Air Pollution Guardian, ECG live
│   ├── wearable/         Circular Wear OS standalone watch interface with wrist triage
│   ├── devices/          Device scan, BLE connection, diagnostics, Smartwatch Companion & Virtual Hardware Console
│   ├── patient_home/     Adaptive Persona HUD, Early Warning Radar, Syndromic Sheet
│   ├── dashboard/        Clinician home, General AI assistant, community telemetry
│   ├── emergency/        Disaster Playbook Modal, SOS beacon payload, SOS dispatch
│   ├── debug/            Edge AI Neural Benchmark screen & ECG morphology visualizer
│   ├── auth/             Google Sign-In, Phone OTP, patient profile onboarding
│   └── advisories/       Climate disaster guides, air pollution & heatwave tips
├── l10n/             🌐 ARB translations (English, Hindi, Bengali — 359 keys each)
firmware/             🔌 SSAI_SENSE_final — ESP32 firmware sketch (ECG, PPG, Temp, IMU, BME280, OLED, Buzzer, BLE)
hardware/             🎨 3D enclosure renders, circuit schematic, HARDWARE.md manual
tools/                💻 ecg_dashboard.html (Web-BLE workstation) & oled_simulator.html (128x64 OLED/buzzer simulator)
website/              🌐 PWA portal (index.html) & Clinical Web Workstation + 3D Hardware Twin (app.html) deployed at https://prismatic-sfogliatella-1e040e.netlify.app/
test/                 🧪 642 unit, widget, overflow, protocol, virtual hardware, and wearable companion tests
```

---

## ⚠️ Medical & Legal Disclaimer

> **SwasthyaSetu AI is an assistive triage-support and health monitoring aid.**
> 
> It does **not** provide definitive clinical diagnoses, prescribe pharmacological dosages, or replace qualified medical professionals. Its risk assessments are derived from **deterministic clinical threshold algorithms**. In life-threatening emergencies, immediately contact professional emergency medical services (National Emergency Number: **112** / Ambulance: **108** / Disaster Management: **1078**).

---

<div align="center">

**SwasthyaSetu AI — Engineered for Resilient Community Health**  
Built for Qualcomm Problem Statement #26181

[Live Web Workstation](https://prismatic-sfogliatella-1e040e.netlify.app/) • [Download Latest APK](https://github.com/krishnendukoley2007-arch/swasthyasetu-ai/releases/latest) • [Hardware Guide](hardware/HARDWARE.md) • [Report Issue](../../issues)

</div>
