import 'dart:convert';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_frog_web_socket/dart_frog_web_socket.dart';
import 'package:mysql1/mysql1.dart';

// Biến toàn cục để quản lý các kết nối WebSocket đang hoạt động.
// Key là order_id (dưới dạng String), Value là danh sách các kênh kết nối.
final Map<String, List<WebSocketChannel>> _connections = {};

Future<Response> onRequest(RequestContext context, String orderId) async {
  // Lấy kết nối CSDL từ middleware
  final db = context.read<MySqlConnection>();

  // Sử dụng webSocketHandler để nâng cấp kết nối từ HTTP sang WebSocket
  final handler = webSocketHandler((channel, protocol) {
    print('[WS] Client đã kết nối tới phòng chat của đơn hàng: $orderId');

    // Thêm kênh kết nối mới vào danh sách quản lý
    _connections.putIfAbsent(orderId, () => []).add(channel);

    // Lắng nghe các tin nhắn đến từ client này
    channel.stream.listen(
      (message) async {
        print('[WS] Nhận được tin nhắn cho đơn hàng $orderId: "$message"');
        
        Map<String, dynamic> data;
        try {
          // Client phải gửi lên một chuỗi JSON hợp lệ
          data = jsonDecode(message as String);
        } catch (e) {
          print('[WS] Lỗi: Tin nhắn nhận được không phải là JSON. Nội dung: "$message"');
          return; // Bỏ qua tin nhắn không hợp lệ
        }

        // Lưu tin nhắn vào database
        try {
          await db.query(
            'INSERT INTO order_messages (order_id, sender_id, sender_role, message) VALUES (?, ?, ?, ?)',
            [orderId, data['sender_id'], data['sender_role'], data['message']],
          );
        } on MySqlException catch (e) {
          print('[WS] Lỗi DATABASE: Không thể lưu tin nhắn. Lỗi: $e');
          // Có thể gửi lại thông báo lỗi cho người gửi nếu cần
          channel.sink.add(jsonEncode({'error': 'Không thể gửi tin nhắn, lỗi server.'}));
          return;
        }

        // Gửi tin nhắn đến tất cả các client khác trong cùng phòng chat
        for (final otherChannel in _connections[orderId]!) {
          if (otherChannel != channel) {
            otherChannel.sink.add(message);
          }
        }
      },
      // Xử lý khi client ngắt kết nối
      onDone: () {
        print('[WS] Client đã ngắt kết nối khỏi phòng chat của đơn hàng: $orderId');
        _connections[orderId]?.remove(channel);
        // Nếu không còn ai trong phòng, xóa phòng chat để giải phóng bộ nhớ
        if (_connections[orderId]?.isEmpty ?? false) {
          _connections.remove(orderId);
        }
      },
      onError: (error) {
        print('[WS] Có lỗi xảy ra với kết nối WebSocket: $error');
      },
    );
  });

  return handler(context);
}
