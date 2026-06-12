import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../config/environment.dart';
import '../../../core/services/api_client.dart';

/// Teacher DM: REST list + optional WebSocket (`WS_BASE_URL`).
class MessagesService {
  MessagesService(this._api);

  final ApiClient _api;

  WebSocketChannel? _channel;

  Stream<dynamic>? get stream => _channel?.stream;

  Future<List<Map<String, dynamic>>> listConversations() async {
    final data = await _api.getJson('/api/teacher/messages/conversations');
    final items = (data['items'] as List<dynamic>?) ?? const [];
    return items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
  }

  void connect(String jwt) {
    final url = Uri.parse('${Environment.wsBaseUrl}/chat?token=$jwt');
    _channel = WebSocketChannel.connect(url);
  }

  void send(String text, {required int toUserId}) {
    _channel?.sink.add('{"to":$toUserId,"text":${_q(text)}}');
  }

  Future<void> close() async {
    await _channel?.sink.close();
    _channel = null;
  }

  String _q(String s) => '"${s.replaceAll('\\', '\\\\').replaceAll('"', '\\"')}"';
}
