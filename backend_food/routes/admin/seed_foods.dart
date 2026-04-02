import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  final db = context.read<MySqlConnection>();

  try {
    // Tắt kiểm tra khóa ngoại tạm thời để xóa dữ liệu dễ dàng
    await db.query('SET FOREIGN_KEY_CHECKS = 0');

    // Xóa sạch dữ liệu cũ
    await db.query('DELETE FROM food_images');
    await db.query('DELETE FROM food_options');
    await db.query('DELETE FROM order_items');
    await db.query('DELETE FROM orders'); // Xóa luôn đơn hàng cũ để tránh lỗi
    await db.query('DELETE FROM foods');
    
    // Bật lại kiểm tra khóa ngoại
    await db.query('SET FOREIGN_KEY_CHECKS = 1');

    // Danh sách món ăn cần thêm
    final foods = [
      {
        'name': 'Trà Sữa Trân Châu',
        'desc': 'Trà sữa truyền thống full topping trân châu đường đen, vị trà đậm đà.',
        'price': 30000,
        'cat': 'Nước uống',
        'img': 'images/trasua.jpg'
      },
      {
        'name': 'Phở Bò Tái Nạm',
        'desc': 'Phở bò nước dùng hầm xương 24h, thịt bò tươi ngon, bánh phở mềm.',
        'price': 55000,
        'cat': 'Đồ ăn',
        'img': 'images/pho.jpg'
      },
      {
        'name': 'Cơm Tấm Sườn Bì',
        'desc': 'Cơm tấm Sài Gòn đặc biệt với sườn nướng than hoa thơm lừng, bì chả tự làm.',
        'price': 45000,
        'cat': 'Đồ ăn',
        'img': 'images/comsuon.jpg'
      },
      {
        'name': 'Pizza Hải Sản',
        'desc': 'Pizza đế mỏng giòn tan, phủ đầy phô mai mozzarella và tôm mực tươi.',
        'price': 120000,
        'cat': 'Đồ ăn',
        'img': 'images/pizza.jpg'
      },
      {
        'name': 'Salad Trộn',
        'desc': 'Rau xanh Đà Lạt tươi mát, cà chua bi, sốt mè rang Nhật Bản healthy.',
        'price': 45000,
        'cat': 'Đồ ăn',
        'img': 'images/saladtron.jpg'
      },
      {
        'name': 'Matcha Latte',
        'desc': 'Trà xanh matcha Nhật Bản cao cấp kết hợp sữa tươi thanh trùng béo ngậy.',
        'price': 35000,
        'cat': 'Nước uống',
        'img': 'images/matchalatte.jpg'
      },
      {
        'name': 'Socola Latte',
        'desc': 'Sô cô la nguyên chất đậm vị hòa quyện cùng lớp bọt sữa mịn màng.',
        'price': 35000,
        'cat': 'Nước uống',
        'img': 'images/socolalatte.jpg'
      },
    ];

    for (var f in foods) {
      final result = await db.query(
        'INSERT INTO foods (name, description, price, category) VALUES (?, ?, ?, ?)',
        [f['name'], f['desc'], f['price'], f['cat']]
      );
      final foodId = result.insertId;
      
      await db.query(
        'INSERT INTO food_images (food_id, image_url) VALUES (?, ?)',
        [foodId, f['img']]
      );
    }

    return Response.json(body: {'message': 'Đã reset và thêm ${foods.length} món ăn mới!'});
  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi: $e'});
  }
}
