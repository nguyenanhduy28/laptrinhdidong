import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  final db = context.read<MySqlConnection>();

  try {
    // 1. Trà Sữa
    await _addOptions(db, 'Trà Sữa Trân Châu', [
      {'name': 'Trân châu đen', 'price': 5000},
      {'name': 'Trân châu trắng', 'price': 5000},
      {'name': 'Thạch dừa', 'price': 5000},
      {'name': 'Pudding trứng', 'price': 5000},
      {'name': 'Đường 50%', 'price': 0},
      {'name': 'Đường 100%', 'price': 0},
      {'name': 'Đá 50%', 'price': 0},
    ]);

    // 2. Phở Bò
    await _addOptions(db, 'Phở Bò Tái Nạm', [
      {'name': 'Thêm thịt bò', 'price': 20000},
      {'name': 'Thêm bò viên', 'price': 15000},
      {'name': 'Thêm quẩy', 'price': 5000},
      {'name': 'Trứng trần', 'price': 5000},
      {'name': 'Nhiều hành', 'price': 0},
      {'name': 'Không hành', 'price': 0},
      {'name': 'Nước béo', 'price': 0},
    ]);

    // 3. Cơm Tấm
    await _addOptions(db, 'Cơm Tấm Sườn Bì', [
      {'name': 'Thêm sườn nướng', 'price': 25000},
      {'name': 'Thêm chả trứng', 'price': 10000},
      {'name': 'Thêm bì', 'price': 5000},
      {'name': 'Thêm trứng ốp la', 'price': 5000},
      {'name': 'Canh khổ qua', 'price': 10000},
      {'name': 'Mỡ hành', 'price': 0},
    ]);

    return Response.json(body: {'message': 'Đã thêm tùy chọn thành công!'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}

Future<void> _addOptions(MySqlConnection db, String foodName, List<Map<String, dynamic>> options) async {
  // Tìm ID món ăn
  final results = await db.query('SELECT id FROM foods WHERE name LIKE ?', ['%$foodName%']);
  
  if (results.isNotEmpty) {
    final foodId = results.first['id'];
    
    // Xóa options cũ để tránh trùng lặp
    await db.query('DELETE FROM food_options WHERE food_id = ?', [foodId]);

    // Thêm options mới
    for (var opt in options) {
      await db.query(
        'INSERT INTO food_options (food_id, name, price) VALUES (?, ?, ?)',
        [foodId, opt['name'], opt['price']]
      );
    }
    print('Added options for $foodName');
  } else {
    print('Food not found: $foodName');
  }
}
