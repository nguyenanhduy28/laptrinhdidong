import 'dart:async';
import 'dart:convert';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_frog_web_socket/dart_frog_web_socket.dart';
import '../../../lib/order_notification.dart';

Future<Response> onRequest(RequestContext context, String orderId) async {
  final handler = webSocketHandler((channel, protocol) {
    print('[WS TRACKING] Client đã kết nối để theo dõi đơn hàng: $orderId');

    // Lắng nghe Stream nội bộ từ OrderNotification
    final subscription = OrderNotification.stream.listen((data) {
      // Chỉ gửi thông báo nếu order_id trùng khớp
      if (data['order_id'] == orderId) {
        channel.sink.add(jsonEncode(data));
      }
    });

    // Lắng nghe từ phía client (nếu cần, ví dụ client ping)
    channel.stream.listen(
      (message) {
         // Hiện tại không cần xử lý tin nhắn từ client gửi lên kênh tracking
      },
      onDone: () {
        print('[WS TRACKING] Client ngắt kết nối: $orderId');
        subscription.cancel(); // Hủy đăng ký stream khi client thoát
      },
      onError: (e) {
        print('[WS TRACKING] Lỗi: $e');
        subscription.cancel();
      },
    );
  });

  return handler(context);
}
