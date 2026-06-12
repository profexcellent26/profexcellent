import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

class LiveChatService {
  LiveChatService();

  static const String _baseWsUrl = String.fromEnvironment(
    'LIVE_CHAT_WS_URL',
    defaultValue: 'ws://localhost:3001',
  );

  final StreamController<Map<String, dynamic>> _events =
      StreamController.broadcast();
  WebSocketChannel? _channel;
  StreamSubscription? _channelSub;
  Timer? _reconnectTimer;

  bool _shouldReconnect = false;
  String _streamKey = '';
  String _token = '';
  int _reconnectAttempt = 0;

  Stream<Map<String, dynamic>> get events => _events.stream;
  bool get connected => _channel != null;

  Future<void> connect({
    required String streamKey,
    required String accessToken,
  }) async {
    _streamKey = streamKey.trim();
    _token = accessToken.trim();
    if (_streamKey.isEmpty || _token.isEmpty) return;
    _shouldReconnect = true;
    _connectNow();
  }

  void _connectNow() {
    _reconnectTimer?.cancel();
    _disposeChannelOnly();
    final uri = Uri.parse(_baseWsUrl).replace(queryParameters: {
      'token': _token,
      'stream_key': _streamKey,
    });
    try {
      final ch = WebSocketChannel.connect(uri);
      _channel = ch;
      _channelSub = ch.stream.listen(
        (dynamic data) {
          final map = _asMap(data);
          if (map != null) {
            _events.add(map);
          }
        },
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );
      _reconnectAttempt = 0;
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void sendMessage(String message) {
    final text = message.trim();
    if (text.isEmpty) return;
    _send({
      'type': 'message',
      'message': text,
    });
  }

  void sendRaiseHand(String studentName) {
    final name = studentName.trim();
    if (name.isEmpty) return;
    _send({
      'type': 'raise_hand',
      'student_name': name,
    });
  }

  void muteUser(int userId) {
    _send({'type': 'mute_user', 'user_id': userId});
  }

  void unmuteUser(int userId) {
    _send({'type': 'unmute_user', 'user_id': userId});
  }

  void deleteMessage(String messageId) {
    _send({'type': 'delete_message', 'message_id': messageId});
  }

  void _send(Map<String, dynamic> payload) {
    final ch = _channel;
    if (ch == null) return;
    ch.sink.add(jsonEncode(payload));
  }

  Map<String, dynamic>? _asMap(dynamic data) {
    try {
      final decoded = jsonDecode('$data');
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  void _scheduleReconnect() {
    _disposeChannelOnly();
    if (!_shouldReconnect || _streamKey.isEmpty || _token.isEmpty) return;
    final waitSeconds = (1 << _reconnectAttempt).clamp(1, 10);
    _reconnectAttempt = (_reconnectAttempt + 1).clamp(0, 10);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: waitSeconds), _connectNow);
  }

  Future<void> disconnect() async {
    _shouldReconnect = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _channelSub?.cancel();
    _channelSub = null;
    await _channel?.sink.close();
    _channel = null;
  }

  void _disposeChannelOnly() {
    _channelSub?.cancel();
    _channelSub = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    disconnect();
    _events.close();
  }
}
