import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traydrop/features/diagnostics/application/diagnostics_controller.dart';
import 'package:traydrop/features/diagnostics/data/spike_probe_service.dart';
import 'package:traydrop/features/diagnostics/domain/probe_models.dart';
import 'package:traydrop/features/diagnostics/presentation/spike_tester_screen.dart';

class _FakeSpikeProbeService implements SpikeProbeService {
  NetworkSummary networkSummary = const NetworkSummary(
    ips: <String>['192.168.1.42'],
    interfaces: <String>['wlan0'],
    suggestedTargetIp: '192.168.1.10',
  );

  ShareBenchmarkRecord shareBenchmark = const ShareBenchmarkRecord(
    hasData: true,
    fileName: 'sample.pdf',
    bytes: 4096,
    elapsedMs: 142.5,
    fileCount: 1,
    vaultFileCount: 1,
    vaultTotalBytes: 4096,
    timestampMs: 1700000000000,
  );

  Map<ProbeMethodId, ProbeResult> stubbedResults =
      <ProbeMethodId, ProbeResult>{};

  bool echoRunning = false;
  int clearCalls = 0;

  @override
  Future<NetworkSummary> loadNetworkSummary() async => networkSummary;

  @override
  Future<ShareBenchmarkRecord> loadShareBenchmark() async => shareBenchmark;

  @override
  Future<void> clearShareVaultTest() async {
    clearCalls++;
    shareBenchmark = const ShareBenchmarkRecord.empty();
  }

  @override
  Future<ProbeResult> runProbe({
    required ProbeMethodId methodId,
    required String targetIp,
    int? portOverride,
    Duration timeout = const Duration(milliseconds: 1800),
  }) async {
    return stubbedResults[methodId] ??
        ProbeResult(
          methodId: methodId,
          status: ProbeStatus.failed,
          detail: 'Stubbed failure',
        );
  }

  @override
  Future<bool> startEchoListener({
    int udpPort = 45890,
    int tcpPort = 45891,
  }) async {
    echoRunning = true;
    return true;
  }

  @override
  Future<void> stopEchoListener() async {
    echoRunning = false;
  }
}

