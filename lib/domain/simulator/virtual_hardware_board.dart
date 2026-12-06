import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:swasthyasetu_ai/core/services/ble_protocol.dart';
import 'package:swasthyasetu_ai/domain/simulator/clinical_scenario.dart';

/// ECG noise / arrhythmia synthesis profiles mirroring firmware `SimEcgProfile`.
enum VirtualEcgProfile {
  nsr('Normal Sinus'),
  afib('AFib Irregular R-R'),
  pvc('Periodic PVC'),
  mains50('50 Hz Mains Hum'),
  wander('Baseline Wander');

  const VirtualEcgProfile(this.label);
  final String label;
}

/// Immutable snapshot of the simulated SSAI-SENSE-01 board state.
class VirtualHardwareSnapshot {
  final ClinicalScenario scenario;
  final int sysState; // 0=Idle, 1=SpO2, 2=ECG, 3=Temp, 4=Dual
  final VirtualEcgProfile ecgProfile;
  final bool leadOff;
  final bool fingerOff;
  final bool lowPerfusion;
  final bool chargerLocked;
  final bool fallLatched;
  final double? baroDelta3hHpa;
  final double envTempC;
  final double pressureHpa;
  final int humidityPercent;
  final int batteryPercent;
  final int ecgSequence;
  final int telemetryCount;
  final int injectedDropsRemaining;
  final String? lastActionNote;
  final List<int> lastTelemetryBytes;
  final List<int> lastStatusBytes;

  const VirtualHardwareSnapshot({
    required this.scenario,
    this.sysState = 0,
    this.ecgProfile = VirtualEcgProfile.nsr,
    this.leadOff = false,
    this.fingerOff = false,
    this.lowPerfusion = false,
    this.chargerLocked = false,
    this.fallLatched = false,
    this.baroDelta3hHpa,
    this.envTempC = 28.4,
    this.pressureHpa = 1013.2,
    this.humidityPercent = 58,
    this.batteryPercent = 88,
    this.ecgSequence = 0,
    this.telemetryCount = 0,
    this.injectedDropsRemaining = 0,
    this.lastActionNote,
    this.lastTelemetryBytes = const [],
    this.lastStatusBytes = const [],
  });

  String get modeLabel => switch (sysState) {
    1 => 'SpO2',
    2 => 'ECG',
    3 => 'TEMP',
    4 => 'DUAL',
    _ => 'IDLE',
  };

  VirtualHardwareSnapshot copyWith({
    ClinicalScenario? scenario,
    int? sysState,
    VirtualEcgProfile? ecgProfile,
    bool? leadOff,
    bool? fingerOff,
    bool? lowPerfusion,
    bool? chargerLocked,
    bool? fallLatched,
    double? baroDelta3hHpa,
    bool clearBaroDelta = false,
    double? envTempC,
    double? pressureHpa,
    int? humidityPercent,
    int? batteryPercent,
    int? ecgSequence,
    int? telemetryCount,
    int? injectedDropsRemaining,
    String? lastActionNote,
    List<int>? lastTelemetryBytes,
    List<int>? lastStatusBytes,
  }) => VirtualHardwareSnapshot(
    scenario: scenario ?? this.scenario,
    sysState: sysState ?? this.sysState,
    ecgProfile: ecgProfile ?? this.ecgProfile,
    leadOff: leadOff ?? this.leadOff,
    fingerOff: fingerOff ?? this.fingerOff,
    lowPerfusion: lowPerfusion ?? this.lowPerfusion,
    chargerLocked: chargerLocked ?? this.chargerLocked,
    fallLatched: fallLatched ?? this.fallLatched,
    baroDelta3hHpa: clearBaroDelta
        ? null
        : (baroDelta3hHpa ?? this.baroDelta3hHpa),
    envTempC: envTempC ?? this.envTempC,
    pressureHpa: pressureHpa ?? this.pressureHpa,
    humidityPercent: humidityPercent ?? this.humidityPercent,
    batteryPercent: batteryPercent ?? this.batteryPercent,
    ecgSequence: ecgSequence ?? this.ecgSequence,
    telemetryCount: telemetryCount ?? this.telemetryCount,
    injectedDropsRemaining:
        injectedDropsRemaining ?? this.injectedDropsRemaining,
    lastActionNote: lastActionNote ?? this.lastActionNote,
    lastTelemetryBytes: lastTelemetryBytes ?? this.lastTelemetryBytes,
    lastStatusBytes: lastStatusBytes ?? this.lastStatusBytes,
  );
}

