import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:traydrop/features/diagnostics/data/spike_probe_service.dart';
import 'package:traydrop/features/diagnostics/domain/probe_models.dart';

final Provider<SpikeProbeService> spikeProbeServiceProvider =
    Provider<SpikeProbeService>(
  (Ref ref) => PlatformSpikeProbeService(),
);

@immutable
class DiagnosticsState {
  const DiagnosticsState({
    this.selectedMethod = ProbeMethodId.udpUnicast,
    this.targetIp = '',
    this.customPortText = '',
    this.results = const <ProbeMethodId, ProbeResult>{},
    this.isAutoTesting = false,
    this.recommendedMethod,
    this.diagnosis = NetworkDiagnosis.unknown,
    this.echoListening = false,
    this.networkSummary = const NetworkSummary.empty(),
    this.shareBenchmark = const ShareBenchmarkRecord.empty(),
    this.statusMessage,
  });

  final ProbeMethodId selectedMethod;
  final String targetIp;
  final String customPortText;
  final Map<ProbeMethodId, ProbeResult> results;
  final bool isAutoTesting;
  final ProbeMethodId? recommendedMethod;
  final NetworkDiagnosis diagnosis;
  final bool echoListening;
  final NetworkSummary networkSummary;
  final ShareBenchmarkRecord shareBenchmark;
  final String? statusMessage;

  bool get isAnyRunning =>
      isAutoTesting ||
      results.values.any((ProbeResult r) => r.status == ProbeStatus.running);

  DiagnosticsState copyWith({
    ProbeMethodId? selectedMethod,
    String? targetIp,
    String? customPortText,
    Map<ProbeMethodId, ProbeResult>? results,
    bool? isAutoTesting,
    ProbeMethodId? recommendedMethod,
    bool clearRecommendedMethod = false,
    NetworkDiagnosis? diagnosis,
    bool? echoListening,
    NetworkSummary? networkSummary,
    ShareBenchmarkRecord? shareBenchmark,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return DiagnosticsState(
      selectedMethod: selectedMethod ?? this.selectedMethod,
      targetIp: targetIp ?? this.targetIp,
      customPortText: customPortText ?? this.customPortText,
      results: results ?? this.results,
      isAutoTesting: isAutoTesting ?? this.isAutoTesting,
      recommendedMethod: clearRecommendedMethod
          ? null
          : (recommendedMethod ?? this.recommendedMethod),
      diagnosis: diagnosis ?? this.diagnosis,
      echoListening: echoListening ?? this.echoListening,
      networkSummary: networkSummary ?? this.networkSummary,
      shareBenchmark: shareBenchmark ?? this.shareBenchmark,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
    );
  }
}

class DiagnosticsController extends AutoDisposeNotifier<DiagnosticsState> {
  static const List<ProbeMethodId> _priorityOrder = <ProbeMethodId>[
    ProbeMethodId.udpUnicast,
    ProbeMethodId.tcpDirect,
    ProbeMethodId.udpBroadcast,
    ProbeMethodId.mdnsMulticast,
    ProbeMethodId.adbReverseLoopback,
  ];

  @override
  DiagnosticsState build() {
    final Map<ProbeMethodId, ProbeResult> initialResults =
        <ProbeMethodId, ProbeResult>{
      for (final ProbeMethodSpec spec in kProbeMethods)
        spec.id: ProbeResult(
          methodId: spec.id,
          status: ProbeStatus.idle,
        ),
    };
    ref.onDispose(() {
      // Best-effort cleanup when screen is popped.
      // ignore: discarded_futures
      ref.read(spikeProbeServiceProvider).stopEchoListener();
    });
    return DiagnosticsState(results: initialResults);
  }

