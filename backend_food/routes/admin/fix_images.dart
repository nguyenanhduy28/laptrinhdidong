import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  final db = context.read<MySqlConnection>();

  try {
    // 1. Xóa hết ảnh cũ để tránh trùng lặp hoặc lỗi
    await db.query('DELETE FROM food_images');

    // 2. Cập nhật ảnh cho từng món ăn dựa trên tên
    await _setImage(db, 'Phở Bò', 'images/pho.jpg');
    await _setImage(db, 'Trà Sữa', 'images/trasua.jpg');
    await _setImage(db, 'Cơm Tấm', 'images/comsuon.jpg');
    await _setImage(db, 'Pizza', 'images/pizza.jpg');
    await _setImage(db, 'Salad', 'images/saladtron.jpg');
    await _setImage(db, 'Matcha', 'images/matchalatte.jpg');
    await _setImage(db, 'Socola', 'images/socolalatte.jpg');

    return Response.json(body: {'message': 'Đã cập nhật hình ảnh thành công!'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}

Future<void> _setImage(MySqlConnection db, String keyword, String imageUrl) async {
  // Tìm món ăn có tên chứa từ khóa
  final results = await db.query('SELECT id FROM foods WHERE name LIKE ?', ['%$keyword%']);
  
  for (var row in results) {
    final foodId = row['id'];
    await db.query(
      'INSERT INTO food_images (food_id, image_url) VALUES (?, ?)',
      [foodId, imageUrl],
    );
  }
}
