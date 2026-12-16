import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:traydrop/features/diagnostics/domain/probe_models.dart';

abstract interface class SpikeProbeService {
  Future<NetworkSummary> loadNetworkSummary();

  Future<ShareBenchmarkRecord> loadShareBenchmark();

  Future<void> clearShareVaultTest();

  Future<ProbeResult> runProbe({
    required ProbeMethodId methodId,
    required String targetIp,
    int? portOverride,
    Duration timeout = const Duration(milliseconds: 1800),
  });

  Future<bool> startEchoListener({
    int udpPort = 45890,
    int tcpPort = 45891,
  });

  Future<void> stopEchoListener();
}

class PlatformSpikeProbeService implements SpikeProbeService {
  PlatformSpikeProbeService({
    MethodChannel? channel,
  }) : _channel = channel ??
            const MethodChannel('com.akashiverse.traydrop/spike');

  final MethodChannel _channel;
  final Random _random = Random();

  RawDatagramSocket? _echoUdpSocket;
  StreamSubscription<RawSocketEvent>? _echoUdpSub;
  ServerSocket? _echoTcpServer;
  StreamSubscription<Socket>? _echoTcpSub;

  @override
  Future<NetworkSummary> loadNetworkSummary() async {
    try {
      final Map<Object?, Object?>? raw =
          await _channel.invokeMapMethod<Object?, Object?>(
        'getNetworkInterfaces',
      );
      if (raw != null) {
        final List<String> ips = _stringList(raw['ips']);
        final List<String> interfaces = _stringList(raw['interfaces']);
        final String suggested =
            (raw['suggestedTargetIp'] as String?)?.trim() ?? '';
        if (ips.isNotEmpty || interfaces.isNotEmpty || suggested.isNotEmpty) {
          return NetworkSummary(
            ips: ips,
            interfaces: interfaces,
            suggestedTargetIp: suggested,
          );
        }
      }
    } on MissingPluginException catch (_) {
      // Fallback to dart:io enumeration below.
    } on PlatformException catch (_) {
      // Fallback to dart:io enumeration below.
    }

    try {
      final List<NetworkInterface> ifaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      final List<String> ips = <String>[];
      final List<String> names = <String>[];
      for (final NetworkInterface iface in ifaces) {
        names.add(iface.name);
        for (final InternetAddress addr in iface.addresses) {
          if (!addr.isLoopback) {
            ips.add(addr.address);
          }
        }
      }
      return NetworkSummary(
        ips: ips,
        interfaces: names,
        suggestedTargetIp: ips.isNotEmpty ? _suggestPeerIp(ips.first) : '',
      );
    } on SocketException catch (_) {
      return const NetworkSummary.empty();
    }
  }

  @override
  Future<ShareBenchmarkRecord> loadShareBenchmark() async {
    try {
      final Map<Object?, Object?>? raw =
          await _channel.invokeMapMethod<Object?, Object?>(
        'getShareBenchmark',
      );
      if (raw == null) {
        return const ShareBenchmarkRecord.empty();
      }
      return ShareBenchmarkRecord(
        hasData: (raw['hasData'] as bool?) ?? false,
        fileName: (raw['fileName'] as String?) ?? '',
        bytes: (raw['bytes'] as num?)?.toInt() ?? 0,
        elapsedMs: (raw['elapsedMs'] as num?)?.toDouble() ?? 0.0,
        fileCount: (raw['fileCount'] as num?)?.toInt() ?? 0,
        vaultFileCount: (raw['vaultFileCount'] as num?)?.toInt() ?? 0,
        vaultTotalBytes: (raw['vaultTotalBytes'] as num?)?.toInt() ?? 0,
        timestampMs: (raw['timestampMs'] as num?)?.toInt() ?? 0,
      );
    } on MissingPluginException catch (_) {
      return const ShareBenchmarkRecord.empty();
    } on PlatformException catch (_) {
      return const ShareBenchmarkRecord.empty();
    }
  }

