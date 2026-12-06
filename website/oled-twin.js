/* ═══════════════════════════════════════════════════════════════════════════
   SwasthyaSetu AI — OLED Display & Firmware Simulator Engine (oled-twin.js)
   1-bit 128x64 SSD1306 framebuffer + official Adafruit GLCD 5x7 font +
   Rev-B SSAI_SENSE_final.ino 3-zone layout, 250 Hz ECG/PPG physics,
   USB charger safety interlock (GPIO4), and priority Web Audio buzzer.
   ═══════════════════════════════════════════════════════════════════════════ */
(function (global) {
  'use strict';

  const W = 128;
  const H = 64;

  // Official Adafruit GFX glcdfont.c (ASCII 0x20..0x7E, 95 chars * 5 bytes)
  const GLCD_FONT = new Uint8Array([
    0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x5F,0x00,0x00,0x00,0x07,0x00,0x07,0x00,0x14,0x7F,0x14,0x7F,0x14,
    0x24,0x2A,0x7F,0x2A,0x12,0x23,0x13,0x08,0x64,0x62,0x36,0x49,0x56,0x20,0x50,0x00,0x08,0x07,0x03,0x00,
    0x00,0x1C,0x22,0x41,0x00,0x00,0x41,0x22,0x1C,0x00,0x2A,0x1C,0x7F,0x1C,0x2A,0x08,0x08,0x3E,0x08,0x08,
    0x00,0x80,0x70,0x30,0x00,0x08,0x08,0x08,0x08,0x08,0x00,0x00,0x60,0x60,0x00,0x20,0x10,0x08,0x04,0x02,
    0x3E,0x51,0x49,0x45,0x3E,0x00,0x42,0x7F,0x40,0x00,0x72,0x49,0x49,0x49,0x46,0x21,0x41,0x49,0x4D,0x33,
    0x18,0x14,0x12,0x7F,0x10,0x27,0x45,0x45,0x45,0x39,0x3C,0x4A,0x49,0x49,0x31,0x41,0x21,0x11,0x09,0x07,
    0x36,0x49,0x49,0x49,0x36,0x46,0x49,0x49,0x29,0x1E,0x00,0x00,0x14,0x00,0x00,0x00,0x40,0x34,0x00,0x00,
    0x00,0x08,0x14,0x22,0x41,0x14,0x14,0x14,0x14,0x14,0x00,0x41,0x22,0x14,0x08,0x02,0x01,0x59,0x09,0x06,
    0x3E,0x41,0x5D,0x59,0x4E,0x7C,0x12,0x11,0x12,0x7C,0x7F,0x49,0x49,0x49,0x36,0x3E,0x41,0x41,0x41,0x22,
    0x7F,0x41,0x41,0x41,0x3E,0x7F,0x49,0x49,0x49,0x41,0x7F,0x09,0x09,0x09,0x01,0x3E,0x41,0x41,0x51,0x73,
    0x7F,0x08,0x08,0x08,0x7F,0x00,0x41,0x7F,0x41,0x00,0x20,0x40,0x41,0x3F,0x01,0x7F,0x08,0x14,0x22,0x41,
    0x7F,0x40,0x40,0x40,0x40,0x7F,0x02,0x1C,0x02,0x7F,0x7F,0x04,0x08,0x10,0x7F,0x3E,0x41,0x41,0x41,0x3E,
    0x7F,0x09,0x09,0x09,0x06,0x3E,0x41,0x51,0x21,0x5E,0x7F,0x09,0x19,0x29,0x46,0x26,0x49,0x49,0x49,0x32,
    0x03,0x01,0x7F,0x01,0x03,0x3F,0x40,0x40,0x40,0x3F,0x1F,0x20,0x40,0x20,0x1F,0x3F,0x40,0x38,0x40,0x3F,
    0x63,0x14,0x08,0x14,0x63,0x03,0x04,0x78,0x04,0x03,0x61,0x59,0x49,0x4D,0x43,0x00,0x7F,0x41,0x41,0x41,
    0x02,0x04,0x08,0x10,0x20,0x00,0x41,0x41,0x41,0x7F,0x04,0x02,0x01,0x02,0x04,0x40,0x40,0x40,0x40,0x40,
    0x00,0x03,0x07,0x08,0x00,0x20,0x54,0x54,0x78,0x40,0x7F,0x28,0x44,0x44,0x38,0x38,0x44,0x44,0x44,0x28,
    0x38,0x44,0x44,0x28,0x7F,0x38,0x54,0x54,0x54,0x18,0x00,0x08,0x7E,0x09,0x02,0x18,0xA4,0xA4,0x9C,0x78,
    0x7F,0x08,0x04,0x04,0x78,0x00,0x44,0x7D,0x40,0x00,0x20,0x40,0x40,0x3D,0x00,0x7F,0x10,0x28,0x44,0x00,
    0x00,0x41,0x7F,0x40,0x00,0x7C,0x04,0x78,0x04,0x78,0x7C,0x08,0x04,0x04,0x78,0x38,0x44,0x44,0x44,0x38,
    0xFC,0x18,0x24,0x24,0x18,0x18,0x24,0x24,0x18,0xFC,0x7C,0x08,0x04,0x04,0x08,0x48,0x54,0x54,0x54,0x24,
    0x04,0x04,0x3F,0x44,0x24,0x3C,0x40,0x40,0x20,0x7C,0x1C,0x20,0x40,0x20,0x1C,0x3C,0x40,0x30,0x40,0x3C,
    0x44,0x28,0x10,0x28,0x44,0x4C,0x90,0x90,0x90,0x7C,0x44,0x64,0x54,0x4C,0x44,0x00,0x08,0x36,0x41,0x00,
    0x00,0x00,0x77,0x00,0x00,0x00,0x41,0x36,0x08,0x00,0x02,0x01,0x02,0x04,0x02
  ]);

  const PAGE_HOME = 0, PAGE_SPO2 = 1, PAGE_ECG = 2, PAGE_TEMP = 3, PAGE_SYS = 4;
  const PAGE_COUNT = 5;
  const SYS_IDLE = 0, MEASURE_SPO2 = 1, MEASURE_ECG = 2, MEASURE_TEMP = 3, MEASURE_DUAL = 4;
  const STATE_NAMES = ['IDLE', 'SPO2', 'ECG', 'TEMP', 'DUAL'];

  const ANIM_STING_MS = 400;
  const ANIM_COMPLETE_MS = 600;
  const ANIM_BLE_MS = 500;
  const LOW_BATTERY_PCT = 15;

  const BMP_HEART_16 = [
    0x00,0x00,0x1c,0x38,0x3e,0x7c,0x7f,0xfe,0x7f,0xfe,0x7f,0xfe,0x7f,0xfe,0x3f,0xfc,
    0x1f,0xf8,0x0f,0xf0,0x07,0xe0,0x03,0xc0,0x01,0x80,0x00,0x00,0x00,0x00,0x00,0x00
  ];

  const MELODIES = {
    STARTUP_SONG: { prio: 5, notes: [
      [1047, 190], [0, 40], [1319, 190], [0, 40], [1568, 220], [0, 45], [2093, 380], [0, 140],
      [1760, 190], [0, 40], [1568, 190], [0, 40], [1319, 210], [0, 45], [1568, 380], [0, 160],
      [1397, 180], [0, 35], [1319, 180], [0, 35], [1175, 200], [0, 40], [1568, 220], [0, 45], [2093, 560]
    ]},
    CLICK:      { prio: 2, notes: [[2400, 18]] },
    BACK:       { prio: 2, notes: [[1800, 18]] },
    HOME:       { prio: 2, notes: [[2093, 28], [0, 12], [1568, 45]] },
    START:      { prio: 4, notes: [[1568, 55], [0, 10], [2093, 55], [0, 10], [2637, 110]] },
    STOP:       { prio: 4, notes: [[2093, 65], [0, 10], [1568, 65], [0, 10], [1175, 140]] },
    COMPLETE:   { prio: 4, notes: [[1568, 80], [0, 15], [2093, 80], [0, 15], [2637, 80], [0, 15], [3136, 280]] },
    DENIED:     { prio: 3, notes: [[1100, 60], [0, 35], [1100, 60]] },
    MUTE:       { prio: 4, notes: [[2093, 40], [0, 10], [1319, 90]] },
    UNMUTE:     { prio: 4, notes: [[1319, 40], [0, 10], [2093, 90]] },
  };

  function voltageFromBatteryPercent(pct) {
    const volts = [3.20, 3.45, 3.60, 3.70, 3.75, 3.80, 3.85, 3.90, 3.95, 4.00, 4.10, 4.20];
    const p =     [0,    5,    10,   20,   30,   40,   50,   60,   70,   80,   90,   100];
    if (pct <= 0) return volts[0];
    if (pct >= 100) return volts[volts.length - 1];
    for (let i = 1; i < p.length; i++) {
      if (pct <= p[i]) {
        const t = (pct - p[i - 1]) / (p[i] - p[i - 1]);
        return volts[i - 1] + t * (volts[i] - volts[i - 1]);
      }
    }
    return 4.20;
  }

  function easeOutCubic(t) {
    const f = t - 1;
    return f * f * f + 1;
  }

  function breathe01(ms, periodMs) {
    return (Math.sin(2 * Math.PI * (ms % periodMs) / periodMs) + 1) * 0.5;
  }

  class OledTwinEngine {
    /**
     * @param {Object} opts
     * @param {HTMLCanvasElement} [opts.canvas]
     * @param {Function} [opts.onSampleBatch] Called with int16 array of 250 Hz ECG + PPG sample info
     * @param {Function} [opts.onTelemetry] Called @ 4 Hz with structured 20B-equivalent telemetry
     * @param {Function} [opts.onStateChange] Called when firmware mode/page/fault changes
     */
    constructor(opts = {}) {
      this.canvas = opts.canvas || (typeof document !== 'undefined' ? document.createElement('canvas') : null);
      if (this.canvas) {
        this.canvas.width = W;
        this.canvas.height = H;
        this.ctx = this.canvas.getContext('2d');
        this.imgData = this.ctx ? this.ctx.createImageData(W, H) : null;
      } else {
        this.ctx = null;
        this.imgData = null;
      }
      this.fb = new Uint8Array(W * H);
      this.displayInverted = false;

      this.onSampleBatch = opts.onSampleBatch || null;
      this.onTelemetry = opts.onTelemetry || null;
      this.onStateChange = opts.onStateChange || null;
      this.onBootComplete = opts.onBootComplete || null;
      this.bootScale = opts.fastBoot ? 0.35 : 1.0;

      // Firmware state
      this.currentPage = PAGE_HOME;
      this.sysState = SYS_IDLE;
      this.measurementStartTime = 0;
      this.measurementDuration = 0;
      this.measurementStartAnimTime = -9999;
      this.measurementCompleteAnimTime = -9999;
      this.measurementCompletePage = PAGE_HOME;
      this.bleStateChangeAnimTime = -9999;
      this.bleStateChangeWasConnect = false;
      this.toastText = '';
      this.toastUntil = 0;
      this.animBurstUntil = 0;
      this.lastDisplayFlush = 0;
      this.lastTelemetryTx = 0;

      // Audio state
      this.soundMuted = false;
      this.audioEnabled = false;
      this.buzzerVolume = 0.55;
      this.audioCtx = null;
      this.activeOscs = [];
      this.currentPrio = 0;
      this.currentAudioEnd = 0;

      // Hardware / sensor state (matches 5-part physical kit by default; MLX90614 pending purchase)
      this.mlxFound = false;
      this.maxFound = true;
      this.bmeFound = false;
      this.mpuFound = false;
      this.fingerPresent = true;
      this.leadOff = false;
      this.chargerConnected = false; // GPIO4 CHRG interlock
      this.deviceConnected = false;  // BLE link state
      this.liveBleMirror = false;    // True when mirrored from physical ESP32
      this.lowPerfusion = false;
      this.ecgProfile = 'nsr';       // nsr | pvc | afib | mains50 | wander

      this.batteryPercent = 88;
      this.targetHr = 74;
      this.targetSpo2 = 98;
      this.bodyTemp = 36.8;

      // Live derived vitals
      this.currentHr = 0;
      this.ecgHr = 0;
      this.spo2Hr = 0;
      this.currentSpo2 = 0;
      this.lastRrMs = 0;
      this.lastPttMs = 0;
      this.currentEcgSqi = 0;
      this.currentPpgSqi = 0;
      this.dualConcordance = 0; // 0=INSUFFICIENT, 1=CONCORDANT, 2=ECG_NOISE, 3=OPT_NOISE, 4=DIVERGENCE
      this.showHeartIcon = false;
      this.heartIconUntil = 0;
      this.bleFrames = 0;
      this.ppgPhase = 0;
      this.ppgSampleVal = 0;

      // PPG DSP state
      this.ppgSamples = 0;
      this.ppgAlgoCount = 0;
      this.spo2Locked = false;
      this.lastPpgTick = 0;
      this.lastPpgWindow = 0;
      this.stableRun = 0;

      // ECG ring buffer (128 points @ 62.5 Hz peak-preserving for OLED)
      this.ecgHistory = new Int16Array(128);
      this.ecgHead = 0;
      this.ecgDecimator = 0;
      this.ecgPeakAccum = 0;
      this.simSampleAccMs = 0;
      this.simTotalSec = 0;
      this.beatPhaseSec = 0;
      this.currentBeatPeriodSec = 60 / 74;
      this.beatCounter = 0;

      // Boot sequence
      this.isBooting = true;
      this.bootStartTime = this._now();
      this.bootSongTriggered = false;
      this._rafId = null;
      this._lastStepMs = this._now();
      this._blePacket = new Uint8Array(20);
    }

    _now() {
      return typeof performance !== 'undefined' ? performance.now() : Date.now();
    }

    /* ── 1-Bit Graphics Primitives ───────────────────────────────────────── */
    clearDisplay() { this.fb.fill(0); }

    drawPixel(x, y, color = 1) {
      x = x | 0; y = y | 0;
      if (x < 0 || x >= W || y < 0 || y >= H) return;
      this.fb[y * W + x] = color ? 1 : 0;
    }

    drawFastHLine(x, y, w, color = 1) {
      x = x | 0; y = y | 0; w = w | 0;
      for (let i = 0; i < w; i++) this.drawPixel(x + i, y, color);
    }

    drawFastVLine(x, y, h, color = 1) {
      x = x | 0; y = y | 0; h = h | 0;
      for (let i = 0; i < h; i++) this.drawPixel(x, y + i, color);
    }

    fillRect(x, y, w, h, color = 1) {
      x = x | 0; y = y | 0; w = w | 0; h = h | 0;
      for (let r = 0; r < h; r++) {
        for (let c = 0; c < w; c++) this.drawPixel(x + c, y + r, color);
      }
    }

    drawRect(x, y, w, h, color = 1) {
      this.drawFastHLine(x, y, w, color);
      this.drawFastHLine(x, y + h - 1, w, color);
      this.drawFastVLine(x, y, h, color);
      this.drawFastVLine(x + w - 1, y, h, color);
    }

    drawLine(x0, y0, x1, y1, color = 1) {
      x0 = Math.round(x0); y0 = Math.round(y0);
      x1 = Math.round(x1); y1 = Math.round(y1);
      const dx = Math.abs(x1 - x0), sx = x0 < x1 ? 1 : -1;
      const dy = -Math.abs(y1 - y0), sy = y0 < y1 ? 1 : -1;
      let err = dx + dy;
      while (true) {
        this.drawPixel(x0, y0, color);
        if (x0 === x1 && y0 === y1) break;
        const e2 = 2 * err;
        if (e2 >= dy) { err += dy; x0 += sx; }
        if (e2 <= dx) { err += dx; y0 += sy; }
      }
    }

    drawCircle(x0, y0, r, color = 1) {
      x0 = Math.round(x0); y0 = Math.round(y0); r = Math.round(r);
      if (r <= 0) { this.drawPixel(x0, y0, color); return; }
      let f = 1 - r, ddFx = 1, ddFy = -2 * r, x = 0, y = r;
      this.drawPixel(x0, y0 + r, color); this.drawPixel(x0, y0 - r, color);
      this.drawPixel(x0 + r, y0, color); this.drawPixel(x0 - r, y0, color);
      while (x < y) {
        if (f >= 0) { y--; ddFy += 2; f += ddFy; }
        x++; ddFx += 2; f += ddFx;
        this.drawPixel(x0 + x, y0 + y, color); this.drawPixel(x0 - x, y0 + y, color);
        this.drawPixel(x0 + x, y0 - y, color); this.drawPixel(x0 - x, y0 - y, color);
        this.drawPixel(x0 + y, y0 + x, color); this.drawPixel(x0 - y, y0 + x, color);
        this.drawPixel(x0 + y, y0 - x, color); this.drawPixel(x0 - y, y0 - x, color);
      }
    }

    fillCircle(x0, y0, r, color = 1) {
      x0 = Math.round(x0); y0 = Math.round(y0); r = Math.round(r);
      this.drawFastVLine(x0, y0 - r, 2 * r + 1, color);
      let f = 1 - r, ddFx = 1, ddFy = -2 * r, x = 0, y = r;
      while (x < y) {
        if (f >= 0) { y--; ddFy += 2; f += ddFy; }
        x++; ddFx += 2; f += ddFx;
        this.drawFastVLine(x0 + x, y0 - y, 2 * y + 1, color);
        this.drawFastVLine(x0 - x, y0 - y, 2 * y + 1, color);
        this.drawFastVLine(x0 + y, y0 - x, 2 * x + 1, color);
        this.drawFastVLine(x0 - y, y0 - x, 2 * x + 1, color);
      }
    }

    drawBitmap(x, y, bitmap, w, h, color = 1) {
      const byteWidth = Math.floor((w + 7) / 8);
      for (let j = 0; j < h; j++) {
        for (let i = 0; i < w; i++) {
          const b = bitmap[j * byteWidth + (i >> 3)];
          if (b & (0x80 >> (i & 7))) this.drawPixel(x + i, y + j, color);
        }
      }
    }

    getTextBounds(str, size = 1) {
      if (!str || str.length === 0) return { w: 0, h: 8 * size };
      return { w: str.length * 6 * size - size, h: 7 * size };
    }

    printText(str, x, y, size = 1, color = 1) {
      let cx = Math.round(x);
      const cy = Math.round(y);
      for (let idx = 0; idx < str.length; idx++) {
        let code = str.charCodeAt(idx);
        if (code < 0x20 || code > 0x7E) code = 0x20;
        const offset = (code - 0x20) * 5;
        for (let col = 0; col < 5; col++) {
          const line = GLCD_FONT[offset + col];
          for (let row = 0; row < 8; row++) {
            if (line & (1 << row)) {
              if (size === 1) this.drawPixel(cx + col, cy + row, color);
              else this.fillRect(cx + col * size, cy + row * size, size, size, color);
            }
          }
        }
        cx += 6 * size;
        if (cx >= W) break;
      }
    }

    flushDisplay() {
      if (!this.ctx || !this.imgData) return;
      const data = this.imgData.data;
      const inv = this.displayInverted ? 1 : 0;
      for (let i = 0; i < W * H; i++) {
        const on = this.fb[i] ^ inv;
        const p = i * 4;
        if (on) {
          data[p] = 217; data[p + 1] = 247; data[p + 2] = 255; data[p + 3] = 255;
        } else {
          data[p] = 3; data[p + 1] = 8; data[p + 2] = 13; data[p + 3] = 255;
        }
      }
      this.ctx.putImageData(this.imgData, 0, 0);
    }

    /* ── Priority Web Audio Engine ───────────────────────────────────────── */
    enableAudio(enable = true) {
      this.audioEnabled = enable;
      if (!enable) {
        this.sndStop();
        return false;
      }
      try {
        if (!this.audioCtx && typeof window !== 'undefined') {
          const AC = window.AudioContext || window.webkitAudioContext;
          if (AC) this.audioCtx = new AC();
        }
        if (this.audioCtx && this.audioCtx.state === 'suspended') {
          this.audioCtx.resume();
        }
        return !!this.audioCtx;
      } catch (_) {
        return false;
      }
    }

    sndStop() {
      for (const item of this.activeOscs) {
        try {
          item.gain.cancelScheduledValues(0);
          item.gain.setValueAtTime(0, this.audioCtx ? this.audioCtx.currentTime : 0);
          item.osc.stop();
          item.osc.disconnect();
        } catch (_) {}
      }
      this.activeOscs = [];
      this.currentPrio = 0;
      this.currentAudioEnd = 0;
    }

    sndPlay(name) {
      if (!this.audioEnabled || (this.soundMuted && name !== 'MUTE')) return;
      const mel = MELODIES[name];
      if (!mel || !this.audioCtx || this.audioCtx.state !== 'running') return;
      const nowPerf = this._now();
      if (nowPerf < this.currentAudioEnd && mel.prio < this.currentPrio) return;
      this.sndStop();
      this.currentPrio = mel.prio;

      let t = this.audioCtx.currentTime + 0.005;
      let totalMs = 0;
      const vol = Math.max(0.0001, this.buzzerVolume * 0.12);
      for (const [freq, durMs] of mel.notes) {
        const durSec = durMs / 1000;
        if (freq > 0) {
          const osc = this.audioCtx.createOscillator();
          const gain = this.audioCtx.createGain();
          osc.type = 'square';
          osc.frequency.setValueAtTime(freq, t);
          gain.gain.setValueAtTime(vol, t);
          gain.gain.setValueAtTime(vol, t + Math.max(0, durSec - 0.008));
          gain.gain.exponentialRampToValueAtTime(0.0001, t + durSec);
          osc.connect(gain);
          gain.connect(this.audioCtx.destination);
          osc.start(t);
          osc.stop(t + durSec);
          this.activeOscs.push({ osc, gain });
        }
        t += durSec;
        totalMs += durMs;
      }
      this.currentAudioEnd = nowPerf + totalMs;
    }

    /* ── Controls & Hardware Faults ──────────────────────────────────────── */
    reboot() {
      this.bootScale = 1.0;
      this.isBooting = true;
      this.bootStartTime = this._now();
      this.bootSongTriggered = false;
      this.sysState = SYS_IDLE;
      this.currentPage = PAGE_HOME;
      this.resetEcgHistory();
      this.resetPpgDsp();
      this._emitState();
    }

    showToast(msg, durMs = 1500) {
      const now = this._now();
      this.toastText = String(msg).slice(0, 21);
      this.toastUntil = now + durMs;
      this.animBurstUntil = Math.max(this.animBurstUntil, now + 180);
    }

    setPage(pageIdx) {
      this.currentPage = ((pageIdx % PAGE_COUNT) + PAGE_COUNT) % PAGE_COUNT;
      this.toastUntil = 0;
      this.toastText = '';
      this._emitState();
    }

    changePage(dir) {
      if (this.sysState !== SYS_IDLE) {
        this.finishMeasurement(true);
      }
      this.setPage(this.currentPage + dir);
      this.sndPlay(dir >= 0 ? 'CLICK' : 'BACK');
    }

    pressButton(btnId) {
      if (this.isBooting) return;
      if (btnId === 'next' || btnId === 'btn2') {
        this.changePage(1);
      } else if (btnId === 'back' || btnId === 'btn3') {
        if (this.sysState !== SYS_IDLE) {
          this.finishMeasurement(true);
        } else if (this.currentPage === PAGE_SYS) {
          this.soundMuted = !this.soundMuted;
          this.sndPlay(this.soundMuted ? 'MUTE' : 'UNMUTE');
          this.showToast(this.soundMuted ? 'SOUND MUTED' : 'SOUND ON', 1200);
          this._emitState();
        } else {
          this.changePage(-1);
        }
      } else if (btnId === 'start' || btnId === 'btn1') {
        if (this.sysState !== SYS_IDLE) {
          this.finishMeasurement(true);
        } else if (this.currentPage === PAGE_HOME) {
          this.setPage(PAGE_SPO2);
          this.startMode(MEASURE_SPO2, 30000);
        } else if (this.currentPage === PAGE_SPO2) {
          this.startMode(MEASURE_SPO2, 30000);
        } else if (this.currentPage === PAGE_ECG) {
          this.startMode(MEASURE_ECG, 30000);
        } else if (this.currentPage === PAGE_TEMP) {
          this.startMode(MEASURE_TEMP, 5000);
        } else if (this.currentPage === PAGE_SYS) {
          this.showToast('SYS CHECK OK', 1200);
          this.sndPlay('CLICK');
        }
      } else if (btnId === 'dual' || btnId === 'btn4') {
        if (this.sysState === MEASURE_DUAL) {
          this.finishMeasurement(true);
        } else {
          this.setPage(PAGE_ECG);
          this.startMode(MEASURE_DUAL, 30000);
        }
      }
    }

    startMode(mode, durationMs = 30000) {
      if (this.isBooting) this.isBooting = false;
      // Mandate from HARDWARE.md §13.2: refuse ECG / Dual if USB charger is plugged in
      if (this.chargerConnected && (mode === MEASURE_ECG || mode === MEASURE_DUAL)) {
        this.showToast('UNPLUG USB FOR ECG!', 2200);
        this.sndPlay('DENIED');
        this._emitState();
        return false;
      }
      if (mode === MEASURE_TEMP && !this.mlxFound) {
        this.setPage(PAGE_TEMP);
        this.showToast('NO MLX SENSOR', 2000);
        this.sndPlay('DENIED');
        this._emitState();
        return false;
      }
      const now = this._now();
      this.sysState = mode;
      this.measurementStartTime = now;
      this.measurementDuration = durationMs;
      if (mode === MEASURE_SPO2) this.setPage(PAGE_SPO2);
      else if (mode === MEASURE_ECG || mode === MEASURE_DUAL) this.setPage(PAGE_ECG);
      else if (mode === MEASURE_TEMP) this.setPage(PAGE_TEMP);

      if (mode === MEASURE_ECG || mode === MEASURE_DUAL) {
        this.resetEcgHistory();
        if (mode === MEASURE_DUAL) this.resetPpgDsp();
        this.currentEcgSqi = this.leadOff ? 0 : 92;
      } else if (mode === MEASURE_SPO2) {
        this.resetPpgDsp();
      }
      if (mode !== SYS_IDLE) {
        this.measurementStartAnimTime = now;
        this.animBurstUntil = now + ANIM_STING_MS + 60;
        this.sndPlay('START');
      }
      this._emitState();
      return true;
    }

    finishMeasurement(manualStop = false) {
      const now = this._now();
      if (this.sysState === SYS_IDLE) return;
      let hasReading = true;
      if (this.sysState === MEASURE_TEMP && !this.mlxFound) hasReading = false;
      if (this.sysState === MEASURE_SPO2 && (!this.fingerPresent || !this.maxFound || this.currentSpo2 === 0)) {
        hasReading = false;
      }
      if (hasReading && !manualStop) {
        this.measurementCompleteAnimTime = now;
        this.measurementCompletePage = this.currentPage;
        this.sndPlay('COMPLETE');
        this.animBurstUntil = now + ANIM_COMPLETE_MS + 60;
      } else {
        this.measurementCompletePage = PAGE_HOME;
        this.showToast(manualStop ? 'STOPPED' : 'NO READING', 1300);
        this.sndPlay(manualStop ? 'STOP' : 'DENIED');
      }
      this.sysState = SYS_IDLE;
      this.measurementDuration = 0;
      this._emitState();
    }

    setChargerConnected(plugged) {
      this.chargerConnected = !!plugged;
      if (this.chargerConnected && (this.sysState === MEASURE_ECG || this.sysState === MEASURE_DUAL)) {
        this.sysState = SYS_IDLE;
        this.measurementDuration = 0;
        this.showToast('UNPLUG CHARGER ECG', 2200);
        this.sndPlay('DENIED');
      } else if (this.chargerConnected) {
        this.showToast('USB CHRG INTERLOCK', 1500);
      }
      this._emitState();
    }

    setBleStatus(connected, mirrorLive = false) {
      const was = this.deviceConnected;
      this.deviceConnected = !!connected;
      this.liveBleMirror = !!mirrorLive && !!connected;
      if (was !== this.deviceConnected) {
        this.bleStateChangeAnimTime = this._now();
        this.bleStateChangeWasConnect = this.deviceConnected;
      }
      this._emitState();
    }

    pushExternalEcgSamples(int16List) {
      if (!int16List || !int16List.length) return;
      for (let i = 0; i < int16List.length; i++) {
        const val = int16List[i];
        this.ecgPeakAccum = (Math.abs(val) > Math.abs(this.ecgPeakAccum)) ? val : this.ecgPeakAccum;
        this.ecgDecimator++;
        if (this.ecgDecimator >= 4) {
          this.ecgHistory[this.ecgHead] = this.ecgPeakAccum;
          this.ecgHead = (this.ecgHead + 1) & 127;
          this.ecgDecimator = 0;
          this.ecgPeakAccum = 0;
        }
      }
    }

    ingestExternalTelemetry(pkt) {
      if (!pkt) return;
      if (pkt.hr > 0) this.currentHr = pkt.hr;
      if (pkt.spo2 > 0) this.currentSpo2 = pkt.spo2;
      if (pkt.tempC > 0) this.bodyTemp = pkt.tempC;
      if (pkt.rrMs > 0) this.lastRrMs = pkt.rrMs;
      if (pkt.pttMs > 0) this.lastPttMs = pkt.pttMs;
      if (pkt.quality >= 0) this.currentEcgSqi = pkt.quality;
      if (pkt.battery >= 0) this.batteryPercent = pkt.battery;
      this.fingerPresent = !pkt.fingerOff;
      this.leadOff = !!pkt.leadOff;
      this.bleFrames++;

      // Mirror mode on 3D OLED automatically if remote mode active
      if (pkt.mode !== undefined && pkt.mode !== this.sysState) {
        this.sysState = pkt.mode;
        if (pkt.mode === MEASURE_SPO2) this.currentPage = PAGE_SPO2;
        else if (pkt.mode === MEASURE_ECG || pkt.mode === MEASURE_DUAL) this.currentPage = PAGE_ECG;
        else if (pkt.mode === MEASURE_TEMP) this.currentPage = PAGE_TEMP;
      }
    }

    ingestExternalStatus(st) {
      if (!st) return;
      this.mlxFound = !!st.mlxFound;
      this.maxFound = !!st.maxFound;
      this.bmeFound = !!st.bmeFound;
      this.mpuFound = !!st.mpuFound;
      this.chargerConnected = !!st.chargerPlugged;
      this.dualConcordance = st.dualConcordance ?? 0;
      if (st.ppgSqi >= 0) this.currentPpgSqi = st.ppgSqi;
      if (st.ecgHr > 0) this.ecgHr = st.ecgHr;
      if (st.spo2Hr > 0) this.spo2Hr = st.spo2Hr;
      this._emitState();
    }

    resetEcgHistory() {
      this.ecgHistory.fill(0);
      this.ecgHead = 0;
      this.ecgDecimator = 0;
      this.ecgPeakAccum = 0;
    }

    resetPpgDsp() {
      this.ppgSamples = 0;
      this.ppgAlgoCount = 0;
      this.spo2Locked = false;
      this.stableRun = 0;
      this.currentPpgSqi = 0;
    }

    _emitState() {
      if (this.onStateChange) this.onStateChange(this.getSnapshot());
    }

    getSnapshot() {
      return {
        page: this.currentPage,
        sysState: this.sysState,
        stateName: STATE_NAMES[this.sysState] || 'IDLE',
        hr: this.currentHr,
        ecgHr: this.ecgHr,
        spo2Hr: this.spo2Hr,
        spo2: this.currentSpo2,
        tempC: this.mlxFound ? this.bodyTemp : 0,
        rrMs: this.lastRrMs,
        pttMs: this.lastPttMs,
        ecgSqi: this.currentEcgSqi,
        ppgSqi: this.currentPpgSqi,
        batteryPercent: this.batteryPercent,
        mlxFound: this.mlxFound,
        maxFound: this.maxFound,
        bmeFound: this.bmeFound,
        mpuFound: this.mpuFound,
        fingerPresent: this.fingerPresent,
        leadOff: this.leadOff,
        chargerConnected: this.chargerConnected,
        deviceConnected: this.deviceConnected,
        liveBleMirror: this.liveBleMirror,
        ecgProfile: this.ecgProfile,
        soundMuted: this.soundMuted,
      };
    }

    /* ── 250 Hz Physiology Engine ────────────────────────────────────────── */
    _sampleEcgWaveform(p, totalSec, beatIdx) {
      let val = 0;
      if (this.ecgProfile === 'pvc' && (beatIdx % 4 === 3)) {
        const d = p - 0.36;
        val -= 1050 * Math.exp(-0.5 * (d / 0.032) ** 2);
        val += 360 * Math.exp(-0.5 * ((p - 0.56) / 0.055) ** 2);
      } else {
        if (this.ecgProfile !== 'afib') {
          val += 110 * Math.exp(-0.5 * ((p - 0.16) / 0.022) ** 2);
        } else {
          val += 42 * Math.sin(2 * Math.PI * 6.5 * totalSec) + 28 * Math.sin(2 * Math.PI * 8.2 * totalSec);
        }
        val -= 85 * Math.exp(-0.5 * ((p - 0.258) / 0.008) ** 2);
        val += 920 * Math.exp(-0.5 * ((p - 0.285) / 0.010) ** 2);
        val -= 210 * Math.exp(-0.5 * ((p - 0.315) / 0.009) ** 2);
        val += 230 * Math.exp(-0.5 * ((p - 0.50) / 0.045) ** 2);
      }
      if (this.ecgProfile === 'mains50') val += 240 * Math.sin(2 * Math.PI * 50 * totalSec);
      if (this.ecgProfile === 'wander') val += 320 * Math.sin(2 * Math.PI * 0.38 * totalSec);
      val += (Math.random() - 0.5) * 18;
      return Math.round(val);
    }

    _samplePpgWaveform(phase01) {
      const t = ((phase01 % 1) + 1) % 1;
      if (!this.fingerPresent || !this.maxFound) return 0;
      const amp = this.lowPerfusion ? 0.32 : 1.0;
      if (t < 0.18) return Math.sin((t / 0.18) * (Math.PI / 2)) * amp;
      if (t < 0.34) return (1.0 - (t - 0.18) * 1.45) * amp;
      if (t < 0.44) return (0.76 + 0.14 * Math.sin(((t - 0.34) / 0.10) * Math.PI)) * amp;
      return (0.76 * Math.exp(-(t - 0.44) * 3.8)) * amp;
    }

    step(dtMs) {
      const now = this._now();
      if (this.isBooting || this.liveBleMirror) {
        this.render(now);
        return;
      }

      if (this.sysState !== SYS_IDLE && this.measurementDuration > 0) {
        if (now - this.measurementStartTime >= this.measurementDuration) {
          this.finishMeasurement(false);
          this.render(now);
          return;
        }
      }

      this.simSampleAccMs += dtMs;
      const batch = [];
      let rPeakFired = false;

      while (this.simSampleAccMs >= 4.0) {
        this.simSampleAccMs -= 4.0;
        this.simTotalSec += 0.004;
        this.beatPhaseSec += 0.004;

        let p = this.beatPhaseSec / this.currentBeatPeriodSec;
        if (p >= 1.0) {
          this.beatPhaseSec -= this.currentBeatPeriodSec;
          this.beatCounter++;
          let hr = this.targetHr;
          if (this.ecgProfile === 'afib') hr = this.targetHr + (Math.random() - 0.45) * 28;
          else hr = this.targetHr + Math.sin(this.simTotalSec * 0.4) * 2.5 + (Math.random() - 0.5) * 2.0;
          hr = Math.max(42, Math.min(185, hr));
          this.currentBeatPeriodSec = 60.0 / hr;
          p = this.beatPhaseSec / this.currentBeatPeriodSec;

          if ((this.sysState === MEASURE_ECG || this.sysState === MEASURE_DUAL) && !this.leadOff && !this.chargerConnected) {
            this.lastRrMs = Math.round(this.currentBeatPeriodSec * 1000);
            this.ecgHr = Math.round(60000 / Math.max(300, this.lastRrMs));
            this.currentHr = this.ecgHr;
            this.showHeartIcon = true;
            this.heartIconUntil = now + 220;
            rPeakFired = true;
          }
        }

        const ecgActive = (this.sysState === MEASURE_ECG || this.sysState === MEASURE_DUAL) && !this.chargerConnected;
        const sample = (ecgActive && !this.leadOff)
          ? this._sampleEcgWaveform(p, this.simTotalSec, this.beatCounter)
          : Math.round((Math.random() - 0.5) * 8);

        if (ecgActive) {
          if (!this.leadOff) {
            this.ecgPeakAccum = (Math.abs(sample) > Math.abs(this.ecgPeakAccum)) ? sample : this.ecgPeakAccum;
            this.ecgDecimator++;
            if (this.ecgDecimator >= 4) {
              this.ecgHistory[this.ecgHead] = this.ecgPeakAccum;
              this.ecgHead = (this.ecgHead + 1) & 127;
              this.ecgDecimator = 0;
              this.ecgPeakAccum = 0;
            }
          }
          batch.push(sample);
        }
        this.ppgPhase = p;
        this.ppgSampleVal = this._samplePpgWaveform(p);
      }

      // PPG DSP tick
      const ppgActive = this.sysState === MEASURE_SPO2 || this.sysState === MEASURE_DUAL;
      if (ppgActive && this.maxFound && this.fingerPresent) {
        if (now - this.lastPpgTick >= 40) {
          this.lastPpgTick = now;
          if (this.ppgSamples < 100) this.ppgSamples += 2;
        }
        if (this.ppgSamples >= 100 && now - this.lastPpgWindow >= 800) {
          this.lastPpgWindow = now;
          this.ppgAlgoCount++;
          this.spo2Hr = Math.round(this.targetHr + (Math.random() - 0.5) * 2);
          this.currentSpo2 = this.lowPerfusion ? Math.max(85, this.targetSpo2 - 3) : this.targetSpo2;
          this.currentPpgSqi = this.lowPerfusion ? 42 : 91;
          if (this.sysState === MEASURE_SPO2 || this.currentHr === 0) this.currentHr = this.spo2Hr;
          this.showHeartIcon = true;
          this.heartIconUntil = now + 220;
          if (this.ppgAlgoCount >= 4 && !this.lowPerfusion) {
            this.stableRun++;
            if (this.stableRun >= 2) this.spo2Locked = true;
          } else {
            this.stableRun = 0;
          }
        }
      }

      // SQI & dual concordance (matches dsp_pure.h DualRateConcordance 0..4)
      this.currentEcgSqi = (this.sysState === MEASURE_ECG || this.sysState === MEASURE_DUAL)
        ? (this.leadOff || this.chargerConnected ? 0 : (this.ecgProfile === 'mains50' ? 48 : 94))
        : 0;
      if (this.sysState === MEASURE_DUAL && this.ecgHr > 0 && this.spo2Hr > 0) {
        if (this.currentEcgSqi > 0 && this.currentEcgSqi < 55) {
          this.dualConcordance = 2; // DUAL_ELECTRICAL_NOISE
        } else if (this.currentPpgSqi > 0 && this.currentPpgSqi < 50) {
          this.dualConcordance = 3; // DUAL_OPTICAL_NOISE
        } else {
          this.dualConcordance = Math.abs(this.ecgHr - this.spo2Hr) <= 10 ? 1 : 4;
        }
      } else {
        this.dualConcordance = 0; // DUAL_INSUFFICIENT_DATA
      }

      if (this.heartIconUntil && now > this.heartIconUntil) {
        this.showHeartIcon = false;
      }

      if (batch.length && this.onSampleBatch) {
        this.onSampleBatch({
          ecgSamples: batch,
          ppgValue: this.ppgSampleVal,
          rPeakFired,
          rrMs: this.lastRrMs,
          isDemo: true,
        });
      }

      // 4 Hz Telemetry emit (mirrors ESP32 20-byte notify packet)
      if (now - this.lastTelemetryTx >= 250) {
        this.lastTelemetryTx = now;
        this.bleFrames++;
        if (this.onTelemetry) {
          this.onTelemetry({
            isDemo: true,
            mode: this.sysState,
            modeName: STATE_NAMES[this.sysState] || 'IDLE',
            hr: this.currentHr,
            ecgHr: this.ecgHr,
            spo2Hr: this.spo2Hr,
            spo2: (this.sysState === MEASURE_SPO2 || this.sysState === MEASURE_DUAL)
              ? this.currentSpo2
              : (this.spo2Locked ? this.currentSpo2 : 0),
            tempC: !this.mlxFound
              ? 0
              : (this.sysState === MEASURE_TEMP
                ? Number((this.bodyTemp + (Math.random() - 0.5) * 0.1).toFixed(2))
                : this.bodyTemp),
            rrMs: this.lastRrMs,
            pttMs: (this.sysState === MEASURE_DUAL && !this.leadOff && this.fingerPresent && !this.chargerConnected) ? 215 : 0,
            quality: this.sysState === MEASURE_SPO2 ? this.currentPpgSqi : this.currentEcgSqi,
            fingerOff: !this.fingerPresent,
            leadOff: this.leadOff,
            chargerPlugged: this.chargerConnected,
            battery: this.batteryPercent,
            dualConcordance: this.dualConcordance,
            ppgValue: this.ppgSampleVal,
          });
        }
      }

      this.render(now);
    }

    render(now = this._now()) {
      const interval = (this.sysState === MEASURE_ECG || this.sysState === MEASURE_DUAL || this.isBooting || now < this.animBurstUntil) ? 48 : 120;
      if (now - this.lastDisplayFlush < interval) return;
      this.lastDisplayFlush = now;

      this.clearDisplay();
      if (this.isBooting) {
        this._renderBoot(now);
        this.flushDisplay();
        return;
      }
      this.displayInverted = false;
      if (this.currentPage === PAGE_HOME) this._drawPageHome(now);
      else if (this.currentPage === PAGE_SPO2) this._drawPageSpO2(now);
      else if (this.currentPage === PAGE_ECG) this._drawPageECG(now);
      else if (this.currentPage === PAGE_TEMP) this._drawPageTemp(now);
      else this._drawPageSys();

      this._drawPageDots();
      this._drawLowBatteryOverlay(now);
      this._drawBleOverlay(now);
      this._drawToastOverlay(now);
      this.flushDisplay();
    }

    _drawBootCheck(x, y) {
      this.drawLine(x, y + 3, x + 2, y + 5, 1);
      this.drawLine(x + 2, y + 5, x + 6, y - 1, 1);
    }

    _renderBoot(ms) {
      const elapsed = (ms - this.bootStartTime) / (this.bootScale || 1.0);
      this.displayInverted = false;
      if (elapsed < 1100) {
        const f = Math.min(7, Math.max(1, Math.floor((elapsed / 550) * 7) + 1));
        const revealX = 16 + Math.floor(easeOutCubic(f / 7) * 112);
        this.printText('SWASTHYA', 16, 8, 2);
        this.printText('SETU AI', 22, 26, 2);
        this.fillRect(revealX, 6, 128 - revealX, 36, 0);
        if (!this.bootSongTriggered) {
          this.bootSongTriggered = true;
          this.sndPlay('STARTUP_SONG');
        }
        if (elapsed >= 550 && elapsed < 1030) {
          const cycle = 160;
          const idx = Math.floor((elapsed - 550) / cycle);
          const local = (elapsed - 550) % cycle;
          if ((idx < 2 && local < 95) || idx >= 2) this.drawBitmap(56, 45, BMP_HEART_16, 16, 16, 1);
        } else if (elapsed >= 1030) {
          this.drawBitmap(56, 45, BMP_HEART_16, 16, 16, 1);
          if (elapsed < 1070) this.displayInverted = true;
        }
      } else if (elapsed < 2050) {
        const t = Math.min(1, (elapsed - 1100) / 600);
        const cx = 64, cy = 30, arm = 4, armLen = Math.floor(easeOutCubic(t) * 18);
        this.fillRect(cx - arm, cy - arm, arm * 2, arm * 2, 1);
        if (armLen > 0) {
          this.drawRect(cx - arm, cy - arm - armLen, arm * 2, armLen, 1);
          this.drawRect(cx + arm, cy - arm, armLen, arm * 2, 1);
          this.drawRect(cx - arm, cy + arm, arm * 2, armLen, 1);
          this.drawRect(cx - arm - armLen, cy - arm, armLen, arm * 2, 1);
        }
        if (t >= 0.95) this.printText('SWASTHYASETU AI', 19, 55, 1);
      } else if (elapsed < 2900) {
        const t = Math.min(1, (elapsed - 2050) / 480);
        const offset = 64 - Math.floor(easeOutCubic(t) * 64);
        this.drawRect(4 + offset, 6, 120, 52, 1);
        if (t > 0.35) {
          const tf = Math.floor(offset / 2);
          this.printText('Record vitals.', 14 + tf, 14, 1);
          this.printText('Get triage.', 14 + tf, 26, 1);
          this.printText('No internet needed.', 14 + tf, 38, 1);
        }
      } else if (elapsed < 4050) {
        const d = elapsed - 2900;
        this.drawRect(0, 0, 128, 64, 1);
        this.printText('AI HARDWARE DIAG', 10, 6, 1);
        this.drawFastHLine(8, 16, 112, 1);
        if (d > 80) {
          this.printText(this.mlxFound ? 'MLX90614 TEMP' : '[WARN] MLX MISSING', 10, 22, 1);
          if (this.mlxFound) this._drawBootCheck(106, 22);
        }
        if (d > 220) {
          this.printText(this.maxFound ? 'MAX30102 PPG' : '[WARN] MAX MISSING', 10, 33, 1);
          if (this.maxFound) this._drawBootCheck(106, 33);
        }
        if (d > 360) {
          this.printText('AD8232 ECG', 10, 44, 1);
          this._drawBootCheck(106, 44);
        }
        const steps = Math.min(6, Math.max(0, Math.floor((d - 420) / 100)));
        this.drawRect(10, 55, 108, 4, 1);
        if (steps > 0) this.fillRect(11, 56, Math.min(106, steps * 18), 2, 1);
      } else {
        this.isBooting = false;
        this.bootScale = 1.0;
        if (this.onBootComplete) this.onBootComplete();
      }
    }

    _drawStartSting(ms, label) {
      const t = Math.min(1, Math.max(0, (ms - this.measurementStartAnimTime) / ANIM_STING_MS));
      const r = 4 + Math.floor(easeOutCubic(t) * 14);
      this.drawCircle(64, 32, r, 1);
      if (r > 4) this.drawCircle(64, 32, r - 4, 1);
      const { w: bw } = this.getTextBounds(label, 1);
      this.fillRect(64 - Math.floor(bw / 2) - 2, 28, bw + 4, 10, 0);
      this.printText(label, 64 - Math.floor(bw / 2), 29, 1);
    }

    _drawProgressBar(y, elapsed, total) {
      this.drawRect(14, y, 100, 6, 1);
      if (total === 0) {
        const scanPos = Math.floor((elapsed / 25) % 88);
        this.fillRect(16 + scanPos, y + 1, 10, 4, 1);
        return;
      }
      const fill = Math.max(0, Math.min(96, Math.floor((elapsed * 96) / total)));
      this.fillRect(16, y + 1, fill, 4, 1);
    }

    _drawPageHome(ms) {
      this.printText('SWASTHYASETU AI', 2, 1, 1);
      this.drawFastHLine(0, 10, 128, 1);
      const pulse = Math.floor(ms / 400) % 2 === 0;
      if (pulse) this.fillCircle(64, 27, 6, 1);
      else this.drawCircle(64, 27, 6, 1);
      const radarR = 9 + Math.floor(breathe01(ms, 3000) * 3);
      this.drawCircle(64, 27, radarR, 1);
      const angle = (ms / 12) % 360;
      const dotX = Math.floor(64 + 12 * Math.cos(angle * Math.PI / 180));
      const dotY = Math.floor(27 + 12 * Math.sin(angle * Math.PI / 180));
      this.fillRect(dotX - 1, dotY - 1, 3, 3, 1);

      this.printText(`${this.batteryPercent}%`, 2, 15, 1);
      this.drawRect(2, 25, 16, 8, 1);
      this.fillRect(18, 27, 2, 4, 1);
      this.fillRect(3, 26, Math.max(1, Math.min(14, Math.floor((this.batteryPercent * 14) / 100))), 6, 1);

      this.printText('BLE', 95, 14, 1);
      if (this.deviceConnected) {
        this.fillCircle(104, 33, 2, 1);
        const wave = Math.floor(ms / 300) % 3;
        if (wave >= 1) this.drawCircle(104, 33, 5, 1);
        if (wave >= 2) this.drawCircle(104, 33, 7, 1);
      } else {
        this.drawCircle(104, 33, 3, 1);
      }
      this.drawFastHLine(0, 42, 128, 1);
      this.printText(this.deviceConnected ? 'READY  [LINK OK]' : 'SEARCHING PHONE...', 4, 45, 1);
    }

    _drawPageSpO2(ms) {
      this.printText('PULSE OXIMETER', 0, 1, 1);
      this.drawFastHLine(0, 10, 128, 1);
      if (this.sysState === MEASURE_SPO2) {
        if (ms - this.measurementStartAnimTime < ANIM_STING_MS) {
          this._drawStartSting(ms, 'SpO2');
          return;
        }
        if (!this.fingerPresent) {
          this.printText('PLACE FINGER...', 0, 18, 1);
          this.printText('Rest gently on glass', 0, 30, 1);
        } else if (!this.maxFound) {
          this.printText('MAX30102 ABSENT', 0, 18, 1);
        } else if (this.ppgSamples < 100) {
          this.printText('CALIBRATING...', 0, 18, 1);
          this.printText(`Acquiring: ${this.ppgSamples}%`, 0, 30, 1);
        } else if (this.ppgAlgoCount <= 3) {
          this.printText('SETTLING...', 0, 18, 1);
          this.printText('Hold finger still', 0, 30, 1);
        } else {
          this.printText(`HR:   ${this.currentHr} BPM`, 0, 14, 1);
          this.printText(`SpO2: ${this.currentSpo2} %`, 0, 24, 1);
          if (this.lowPerfusion) this.printText('Low signal - relax', 0, 34, 1);
          else if (this.spo2Locked) this.printText('[ LOCKED ]', 0, 34, 1);
          else this.printText('Stabilizing...', 0, 34, 1);
          if (this.showHeartIcon) this.drawBitmap(104, 15, BMP_HEART_16, 16, 16, 1);
        }
        this._drawProgressBar(57, ms - this.measurementStartTime, this.measurementDuration);
      } else {
        this.printText(`Last: ${this.currentSpo2 || '--'}% | ${this.currentHr || '--'}bpm`, 0, 16, 1);
        this.printText('TOUCH1: Start 30s', 0, 30, 1);
        this.printText('TOUCH2: Next Page', 0, 42, 1);
      }
    }

    _drawPageECG(ms) {
      if (this.sysState === MEASURE_ECG || this.sysState === MEASURE_DUAL) {
        if (ms - this.measurementStartAnimTime < ANIM_STING_MS) {
          this.printText(this.sysState === MEASURE_DUAL ? 'DUAL MONITOR' : 'ECG MONITOR', 0, 1, 1);
          this.drawFastHLine(0, 10, 128, 1);
          this._drawStartSting(ms, this.sysState === MEASURE_DUAL ? 'DUAL' : 'ECG');
          return;
        }
        if (this.chargerConnected) {
          this.printText('SAFETY INTERLOCK', 0, 1, 1);
          this.drawFastHLine(0, 10, 128, 1);
          this.printText('UNPLUG USB CHARGER', 6, 24, 1);
          this.printText('TO MEASURE ECG', 18, 36, 1);
          return;
        }
        if (this.leadOff) {
          this.printText('ECG LEADS OFF', 0, 1, 1);
          this.drawFastHLine(0, 10, 128, 1);
          this.printText('REATTACH ELECTRODE', 10, 30, 1);
          this._drawProgressBar(57, ms - this.measurementStartTime, this.measurementDuration);
          return;
        }
        const hdrLeft = this.sysState === MEASURE_DUAL
          ? `${this.currentHr || '--'}B ${this.currentSpo2 || '--'}%`
          : `${this.currentHr || '--'} BPM`;
        this.printText(hdrLeft, 0, 1, 1);
        if (this.showHeartIcon) this.fillCircle(108, 4, 2, 1);
        this.drawFastHLine(0, 10, 128, 1);

        const buf = new Int16Array(128);
        for (let i = 0; i < 128; i++) buf[i] = this.ecgHistory[(this.ecgHead + i) & 127];
        let lo = buf[0], hi = buf[0];
        for (let i = 1; i < 128; i++) {
          if (buf[i] < lo) lo = buf[i];
          if (buf[i] > hi) hi = buf[i];
        }
        let span = hi - lo;
        if (span < 200) {
          const mid = Math.floor((lo + hi) / 2);
          lo = mid - 100; hi = mid + 100; span = 200;
        }
        const Y_TOP = 12, Y_BOTTOM = 53, Y_PAD = 2;
        const USABLE_H = (Y_BOTTOM - Y_PAD) - (Y_TOP + Y_PAD);
        const mapY = (v) => Math.max(Y_TOP, Math.min(Y_BOTTOM, (Y_BOTTOM - Y_PAD) - Math.floor(((v - lo) * USABLE_H) / span)));
        const yZero = Math.max(Y_TOP, Math.min(Y_BOTTOM, (Y_BOTTOM - Y_PAD) - Math.floor(((0 - lo) * USABLE_H) / span)));
        for (let x = 0; x < 128; x += 4) this.drawPixel(x, yZero, 1);
        let prevY = mapY(buf[0]);
        for (let x = 1; x < 128; x++) {
          const y = mapY(buf[x]);
          this.drawLine(x - 1, prevY, x, y, 1);
          prevY = y;
        }
        this._drawProgressBar(57, ms - this.measurementStartTime, this.measurementDuration);
      } else {
        this.printText('ECG MONITOR', 0, 1, 1);
        this.drawFastHLine(0, 10, 128, 1);
        this.printText('TOUCH1: Start 30s ECG', 0, 20, 1);
        this.printText('TOUCH4: ECG+SpO2 Dual', 0, 34, 1);
      }
    }

    _drawPageTemp(ms) {
      this.printText('BODY TEMPERATURE', 0, 1, 1);
      this.drawFastHLine(0, 10, 128, 1);
      if (this.sysState === MEASURE_TEMP) {
        if (ms - this.measurementStartAnimTime < ANIM_STING_MS) {
          this._drawStartSting(ms, 'TEMP');
          return;
        }
        this.drawRect(58, 13, 8, 28, 1);
        this.drawCircle(62, 45, 5, 1);
        const elapsed = ms - this.measurementStartTime;
        const dur = this.measurementDuration > 0 ? this.measurementDuration : 5000;
        const fillH = Math.min(26, Math.floor((elapsed * 26) / dur));
        this.fillCircle(62, 45, 3, 1);
        this.fillRect(60, 40 - fillH, 4, fillH, 1);
        this._drawProgressBar(57, elapsed, this.measurementDuration);
      } else if (!this.mlxFound) {
        this.printText('Temp: --.- C', 0, 18, 1);
        this.printText('MLX90614 NOT FITTED', 0, 30, 1);
        this.printText('Optional IR slot', 0, 42, 1);
      } else {
        this.printText(`${this.bodyTemp.toFixed(1)}C`, 20, 18, 2);
        this.printText('TOUCH1: Measure Temp', 0, 42, 1);
      }
    }

    _drawPageSys() {
      this.printText('SYSTEM STATUS', 0, 1, 1);
      this.printText(this.soundMuted ? 'SND-' : 'SND+', 84, 1, 1);
      this.drawFastHLine(0, 10, 128, 1);
      const v = voltageFromBatteryPercent(this.batteryPercent);
      this.printText(`Bat:${this.batteryPercent}% (${v.toFixed(2)}V)`, 0, 13, 1);
      this.printText(`SQI E:${this.currentEcgSqi} P:${this.currentPpgSqi}`, 0, 21, 1);
      this.printText(`MLX:${this.mlxFound ? '+' : '-'} MAX:${this.maxFound ? '+' : '-'} USB:${this.chargerConnected ? '!' : '0'}`, 0, 29, 1);
      this.printText(`ENV:${this.bmeFound ? '+' : '-'} IMU:${this.mpuFound ? '+' : '-'}`, 0, 37, 1);
      this.printText(`BLE:${this.deviceConnected ? 'LINKED' : 'ADV'} Tx:${this.bleFrames}`, 0, 45, 1);
    }

    _drawPageDots() {
      if (this.sysState !== SYS_IDLE) return;
      for (let i = 0; i < PAGE_COUNT; i++) {
        const x = 40 + i * 12;
        if (i === this.currentPage) this.fillRect(x - 3, 58, 7, 3, 1);
        else this.fillRect(x - 1, 59, 3, 2, 1);
      }
    }

    _drawLowBatteryOverlay(ms) {
      if (this.batteryPercent >= LOW_BATTERY_PCT || breathe01(ms, 1000) < 0.5) return;
      this.drawRect(112, 1, 14, 7, 1);
      this.fillRect(126, 3, 2, 3, 1);
      this.fillRect(113, 2, 3, 5, 1);
    }

    _drawBleOverlay(ms) {
      if (ms - this.bleStateChangeAnimTime >= ANIM_BLE_MS) return;
      const msg = this.bleStateChangeWasConnect ? 'BLE LINKED' : 'BLE LOST';
      this.fillRect(0, 54, 128, 10, 0);
      const { w: bw } = this.getTextBounds(msg, 1);
      const x = 64 - Math.floor(bw / 2);
      this.drawRect(x - 4, 54, bw + 8, 10, 1);
      this.printText(msg, x, 55, 1);
    }

    _drawToastOverlay(ms) {
      if (ms >= this.toastUntil || !this.toastText) return;
      this.fillRect(0, 54, 128, 10, 0);
      const { w: bw } = this.getTextBounds(this.toastText, 1);
      const x = 64 - Math.floor(bw / 2);
      this.drawRect(x - 4, 54, bw + 8, 10, 1);
      this.printText(this.toastText, x, 55, 1);
    }

    startLoop() {
      if (this._rafId || typeof requestAnimationFrame === 'undefined') return;
      this._lastStepMs = this._now();
      const tick = () => {
        const now = this._now();
        const dt = Math.min(50, Math.max(1, now - this._lastStepMs));
        this._lastStepMs = now;
        this.step(dt);
        this._rafId = requestAnimationFrame(tick);
      };
      this._rafId = requestAnimationFrame(tick);
    }

    stopLoop() {
      if (this._rafId && typeof cancelAnimationFrame !== 'undefined') {
        cancelAnimationFrame(this._rafId);
        this._rafId = null;
      }
    }
  }

  global.SSAIOledTwin = {
    OledTwinEngine,
    GLCD_FONT,
    PAGE_HOME, PAGE_SPO2, PAGE_ECG, PAGE_TEMP, PAGE_SYS,
    SYS_IDLE, MEASURE_SPO2, MEASURE_ECG, MEASURE_TEMP, MEASURE_DUAL,
  };
})(typeof window !== 'undefined' ? window : globalThis);
