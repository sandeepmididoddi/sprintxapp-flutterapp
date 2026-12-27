import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Live-sync event dispatched from SprintX Admin Portal over WebSocket
/// (`/api/v1/admin/ws/live`). Instantaneous updates reach Android, iOS & Web.
class LiveSyncEvent {
  const LiveSyncEvent({required this.type, required this.payload});

  final String type;
  final Map<String, dynamic> payload;
}

String _defaultLiveWsUrl() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    // Android emulator reaches host machine localhost via 10.0.2.2.
    return 'ws://10.0.2.2:8000/api/v1/admin/ws/live';
  }
  return 'ws://127.0.0.1:8000/api/v1/admin/ws/live';
}

class LiveSyncService {
  LiveSyncService({String? wsUrl}) : wsUrl = wsUrl ?? _defaultLiveWsUrl();

  final String wsUrl;
  final _controller = StreamController<LiveSyncEvent>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  bool _disposed = false;
  bool _connected = false;

  bool get isConnected => _connected;
  Stream<LiveSyncEvent> get events => _controller.stream;

  void connect() {
    if (_disposed || _connected) return;
    _sub?.cancel();
    _channel?.sink.close();
    try {
      final channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      _channel = channel;
      _connected = true;
      _sub = channel.stream.listen(
        (raw) {
          if (raw is! String) return;
          try {
            final decoded = jsonDecode(raw);
            if (decoded is Map<String, dynamic>) {
              final type = decoded['type']?.toString() ?? 'unknown';
              final payload = decoded['payload'] is Map<String, dynamic>
                  ? decoded['payload'] as Map<String, dynamic>
                  : <String, dynamic>{};
              if (!_controller.isClosed) {
                _controller.add(LiveSyncEvent(type: type, payload: payload));
              }
            }
          } catch (_) {
            // Ignore malformed messages safely.
          }
        },
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: false,
      );
      _pingTimer?.cancel();
      _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          _channel?.sink.add('ping');
        } catch (_) {}
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[LiveSync] connect failed: $e');
      }
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _connected = false;
    _pingTimer?.cancel();
    if (_disposed) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), connect);
  }

  void emitLocal(LiveSyncEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _pingTimer?.cancel();
    _sub?.cancel();
    _channel?.sink.close();
    _controller.close();
  }
}

final liveSyncProvider = Provider<LiveSyncService>((ref) {
  final service = LiveSyncService();
  // Avoid opening real network sockets during widget tests.
  final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
  if (!isTest) {
    service.connect();
  }
  ref.onDispose(service.dispose);
  return service;
});