/// Pure-Dart wire-faithful emulator for the SwasthyaSetu ESP32 sensor board.
///
/// Generates real 20-byte telemetry frames (`0x01`), 20-byte 250 Hz ECG packets
/// (`0x02` with 16-bit sequence numbers), and 16-byte status packets (`0x03`)
/// matching `SSAI_SENSE_final.ino`, then decodes them via [BleProtocol] with
/// `isDemo: true` locked so simulated vitals never masquerade as clinical data.
class VirtualHardwareBoard {
  VirtualHardwareBoard({ClinicalScenario? initialScenario})
    : _state = VirtualHardwareSnapshot(
        scenario: initialScenario ?? ClinicalScenario.defaultScenario,
        ecgProfile: (initialScenario?.isArrhythmia ?? false)
            ? VirtualEcgProfile.afib
            : VirtualEcgProfile.nsr,
      );

  VirtualHardwareSnapshot _state;
  VirtualHardwareSnapshot get state => _state;

  final _stateController =
      StreamController<VirtualHardwareSnapshot>.broadcast();
  final _telemetryController = StreamController<TelemetryFrame>.broadcast();
  final _ecgController = StreamController<EcgFrame>.broadcast();
  final _statusController = StreamController<StatusFrame>.broadcast();
  final _rawTelemetryController = StreamController<List<int>>.broadcast();
  final _rawEcgController = StreamController<List<int>>.broadcast();
  final _rawStatusController = StreamController<List<int>>.broadcast();

  Stream<VirtualHardwareSnapshot> get snapshots => _stateController.stream;
  Stream<TelemetryFrame> get telemetry => _telemetryController.stream;
  Stream<EcgFrame> get ecg => _ecgController.stream;
  Stream<StatusFrame> get statusStream => _statusController.stream;
  Stream<List<int>> get rawTelemetryBytes => _rawTelemetryController.stream;
  Stream<List<int>> get rawEcgBytes => _rawEcgController.stream;
  Stream<List<int>> get rawStatusBytes => _rawStatusController.stream;

  Timer? _tickTimer;
  bool _disposed = false;
  int _uptimeMs = 0;
  int _ecgTickAccumMs = 0;
  int _telemetryAccumMs = 0;
  int _statusAccumMs = 0;
  int _modeElapsedMs = 0;
  int _modeDurationMs = 0;
  int _fallRemainingMs = 0;
  int _ecgSampleIndex = 0;
  int _telemetrySeq = 0;

  bool get isRunning => _tickTimer != null;

  void start() {
    if (_disposed || _tickTimer != null) return;
    _tickTimer = Timer.periodic(
      const Duration(milliseconds: 32),
      (_) => stepMs(32),
    );
  }

  void stop() {
    _tickTimer?.cancel();
    _tickTimer = null;
  }

  /// Apply a 1..3 byte GATT control write identical to `MyControlCallbacks`.
  /// Returns `false` if blocked (e.g., ECG/Dual requested while charger active).
  bool sendCommand(List<int> bytes) {
    if (bytes.isEmpty) return false;
    final cmd = bytes[0];
    int durSec = switch (cmd) {
      3 => 5,
      4 => 0,
      _ => 30,
    };
    if (bytes.length >= 3) {
      durSec = bytes[1] | (bytes[2] << 8);
    } else if (bytes.length == 2) {
      durSec = bytes[1];
    }

    if ((cmd == 2 || cmd == 4) && _state.chargerLocked) {
      _emitState(
        _state.copyWith(
          lastActionNote: 'UNPLUG CHARGER: ECG blocked by interlock',
        ),
      );
      _emitStatusFrame();
      return false;
    }

    final nextMode = switch (cmd) {
      1 => 1,
      2 => 2,
      3 => 3,
      4 => 4,
      _ => 0,
    };
    _modeElapsedMs = 0;
    _modeDurationMs = durSec * 1000;
    if (nextMode == 2 || nextMode == 4) {
      _ecgSampleIndex = 0;
    }
    _emitState(
      _state.copyWith(
        sysState: nextMode,
        ecgSequence: (nextMode == 2 || nextMode == 4) ? 0 : _state.ecgSequence,
        lastActionNote: 'Mode -> $nextMode (${durSec}s)',
      ),
    );
    return true;
  }

