import 'dart:async';

class OrderNotification {
  static final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();

  static Stream<Map<String, dynamic>> get stream => _controller.stream;

  static void notify(String orderId, String newStatus) {
    _controller.add({
      'order_id': orderId,
      'status': newStatus,
      'updated_at': DateTime.now().toIso8601String(),
    });
    print('[NOTIFICATION] Đã bắn thông báo cập nhật cho đơn $orderId: $newStatus');
  }
}
