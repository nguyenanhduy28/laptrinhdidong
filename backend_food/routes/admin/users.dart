import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';
import 'package:bcrypt/bcrypt.dart';

Future<Response> onRequest(RequestContext context) async {
  final db = context.read<MySqlConnection>();

  switch (context.request.method) {
    case HttpMethod.get:
      return _onGet(context, db);
    case HttpMethod.post:
      return _onPost(context, db);
    case HttpMethod.put:
      return _onPut(context, db);
    case HttpMethod.delete:
      return _onDelete(context, db);
    default:
      return Response(statusCode: HttpStatus.methodNotAllowed);
  }
}

Future<Response> _onGet(RequestContext context, MySqlConnection db) async {
  try {
    final results = await db.query('SELECT id, username, full_name, role, phone_number, address FROM users ORDER BY id DESC');
    final users = results.map((row) => {
      'id': row['id'],
      'username': row['username'].toString(),
      'full_name': row['full_name']?.toString() ?? '',
      'role': row['role'].toString(),
      'phone_number': row['phone_number']?.toString() ?? '',
      'address': row['address']?.toString() ?? '',
    }).toList();
    return Response.json(body: {'users': users});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}

Future<Response> _onPost(RequestContext context, MySqlConnection db) async {
  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final username = body['username'];
    final password = body['password'];
    final role = body['role'] ?? 'user';
    final fullName = body['full_name'];

    if (username == null || password == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu thông tin'});
    }

    final hash = BCrypt.hashpw(password, BCrypt.gensalt());
    
    await db.query(
      'INSERT INTO users (username, password, role, full_name) VALUES (?, ?, ?, ?)',
      [username, hash, role, fullName],
    );

    return Response.json(body: {'message': 'Tạo user thành công'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}

Future<Response> _onPut(RequestContext context, MySqlConnection db) async {
  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final id = body['id'];
    final fullName = body['full_name'];
    final role = body['role'];
    final password = body['password']; // Nếu có gửi password mới

    if (id == null) return Response.json(statusCode: 400, body: {'message': 'Thiếu ID'});

    var query = 'UPDATE users SET full_name = ?, role = ?';
    var params = [fullName, role];

    if (password != null && password.toString().isNotEmpty) {
      final hash = BCrypt.hashpw(password, BCrypt.gensalt());
      query += ', password = ?';
      params.add(hash);
    }

    query += ' WHERE id = ?';
    params.add(id);

    await db.query(query, params);
    return Response.json(body: {'message': 'Cập nhật thành công'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}

Future<Response> _onDelete(RequestContext context, MySqlConnection db) async {
  try {
    final params = context.request.uri.queryParameters;
    final id = params['id'];
    if (id == null) return Response.json(statusCode: 400, body: {'message': 'Thiếu ID'});

    // Xóa dữ liệu liên quan (Shipper, Chat, Orders...) nếu cần thiết
    // Ở đây xóa đơn giản bảng users
    await db.query('DELETE FROM users WHERE id = ?', [id]);
    
    return Response.json(body: {'message': 'Đã xóa user'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}
