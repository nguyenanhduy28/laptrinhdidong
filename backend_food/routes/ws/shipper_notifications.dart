import 'dart:convert';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_frog_web_socket/dart_frog_web_socket.dart';
import '../../lib/shipper_notifier.dart';

Future<Response> onRequest(RequestContext context) async {
  final handler = webSocketHandler((channel, protocol) {
    print('[WS SHIPPER] Shipper đã kết nối nhận thông báo.');

    // Lắng nghe stream thông báo đơn hàng mới
    final subscription = ShipperNotifier.stream.listen((data) {
      channel.sink.add(jsonEncode(data));
    });

    channel.stream.listen(
      (message) {}, // Không cần xử lý tin nhắn từ shipper gửi lên kênh này
      onDone: () {
        print('[WS SHIPPER] Shipper ngắt kết nối.');
        subscription.cancel();
      },
      onError: (e) {
        print('[WS SHIPPER] Lỗi: $e');
        subscription.cancel();
      },
    );
  });

  return handler(context);
}
