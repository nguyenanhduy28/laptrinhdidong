import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  final db = context.read<MySqlConnection>();

  switch (context.request.method) {
    case HttpMethod.post:
      return _createFood(context, db);
    case HttpMethod.put:
      return _updateFood(context, db);
    case HttpMethod.delete:
      return _deleteFood(context, db);
    default:
      return Response(statusCode: HttpStatus.methodNotAllowed);
  }
}

// THÊM MÓN ĂN MỚI
Future<Response> _createFood(RequestContext context, MySqlConnection db) async {
  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final name = body['name'];
    final description = body['description'];
    final price = body['price'];
    final category = body['category'] ?? 'Khác';
    final imageUrl = body['image_url']; // URL ảnh (ví dụ: images/new_food.jpg)

    if (name == null || price == null) {
      return Response.json(statusCode: 400, body: {'message': 'Tên và giá là bắt buộc'});
    }

    final result = await db.query(
      'INSERT INTO foods (name, description, price, category) VALUES (?, ?, ?, ?)',
      [name, description, price, category],
    );
    final foodId = result.insertId;

    if (imageUrl != null) {
      await db.query(
        'INSERT INTO food_images (food_id, image_url) VALUES (?, ?)',
        [foodId, imageUrl],
      );
    }

    return Response.json(body: {'message': 'Thêm món thành công', 'id': foodId});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}

// CẬP NHẬT MÓN ĂN
Future<Response> _updateFood(RequestContext context, MySqlConnection db) async {
  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final id = body['id'];
    final name = body['name'];
    final description = body['description'];
    final price = body['price'];
    final category = body['category'];
    final imageUrl = body['image_url'];

    if (id == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu ID món ăn'});
    }

    // Cập nhật thông tin cơ bản
    if (name != null || description != null || price != null || category != null) {
       // Logic update động đơn giản
       var query = 'UPDATE foods SET ';
       var updates = <String>[];
       var params = [];

       if (name != null) { updates.add('name = ?'); params.add(name); }
       if (description != null) { updates.add('description = ?'); params.add(description); }
       if (price != null) { updates.add('price = ?'); params.add(price); }
       if (category != null) { updates.add('category = ?'); params.add(category); }

       if (updates.isNotEmpty) {
         query += updates.join(', ') + ' WHERE id = ?';
         params.add(id);
         await db.query(query, params);
       }
    }

    // Cập nhật ảnh (Xóa cũ thêm mới cho đơn giản, hoặc update row đầu tiên)
    if (imageUrl != null) {
      await db.query('DELETE FROM food_images WHERE food_id = ?', [id]);
      await db.query('INSERT INTO food_images (food_id, image_url) VALUES (?, ?)', [id, imageUrl]);
    }

    return Response.json(body: {'message': 'Cập nhật món thành công'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}

// XÓA MÓN ĂN
Future<Response> _deleteFood(RequestContext context, MySqlConnection db) async {
  try {
    final params = context.request.uri.queryParameters;
    final id = params['id'];

    if (id == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu ID'});
    }

    // Xóa options và images trước (nếu DB không có CASCADE)
    await db.query('DELETE FROM food_options WHERE food_id = ?', [id]);
    await db.query('DELETE FROM food_images WHERE food_id = ?', [id]);
    await db.query('DELETE FROM foods WHERE id = ?', [id]);

    return Response.json(body: {'message': 'Đã xóa món ăn'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}
