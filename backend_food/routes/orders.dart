import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';
import '../lib/shipper_notifier.dart';
import '../lib/admin_notifier.dart'; // Import Admin Notifier

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  try {
    final body = await context.request.json() as Map<String, dynamic>;
    final userId = body['user_id'] as int;
    final address = body['address'] as String? ?? 'Tại quán';
    final paymentMethod = body['payment_method'] as String? ?? 'COD';
    final items = body['items'] as List<dynamic>;

    if (items.isEmpty) {
      return Response.json(statusCode: 400, body: {'message': 'Giỏ hàng không được để trống.'});
    }

    final db = context.read<MySqlConnection>();
    
    double totalAmount = 0;
    for (final item in items) {
      final basePrice = (item['price'] as num).toDouble();
      final quantity = (item['quantity'] as num).toInt();
      final options = (item['options'] as List<dynamic>?) ?? [];
      double optionsPrice = 0;
      for (final option in options) {
        optionsPrice += (option['price'] as num).toDouble();
      }
      totalAmount += (basePrice + optionsPrice) * quantity;
    }

    final shippersResult = await db.query("SELECT id FROM shippers WHERE status = 'available'");
    int? shipperId;
    if (shippersResult.isNotEmpty) {
      final randomIndex = Random().nextInt(shippersResult.length);
      shipperId = shippersResult.elementAt(randomIndex)['id'] as int;
    }

    int? orderId;
    await db.transaction((conn) async {
      final resultOrder = await conn.query(
        'INSERT INTO orders (user_id, total_amount, status, address, payment_method, shipper_id) VALUES (?, ?, ?, ?, ?, ?)',
        [userId, totalAmount, 'pending', address, paymentMethod, shipperId],
      );
      orderId = resultOrder.insertId;

      if (orderId == null) throw Exception('Không thể tạo đơn hàng.');

      for (final item in items) {
        await conn.query(
          'INSERT INTO order_items (order_id, food_id, quantity, price, note, selected_options) VALUES (?, ?, ?, ?, ?, ?)',
          [
            orderId,
            item['food_id'],
            item['quantity'],
            item['price'],
            item['note'],
            jsonEncode(item['options'])
          ],
        );
      }
    });
    
    Map<String, dynamic>? shipperInfo;
    if (shipperId != null) {
      final sResult = await db.query(
        '''
        SELECT s.id, u.full_name, u.phone_number, s.vehicle, s.status 
        FROM shippers s 
        JOIN users u ON s.user_id = u.id 
        WHERE s.id = ?
        ''',
        [shipperId]
      );
      if(sResult.isNotEmpty) {
        final row = sResult.first;
        shipperInfo = {
          'name': row['full_name'].toString(),
          'phone': row['phone_number'].toString(),
          'vehicle': row['vehicle'].toString(),
          'status': row['status'].toString(),
        };
      }
    }

    String userName = 'Khách hàng';
    final userRes = await db.query('SELECT full_name FROM users WHERE id = ?', [userId]);
    if (userRes.isNotEmpty) {
      userName = userRes.first['full_name'].toString();
    }

    // --- NOTIFICATIONS ---
    final orderData = {
      'id': orderId,
      'total_amount': totalAmount,
      'address': address,
      'user_name': userName,
      'status': 'pending',
      'assigned_shipper_id': shipperId,
    };

    ShipperNotifier.notifyNewOrder(orderData);
    AdminNotifier.notifyNewOrder(orderData); // Notify Admin
    // ---------------------

    return Response.json(body: {
      'message': 'Đặt hàng thành công!',
      'order_id': orderId,
      'shipper': shipperInfo,
    });

  } on MySqlException catch (e) {
    print('[DB ERROR /orders] $e');
    return Response.json(statusCode: 500, body: {'message': 'Lỗi cơ sở dữ liệu khi tạo đơn hàng.'});
  } catch (e) {
    print('[SERVER ERROR /orders] $e');
    return Response.json(statusCode: 500, body: {'message': 'Lỗi server không xác định: $e'});
  }
}
