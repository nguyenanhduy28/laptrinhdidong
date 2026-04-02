import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  try {
    final db = context.read<MySqlConnection>();

    // 1. Tổng doanh thu (chỉ tính đơn đã giao)
    final revenueResult = await db.query("SELECT SUM(total_amount) as total FROM orders WHERE status = 'delivered'");
    final totalRevenue = revenueResult.first['total'] ?? 0;

    // 2. Tổng số đơn hàng
    final ordersResult = await db.query("SELECT COUNT(*) as count FROM orders");
    final totalOrders = ordersResult.first['count'];

    // 3. Tổng số người dùng
    final usersResult = await db.query("SELECT COUNT(*) as count FROM users WHERE role = 'user'");
    final totalUsers = usersResult.first['count'];

    // 4. Top 5 món bán chạy nhất
    final topFoodsResult = await db.query('''
      SELECT f.name, SUM(oi.quantity) as sold
      FROM order_items oi
      JOIN foods f ON oi.food_id = f.id
      JOIN orders o ON oi.order_id = o.id
      WHERE o.status = 'delivered'
      GROUP BY f.id, f.name
      ORDER BY sold DESC
      LIMIT 5
    ''');

    final topFoods = topFoodsResult.map((row) => {
      'name': row['name'].toString(),
      'sold': int.parse(row['sold'].toString()),
    }).toList();

    return Response.json(body: {
      'revenue': double.parse(totalRevenue.toString()),
      'total_orders': int.parse(totalOrders.toString()),
      'total_users': int.parse(totalUsers.toString()),
      'top_foods': topFoods,
    });

  } catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Lỗi thống kê: $e'});
  }
}