  void loadScenario(ClinicalScenario scenario) {
    _emitState(
      _state.copyWith(
        scenario: scenario,
        ecgProfile: scenario.isArrhythmia
            ? VirtualEcgProfile.afib
            : VirtualEcgProfile.nsr,
        lastActionNote: 'Scenario: ${scenario.name}',
      ),
    );
  }

  void setEcgProfile(VirtualEcgProfile profile) {
    _emitState(
      _state.copyWith(
        ecgProfile: profile,
        lastActionNote: 'ECG profile: ${profile.label}',
      ),
    );
  }

  void setLeadOff(bool off) {
    _emitState(
      _state.copyWith(
        leadOff: off,
        lastActionNote: off ? 'Electrodes detached' : 'Electrodes attached',
      ),
    );
  }

  void setFingerOff(bool off) {
    _emitState(
      _state.copyWith(
        fingerOff: off,
        lastActionNote: off ? 'Finger lifted' : 'Finger placed on MAX30102',
      ),
    );
  }

  void setLowPerfusion(bool low) {
    _emitState(_state.copyWith(lowPerfusion: low));
  }

  void setChargerLocked(bool charging) {
    var next = _state.copyWith(
      chargerLocked: charging,
      lastActionNote: charging
          ? 'Charger connected (TP4056 /CHRG LOW)'
          : 'Charger unplugged',
    );
    if (charging && (_state.sysState == 2 || _state.sysState == 4)) {
      _modeElapsedMs = 0;
      next = next.copyWith(
        sysState: 0,
        lastActionNote: 'CHARGER UNSAFE: Aborted ECG to IDLE',
      );
    }
    _emitState(next);
    _emitStatusFrame();
  }

  void setBaroDeltaHpa(double? deltaHpa) {
    _emitState(
      deltaHpa == null
          ? _state.copyWith(clearBaroDelta: true)
          : _state.copyWith(baroDelta3hHpa: deltaHpa),
    );
    _emitStatusFrame();
  }

  void setBatteryPercent(int pct) {
    _emitState(_state.copyWith(batteryPercent: pct.clamp(0, 100)));
  }

  /// Inject a 30-second MPU6050 fall latch (`flags |= 0x02`).
  void triggerFall() {
    _fallRemainingMs = 30000;
    _emitState(
      _state.copyWith(
        fallLatched: true,
        lastActionNote: 'MPU6050 fall impact latched (30s)',
      ),
    );
    _emitTelemetryFrame();
    _emitStatusFrame();
  }

  /// Drop the next [count] outgoing ECG packets so sequence gap detection fires.
  void dropNextEcgFrames(int count) {
    if (count <= 0) return;
    _emitState(
      _state.copyWith(
        injectedDropsRemaining: _state.injectedDropsRemaining + count,
        lastActionNote: 'Injected $count dropped ECG frame(s)',
      ),
    );
  }

  /// Deterministic manual clock advance (used by 32ms timer & fast unit tests).
  void stepMs(int elapsedMs) {
    if (_disposed || elapsedMs <= 0) return;
    _uptimeMs += elapsedMs;

    if (_fallRemainingMs > 0) {
      _fallRemainingMs = math.max(0, _fallRemainingMs - elapsedMs);
      if (_fallRemainingMs == 0 && _state.fallLatched) {
        _emitState(_state.copyWith(fallLatched: false));
      }
    }

    if (_state.sysState != 0 && _modeDurationMs > 0) {
      _modeElapsedMs += elapsedMs;
      if (_modeElapsedMs >= _modeDurationMs) {
        _modeElapsedMs = 0;
        _emitState(
          _state.copyWith(
            sysState: 0,
            lastActionNote: 'Measurement completed -> IDLE',
          ),
        );
      }
    }

    if (_state.sysState == 2 || _state.sysState == 4) {
      _ecgTickAccumMs += elapsedMs;
      while (_ecgTickAccumMs >= 32) {
        _ecgTickAccumMs -= 32;
        _emitEcgPacket();
      }
    }

    _telemetryAccumMs += elapsedMs;
    while (_telemetryAccumMs >= 250) {
      _telemetryAccumMs -= 250;
      _emitTelemetryFrame();
    }

    _statusAccumMs += elapsedMs;
    while (_statusAccumMs >= 1000) {
      _statusAccumMs -= 1000;
      _emitStatusFrame();
    }
  }

