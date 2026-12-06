import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:swasthyasetu_ai/core/providers/providers.dart';
import 'package:swasthyasetu_ai/core/services/ble_protocol.dart';
import 'package:swasthyasetu_ai/core/theme/app_theme.dart';
import 'package:swasthyasetu_ai/core/utils/l10n_extensions.dart';
import 'package:swasthyasetu_ai/core/widgets/index.dart';
import 'package:swasthyasetu_ai/domain/simulator/clinical_scenario.dart';
import 'package:swasthyasetu_ai/domain/simulator/virtual_hardware_board.dart';

/// Interactive console for [VirtualHardwareBoard], emitting real binary v1 BLE
/// frames (`0x01`, `0x02`, `0x03`) with `isDemo: true` strictly enforced.
class VirtualHardwareScreen extends ConsumerWidget {
  const VirtualHardwareScreen({super.key});

  String _hexPreview(List<int> bytes, String emptyLabel) {
    if (bytes.isEmpty) return emptyLabel;
    return bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(' ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final board = ref.watch(virtualHardwareBoardProvider);
    final snap =
        ref.watch(virtualHardwareSnapshotProvider).valueOrNull ?? board.state;
    final active = ref.watch(virtualHardwareActiveProvider);

    return AppPageScaffold(
      appBar: AppBar(
        title: Text(l10n.virtualHwConsoleTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/devices/scan');
            }
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              border: Border.all(
                color: theme.colorScheme.tertiary.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.developer_board_rounded,
                      color: theme.colorScheme.tertiary,
                    ),
                    const AppSpacing.hsm(),
                    Expanded(
                      child: Text(
                        l10n.virtualHwBannerTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.tertiary,
                        ),
                      ),
                    ),
                  ],
                ),
                const AppSpacing.vxs(),
                Text(
                  l10n.virtualHwBannerBody,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const AppSpacing.vmd(),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingSm,
            ),
            title: Text(l10n.virtualHwEnableToggle),
            subtitle: Text(
              active
                  ? l10n.virtualHwActiveSubtitle(
                      snap.modeLabel,
                      snap.telemetryCount,
                      snap.ecgSequence,
                    )
                  : l10n.virtualHwPausedSubtitle,
            ),
            value: active,
            onChanged: (on) {
              ref.read(virtualHardwareActiveProvider.notifier).state = on;
              if (on) {
                board.start();
              } else {
                board.stop();
              }
            },
          ),
          const AppSpacing.vsm(),
          AppButton(
            label: l10n.virtualHwOpenScreening,
            icon: const Icon(Icons.monitor_heart_outlined),
            minHeight: 48,
            onPressed: () {
              ref.read(virtualHardwareActiveProvider.notifier).state = true;
              board.start();
              context.push('/screening/live');
            },
          ),
          const Divider(height: 28),
          Text(
            l10n.virtualHwScenarioHeading,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const AppSpacing.vsm(),
          DropdownButtonFormField<String>(
            initialValue: snap.scenario.id,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.virtualHwScenarioLabel,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final sc in ClinicalScenario.all)
                DropdownMenuItem(value: sc.id, child: Text(sc.name)),
            ],
            onChanged: (id) {
              if (id == null) return;
              board.loadScenario(ClinicalScenario.findById(id));
            },
          ),
          const AppSpacing.vsm(),
          DropdownButtonFormField<VirtualEcgProfile>(
            initialValue: snap.ecgProfile,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.virtualHwEcgProfileLabel,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final prof in VirtualEcgProfile.values)
                DropdownMenuItem(value: prof, child: Text(prof.label)),
            ],
            onChanged: (prof) {
              if (prof != null) board.setEcgProfile(prof);
            },
          ),
          const AppSpacing.vmd(),
          Text(
            l10n.virtualHwCommandHeading,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const AppSpacing.vsm(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () =>
                    board.sendCommand(BleProtocol.setModeEcgCommand),
                child: Text(l10n.virtualHwCmdEcg),
              ),
              OutlinedButton(
                onPressed: () =>
                    board.sendCommand(BleProtocol.setModeSpO2Command),
                child: Text(l10n.virtualHwCmdSpo2),
              ),
              OutlinedButton(
                onPressed: () =>
                    board.sendCommand(BleProtocol.setModeDualCommand),
                child: Text(l10n.virtualHwCmdDual),
              ),
              OutlinedButton(
                onPressed: () =>
                    board.sendCommand(BleProtocol.setModeIdleCommand),
                child: Text(l10n.virtualHwCmdIdle),
              ),
            ],
          ),
          const AppSpacing.vsm(),
          SwitchListTile(
            title: Text(l10n.virtualHwFaultLeadOff),
            value: snap.leadOff,
            onChanged: board.setLeadOff,
          ),
          SwitchListTile(
            title: Text(l10n.virtualHwFaultFingerOff),
            value: snap.fingerOff,
            onChanged: board.setFingerOff,
          ),
          SwitchListTile(
            title: Text(l10n.virtualHwFaultLowPerf),
            value: snap.lowPerfusion,
            onChanged: board.setLowPerfusion,
          ),
          SwitchListTile(
            title: Text(l10n.virtualHwFaultCharger),
            value: snap.chargerLocked,
            onChanged: board.setChargerLocked,
          ),
          const AppSpacing.vsm(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: board.triggerFall,
                icon: const Icon(Icons.personal_injury_outlined, size: 18),
                label: Text(l10n.virtualHwTriggerFall),
              ),
              FilledButton.tonalIcon(
                onPressed: () => board.setBaroDeltaHpa(-4.2),
                icon: const Icon(Icons.storm_outlined, size: 18),
                label: Text(l10n.virtualHwTriggerStorm),
              ),
              FilledButton.tonalIcon(
                onPressed: () => board.dropNextEcgFrames(2),
                icon: const Icon(Icons.signal_cellular_off_outlined, size: 18),
                label: Text(l10n.virtualHwDropFrames),
              ),
            ],
          ),
          if (snap.lastActionNote != null) ...[
            const AppSpacing.vsm(),
            Text(
              l10n.virtualHwLastEvent(snap.lastActionNote!),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const Divider(height: 28),
          Text(
            l10n.virtualHwWireHeading,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const AppSpacing.vsm(),
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingSm),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.4,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.virtualHwTelemetryLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Text(
                    _hexPreview(
                      snap.lastTelemetryBytes,
                      l10n.virtualHwNoFrames,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const AppSpacing.vsm(),
                Text(
                  l10n.virtualHwStatusLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Text(
                    _hexPreview(snap.lastStatusBytes, l10n.virtualHwNoFrames),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
