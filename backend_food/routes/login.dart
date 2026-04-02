import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:mysql1/mysql1.dart';
import 'package:bcrypt/bcrypt.dart';

const jwtSecret = 'Bi_Mat_Khong_Duoc_Bat_Mi_123';

// Helper xử lý Blob
String _parseString(dynamic field) {
  if (field == null) return '';
  if (field is Blob) {
    try {
      return field.toString(); 
    } catch (_) {
      return '';
    }
  }
  return field.toString();
}

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  final body = await context.request.json() as Map<String, dynamic>;
  final username = body['username'];
  final password = body['password'];

  if (username == null || password == null) {
    return Response.json(statusCode: 400, body: {'message': 'Thiếu username hoặc password'});
  }

  final db = context.read<MySqlConnection>();
  
  try {
    final results = await db.query(
      'SELECT id, username, password, full_name, phone_number, address, role FROM users WHERE username = ?',
      [username],
    );

    if (results.isEmpty) {
      return Response.json(statusCode: 401, body: {'message': 'Sai tài khoản hoặc mật khẩu'});
    }

    final userRow = results.first;
    // Parse password an toàn
    final dbPassword = _parseString(userRow['password']);

    bool isPassCorrect;
    if (dbPassword.startsWith(r'$2a$')) {
        isPassCorrect = BCrypt.checkpw(password.toString(), dbPassword);
    } else {
        isPassCorrect = (password.toString() == dbPassword);
    }

    if (!isPassCorrect) {
      return Response.json(statusCode: 401, body: {'message': 'Sai tài khoản hoặc mật khẩu'});
    }

    // Parse các trường khác
    final safeUsername = _parseString(userRow['username']);
    final safeRole = _parseString(userRow['role']);
    
    final jwt = JWT({
      'id': userRow['id'],
      'username': safeUsername,
      'role': safeRole,
    });
    final token = jwt.sign(SecretKey(jwtSecret));

    Map<String, dynamic>? shipperData;
    if (safeRole == 'shipper') {
        final shipperResults = await db.query('SELECT vehicle, status FROM shippers WHERE user_id = ?', [userRow['id']]);
        if (shipperResults.isNotEmpty) {
            final shipRow = shipperResults.first;
            shipperData = {
                'user_id': userRow['id'],
                'vehicle': _parseString(shipRow['vehicle']), 
                'status': _parseString(shipRow['status']),
            };
        }
    }

    return Response.json(body: {
      'message': 'Đăng nhập thành công',
      'token': token,
      'user': {
        'id': userRow['id'],
        'username': safeUsername,
        'full_name': _parseString(userRow['full_name']),
        'phone_number': _parseString(userRow['phone_number']),
        'address': _parseString(userRow['address']),
        'role': safeRole,
      },
      'shipper': shipperData,
    });

  } on MySqlException catch (e) {
    print("Lỗi DB tại /login: $e");
    return Response.json(statusCode: 500, body: {'message': e.message});
  } catch (e) {
    print("Lỗi server tại /login: $e");
    return Response.json(statusCode: 500, body: {'message': e.toString()});
  }
}