  @override
  Future<void> clearShareVaultTest() async {
    try {
      await _channel.invokeMethod<void>('clearShareVaultTest');
    } on MissingPluginException catch (_) {
      // No-op in headless/test environments.
    } on PlatformException catch (_) {
      // No-op if native handler unavailable.
    }
  }

  @override
  Future<ProbeResult> runProbe({
    required ProbeMethodId methodId,
    required String targetIp,
    int? portOverride,
    Duration timeout = const Duration(milliseconds: 1800),
  }) async {
    final DateTime testedAt = DateTime.now();
    switch (methodId) {
      case ProbeMethodId.udpUnicast:
        final String trimmed = targetIp.trim();
        if (trimmed.isEmpty) {
          return ProbeResult(
            methodId: methodId,
            status: ProbeStatus.failed,
            detail: 'Enter a target peer IP first.',
            testedAt: testedAt,
          );
        }
        return _runUdpProbe(
          methodId: methodId,
          host: trimmed,
          port: portOverride ?? 45890,
          methodTag: 'udp_unicast',
          broadcast: false,
          acquireMulticastLock: false,
          timeout: timeout,
          testedAt: testedAt,
        );
      case ProbeMethodId.udpBroadcast:
        return _runUdpProbe(
          methodId: methodId,
          host: '255.255.255.255',
          port: portOverride ?? 45890,
          methodTag: 'udp_broadcast',
          broadcast: true,
          acquireMulticastLock: true,
          timeout: timeout,
          testedAt: testedAt,
        );
      case ProbeMethodId.mdnsMulticast:
        return _runUdpProbe(
          methodId: methodId,
          host: '224.0.0.251',
          port: portOverride ?? 5353,
          methodTag: 'mdns',
          broadcast: false,
          acquireMulticastLock: true,
          timeout: timeout,
          testedAt: testedAt,
        );
      case ProbeMethodId.tcpDirect:
        final String trimmed = targetIp.trim();
        if (trimmed.isEmpty) {
          return ProbeResult(
            methodId: methodId,
            status: ProbeStatus.failed,
            detail: 'Enter a target peer IP first.',
            testedAt: testedAt,
          );
        }
        return _runTcpProbe(
          methodId: methodId,
          host: trimmed,
          port: portOverride ?? 45891,
          methodTag: 'tcp',
          timeout: timeout,
          testedAt: testedAt,
        );
      case ProbeMethodId.adbReverseLoopback:
        return _runTcpProbe(
          methodId: methodId,
          host: '127.0.0.1',
          port: portOverride ?? 45891,
          methodTag: 'adb_reverse',
          timeout: timeout,
          testedAt: testedAt,
        );
    }
  }

