import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  // Chấp nhận cả POST và PUT
  if (context.request.method != HttpMethod.post && context.request.method != HttpMethod.put) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final id = body['id']; // ID User
    final fullName = body['full_name'];
    final phone = body['phone_number'];
    final address = body['address']; // Dành cho User
    
    // Dành cho Shipper
    final vehicle = body['vehicle'];
    final status = body['status'];

    if (id == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu ID người dùng'});
    }

    final db = context.read<MySqlConnection>();

    // 1. Cập nhật bảng Users
    if (fullName != null || phone != null || address != null) {
      // Xây dựng câu query động hoặc update từng phần
      // Đơn giản nhất là update các trường có dữ liệu, nhưng ở đây ta update đè nếu có
      // Lưu ý: address có thể null đối với Shipper, nên cần cẩn trọng
      
      // Cách an toàn: Lấy dữ liệu cũ rồi update, hoặc dùng COALESCE trong SQL,
      // hoặc chỉ update những trường gửi lên.
      // Để đơn giản cho đồ án: Update fullName, phone. Address chỉ update nếu khác null.
      
      var query = 'UPDATE users SET full_name = ?, phone_number = ?';
      var params = [fullName, phone];
      
      if (address != null) {
        query += ', address = ?';
        params.add(address);
      }
      
      query += ' WHERE id = ?';
      params.add(id);
      
      await db.query(query, params);
    }

    // 2. Cập nhật bảng Shippers (nếu là shipper)
    if (vehicle != null || status != null) {
      // Kiểm tra xem user này có phải shipper không (có trong bảng shippers không)
      final shipperCheck = await db.query('SELECT id FROM shippers WHERE user_id = ?', [id]);
      
      if (shipperCheck.isNotEmpty) {
        var query = 'UPDATE shippers SET ';
        var params = [];
        var updates = <String>[];
        
        if (vehicle != null) {
          updates.add('vehicle = ?');
          params.add(vehicle);
        }
        if (status != null) {
          updates.add('status = ?');
          params.add(status);
        }
        
        if (updates.isNotEmpty) {
          query += updates.join(', ');
          query += ' WHERE user_id = ?';
          params.add(id);
          await db.query(query, params);
        }
      }
    }

    return Response.json(body: {'message': 'Cập nhật thành công!'});
  } on MySqlException catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi DB: $e'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi không xác định: $e'});
  }
}
