import 'dart:async';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'api_service.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  WebSocketChannel? _channel;
  final StreamController<String> _streamController = StreamController.broadcast();
  bool _isConnected = false;

  // URL kết nối tới route thông báo shipper
  static String get _wsUrl {
    final baseUrl = ApiService.baseUrl.replaceFirst('http', 'ws');
    return '$baseUrl/ws/shipper_notifications';
  }

  Stream<String> get stream => _streamController.stream;

  void connect() {
    if (_isConnected && _channel != null) return;
    
    try {
      print("🔌 Shipper Socket Connecting: $_wsUrl");
      _channel = WebSocketChannel.connect(Uri.parse(_wsUrl));
      _isConnected = true;

      _channel!.stream.listen(
        (message) {
          _streamController.add(message);
        },
        onDone: () {
          print("❌ Shipper Socket Disconnected.");
          _isConnected = false;
          _channel = null;
          // Tự động kết nối lại sau 5s
          Future.delayed(const Duration(seconds: 5), () => connect());
        },
        onError: (error) {
          print("❌ Shipper Socket Error: $error");
          _isConnected = false;
          _channel = null;
        },
      );
    } catch (e) {
      print("❌ Socket Init Error: $e");
      _isConnected = false;
    }
  }

  void close() {
    _channel?.sink.close();
    _isConnected = false;
  }
}
