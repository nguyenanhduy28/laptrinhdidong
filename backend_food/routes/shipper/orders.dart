import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:mysql1/mysql1.dart';
import '../../lib/order_notification.dart'; // Import bộ thông báo

const jwtSecret = 'Bi_Mat_Khong_Duoc_Bat_Mi_123';

Future<Response> onRequest(RequestContext context) async {
  // --- BẢO MẬT: XÁC THỰC TOKEN VÀ LẤY SHIPPER ID ---
  final authHeader = context.request.headers['Authorization'];
  if (authHeader == null || !authHeader.startsWith('Bearer ')) {
    return Response.json(statusCode: 401, body: {'message': 'Xác thực thất bại: Thiếu token.'});
  }

  String shipperUserId;
  try {
    final token = authHeader.substring(7);
    final jwt = JWT.verify(token, SecretKey(jwtSecret));

    if (jwt.payload['role'] != 'shipper') {
      return Response.json(statusCode: 403, body: {'message': 'Bạn không có quyền truy cập.'});
    }
    shipperUserId = jwt.payload['id'].toString();
  } catch (e) {
    return Response.json(statusCode: 401, body: {'message': 'Token không hợp lệ hoặc đã hết hạn.'});
  }
  // --------------------------------------------------

  final db = context.read<MySqlConnection>();

  switch (context.request.method) {
    case HttpMethod.get:
      return _onGet(context, db, shipperUserId);
    case HttpMethod.put:
      return _onPut(context, db, shipperUserId);
    default:
      return Response(statusCode: HttpStatus.methodNotAllowed);
  }
}

// --- HELPER FUNCTIONS ĐỂ XỬ LÝ BLOB ---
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

double _parsePrice(dynamic field) {
  if (field == null) return 0.0;
  String strValue;
  if (field is Blob) {
    strValue = field.toString();
  } else {
    strValue = field.toString();
  }
  return double.tryParse(strValue) ?? 0.0;
}
// --------------------------------------

Future<Response> _onGet(RequestContext context, MySqlConnection db, String shipperUserId) async {
  try {
     final shipperInfo = await db.query('SELECT id FROM shippers WHERE user_id = ?', [shipperUserId]);
     if (shipperInfo.isEmpty) {
        return Response.json(statusCode: 404, body: {'message': 'Không tìm thấy thông tin shipper.'});
     }
     final actualShipperId = shipperInfo.first['id'];


    final results = await db.query(
      '''
      SELECT o.id, o.total_amount, o.status, o.address, o.payment_method,
             u.full_name AS user_name, u.phone_number AS user_phone, u.address AS user_current_address
      FROM orders o 
      JOIN users u ON o.user_id = u.id
      WHERE o.shipper_id = ? AND o.status IN (?, ?, ?)
      ORDER BY o.id DESC
      ''',
      [actualShipperId, 'pending', 'accepted', 'shipping'],
    );

    final orders = results.map((row) {
      return {
        'id': row['id'],
        'total_amount': _parsePrice(row['total_amount']),
        'status': _parseString(row['status']),
        'address': _parseString(row['address']),
        'payment_method': _parseString(row['payment_method']),
        'user_name': _parseString(row['user_name']),
        'user_phone': _parseString(row['user_phone']),
        'user_current_address': _parseString(row['user_current_address']),
      };
    }).toList();

    return Response.json(body: {'orders': orders});
  } on MySqlException catch (e) {
    print("[ERROR DB] $e");
    return Response.json(statusCode: 500, body: {'message': 'Lỗi DB: $e'});
  } catch (e) {
    print("[ERROR SERVER] $e");
    return Response.json(statusCode: 500, body: {'message': 'Lỗi server: $e'});
  }
}

Future<Response> _onPut(RequestContext context, MySqlConnection db, String shipperUserId) async {
  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final orderId = body['order_id']?.toString();
    final newStatus = body['status']?.toString();

    if (orderId == null || newStatus == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu order_id hoặc status'});
    }

    final shipperInfo = await db.query('SELECT id FROM shippers WHERE user_id = ?', [shipperUserId]);
     if (shipperInfo.isEmpty) {
        return Response.json(statusCode: 404, body: {'message': 'Không tìm thấy thông tin shipper.'});
     }
     final actualShipperId = shipperInfo.first['id'];

    final result = await db.query(
      'UPDATE orders SET status = ? WHERE id = ? AND shipper_id = ?',
      [newStatus, orderId, actualShipperId],
    );

    if (result.affectedRows == 0) {
      return Response.json(statusCode: 404, body: {'message': 'Không tìm thấy đơn hàng hoặc bạn không có quyền cập nhật'});
    }

    // --- KÍCH HOẠT THÔNG BÁO ---
    OrderNotification.notify(orderId, newStatus);
    // ----------------------------

    return Response.json(body: {'message': 'Cập nhật trạng thái thành công'});
  } on MySqlException catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi DB: $e'});
  }
}
