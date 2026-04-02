import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:mysql1/mysql1.dart';

const jwtSecret = 'Bi_Mat_Khong_Duoc_Bat_Mi_123';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.put) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  // --- BẢO MẬT: XÁC THỰC TOKEN VÀ LẤY SHIPPER ID ---
  final authHeader = context.request.headers['Authorization'];
  if (authHeader == null || !authHeader.startsWith('Bearer ')) {
    return Response.json(statusCode: 401, body: {'message': 'Xác thực thất bại: Thiếu token.'});
  }

  String userId; // Đây là user_id từ bảng users
  try {
    final token = authHeader.substring(7);
    final jwt = JWT.verify(token, SecretKey(jwtSecret));

    if (jwt.payload['role'] != 'shipper') {
      return Response.json(statusCode: 403, body: {'message': 'Bạn không có quyền truy cập.'});
    }
    userId = jwt.payload['id'].toString();
  } catch (e) {
    return Response.json(statusCode: 401, body: {'message': 'Token không hợp lệ hoặc đã hết hạn.'});
  }
  // --------------------------------------------------

  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final fullName = body['full_name']?.toString();
    final phoneNumber = body['phone_number']?.toString();
    final vehicle = body['vehicle']?.toString();
    final status = body['status']?.toString();

    final db = context.read<MySqlConnection>();

    // Bắt đầu transaction để đảm bảo cả 2 bảng được cập nhật
    await db.transaction((conn) async {
      // Cập nhật bảng users
      await conn.query(
        'UPDATE users SET full_name = ?, phone_number = ? WHERE id = ?',
        [fullName, phoneNumber, userId],
      );

      // Cập nhật bảng shippers
      await conn.query(
        'UPDATE shippers SET vehicle = ?, status = ? WHERE user_id = ?',
        [vehicle, status, userId],
      );
    });

    return Response.json(body: {'message': 'Cập nhật thông tin thành công.'});

  } on MySqlException catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi DB: $e'});
  }
}
