import 'dart:async';

import 'package:flutter/foundation.dart';

/// Live-sync event dispatched from SprintX Admin Portal over WebSocket
/// (`/api/v1/admin/ws/live`). Instantaneous updates reach Android, iOS & Web.
class LiveSyncEvent {
  const LiveSyncEvent({required this.type, required this.payload});

  final String type;
  final Map<String, dynamic> payload;
}

class LiveSyncService {
  LiveSyncService({this.wsUrl = 'ws://127.0.0.1:8000/api/v1/admin/ws/live'});

  final String wsUrl;
  final _controller = StreamController<LiveSyncEvent>.broadcast();

  Stream<LiveSyncEvent> get events => _controller.stream;

  void emitLocal(LiveSyncEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
    if (kDebugMode) {
      debugPrint('[LiveSync] ${event.type}: ${event.payload}');
    }
  }

  void dispose() {
    _controller.close();
  }
}
