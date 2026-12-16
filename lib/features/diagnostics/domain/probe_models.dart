import 'package:flutter/foundation.dart';

enum ProbeMethodId {
  udpUnicast,
  udpBroadcast,
  mdnsMulticast,
  tcpDirect,
  adbReverseLoopback,
}

enum ProbeStatus {
  idle,
  running,
  passed,
  failed,
}

@immutable
class ProbeMethodSpec {
  const ProbeMethodSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.defaultPort,
    required this.requiresTargetIp,
  });

  final ProbeMethodId id;
  final String title;
  final String subtitle;
  final int defaultPort;
  final bool requiresTargetIp;
}

const List<ProbeMethodSpec> kProbeMethods = <ProbeMethodSpec>[
  ProbeMethodSpec(
    id: ProbeMethodId.udpUnicast,
    title: 'UDP Unicast',
    subtitle: 'Direct datagram ping to peer IP:45890',
    defaultPort: 45890,
    requiresTargetIp: true,
  ),
  ProbeMethodSpec(
    id: ProbeMethodId.udpBroadcast,
    title: 'UDP Broadcast',
    subtitle: 'LAN broadcast 255.255.255.255:45890',
    defaultPort: 45890,
    requiresTargetIp: false,
  ),
  ProbeMethodSpec(
    id: ProbeMethodId.mdnsMulticast,
    title: 'mDNS Multicast',
    subtitle: 'Multicast group 224.0.0.251:5353',
    defaultPort: 5353,
    requiresTargetIp: false,
  ),
  ProbeMethodSpec(
    id: ProbeMethodId.tcpDirect,
    title: 'TCP Direct',
    subtitle: 'Direct TCP handshake + ping on port 45891',
    defaultPort: 45891,
    requiresTargetIp: true,
  ),
  ProbeMethodSpec(
    id: ProbeMethodId.adbReverseLoopback,
    title: 'ADB Reverse',
    subtitle: 'USB loopback 127.0.0.1:45891',
    defaultPort: 45891,
    requiresTargetIp: false,
  ),
];

@immutable
class ProbeResult {
  const ProbeResult({
    required this.methodId,
    required this.status,
    this.latencyMs,
    this.detail = '',
    this.peerAddress,
    this.testedAt,
  });

  final ProbeMethodId methodId;
  final ProbeStatus status;
  final double? latencyMs;
  final String detail;
  final String? peerAddress;
  final DateTime? testedAt;

  ProbeResult copyWith({
    ProbeMethodId? methodId,
    ProbeStatus? status,
    double? latencyMs,
    bool clearLatency = false,
    String? detail,
    String? peerAddress,
    bool clearPeerAddress = false,
    DateTime? testedAt,
    bool clearTestedAt = false,
  }) {
    return ProbeResult(
      methodId: methodId ?? this.methodId,
      status: status ?? this.status,
      latencyMs: clearLatency ? null : (latencyMs ?? this.latencyMs),
      detail: detail ?? this.detail,
      peerAddress:
          clearPeerAddress ? null : (peerAddress ?? this.peerAddress),
      testedAt: clearTestedAt ? null : (testedAt ?? this.testedAt),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ProbeResult &&
        other.methodId == methodId &&
        other.status == status &&
        other.latencyMs == latencyMs &&
        other.detail == detail &&
        other.peerAddress == peerAddress &&
        other.testedAt == testedAt;
  }

  @override
  int get hashCode => Object.hash(
        methodId,
        status,
        latencyMs,
        detail,
        peerAddress,
        testedAt,
      );
}

@immutable
class ShareBenchmarkRecord {
  const ShareBenchmarkRecord({
    required this.hasData,
    required this.fileName,
    required this.bytes,
    required this.elapsedMs,
    required this.fileCount,
    required this.vaultFileCount,
    required this.vaultTotalBytes,
    required this.timestampMs,
  });

  const ShareBenchmarkRecord.empty()
      : hasData = false,
        fileName = '',
        bytes = 0,
        elapsedMs = 0,
        fileCount = 0,
        vaultFileCount = 0,
        vaultTotalBytes = 0,
        timestampMs = 0;

  final bool hasData;
  final String fileName;
  final int bytes;
  final double elapsedMs;
  final int fileCount;
  final int vaultFileCount;
  final int vaultTotalBytes;
  final int timestampMs;

  bool get under300Ms => hasData && elapsedMs <= 300.0;
}

@immutable
class NetworkSummary {
  const NetworkSummary({
    required this.ips,
    required this.interfaces,
    required this.suggestedTargetIp,
  });

  const NetworkSummary.empty()
      : ips = const <String>[],
        interfaces = const <String>[],
        suggestedTargetIp = '';

  final List<String> ips;
  final List<String> interfaces;
  final String suggestedTargetIp;
}

enum NetworkDiagnosis {
  unknown,
  directLanReady,
  multicastFilteredOnly,
  l2ClientIsolationSuspected,
  usbOrLoopbackReady,
}