  Future<void> initialize() async {
    final SpikeProbeService service = ref.read(spikeProbeServiceProvider);
    final NetworkSummary summary = await service.loadNetworkSummary();
    final ShareBenchmarkRecord benchmark = await service.loadShareBenchmark();
    final String nextIp = state.targetIp.trim().isEmpty
        ? summary.suggestedTargetIp
        : state.targetIp;
    state = state.copyWith(
      networkSummary: summary,
      shareBenchmark: benchmark,
      targetIp: nextIp,
    );
  }

  void selectMethod(ProbeMethodId id) {
    state = state.copyWith(selectedMethod: id);
  }

  void setTargetIp(String ip) {
    state = state.copyWith(targetIp: ip);
  }

  void setCustomPortText(String portText) {
    state = state.copyWith(customPortText: portText);
  }

  Future<void> runSelectedMethod() async {
    await runSingleMethod(state.selectedMethod);
  }

  Future<void> runSingleMethod(ProbeMethodId id) async {
    final SpikeProbeService service = ref.read(spikeProbeServiceProvider);
    final int? portOverride = int.tryParse(state.customPortText.trim());

    final Map<ProbeMethodId, ProbeResult> runningMap =
        Map<ProbeMethodId, ProbeResult>.from(state.results);
    runningMap[id] = ProbeResult(
      methodId: id,
      status: ProbeStatus.running,
      detail: 'Probing...',
    );
    state = state.copyWith(
      selectedMethod: id,
      results: runningMap,
      clearStatusMessage: true,
    );

    final ProbeResult result = await service.runProbe(
      methodId: id,
      targetIp: state.targetIp.trim(),
      portOverride: portOverride,
    );

    final Map<ProbeMethodId, ProbeResult> updatedMap =
        Map<ProbeMethodId, ProbeResult>.from(state.results);
    updatedMap[id] = result;

    state = state.copyWith(
      results: updatedMap,
      recommendedMethod: _pickRecommendedMethod(updatedMap),
      diagnosis: _diagnose(updatedMap),
    );
  }

  Future<void> runAutoTest() async {
    if (state.isAutoTesting) {
      return;
    }
    final SpikeProbeService service = ref.read(spikeProbeServiceProvider);
    final int? portOverride = int.tryParse(state.customPortText.trim());

    final Map<ProbeMethodId, ProbeResult> runningMap =
        Map<ProbeMethodId, ProbeResult>.from(state.results);
    for (final ProbeMethodSpec spec in kProbeMethods) {
      runningMap[spec.id] = ProbeResult(
        methodId: spec.id,
        status: ProbeStatus.running,
        detail: 'Queued...',
      );
    }

    state = state.copyWith(
      isAutoTesting: true,
      results: runningMap,
      clearRecommendedMethod: true,
      diagnosis: NetworkDiagnosis.unknown,
      statusMessage: 'Running all 5 transport probes...',
    );

    final Map<ProbeMethodId, ProbeResult> completedMap =
        Map<ProbeMethodId, ProbeResult>.from(runningMap);

    for (final ProbeMethodSpec spec in kProbeMethods) {
      final ProbeResult result = await service.runProbe(
        methodId: spec.id,
        targetIp: state.targetIp.trim(),
        portOverride: portOverride,
      );
      completedMap[spec.id] = result;
      state = state.copyWith(
        results: Map<ProbeMethodId, ProbeResult>.from(completedMap),
      );
    }

    final ProbeMethodId? recommended = _pickRecommendedMethod(completedMap);
    final NetworkDiagnosis diagnosis = _diagnose(completedMap);

    state = state.copyWith(
      isAutoTesting: false,
      recommendedMethod: recommended,
      clearRecommendedMethod: recommended == null,
      diagnosis: diagnosis,
      statusMessage: recommended == null
          ? 'All probes failed. Check Wi-Fi isolation or USB adb reverse.'
          : 'Recommended: ${_titleFor(recommended)}',
    );
  }

