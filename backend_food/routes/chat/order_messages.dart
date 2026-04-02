import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  final params = context.request.uri.queryParameters;
  final orderId = params['order_id'];

  if (orderId == null) {
    return Response.json(
      statusCode: HttpStatus.badRequest,
      body: {'message': 'Thiếu order_id'},
    );
  }

  try {
    final db = context.read<MySqlConnection>();
    
    // Helper xử lý Blob (nếu có)
    String _parseString(dynamic field) => (field is Blob ? field.toString() : field.toString());

    final results = await db.query(
      'SELECT sender_id, sender_role, message, created_at FROM order_messages WHERE order_id = ? ORDER BY created_at ASC',
      [orderId],
    );

    final messages = results.map((row) {
      return {
        'sender_id': row['sender_id'], 
        'sender_role': _parseString(row['sender_role']),
        'message': _parseString(row['message']),
        'created_at': row['created_at'].toString(),
      };
    }).toList();

    return Response.json(body: {'messages': messages});
  } catch (e) {
    print("[LỖI /chat/order_messages] $e");
    return Response.json(
      statusCode: HttpStatus.internalServerError,
      body: {'message': 'Lỗi truy vấn lịch sử chat đơn hàng: $e'},
    );
  }
}
