import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';
import 'package:bcrypt/bcrypt.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: 405, body: 'Method Not Allowed');
  }

  try {
    final db = context.read<MySqlConnection>();
    
    // --- Dữ liệu shipper cần tạo ---
    const username = 'shipper1';
    const password = '123';
    const fullName = 'Tài xế Giao Hàng';
    const phone = '0987654321';
    // --------------------------------

    // 1. Kiểm tra xem user `shipper1` đã tồn tại chưa
    var results = await db.query('SELECT id FROM users WHERE username = ?', [username]);
    if (results.isNotEmpty) {
      return Response.json(statusCode: 409, body: {'message': 'Tài khoản $username đã tồn tại.'});
    }

    // 2. Băm mật khẩu
    final hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt());

    // 3. Bắt đầu transaction để đảm bảo cả 2 bảng được cập nhật
    late int newUserId;
    await db.transaction((conn) async {
      // 3.1. Thêm vào bảng `users`
      final userResult = await conn.query(
        'INSERT INTO users (username, password_hash, full_name, phone_number, role) VALUES (?, ?, ?, ?, ?)',
        [username, hashedPassword, fullName, phone, 'shipper']
      );
      newUserId = userResult.insertId!;

      // 3.2. Thêm vào bảng `shippers`
      await conn.query(
        'INSERT INTO shippers (user_id, vehicle, status) VALUES (?, ?, ?)',
        [newUserId, 'Xe máy', 'available']
      );
    });

    return Response.json(body: {
      'message': 'Tạo tài khoản shipper thành công!',
      'user': {
        'id': newUserId,
        'username': username,
        'full_name': fullName,
        'phone': phone,
        'role': 'shipper'
      }
    });

  } catch (e) {
    print('[LỖI SEED SHIPPER] $e');
    return Response.json(statusCode: 500, body: {'message': 'Lỗi server khi tạo shipper: $e'});
  }
}
