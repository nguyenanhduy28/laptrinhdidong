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

  static String get _wsUrl {
    final baseUrl = ApiService.baseUrl.replaceFirst('http', 'ws');
    return '$baseUrl/ws/admin_notifications';
  }

  Stream<String> get stream => _streamController.stream;

  void connect() {
    if (_isConnected && _channel != null) return;
    try {
      _channel = WebSocketChannel.connect(Uri.parse(_wsUrl));
      _isConnected = true;
      _channel!.stream.listen((message) {
        _streamController.add(message);
      }, onDone: () {
        _isConnected = false;
        // Auto reconnect
        Future.delayed(const Duration(seconds: 5), () => connect());
      }, onError: (e) {
        _isConnected = false;
      });
    } catch (e) {
      _isConnected = false;
    }
  }

  void close() {
    _channel?.sink.close();
    _isConnected = false;
  }
}