  Future<void> toggleEchoListener() async {
    final SpikeProbeService service = ref.read(spikeProbeServiceProvider);
    if (state.echoListening) {
      await service.stopEchoListener();
      state = state.copyWith(
        echoListening: false,
        statusMessage: 'Phone echo responder stopped.',
      );
      return;
    }

    final bool started = await service.startEchoListener();
    state = state.copyWith(
      echoListening: started,
      statusMessage: started
          ? 'Phone echo responder listening on UDP 45890 / TCP 45891.'
          : 'Failed to bind echo listener ports.',
    );
  }

  Future<void> refreshShareBenchmark() async {
    final SpikeProbeService service = ref.read(spikeProbeServiceProvider);
    final ShareBenchmarkRecord record = await service.loadShareBenchmark();
    state = state.copyWith(shareBenchmark: record);
  }

  Future<void> clearShareVaultTest() async {
    final SpikeProbeService service = ref.read(spikeProbeServiceProvider);
    await service.clearShareVaultTest();
    final ShareBenchmarkRecord record = await service.loadShareBenchmark();
    state = state.copyWith(
      shareBenchmark: record,
      statusMessage: 'Cleared share spike vault.',
    );
  }

  ProbeMethodId? _pickRecommendedMethod(
    Map<ProbeMethodId, ProbeResult> results,
  ) {
    final List<ProbeResult> passed = results.values
        .where((ProbeResult r) => r.status == ProbeStatus.passed)
        .toList();
    if (passed.isEmpty) {
      return null;
    }

    passed.sort((ProbeResult a, ProbeResult b) {
      final double latA = a.latencyMs ?? double.infinity;
      final double latB = b.latencyMs ?? double.infinity;
      if ((latA - latB).abs() > 2.0) {
        return latA.compareTo(latB);
      }
      return _priorityOrder
          .indexOf(a.methodId)
          .compareTo(_priorityOrder.indexOf(b.methodId));
    });
    return passed.first.methodId;
  }

  NetworkDiagnosis _diagnose(Map<ProbeMethodId, ProbeResult> results) {
    bool isPassed(ProbeMethodId id) =>
        results[id]?.status == ProbeStatus.passed;
    bool isFailed(ProbeMethodId id) =>
        results[id]?.status == ProbeStatus.failed;

    final bool unicastOk =
        isPassed(ProbeMethodId.udpUnicast) || isPassed(ProbeMethodId.tcpDirect);
    final bool multicastOk = isPassed(ProbeMethodId.udpBroadcast) ||
        isPassed(ProbeMethodId.mdnsMulticast);
    final bool multicastFailed = isFailed(ProbeMethodId.udpBroadcast) &&
        isFailed(ProbeMethodId.mdnsMulticast);
    final bool adbOk = isPassed(ProbeMethodId.adbReverseLoopback);

    if (unicastOk && multicastOk) {
      return NetworkDiagnosis.directLanReady;
    }
    if (unicastOk && multicastFailed) {
      return NetworkDiagnosis.multicastFilteredOnly;
    }
    if (unicastOk) {
      return NetworkDiagnosis.directLanReady;
    }
    if (adbOk) {
      return NetworkDiagnosis.usbOrLoopbackReady;
    }
    final bool allLanFailed = isFailed(ProbeMethodId.udpUnicast) &&
        isFailed(ProbeMethodId.tcpDirect) &&
        isFailed(ProbeMethodId.udpBroadcast) &&
        isFailed(ProbeMethodId.mdnsMulticast);
    if (allLanFailed) {
      return NetworkDiagnosis.l2ClientIsolationSuspected;
    }
    return NetworkDiagnosis.unknown;
  }

  String _titleFor(ProbeMethodId id) {
    for (final ProbeMethodSpec spec in kProbeMethods) {
      if (spec.id == id) {
        return spec.title;
      }
    }
    return id.name;
  }
}

final AutoDisposeNotifierProvider<DiagnosticsController, DiagnosticsState>
    diagnosticsControllerProvider =
    AutoDisposeNotifierProvider<DiagnosticsController, DiagnosticsState>(
  DiagnosticsController.new,
);
