import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  final params = context.request.uri.queryParameters;
  final userIdStr = params['user_id'];

  if (userIdStr == null) {
    return Response.json(statusCode: HttpStatus.badRequest, body: {'message': 'Thiếu user_id'});
  }

  try {
    final db = context.read<MySqlConnection>();
    
    // Helper xử lý Blob
    String _parseString(dynamic field) {
      if (field == null) return '';
      if (field is Blob) {
        try { return field.toString(); } catch (_) { return ''; }
      }
      return field.toString();
    }

    final results = await db.query(
      'SELECT user_id, sender_role, message, created_at FROM chat_messages WHERE user_id = ? ORDER BY created_at ASC',
      [userIdStr],
    );

    final messages = results.map((row) {
      return {
        'sender_id': row['user_id'], 
        'sender_role': _parseString(row['sender_role']),
        'message': _parseString(row['message']),
        'created_at': row['created_at'].toString(),
      };
    }).toList();

    return Response.json(body: {'messages': messages});
  } catch (e) {
    print("[LỖI /chat/history] $e");
    return Response.json(statusCode: 500, body: {'message': 'Lỗi truy vấn lịch sử chat.'});
  }
}