  void _emitEcgPacket() {
    final samples = List<int>.filled(8, 0);
    final hr = _state.scenario.heartRateBpm.clamp(35, 210);
    final basePeriod = 60.0 / hr;

    for (var i = 0; i < 8; i++) {
      if (_state.leadOff) {
        samples[i] = 0;
        _ecgSampleIndex++;
        continue;
      }
      final tSec = _ecgSampleIndex / BleProtocol.ecgSampleRateHz;
      final beatIdx = (tSec / basePeriod).floor();
      final period = _state.ecgProfile == VirtualEcgProfile.afib
          ? basePeriod * (0.78 + 0.44 * (((beatIdx * 73 + 19) % 100) / 99.0))
          : basePeriod;
      final phase = (tSec % period) / period;

      var val = 0.0;
      if (_state.ecgProfile == VirtualEcgProfile.pvc && beatIdx % 4 == 3) {
        final d = phase - 0.36;
        val -= 900 * math.exp(-0.5 * math.pow(d / 0.032, 2));
        val += 300 * math.exp(-0.5 * math.pow((phase - 0.56) / 0.055, 2));
      } else {
        if (_state.ecgProfile != VirtualEcgProfile.afib) {
          val += 95 * math.exp(-0.5 * math.pow((phase - 0.16) / 0.022, 2));
        } else {
          val += 30 * math.sin(2 * math.pi * 6.5 * tSec);
        }
        val -= 75 * math.exp(-0.5 * math.pow((phase - 0.258) / 0.008, 2));
        val += 820 * math.exp(-0.5 * math.pow((phase - 0.285) / 0.010, 2));
        val -= 180 * math.exp(-0.5 * math.pow((phase - 0.315) / 0.009, 2));
        val += 190 * math.exp(-0.5 * math.pow((phase - 0.50) / 0.045, 2));
      }
      if (_state.ecgProfile == VirtualEcgProfile.mains50) {
        // Post-notch residual hum is small (<25 counts), matching real DSP
        val += 18 * math.sin(2 * math.pi * 50.0 * tSec);
      } else if (_state.ecgProfile == VirtualEcgProfile.wander) {
        val += 40 * math.sin(2 * math.pi * 0.35 * tSec);
      }
      samples[i] = val.round().clamp(-32767, 32767);
      _ecgSampleIndex++;
    }

    final seq = _state.ecgSequence;
    final nextSeq = (seq + 1) & 0xFFFF;
    if (_state.injectedDropsRemaining > 0) {
      // Simulate packet loss on air: sequence advances, frame is skipped!
      _emitState(
        _state.copyWith(
          ecgSequence: nextSeq,
          injectedDropsRemaining: _state.injectedDropsRemaining - 1,
        ),
      );
      return;
    }

    final bytes = Uint8List(20);
    final data = ByteData.sublistView(bytes);
    bytes[0] = BleProtocol.frameEcg;
    bytes[1] = BleProtocol.minProtocolVersion;
    data.setUint16(2, seq, Endian.little);
    for (var i = 0; i < 8; i++) {
      data.setInt16(4 + i * 2, samples[i], Endian.little);
    }

    _emitState(_state.copyWith(ecgSequence: nextSeq));
    if (!_rawEcgController.isClosed) _rawEcgController.add(bytes);
    final decoded = BleProtocol.parseEcg(bytes);
    if (decoded != null && !_ecgController.isClosed) {
      _ecgController.add(decoded);
    }
  }

