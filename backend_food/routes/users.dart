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
      if (field is Blob) return field.toString();
      return field.toString();
    }

    final results = await db.query('SELECT id, username, full_name, role, phone_number, address FROM users');

    final users = results.map((row) => {
      'id': row['id'],
      'username': _parseString(row['username']),
      'full_name': _parseString(row['full_name']),
      'role': _parseString(row['role']),
      'phone_number': _parseString(row['phone_number']),
      'address': _parseString(row['address']),
    }).toList();

    return Response.json(body: {'users': users});
  } on MySqlException catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi DB: $e'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi Server: $e'});
  }
}