void main() {
  group('DiagnosticsController', () {
    test('selectMethod and runSelectedMethod update state', () async {
      final _FakeSpikeProbeService fakeService = _FakeSpikeProbeService()
        ..stubbedResults = <ProbeMethodId, ProbeResult>{
          ProbeMethodId.tcpDirect: const ProbeResult(
            methodId: ProbeMethodId.tcpDirect,
            status: ProbeStatus.passed,
            latencyMs: 12.4,
            detail: 'TCP pong from 192.168.1.10:45891',
          ),
        };

      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          spikeProbeServiceProvider.overrideWithValue(fakeService),
        ],
      );
      addTearDown(container.dispose);

      final DiagnosticsController controller =
          container.read(diagnosticsControllerProvider.notifier);
      await controller.initialize();

      controller.selectMethod(ProbeMethodId.tcpDirect);
      await controller.runSelectedMethod();

      final DiagnosticsState state =
          container.read(diagnosticsControllerProvider);
      expect(state.selectedMethod, ProbeMethodId.tcpDirect);
      expect(
        state.results[ProbeMethodId.tcpDirect]?.status,
        ProbeStatus.passed,
      );
      expect(state.recommendedMethod, ProbeMethodId.tcpDirect);
    });

    test(
      'runAutoTest detects multicastFilteredOnly when multicast fails',
      () async {
        final _FakeSpikeProbeService fakeService = _FakeSpikeProbeService()
          ..stubbedResults = <ProbeMethodId, ProbeResult>{
            ProbeMethodId.udpUnicast: const ProbeResult(
              methodId: ProbeMethodId.udpUnicast,
              status: ProbeStatus.passed,
              latencyMs: 6.2,
              detail: 'Pong',
            ),
            ProbeMethodId.udpBroadcast: const ProbeResult(
              methodId: ProbeMethodId.udpBroadcast,
              status: ProbeStatus.failed,
              detail: 'Timed out',
            ),
            ProbeMethodId.mdnsMulticast: const ProbeResult(
              methodId: ProbeMethodId.mdnsMulticast,
              status: ProbeStatus.failed,
              detail: 'Timed out',
            ),
            ProbeMethodId.tcpDirect: const ProbeResult(
              methodId: ProbeMethodId.tcpDirect,
              status: ProbeStatus.passed,
              latencyMs: 14.0,
              detail: 'TCP pong',
            ),
            ProbeMethodId.adbReverseLoopback: const ProbeResult(
              methodId: ProbeMethodId.adbReverseLoopback,
              status: ProbeStatus.failed,
              detail: 'Refused',
            ),
          };

        final ProviderContainer container = ProviderContainer(
          overrides: <Override>[
            spikeProbeServiceProvider.overrideWithValue(fakeService),
          ],
        );
        addTearDown(container.dispose);

        final DiagnosticsController controller =
            container.read(diagnosticsControllerProvider.notifier);
        await controller.initialize();
        await controller.runAutoTest();

        final DiagnosticsState state =
            container.read(diagnosticsControllerProvider);
        expect(state.diagnosis, NetworkDiagnosis.multicastFilteredOnly);
        expect(state.recommendedMethod, ProbeMethodId.udpUnicast);
      },
    );

    test(
      'runAutoTest detects l2ClientIsolationSuspected when LAN fails',
      () async {
        final _FakeSpikeProbeService fakeService = _FakeSpikeProbeService();
        final ProviderContainer container = ProviderContainer(
          overrides: <Override>[
            spikeProbeServiceProvider.overrideWithValue(fakeService),
          ],
        );
        addTearDown(container.dispose);

        final DiagnosticsController controller =
            container.read(diagnosticsControllerProvider.notifier);
        await controller.runAutoTest();

        final DiagnosticsState state =
            container.read(diagnosticsControllerProvider);
        expect(state.diagnosis, NetworkDiagnosis.l2ClientIsolationSuspected);
        expect(state.recommendedMethod, isNull);
      },
    );

    test('toggleEchoListener, refreshShareBenchmark, and clearShareVaultTest',
        () async {
      final _FakeSpikeProbeService fakeService = _FakeSpikeProbeService();
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          spikeProbeServiceProvider.overrideWithValue(fakeService),
        ],
      );
      addTearDown(container.dispose);

      final DiagnosticsController controller =
          container.read(diagnosticsControllerProvider.notifier);

      await controller.toggleEchoListener();
      expect(
        container.read(diagnosticsControllerProvider).echoListening,
        isTrue,
      );
      expect(fakeService.echoRunning, isTrue);

      await controller.toggleEchoListener();
      expect(
        container.read(diagnosticsControllerProvider).echoListening,
        isFalse,
      );
      expect(fakeService.echoRunning, isFalse);

      await controller.refreshShareBenchmark();
      expect(
        container.read(diagnosticsControllerProvider).shareBenchmark.hasData,
        isTrue,
      );

      await controller.clearShareVaultTest();
      expect(fakeService.clearCalls, 1);
      expect(
        container.read(diagnosticsControllerProvider).shareBenchmark.hasData,
        isFalse,
      );
    });
  });

  group('SpikeTesterScreen widget', () {
    testWidgets(
      'renders methods, handles manual tap, Auto-Test All, and share benchmark',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(480, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final _FakeSpikeProbeService fakeService = _FakeSpikeProbeService()
          ..stubbedResults = <ProbeMethodId, ProbeResult>{
            ProbeMethodId.udpUnicast: const ProbeResult(
              methodId: ProbeMethodId.udpUnicast,
              status: ProbeStatus.passed,
              latencyMs: 5.5,
              detail: 'Pong from 192.168.1.10:45890',
            ),
          };

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              spikeProbeServiceProvider.overrideWithValue(fakeService),
            ],
            child: const MaterialApp(home: SpikeTesterScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Spike Tester'), findsOneWidget);
        expect(find.text('UDP Unicast'), findsOneWidget);
        expect(find.text('UDP Broadcast'), findsOneWidget);
        expect(find.text('mDNS Multicast'), findsOneWidget);
        expect(find.text('TCP Direct'), findsOneWidget);
        expect(find.text('ADB Reverse'), findsOneWidget);

        await tester.ensureVisible(find.text('TCP Direct'));
        await tester.tap(find.text('TCP Direct'));
        await tester.pump();

        await tester.ensureVisible(find.text('Auto-Test All'));
        await tester.tap(find.text('Auto-Test All'));
        await tester.pumpAndSettle();

        expect(find.text('BEST'), findsOneWidget);
        await tester.ensureVisible(find.text('sample.pdf'));
        expect(find.text('sample.pdf'), findsOneWidget);
        expect(find.text('PASS <300ms'), findsOneWidget);
      },
    );
  });
}
