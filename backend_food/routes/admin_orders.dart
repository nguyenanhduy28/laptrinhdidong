import 'dart:io';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  final db = context.read<MySqlConnection>();

  switch (context.request.method) {
    case HttpMethod.get:
      return _onGet(context, db);
    case HttpMethod.put:
      return _onPut(context, db);
    default:
      return Response(statusCode: HttpStatus.methodNotAllowed);
  }
}

Future<Response> _onGet(RequestContext context, MySqlConnection db) async {
  try {
    // 1. Lấy danh sách đơn hàng
    final results = await db.query('''
      SELECT o.*, u.full_name, u.phone_number 
      FROM orders o
      JOIN users u ON o.user_id = u.id
      ORDER BY o.created_at DESC
    ''');
    
    // Helper xử lý Blob
    String _parseString(dynamic field) => (field is Blob ? field.toString() : field.toString());
    double _parsePrice(dynamic field) {
      if (field == null) return 0.0;
      return double.tryParse(field.toString()) ?? 0.0;
    }

    final ordersMap = <int, Map<String, dynamic>>{};
    
    for (var row in results) {
      final id = row['id'] as int;
      ordersMap[id] = {
        'id': id,
        'total_amount': _parsePrice(row['total_amount']),
        'status': _parseString(row['status']),
        'address': _parseString(row['address']),
        'payment_method': _parseString(row['payment_method']),
        'created_at': row['created_at'].toString(),
        'full_name': _parseString(row['full_name']),
        'phone_number': _parseString(row['phone_number']),
        'items': <Map<String, dynamic>>[],
      };
    }

    // 2. Lấy chi tiết món ăn (items)
    if (ordersMap.isNotEmpty) {
      final orderIds = ordersMap.keys.toList();
      final placeholders = List.filled(orderIds.length, '?').join(',');
      
      final itemsResults = await db.query(
        '''
        SELECT oi.order_id, oi.quantity, oi.price, oi.note, f.name as food_name
        FROM order_items oi
        JOIN foods f ON oi.food_id = f.id
        WHERE oi.order_id IN ($placeholders)
        ''',
        orderIds
      );

      for (var item in itemsResults) {
        final orderId = item['order_id'] as int;
        if (ordersMap.containsKey(orderId)) {
          (ordersMap[orderId]!['items'] as List).add({
            'food_name': _parseString(item['food_name']),
            'quantity': item['quantity'],
            'price': _parsePrice(item['price']),
            'note': _parseString(item['note']),
          });
        }
      }
    }
    
    return Response.json(body: {'orders': ordersMap.values.toList()});
  } on MySqlException catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Database Error: $e'});
  }
}

Future<Response> _onPut(RequestContext context, MySqlConnection db) async {
  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final status = body['status'];
    final id = body['id'];

    if (status == null || id == null) {
      return Response.json(statusCode: 400, body: {'message': 'Thiếu trường status hoặc id.'});
    }

    await db.query(
      'UPDATE orders SET status = ? WHERE id = ?',
      [status, id],
    );
    
    return Response.json(body: {'message': 'Đã cập nhật trạng thái đơn hàng.'});
  } on MySqlException catch (e) {
    return Response.json(statusCode: 500, body: {'message': 'Database Error: $e'});
  }
}
