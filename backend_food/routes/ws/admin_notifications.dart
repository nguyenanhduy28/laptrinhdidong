import 'dart:convert';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_frog_web_socket/dart_frog_web_socket.dart';
import '../../lib/admin_notifier.dart';

Future<Response> onRequest(RequestContext context) async {
  final handler = webSocketHandler((channel, protocol) {
    print('[WS ADMIN] Admin connected for notifications.');
    
    final sub = AdminNotifier.stream.listen((data) {
      channel.sink.add(jsonEncode(data));
    });

    channel.stream.listen(
      (message) {}, 
      onDone: () {
        print('[WS ADMIN] Disconnected.');
        sub.cancel();
      },
      onError: (e) {
        print('[WS ADMIN] Error: $e');
        sub.cancel();
      }
    );
  });
  return handler(context);
}
