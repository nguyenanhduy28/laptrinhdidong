import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  try {
    final db = context.read<MySqlConnection>();

    final results = await db.query(
      '''
      SELECT DISTINCT u.id, u.full_name, u.username 
      FROM users u
      JOIN chat_messages cm ON u.id = cm.user_id 
      WHERE u.role = 'user'
      '''
    );

    final users = results.map((row) {
      return {
        'id': row['id'],
        'full_name': row['full_name'],
        'username': row['username'],
      };
    }).toList();

    return Response.json(body: {'users': users});
  } on MySqlException catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi DB: $e'});
  }
}
