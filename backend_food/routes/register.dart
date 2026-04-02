import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:mysql1/mysql1.dart';
import 'package:bcrypt/bcrypt.dart'; // Sửa lại import cho đúng

const jwtSecret = 'Bi_Mat_Khong_Duoc_Bat_Mi_123';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final username = body['username'];
    final password = body['password'];
    final fullName = body['full_name'];
    final phoneNumber = body['phone_number'];

    if (username == null || password == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu username hoặc password'});
    }

    final db = context.read<MySqlConnection>();

    // Kiểm tra xem username đã tồn tại chưa
    final checkUser = await db.query('SELECT id FROM users WHERE username = ?', [username]);
    if (checkUser.isNotEmpty) {
      return Response.json(statusCode: 409, body: {'message': 'Tài khoản đã tồn tại!'});
    }

    // Mã hóa mật khẩu
    final hashedPassword = BCrypt.hashpw(password.toString(), BCrypt.gensalt());

    // Thêm user mới vào CSDL
    final result = await db.query(
      'INSERT INTO users (username, password, full_name, role, phone_number) VALUES (?, ?, ?, ?, ?)',
      [username, hashedPassword, fullName ?? 'Người dùng mới', 'user', phoneNumber ?? ''],
    );

    final newUserId = result.insertId;

    // Tạo JWT token cho user mới
    final jwt = JWT({
      'id': newUserId,
      'username': username,
      'role': 'user',
    });
    final token = jwt.sign(SecretKey(jwtSecret));

    // Trả về thông tin cho client
    return Response.json(body: {
      'message': 'Đăng ký thành công!',
      'token': token,
      'user': {
        'id': newUserId,
        'username': username,
        'full_name': fullName ?? 'Người dùng mới',
        'role': 'user',
      }
    });

  } on MySqlException catch (e) {
    print('Lỗi DB tại /register: $e');
    return Response.json(statusCode: 500, body: {'message': 'Lỗi hệ thống, không thể đăng ký.'});
  } catch (e) {
    print('Lỗi tại /register: $e');
    return Response.json(statusCode: 500, body: {'message': 'Có lỗi xảy ra, vui lòng thử lại.'});
  }
}
