import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  try {
    final db = context.read<MySqlConnection>();
    final body = await context.request.json() as Map<String, dynamic>;
    final foodId = body['food_id'];
    final options = body['options'] as List<dynamic>; // List<Map<String, dynamic>>

    if (foodId == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu food_id'});
    }

    // Chiến lược: Xóa hết options cũ của món này và thêm mới (Replace All)
    // Đây là cách đơn giản nhất để đồng bộ form admin.
    await db.query('DELETE FROM food_options WHERE food_id = ?', [foodId]);

    if (options.isNotEmpty) {
      for (var opt in options) {
        final name = opt['name'];
        final price = opt['price'] ?? 0;
        
        await db.query(
          'INSERT INTO food_options (food_id, name, price) VALUES (?, ?, ?)',
          [foodId, name, price],
        );
      }
    }

    return Response.json(body: {'message': 'Cập nhật tùy chọn thành công!'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}
