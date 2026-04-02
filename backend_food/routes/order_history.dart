import 'dart:convert';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }

  final params = context.request.uri.queryParameters;
  final userId = int.tryParse(params['user_id'] ?? '');

  if (userId == null) {
    return Response.json(statusCode: 400, body: {'message': 'Thiếu user_id'});
  }

  try {
    final db = context.read<MySqlConnection>();

    // --- CÁC HÀM HELPER XỬ LÝ BLOB AN TOÀN ---
    
    // Chuyển Blob/String/null thành String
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

    // Chuyển Blob/String/Number thành Double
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
    // ------------------------------------------

    // 1. Lấy danh sách đơn hàng
    final ordersResults = await db.query(
      '''
      SELECT 
        o.id, o.total_amount, o.status, o.address, o.payment_method, o.created_at,
        s.id as shipper_id,
        u.full_name as shipper_name,
        u.phone_number as shipper_phone
      FROM orders o
      LEFT JOIN shippers s ON o.shipper_id = s.id
      LEFT JOIN users u ON s.user_id = u.id
      WHERE o.user_id = ? 
      ORDER BY o.created_at DESC
      ''',
      [userId],
    );

    if (ordersResults.isEmpty) {
      return Response.json(body: {'orders': []});
    }

    final ordersList = <Map<String, dynamic>>[];
    for (final row in ordersResults) {
      ordersList.add({
        'id': row['id'],
        'total_amount': _parsePrice(row['total_amount']),
        'status': _parseString(row['status']),
        'address': _parseString(row['address']),
        'payment_method': _parseString(row['payment_method']),
        // created_at thường là DateTime, toString() là an toàn
        'created_at': row['created_at'].toString(),
        'shipper_info': row['shipper_id'] != null ? {
          'shipper_id': row['shipper_id'],
          'name': _parseString(row['shipper_name']),
          'phone': _parseString(row['shipper_phone']),
        } : null,
        'items': [],
      });
    }

    // 2. Lấy chi tiết món ăn
    final orderIds = ordersList.map((o) => o['id'] as int).toList();
    if (orderIds.isNotEmpty) {
      final placeholders = List.filled(orderIds.length, '?').join(',');

      // Query lấy items và join để lấy tên món + ảnh
      final itemsResults = await db.query(
        '''
        SELECT 
          oi.order_id, oi.quantity, oi.price, oi.note,
          f.name as food_name,
          fi.image_url
        FROM order_items oi
        JOIN foods f ON oi.food_id = f.id
        LEFT JOIN (
            SELECT food_id, MIN(image_url) as image_url 
            FROM food_images 
            GROUP BY food_id
        ) fi ON oi.food_id = fi.food_id
        WHERE oi.order_id IN ($placeholders)
        ''',
        orderIds,
      );
      
      for (final itemRow in itemsResults) {
        final orderId = itemRow['order_id'];
        final order = ordersList.firstWhere((o) => o['id'] == orderId);
        
        (order['items'] as List).add({
          'food_name': _parseString(itemRow['food_name']),
          'quantity': itemRow['quantity'],
          'price': _parsePrice(itemRow['price']),
          'note': _parseString(itemRow['note']),
          'image_url': _parseString(itemRow['image_url']),
        });
      }
    }

    return Response.json(body: {'orders': ordersList});

  } catch (e, stackTrace) {
    print('[LỖI TẠI /order_history] $e');
    print(stackTrace);
    return Response.json(statusCode: 500, body: {'message': 'Lỗi server: $e'});
  }
}
