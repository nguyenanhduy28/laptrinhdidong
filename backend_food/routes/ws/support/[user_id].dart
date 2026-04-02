import 'dart:convert';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_frog_web_socket/dart_frog_web_socket.dart';
import 'package:mysql1/mysql1.dart';

// Key: user_id, Value: List of channels (User + Admins)
final Map<String, List<WebSocketChannel>> _supportConnections = {};

Future<Response> onRequest(RequestContext context, String userId) async {
  final db = context.read<MySqlConnection>();

  final handler = webSocketHandler((channel, protocol) {
    print('[WS SUPPORT] Kết nối tới hộp thư của user: $userId');
    _supportConnections.putIfAbsent(userId, () => []).add(channel);

    channel.stream.listen(
      (message) async {
        print('[WS SUPPORT] Msg ($userId): $message');
        
        Map<String, dynamic> data;
        try {
          data = jsonDecode(message as String);
        } catch (e) {
          return;
        }

        // Lưu vào bảng chat_messages (User <-> Admin)
        try {
          await db.query(
            'INSERT INTO chat_messages (user_id, sender_role, message) VALUES (?, ?, ?)',
            [userId, data['sender_role'], data['message']],
          );
        } catch (e) {
          print('[WS SUPPORT] DB Error: $e');
        }

        // Broadcast cho các client khác trong room này (User + Admin)
        for (final other in _supportConnections[userId]!) {
          if (other != channel) {
            other.sink.add(message);
          }
        }
      },
      onDone: () {
        _supportConnections[userId]?.remove(channel);
      },
    );
  });

  return handler(context);
}
