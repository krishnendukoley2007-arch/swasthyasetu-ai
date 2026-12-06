/* ═══════════════════════════════════════════════════════════════════════════
   SwasthyaSetu AI — Unified ESP32 Web Bluetooth Client (ble-client.js)
   1:1 match with lib/core/services/ble_protocol.dart & SSAI_SENSE_final.ino v1:
   - Service:   6e400001-b5a3-f393-e0a9-e50e24dcca9e
   - DevInfo:   6e400002-...
   - Telemetry: 6e400003-... (20B: HR, SpO2, Temp, RR, SQI, Flags, PTT, Sys, Dia, Batt, SysState, Uptime)
   - Waveform:  6e400004-... (4B hdr + 16B int16 LE = 8 samples @ 250 Hz)
   - Control:   6e400005-... ([opcode, durLo, durHi])
   - Status:    6e400006-... (16B: envTemp, press, hum, baroDelta, sensorMask, dualConcordance, ppgSqi, ecgHr, spo2Hr)
   Strict one-way provenance: live BLE packets carry isDemo = false.
   ═══════════════════════════════════════════════════════════════════════════ */
(function (global) {
  'use strict';

  const SERVICE_UUID   = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
  const CHAR_DEVINFO   = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';
  const CHAR_TELEMETRY = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';
  const CHAR_WAVEFORM  = '6e400004-b5a3-f393-e0a9-e50e24dcca9e';
  const CHAR_CONTROL   = '6e400005-b5a3-f393-e0a9-e50e24dcca9e';
  const CHAR_STATUS    = '6e400006-b5a3-f393-e0a9-e50e24dcca9e';

  const OPCODE = {
    IDLE: 0x00,
    SPO2: 0x01,
    ECG:  0x02,
    TEMP: 0x03,
    DUAL: 0x04,
  };

  function encodeCommand(opcode, durationSec = 30) {
    const dur = Math.max(0, Math.min(65535, durationSec | 0));
    return new Uint8Array([opcode & 0xff, dur & 0xff, (dur >> 8) & 0xff]);
  }

  function decodeTelemetry(dataView) {
    if (!dataView || dataView.byteLength !== 20 || dataView.getUint8(0) !== 0x01) {
      return null;
    }
    const protoVer = dataView.getUint8(1);
    if (protoVer !== 1) return null;
    const flags = dataView.getUint8(9);
    const pttMs = dataView.getUint16(10, true);
    const sys = dataView.getUint8(12);
    const dia = dataView.getUint8(13);
    const sysState = dataView.getUint8(15);

    return {
      isDemo: false,
      protocolVersion: protoVer,
      hr: dataView.getUint8(2),
      spo2: dataView.getUint8(3),
      tempC: Number((dataView.getInt16(4, true) / 100.0).toFixed(2)),
      rrMs: dataView.getUint16(6, true),
      quality: dataView.getUint8(8),
      flags,
      rPeak: (flags & 0x01) !== 0,
      fallDetected: (flags & 0x02) !== 0,
      leadOff: (flags & 0x04) !== 0,
      fingerOff: (flags & 0x08) !== 0,
      spo2Locked: (flags & 0x10) !== 0,
      ppgLowSignal: (flags & 0x20) !== 0,
      pttMs,
      estimatedSystolic: sys,
      estimatedDiastolic: dia,
      battery: dataView.getUint8(14),
      mode: sysState,
      uptimeMs: dataView.getUint32(16, true),
    };
  }

  function decodeStatus(dataView) {
    if (!dataView || dataView.byteLength < 16 || dataView.getUint8(0) !== 0x03) {
      return null;
    }
    const protoVer = dataView.getUint8(1);
    if (protoVer !== 1) return null;
    const tempRaw = dataView.getInt16(2, true);
    const pressRaw = dataView.getUint16(4, true);
    const humRaw = dataView.getUint8(6);
    const deltaRaw = dataView.getInt16(7, true);
    const mask = dataView.getUint8(9);
    return {
      isDemo: false,
      protocolVersion: protoVer,
      envTempC: tempRaw === -32768 ? null : tempRaw / 100.0,
      pressureHpa: pressRaw === 0 ? null : pressRaw / 10.0,
      humidityPercent: humRaw > 100 ? null : humRaw,
      baroDelta3hHpa: deltaRaw === -32768 ? null : deltaRaw / 100.0,
      mlxFound: (mask & 0x01) !== 0,
      maxFound: (mask & 0x02) !== 0,
      bmeFound: (mask & 0x04) !== 0,
      mpuFound: (mask & 0x08) !== 0,
      fallLatched: (mask & 0x10) !== 0,
      chargerPlugged: (mask & 0x20) !== 0,
      dualConcordance: dataView.getUint8(10),
      ppgSqi: Math.max(0, Math.min(100, dataView.getUint8(11))),
      ecgHr: dataView.getUint16(12, true),
      spo2Hr: dataView.getUint16(14, true),
    };
  }

  function decodeWaveform(dataView) {
    if (!dataView ||
        dataView.byteLength < 6 ||
        ((dataView.byteLength - 4) % 2) !== 0 ||
        dataView.getUint8(0) !== 0x02) {
      return null;
    }
    const protoVer = dataView.getUint8(1);
    if (protoVer !== 1) return null;
    const samples = [];
    for (let o = 4; o + 2 <= dataView.byteLength; o += 2) {
      samples.push(dataView.getInt16(o, true));
    }
    return {
      isDemo: false,
      protocolVersion: protoVer,
      sequence: dataView.getUint16(2, true),
      count: samples.length,
      samples,
    };
  }

  class SSAIBluetoothClient {
    constructor(handlers = {}) {
      this.handlers = handlers;
      this.device = null;
      this.server = null;
      this.ctrlChar = null;
      this.telemetryChar = null;
      this.waveformChar = null;
      this.statusChar = null;
      this.devInfoChar = null;
      this.firmwareVersion = null;
      this.connected = false;
    }

    static isSupported() {
      return typeof navigator !== 'undefined' && !!navigator.bluetooth;
    }

    async connect() {
      if (!SSAIBluetoothClient.isSupported()) {
        throw new Error('Web Bluetooth requires Chrome or Edge on Android/Desktop over HTTPS or localhost.');
      }
      this._notifyStatus('PAIRING');
      this.device = await navigator.bluetooth.requestDevice({
        filters: [{ namePrefix: 'SSAI-SENSE' }, { services: [SERVICE_UUID] }],
        optionalServices: [SERVICE_UUID],
      });
      this.device.addEventListener('gattserverdisconnected', () => this._handleDisconnect());

      this._notifyStatus('CONNECTING');
      this.server = await this.device.gatt.connect();
      const svc = await this.server.getPrimaryService(SERVICE_UUID);

      this.telemetryChar = await svc.getCharacteristic(CHAR_TELEMETRY);
      this.waveformChar = await svc.getCharacteristic(CHAR_WAVEFORM);
      this.ctrlChar = await svc.getCharacteristic(CHAR_CONTROL);
      try {
        this.statusChar = await svc.getCharacteristic(CHAR_STATUS);
        if (this.statusChar.properties.notify) {
          await this.statusChar.startNotifications();
          this.statusChar.addEventListener('characteristicvaluechanged', (ev) => {
            const st = decodeStatus(ev.target.value);
            if (st && this.handlers.onStatusFrame) this.handlers.onStatusFrame(st);
          });
        }
        if (this.statusChar.properties.read) {
          const initialSt = decodeStatus(await this.statusChar.readValue());
          if (initialSt && this.handlers.onStatusFrame) this.handlers.onStatusFrame(initialSt);
        }
      } catch (_) {
        this.statusChar = null;
      }

      try {
        this.devInfoChar = await svc.getCharacteristic(CHAR_DEVINFO);
        const dv = await this.devInfoChar.readValue();
        this.firmwareVersion = new TextDecoder().decode(dv);
      } catch (_) {
        this.firmwareVersion = 'unknown';
      }

      await this.telemetryChar.startNotifications();
      this.telemetryChar.addEventListener('characteristicvaluechanged', (ev) => {
        const pkt = decodeTelemetry(ev.target.value);
        if (pkt && this.handlers.onTelemetry) this.handlers.onTelemetry(pkt);
      });

      await this.waveformChar.startNotifications();
      this.waveformChar.addEventListener('characteristicvaluechanged', (ev) => {
        const frame = decodeWaveform(ev.target.value);
        if (frame && this.handlers.onWaveform) this.handlers.onWaveform(frame);
      });

      this.connected = true;
      this._notifyStatus('CONNECTED');
      return { name: this.device.name || 'SSAI-SENSE-01', firmwareVersion: this.firmwareVersion };
    }

    async sendCommand(opcode, durationSec = 30) {
      if (!this.ctrlChar || !this.connected) return false;
      const payload = encodeCommand(opcode, durationSec);
      await this.ctrlChar.writeValueWithResponse(payload);
      return true;
    }

    async disconnect() {
      if (this.ctrlChar && this.connected) {
        try { await this.sendCommand(OPCODE.IDLE, 0); } catch (_) {}
      }
      if (this.device && this.device.gatt.connected) {
        this.device.gatt.disconnect();
      } else {
        this._handleDisconnect();
      }
    }

    _handleDisconnect() {
      this.connected = false;
      this.ctrlChar = null;
      this.statusChar = null;
      this._notifyStatus('DISCONNECTED');
      if (this.handlers.onDisconnect) this.handlers.onDisconnect();
    }

    _notifyStatus(state) {
      if (this.handlers.onStatus) this.handlers.onStatus(state, {
        deviceName: this.device?.name || null,
        firmwareVersion: this.firmwareVersion,
      });
    }
  }

  global.SSAIBle = {
    SERVICE_UUID, CHAR_DEVINFO, CHAR_TELEMETRY, CHAR_WAVEFORM, CHAR_CONTROL, CHAR_STATUS,
    OPCODE, encodeCommand, decodeTelemetry, decodeStatus, decodeWaveform, SSAIBluetoothClient,
  };
})(typeof window !== 'undefined' ? window : globalThis);
