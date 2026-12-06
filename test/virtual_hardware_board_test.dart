import 'package:flutter_test/flutter_test.dart';
import 'package:swasthyasetu_ai/core/services/ble_protocol.dart';
import 'package:swasthyasetu_ai/domain/simulator/clinical_scenario.dart';
import 'package:swasthyasetu_ai/domain/simulator/virtual_hardware_board.dart';

void main() {
  group('VirtualHardwareBoard', () {
    test('always marks emitted telemetry frames as isDemo=true', () async {
      final board = VirtualHardwareBoard(
        initialScenario: ClinicalScenario.findById('hypoxemia_pneumonia'),
      );
      addTearDown(board.dispose);

      final frames = <TelemetryFrame>[];
      final sub = board.telemetry.listen(frames.add);
      addTearDown(sub.cancel);

      expect(board.sendCommand(BleProtocol.setModeSpO2Command), isTrue);
      board.stepMs(4500); // > 4s warm-up lock + multiple 250ms ticks
      await pumpEventQueue();

      expect(frames, isNotEmpty);
      expect(frames.every((f) => f.sample.isDemo), isTrue);
      expect(frames.last.sample.spo2Percent, 84);
      expect(frames.last.spo2Stabilized, isTrue);
      expect(frames.last.deviceUptimeMs, greaterThan(0));
    });

    test('increments ECG sequence and exposes injected frame drops', () async {
      final board = VirtualHardwareBoard();
      addTearDown(board.dispose);

      final ecgFrames = <EcgFrame>[];
      final sub = board.ecg.listen(ecgFrames.add);
      addTearDown(sub.cancel);

      expect(board.sendCommand(BleProtocol.setModeEcgCommand), isTrue);
      board.stepMs(64); // 2 contiguous frames: seq 0, 1
      board.dropNextEcgFrames(2); // skips seq 2, 3
      board.stepMs(96); // skips 2, skips 3, emits 4
      await pumpEventQueue();

      expect(ecgFrames.length, 3);
      expect(ecgFrames[0].sequence, 0);
      expect(ecgFrames[1].sequence, 1);
      expect(ecgFrames[2].sequence, 4);
      expect(
        BleProtocol.isContiguous(ecgFrames[1].sequence, ecgFrames[2].sequence),
        isFalse,
      );
    });

    test('enforces charger interlock and blocks ECG/Dual modes', () async {
      final board = VirtualHardwareBoard();
      addTearDown(board.dispose);

      final statuses = <StatusFrame>[];
      final sub = board.statusStream.listen(statuses.add);
      addTearDown(sub.cancel);

      expect(board.sendCommand(BleProtocol.setModeEcgCommand), isTrue);
      expect(board.state.sysState, 2);

      // Connecting charger mid-ECG immediately aborts to IDLE and sets chargerLocked
      board.setChargerLocked(true);
      await pumpEventQueue();
      expect(board.state.sysState, 0);
      expect(board.state.chargerLocked, isTrue);
      expect(statuses.last.chargerLocked, isTrue);

      // Attempting Dual mode while charger active is refused
      expect(board.sendCommand(BleProtocol.setModeDualCommand), isFalse);
      expect(board.state.sysState, 0);
    });

    test(
      'latches fall flag (0x02) and storm barometric delta via 6e400006',
      () async {
        final board = VirtualHardwareBoard();
        addTearDown(board.dispose);

        TelemetryFrame? lastTelemetry;
        StatusFrame? lastStatus;
        final sub1 = board.telemetry.listen((f) => lastTelemetry = f);
        final sub2 = board.statusStream.listen((s) => lastStatus = s);
        addTearDown(sub1.cancel);
        addTearDown(sub2.cancel);

        board.triggerFall();
        board.setBaroDeltaHpa(-4.2);
        await pumpEventQueue();

        expect(lastTelemetry?.fallDetected, isTrue);
        expect(lastStatus?.fallLatched, isTrue);
        expect(lastStatus?.baroDelta3hHpa, closeTo(-4.2, 0.01));

        // Clear fall latch after 30s
        board.stepMs(30500);
        await pumpEventQueue();
        expect(lastTelemetry?.fallDetected, isFalse);
      },
    );
  });
}
