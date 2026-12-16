import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:traydrop/features/diagnostics/application/diagnostics_controller.dart';
import 'package:traydrop/features/diagnostics/domain/probe_models.dart';
import 'package:traydrop/theme/app_theme.dart';

class SpikeTesterScreen extends ConsumerStatefulWidget {
  const SpikeTesterScreen({super.key});

  @override
  ConsumerState<SpikeTesterScreen> createState() => _SpikeTesterScreenState();
}

class _SpikeTesterScreenState extends ConsumerState<SpikeTesterScreen> {
  late final TextEditingController _ipController;
  late final TextEditingController _portController;

  @override
  void initState() {
    super.initState();
    _ipController = TextEditingController();
    _portController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(
        ref.read(diagnosticsControllerProvider.notifier).initialize().then((_) {
          if (!mounted) {
            return;
          }
          final String suggested =
              ref.read(diagnosticsControllerProvider).targetIp;
          if (_ipController.text.isEmpty && suggested.isNotEmpty) {
            _ipController.text = suggested;
          }
        }),
      );
    });
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DiagnosticsState state = ref.watch(diagnosticsControllerProvider);
    final DiagnosticsController controller =
        ref.read(diagnosticsControllerProvider.notifier);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final AppSpacingTokens spacing = AppSpacingTokens.of(context);

    final Color bgColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final Color cardColor =
        isDark ? AppColors.darkCardWarm : AppColors.lightCardWarm;
    final Color borderColor =
        isDark ? AppColors.darkOutline : AppColors.lightOutline;
    final Color inkColor = isDark ? AppColors.darkInk : AppColors.lightInk;
    final Color mutedColor =
        isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;
    final Color accentColor =
        isDark ? AppColors.darkAccent : AppColors.lightAccent;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _TopBar(
              inkColor: inkColor,
              mutedColor: mutedColor,
              borderColor: borderColor,
              onBack: () => Navigator.of(context).pop(),
            ),
            if (state.isAnyRunning)
              LinearProgressIndicator(
                minHeight: 2,
                color: accentColor,
                backgroundColor: borderColor,
              ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.all(spacing.md),
                children: <Widget>[
                  _AutoTestCard(
                    state: state,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    inkColor: inkColor,
                    mutedColor: mutedColor,
                    accentColor: accentColor,
                    isDark: isDark,
                    onAutoTest: () {
                      unawaited(controller.runAutoTest());
                    },
                    onTestSelected: () {
                      unawaited(controller.runSelectedMethod());
                    },
                  ),
                  SizedBox(height: spacing.md),
                  _TargetPeerCard(
                    state: state,
                    ipController: _ipController,
                    portController: _portController,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    inkColor: inkColor,
                    mutedColor: mutedColor,
                    accentColor: accentColor,
                    onIpChanged: controller.setTargetIp,
                    onPortChanged: controller.setCustomPortText,
                    onToggleEcho: (_) {
                      unawaited(controller.toggleEchoListener());
                    },
                  ),
                  SizedBox(height: spacing.lg),
                  Text(
                    'PROBE METHODS',
                    style: AppTypography.monoEyebrow(mutedColor),
                  ),
                  SizedBox(height: spacing.sm),
                  for (final ProbeMethodSpec spec in kProbeMethods) ...<Widget>[
                    _MethodTile(
                      spec: spec,
                      result: state.results[spec.id] ??
                          ProbeResult(
                            methodId: spec.id,
                            status: ProbeStatus.idle,
                          ),
                      isSelected: state.selectedMethod == spec.id,
                      isRecommended: state.recommendedMethod == spec.id,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      inkColor: inkColor,
                      mutedColor: mutedColor,
                      accentColor: accentColor,
                      isDark: isDark,
                      onSelect: () => controller.selectMethod(spec.id),
                      onRun: () {
                        unawaited(controller.runSingleMethod(spec.id));
                      },
                    ),
                    SizedBox(height: spacing.sm),
                  ],
                  SizedBox(height: spacing.md),
                  Text(
                    'SHARE SPIKE <300MS',
                    style: AppTypography.monoEyebrow(mutedColor),
                  ),
                  SizedBox(height: spacing.sm),
                  _ShareBenchmarkCard(
                    record: state.shareBenchmark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    inkColor: inkColor,
                    mutedColor: mutedColor,
                    isDark: isDark,
                    onRefresh: () {
                      unawaited(controller.refreshShareBenchmark());
                    },
                    onClear: () {
                      unawaited(controller.clearShareVaultTest());
                    },
                  ),
                  SizedBox(height: spacing.xl),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.inkColor,
    required this.mutedColor,
    required this.borderColor,
    required this.onBack,
  });

  final Color inkColor;
  final Color mutedColor;
  final Color borderColor;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: onBack,
            icon: Icon(Icons.arrow_back, color: inkColor),
            tooltip: 'Back',
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Spike Tester',
                  style: AppTypography.displayTitle(inkColor),
                ),
                Text(
                  'Phase 0 transport & share latency diagnostics',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: mutedColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AutoTestCard extends StatelessWidget {
  const _AutoTestCard({
    required this.state,
    required this.cardColor,
    required this.borderColor,
    required this.inkColor,
    required this.mutedColor,
    required this.accentColor,
    required this.isDark,
    required this.onAutoTest,
    required this.onTestSelected,
  });

  final DiagnosticsState state;
  final Color cardColor;
  final Color borderColor;
  final Color inkColor;
  final Color mutedColor;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onAutoTest;
  final VoidCallback onTestSelected;

  @override
  Widget build(BuildContext context) {
    final String recommendedTitle = state.recommendedMethod == null
        ? 'No method verified yet'
        : _methodTitle(state.recommendedMethod!);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'AUTO-TEST & BEST METHOD',
            style: AppTypography.monoEyebrow(mutedColor),
          ),
          const SizedBox(height: 8),
          Text(
            recommendedTitle,
            style: AppTypography.cardTitle(inkColor),
          ),
          const SizedBox(height: 4),
          Text(
            _diagnosisHint(state.diagnosis),
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: mutedColor),
          ),
          if (state.statusMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              state.statusMessage!,
              style: AppTypography.monoMeta(accentColor),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton(
                  onPressed: state.isAnyRunning ? null : onAutoTest,
                  child: const Text('Auto-Test All'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: state.isAnyRunning ? null : onTestSelected,
                  child: const Text('Test Selected'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _methodTitle(ProbeMethodId id) {
    for (final ProbeMethodSpec spec in kProbeMethods) {
      if (spec.id == id) {
        return spec.title;
      }
    }
    return id.name;
  }

  static String _diagnosisHint(NetworkDiagnosis diagnosis) {
    switch (diagnosis) {
      case NetworkDiagnosis.unknown:
        return 'Run Auto-Test All to probe UDP, mDNS, TCP, and ADB Reverse.';
      case NetworkDiagnosis.directLanReady:
        return 'Direct LAN and discovery probes passed.';
      case NetworkDiagnosis.multicastFilteredOnly:
        return 'Multicast/broadcast is filtered, but direct unicast works.';
      case NetworkDiagnosis.l2ClientIsolationSuspected:
        return 'All LAN probes failed. Router may isolate Wi-Fi clients.';
      case NetworkDiagnosis.usbOrLoopbackReady:
        return 'USB ADB Reverse loopback is ready.';
    }
  }
}

class _TargetPeerCard extends StatelessWidget {
  const _TargetPeerCard({
    required this.state,
    required this.ipController,
    required this.portController,
    required this.cardColor,
    required this.borderColor,
    required this.inkColor,
    required this.mutedColor,
    required this.accentColor,
    required this.onIpChanged,
    required this.onPortChanged,
    required this.onToggleEcho,
  });

  final DiagnosticsState state;
  final TextEditingController ipController;
  final TextEditingController portController;
  final Color cardColor;
  final Color borderColor;
  final Color inkColor;
  final Color mutedColor;
  final Color accentColor;
  final ValueChanged<String> onIpChanged;
  final ValueChanged<String> onPortChanged;
  final ValueChanged<bool> onToggleEcho;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'TARGET PEER',
            style: AppTypography.monoEyebrow(mutedColor),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: TextField(
                  controller: ipController,
                  onChanged: onIpChanged,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Laptop / Peer IP',
                    hintText: '192.168.1.10',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: portController,
                  onChanged: onPortChanged,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Port (opt)',
                    hintText: '45890',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          if (state.networkSummary.ips.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: state.networkSummary.ips.map((String ip) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    'Phone: $ip',
                    style: AppTypography.monoMeta(mutedColor).copyWith(
                      fontSize: 11.5,
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Phone Echo Responder',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: inkColor),
                ),
              ),
              Switch(
                value: state.echoListening,
                activeThumbColor: accentColor,
                onChanged: onToggleEcho,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.spec,
    required this.result,
    required this.isSelected,
    required this.isRecommended,
    required this.cardColor,
    required this.borderColor,
    required this.inkColor,
    required this.mutedColor,
    required this.accentColor,
    required this.isDark,
    required this.onSelect,
    required this.onRun,
  });

  final ProbeMethodSpec spec;
  final ProbeResult result;
  final bool isSelected;
  final bool isRecommended;
  final Color cardColor;
  final Color borderColor;
  final Color inkColor;
  final Color mutedColor;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onSelect;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    final Color effectiveBorder = isSelected ? accentColor : borderColor;

    return InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: effectiveBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text(
                        spec.title,
                        style: AppTypography.cardTitle(inkColor).copyWith(
                          fontSize: 16,
                        ),
                      ),
                      if (isRecommended) ...<Widget>[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: accentColor),
                          ),
                          child: Text(
                            'BEST',
                            style: AppTypography.monoEyebrow(accentColor)
                                .copyWith(fontSize: 10),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    result.detail.isNotEmpty ? result.detail : spec.subtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: mutedColor),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                _StatusPill(status: result.status, isDark: isDark),
                if (result.latencyMs != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    '${result.latencyMs!.toStringAsFixed(1)} ms',
                    style: AppTypography.monoMeta(mutedColor).copyWith(
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: result.status == ProbeStatus.running ? null : onRun,
              icon: Icon(Icons.play_arrow_rounded, color: inkColor),
              tooltip: 'Run ${spec.title}',
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.status,
    required this.isDark,
  });

  final ProbeStatus status;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color color;

    switch (status) {
      case ProbeStatus.idle:
        label = 'Idle';
        color = isDark ? AppColors.darkMutedInk : AppColors.lightMutedInk;
      case ProbeStatus.running:
        label = 'Running';
        color = AppColors.statusPaused;
      case ProbeStatus.passed:
        label = 'Pass';
        color = isDark ? AppColors.statusServingDark : AppColors.statusServing;
      case ProbeStatus.failed:
        label = 'Fail';
        color = isDark ? AppColors.statusErrorDark : AppColors.statusError;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: AppTypography.monoEyebrow(color).copyWith(fontSize: 10.5),
      ),
    );
  }
}

class _ShareBenchmarkCard extends StatelessWidget {
  const _ShareBenchmarkCard({
    required this.record,
    required this.cardColor,
    required this.borderColor,
    required this.inkColor,
    required this.mutedColor,
    required this.isDark,
    required this.onRefresh,
    required this.onClear,
  });

  final ShareBenchmarkRecord record;
  final Color cardColor;
  final Color borderColor;
  final Color inkColor;
  final Color mutedColor;
  final bool isDark;
  final VoidCallback onRefresh;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final Color passColor =
        isDark ? AppColors.statusServingDark : AppColors.statusServing;
    final Color slowColor = AppColors.statusPaused;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!record.hasData)
            Text(
              'Share any file to TrayDrop from Android share sheet to measure '
              'cold-start latency.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: mutedColor),
            )
          else ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    record.fileName,
                    style: AppTypography.cardTitle(inkColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: record.under300Ms ? passColor : slowColor,
                    ),
                  ),
                  child: Text(
                    record.under300Ms ? 'PASS <300ms' : 'SLOW',
                    style: AppTypography.monoEyebrow(
                      record.under300Ms ? passColor : slowColor,
                    ).copyWith(fontSize: 10.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${record.elapsedMs.toStringAsFixed(1)} ms | '
              '${record.bytes} bytes | vault: ${record.vaultFileCount} files',
              style: AppTypography.monoMeta(mutedColor),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              OutlinedButton(
                onPressed: onRefresh,
                child: const Text('Refresh'),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: onClear,
                child: const Text('Clear'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
