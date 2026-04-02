import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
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

    final results = await db.query('''
      SELECT u.id, u.full_name, u.phone_number, MAX(c.created_at) as last_msg_time
      FROM chat_messages c
      JOIN users u ON c.user_id = u.id
      GROUP BY u.id, u.full_name, u.phone_number
      ORDER BY last_msg_time DESC
    ''');

    final conversations = results.map((row) {
      return {
        'user_id': row['id'],
        'full_name': _parseString(row['full_name']),
        'phone_number': _parseString(row['phone_number']),
        'last_msg_time': row['last_msg_time'].toString(),
      };
    }).toList();

    return Response.json(body: {'conversations': conversations});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}