  void _emitTelemetryFrame() {
    _telemetrySeq++;
    final s = _state.scenario;
    final activePpg = _state.sysState == 1 || _state.sysState == 4;
    final activeEcg = _state.sysState == 2 || _state.sysState == 4;
    final hr = (activeEcg && _state.leadOff && _state.sysState == 2)
        ? 0
        : (activePpg && _state.fingerOff && _state.sysState == 1)
        ? 0
        : s.heartRateBpm;
    final spo2 = (activePpg && (_state.fingerOff || _state.lowPerfusion))
        ? 0
        : s.spo2Percent;
    final rrMs = hr > 0 ? (60000 / hr).round() : 0;
    final sqi = _state.leadOff
        ? 0
        : activeEcg
        ? (_state.ecgProfile == VirtualEcgProfile.mains50
              ? 68
              : (s.ecgQuality * 100).round())
        : 0;
    final ppgSettled = activePpg && !_state.fingerOff && !_state.lowPerfusion;

    var flags = 0;
    if (hr > 0 && (_telemetrySeq % 3 == 0)) flags |= 0x01; // beat flash
    if (_state.fallLatched) flags |= 0x02;
    if (_state.leadOff) flags |= 0x04;
    if (activePpg && _state.fingerOff) flags |= 0x08;
    if (ppgSettled && _modeElapsedMs >= 4000) flags |= 0x10;
    if (activePpg && !_state.fingerOff && _state.lowPerfusion) flags |= 0x20;

    final bytes = Uint8List(BleProtocol.telemetryFrameLength);
    final data = ByteData.sublistView(bytes);
    bytes[0] = BleProtocol.frameTelemetry;
    bytes[1] = BleProtocol.minProtocolVersion;
    bytes[2] = hr.clamp(0, 255);
    bytes[3] = spo2.clamp(0, 100);
    data.setInt16(4, (s.temperatureC * 100).round(), Endian.little);
    data.setUint16(6, rrMs.clamp(0, 65535), Endian.little);
    bytes[8] = sqi.clamp(0, 100);
    bytes[9] = flags;
    // Leave bytes 10..13 zero to mirror firmware uncalibrated BP behavior
    bytes[14] = _state.batteryPercent;
    bytes[15] = _state.sysState;
    data.setUint32(16, _uptimeMs, Endian.little);

    _emitState(
      _state.copyWith(
        telemetryCount: _state.telemetryCount + 1,
        lastTelemetryBytes: bytes,
      ),
    );
    if (!_rawTelemetryController.isClosed) _rawTelemetryController.add(bytes);
    final decoded = BleProtocol.parseTelemetry(bytes, isDemo: true);
    if (decoded != null && !_telemetryController.isClosed) {
      _telemetryController.add(decoded);
    }
  }

  void _emitStatusFrame() {
    final s = _state.scenario;
    final bytes = Uint8List(BleProtocol.statusFrameLength);
    final data = ByteData.sublistView(bytes);
    bytes[0] = BleProtocol.frameStatus;
    bytes[1] = BleProtocol.minProtocolVersion;
    data.setInt16(2, (_state.envTempC * 100).round(), Endian.little);
    data.setUint16(4, (_state.pressureHpa * 10).round(), Endian.little);
    bytes[6] = _state.humidityPercent.clamp(0, 100);
    final deltaRaw = _state.baroDelta3hHpa == null
        ? -32768
        : (_state.baroDelta3hHpa! * 100).round();
    data.setInt16(7, deltaRaw, Endian.little);

    var mask = 0x0F; // mlx + max + bme + mpu simulated present
    if (_state.fallLatched) mask |= 0x10;
    if (_state.chargerLocked) mask |= 0x20;
    bytes[9] = mask;

    final ecgHr =
        (_state.sysState == 2 || _state.sysState == 4) && !_state.leadOff
        ? s.heartRateBpm
        : 0;
    final spo2Hr =
        (_state.sysState == 1 || _state.sysState == 4) && !_state.fingerOff
        ? s.heartRateBpm
        : 0;
    bytes[10] = (ecgHr > 0 && spo2Hr > 0) ? 1 : 0; // CONCORDANT when both live
    bytes[11] = _state.fingerOff ? 0 : (_state.lowPerfusion ? 15 : 91);
    data.setUint16(12, ecgHr, Endian.little);
    data.setUint16(14, spo2Hr, Endian.little);

    _emitState(_state.copyWith(lastStatusBytes: bytes));
    if (!_rawStatusController.isClosed) _rawStatusController.add(bytes);
    final decoded = BleProtocol.parseStatus(bytes);
    if (decoded != null && !_statusController.isClosed) {
      _statusController.add(decoded);
    }
  }

  void _emitState(VirtualHardwareSnapshot next) {
    if (_disposed) return;
    _state = next;
    if (!_stateController.isClosed) _stateController.add(next);
  }

  Future<void> dispose() async {
    _disposed = true;
    stop();
    await _stateController.close();
    await _telemetryController.close();
    await _ecgController.close();
    await _statusController.close();
    await _rawTelemetryController.close();
    await _rawEcgController.close();
    await _rawStatusController.close();
  }
}
