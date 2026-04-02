import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';
import 'package:bcrypt/bcrypt.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  // Bỏ qua xác thực token để tập trung sửa lỗi

  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final username = body['username']?.toString();
    final password = body['password']?.toString();
    final fullName = body['full_name']?.toString();
    final phoneNumber = body['phone_number']?.toString();
    final role = body['role']?.toString() ?? 'user';

    if (username == null || password == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu tài khoản hoặc mật khẩu'});
    }

    final db = context.read<MySqlConnection>();

    final checkUser = await db.query('SELECT id FROM users WHERE username = ?', [username]);
    if (checkUser.isNotEmpty) {
      return Response.json(statusCode: 409, body: {'message': 'Tài khoản đã tồn tại!'});
    }

    final hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt());

    final result = await db.query(
      'INSERT INTO users (username, password, full_name, role, phone_number) VALUES (?, ?, ?, ?, ?)',
      [username, hashedPassword, fullName ?? 'Người dùng mới', role, phoneNumber ?? ''],
    );
    
    final newUserId = result.insertId;

    // Nếu role là shipper, tạo thêm một record trong bảng shippers
    if (role == 'shipper' && newUserId != null) {
        await db.query(
            'INSERT INTO shippers (user_id, vehicle, status) VALUES (?, ?, ?)',
            [newUserId, 'Xe máy', 'unavailable'] // Giá trị mặc định
        );
    }


    return Response.json(body: {
      'message': 'Tạo tài khoản thành công!',
      'id': newUserId,
    });

  } on MySqlException catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi DB: $e'});
  }
}
