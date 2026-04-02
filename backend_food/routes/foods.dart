import 'dart:convert';
import 'package:dart_frog/dart_frog.dart';
import 'package:mysql1/mysql1.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) {
    return Response(statusCode: 405);
  }

  try {
    final db = context.read<MySqlConnection>();

    // HÀM HELPER XỬ LÝ BLOB -> STRING
    // Dùng cho các trường văn bản như name, description, category
    String _parseString(dynamic field) {
      if (field == null) return '';
      if (field is Blob) {
        try {
          // Blob.toString() an toàn hơn utf8.decode vì nó dùng Latin-1, tránh lỗi format
          return field.toString(); 
        } catch (_) {
          return '';
        }
      }
      return field.toString();
    }
    
    // HÀM HELPER XỬ LÝ BLOB -> DOUBLE
    // Dùng cho các trường giá tiền
    double _parsePrice(dynamic field) {
      if (field == null) return 0.0;
      String valueAsString;
      if (field is Blob) {
        try {
          valueAsString = field.toString();
        } catch (_) {
          return 0.0;
        }
      } else {
        valueAsString = field.toString();
      }
      return double.tryParse(valueAsString) ?? 0.0;
    }

    // 1. Lấy tất cả món ăn
    final foodsResults = await db.query('SELECT * FROM foods ORDER BY id DESC');
    if (foodsResults.isEmpty) {
      return Response.json(body: {'foods': []});
    }

    final foodsMap = <int, Map<String, dynamic>>{};
    for (var row in foodsResults) {
      final foodId = row['id'] as int;
      foodsMap[foodId] = {
        'id': foodId,
        // Áp dụng các hàm helper để đảm bảo không còn đối tượng Blob
        'name': _parseString(row['name']),
        'description': _parseString(row['description']),
        'price': _parsePrice(row['price']),
        'category': _parseString(row['category']),
        'image_urls': <String>[],
        'options': <Map<String, dynamic>>[],
      };
    }

    final foodIds = foodsMap.keys.toList();
    if (foodIds.isNotEmpty) {
        final placeholders = List.filled(foodIds.length, '?').join(',');
        
        // Lấy image_url
        final imagesResults = await db.query('SELECT food_id, image_url FROM food_images WHERE food_id IN ($placeholders)', foodIds);
        for (var row in imagesResults) {
            final foodId = row['food_id'] as int;
            (foodsMap[foodId]?['image_urls'] as List?)?.add(_parseString(row['image_url']));
        }

        // Lấy options
        final optionsResults = await db.query('SELECT food_id, name, price FROM food_options WHERE food_id IN ($placeholders)', foodIds);
        for (var row in optionsResults) {
            final foodId = row['food_id'] as int;
            (foodsMap[foodId]?['options'] as List?)?.add({
                'name': _parseString(row['name']),
                'price': _parsePrice(row['price']),
            });
        }
    }

    return Response.json(body: {'foods': foodsMap.values.toList()});

  } catch (e, stackTrace) {
    print("[LỖI TẠI /foods] $e");
    print(stackTrace);
    return Response.json(statusCode: 500, body: {'message': 'Lỗi server khi lấy dữ liệu món ăn: $e'});
  }
}