  Future<ProbeResult> _runUdpProbe({
    required ProbeMethodId methodId,
    required String host,
    required int port,
    required String methodTag,
    required bool broadcast,
    required bool acquireMulticastLock,
    required Duration timeout,
    required DateTime testedAt,
  }) async {
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? sub;
    final String nonce = _nextNonce();
    final Stopwatch stopwatch = Stopwatch()..start();
    bool lockAcquired = false;

    try {
      if (acquireMulticastLock) {
        lockAcquired = await _setMulticastLock(true);
      }

      final InternetAddress destination = InternetAddress(host);
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      if (broadcast) {
        socket.broadcastEnabled = true;
      }

      final Completer<ProbeResult> completer = Completer<ProbeResult>();
      sub = socket.listen(
        (RawSocketEvent event) {
          if (event != RawSocketEvent.read || completer.isCompleted) {
            return;
          }
          final Datagram? datagram = socket?.receive();
          if (datagram == null) {
            return;
          }
          final String text =
              utf8.decode(datagram.data, allowMalformed: true).trim();
          if (text.startsWith('TRAYDROP_PONG:$nonce')) {
            stopwatch.stop();
            final String peer =
                '${datagram.address.address}:${datagram.port}';
            completer.complete(
              ProbeResult(
                methodId: methodId,
                status: ProbeStatus.passed,
                latencyMs: stopwatch.elapsedMicroseconds / 1000.0,
                detail: 'Pong from $peer',
                peerAddress: peer,
                testedAt: testedAt,
              ),
            );
          }
        },
        onError: (Object error) {
          if (!completer.isCompleted) {
            completer.complete(
              ProbeResult(
                methodId: methodId,
                status: ProbeStatus.failed,
                detail: 'Socket error: $error',
                testedAt: testedAt,
              ),
            );
          }
        },
      );

      final List<int> payload =
          utf8.encode('TRAYDROP_PING:$nonce:$methodTag\n');
      final int sent = socket.send(payload, destination, port);
      if (sent <= 0) {
        return ProbeResult(
          methodId: methodId,
          status: ProbeStatus.failed,
          detail: 'Failed to send datagram to $host:$port',
          testedAt: testedAt,
        );
      }

      return await completer.future.timeout(
        timeout,
        onTimeout: () {
          return ProbeResult(
            methodId: methodId,
            status: ProbeStatus.failed,
            detail: 'Timed out after ${timeout.inMilliseconds}ms ($host:$port)',
            testedAt: testedAt,
          );
        },
      );
    } on SocketException catch (e) {
      return ProbeResult(
        methodId: methodId,
        status: ProbeStatus.failed,
        detail: 'SocketException: ${e.message}',
        testedAt: testedAt,
      );
    } on ArgumentError catch (e) {
      return ProbeResult(
        methodId: methodId,
        status: ProbeStatus.failed,
        detail: 'Invalid address: ${e.message}',
        testedAt: testedAt,
      );
    } finally {
      await sub?.cancel();
      socket?.close();
      if (lockAcquired) {
        await _setMulticastLock(false);
      }
    }
  }

  Future<ProbeResult> _runTcpProbe({
    required ProbeMethodId methodId,
    required String host,
    required int port,
    required String methodTag,
    required Duration timeout,
    required DateTime testedAt,
  }) async {
    Socket? socket;
    StreamSubscription<List<int>>? sub;
    final String nonce = _nextNonce();
    final Stopwatch stopwatch = Stopwatch()..start();

    try {
      socket = await Socket.connect(host, port, timeout: timeout);
      final Completer<ProbeResult> completer = Completer<ProbeResult>();
      final StringBuffer buffer = StringBuffer();

      sub = socket.listen(
        (List<int> data) {
          if (completer.isCompleted) {
            return;
          }
          buffer.write(utf8.decode(data, allowMalformed: true));
          final String current = buffer.toString();
          if (current.contains('TRAYDROP_PONG:$nonce')) {
            stopwatch.stop();
            completer.complete(
              ProbeResult(
                methodId: methodId,
                status: ProbeStatus.passed,
                latencyMs: stopwatch.elapsedMicroseconds / 1000.0,
                detail: 'TCP pong from $host:$port',
                peerAddress: '$host:$port',
                testedAt: testedAt,
              ),
            );
          }
        },
        onError: (Object error) {
          if (!completer.isCompleted) {
            completer.complete(
              ProbeResult(
                methodId: methodId,
                status: ProbeStatus.failed,
                detail: 'TCP error: $error',
                testedAt: testedAt,
              ),
            );
          }
        },
        onDone: () {
          if (!completer.isCompleted) {
            completer.complete(
              ProbeResult(
                methodId: methodId,
                status: ProbeStatus.failed,
                detail: 'Connection closed before pong ($host:$port)',
                testedAt: testedAt,
              ),
            );
          }
        },
      );

      socket.write('TRAYDROP_PING:$nonce:$methodTag\n');
      await socket.flush();

      return await completer.future.timeout(
        timeout,
        onTimeout: () {
          return ProbeResult(
            methodId: methodId,
            status: ProbeStatus.failed,
            detail: 'Timed out after ${timeout.inMilliseconds}ms ($host:$port)',
            testedAt: testedAt,
          );
        },
      );
    } on SocketException catch (e) {
      return ProbeResult(
        methodId: methodId,
        status: ProbeStatus.failed,
        detail: 'TCP connect failed: ${e.message}',
        testedAt: testedAt,
      );
    } on TimeoutException catch (_) {
      return ProbeResult(
        methodId: methodId,
        status: ProbeStatus.failed,
        detail: 'TCP connect timed out ($host:$port)',
        testedAt: testedAt,
      );
    } finally {
      await sub?.cancel();
      await socket?.close();
    }
  }

