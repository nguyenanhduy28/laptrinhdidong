import 'dart:async';

class ShipperNotifier {
  static final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();

  static Stream<Map<String, dynamic>> get stream => _controller.stream;

  static void notifyNewOrder(Map<String, dynamic> orderData) {
    _controller.add({
      'type': 'new_order',
      'order': orderData,
      'timestamp': DateTime.now().toIso8601String(),
    });
    print('[SHIPPER NOTIFIER] Đã bắn thông báo đơn hàng mới #${orderData['id']}');
  }
}