  @override
  Future<bool> startEchoListener({
    int udpPort = 45890,
    int tcpPort = 45891,
  }) async {
    await stopEchoListener();
    try {
      final RawDatagramSocket udp = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        udpPort,
      );
      _echoUdpSocket = udp;
      _echoUdpSub = udp.listen((RawSocketEvent event) {
        if (event != RawSocketEvent.read) {
          return;
        }
        final Datagram? datagram = udp.receive();
        if (datagram == null) {
          return;
        }
        final String msg =
            utf8.decode(datagram.data, allowMalformed: true).trim();
        if (msg.startsWith('TRAYDROP_PING:')) {
          final List<String> parts = msg.split(':');
          final String nonce = parts.length > 1 ? parts[1] : '0';
          final String method = parts.length > 2 ? parts[2] : 'udp';
          final List<int> reply =
              utf8.encode('TRAYDROP_PONG:$nonce:$method:phone\n');
          udp.send(reply, datagram.address, datagram.port);
        }
      });

      final ServerSocket tcp = await ServerSocket.bind(
        InternetAddress.anyIPv4,
        tcpPort,
      );
      _echoTcpServer = tcp;
      _echoTcpSub = tcp.listen((Socket client) {
        unawaited(_handleTcpEchoClient(client));
      });

      return true;
    } on SocketException catch (_) {
      await stopEchoListener();
      return false;
    }
  }

  Future<void> _handleTcpEchoClient(Socket client) async {
    StreamSubscription<List<int>>? sub;
    try {
      final Completer<void> done = Completer<void>();
      final StringBuffer buffer = StringBuffer();
      sub = client.listen(
        (List<int> data) {
          buffer.write(utf8.decode(data, allowMalformed: true));
          final String msg = buffer.toString().trim();
          if (msg.startsWith('TRAYDROP_PING:')) {
            final List<String> parts = msg.split(':');
            final String nonce = parts.length > 1 ? parts[1] : '0';
            final String method = parts.length > 2 ? parts[2] : 'tcp';
            client.write('TRAYDROP_PONG:$nonce:$method:phone\n');
            if (!done.isCompleted) {
              done.complete();
            }
          }
        },
        onError: (Object _) {
          if (!done.isCompleted) {
            done.complete();
          }
        },
        onDone: () {
          if (!done.isCompleted) {
            done.complete();
          }
        },
      );
      await done.future.timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
    } on Object catch (_) {
      // Ignore client read errors.
    } finally {
      await sub?.cancel();
      await client.close();
    }
  }

  @override
  Future<void> stopEchoListener() async {
    await _echoUdpSub?.cancel();
    _echoUdpSub = null;
    _echoUdpSocket?.close();
    _echoUdpSocket = null;

    await _echoTcpSub?.cancel();
    _echoTcpSub = null;
    await _echoTcpServer?.close();
    _echoTcpServer = null;
  }

  Future<bool> _setMulticastLock(bool acquire) async {
    try {
      final bool? result = await _channel.invokeMethod<bool>(
        acquire ? 'acquireMulticastLock' : 'releaseMulticastLock',
      );
      return result ?? false;
    } on MissingPluginException catch (_) {
      return false;
    } on PlatformException catch (_) {
      return false;
    }
  }

  String _nextNonce() {
    final int value = _random.nextInt(0x7FFFFFFF);
    return value.toRadixString(16);
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List<Object?>) {
      return const <String>[];
    }
    return raw.whereType<String>().toList(growable: false);
  }

  static String _suggestPeerIp(String localIp) {
    final List<String> parts = localIp.split('.');
    if (parts.length != 4) {
      return '';
    }
    return '${parts[0]}.${parts[1]}.${parts[2]}.10';
  }
}
