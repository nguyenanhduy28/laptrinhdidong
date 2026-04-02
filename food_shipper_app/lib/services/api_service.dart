import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/shipper.dart';

class ApiService {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:8090';
    } else if (Platform.isAndroid) {
      return 'http://10.0.2.2:8090';
    } else {
      return 'http://localhost:8090';
    }
  }

  static Shipper? currentShipper;
  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (currentShipper != null && currentShipper!.token != null) {
          options.headers['Authorization'] = 'Bearer ${currentShipper!.token}';
        }
        return handler.next(options);
      },
      onError: (DioException e, handler) {
        print("Lỗi API Shipper: ${e.message}");
        if (e.response != null) {
          print("Chi tiết: ${e.response?.data}");
        }
        return handler.next(e);
      },
    ));
  }

  Future<Shipper?> login(String username, String password) async {
    try {
      final response = await _dio.post('/login', data: {
        'username': username,
        'password': password,
      });

      if (response.statusCode == 200) {
        final data = response.data;
        final userData = data['user'];
        userData['token'] = data['token'];
        
        if (userData['role'] != 'shipper') {
          throw Exception('Tài khoản này không phải là Shipper.');
        }

        final shipper = Shipper.fromJson(userData);
        currentShipper = shipper;
        return shipper;
      }
    } catch (e) {
      _handleError(e);
    }
    return null;
  }

  Future<List<dynamic>> getShipperOrders() async {
    try {
      final response = await _dio.get('/shipper/orders');
      if (response.statusCode == 200) {
        return response.data['orders'];
      } else {
        throw Exception('Không thể lấy đơn hàng: ${response.statusCode}');
      }
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    } catch (e) {
      print('Lỗi không xác định khi lấy đơn hàng shipper: $e');
      rethrow;
    }
  }

  Future<bool> updateOrderStatus(String orderId, String newStatus) async {
    try {
      final response = await _dio.put('/shipper/orders', data: {
        'order_id': orderId,
        'status': newStatus,
      });
      return response.statusCode == 200;
    } on DioException catch (e) {
      _handleError(e);
      return false;
    } catch (e) {
      print('Lỗi không xác định khi cập nhật trạng thái đơn hàng: $e');
      return false;
    }
  }

  Future<bool> updateShipperProfile(String fullName, String phoneNumber, String vehicle, String status) async {
    if (currentShipper == null) return false;
    
    try {
      // SỬA LỖI: Gọi đúng route /update_profile và method POST, kèm ID
      final response = await _dio.post('/update_profile', data: {
        'id': currentShipper!.id, // Quan trọng!
        'full_name': fullName,
        'phone_number': phoneNumber,
        'vehicle': vehicle,
        'status': status,
      });
      
      if (response.statusCode == 200) {
        if (currentShipper != null) {
          currentShipper = currentShipper!.copyWith(
            fullName: fullName,
            phoneNumber: phoneNumber,
            vehicle: vehicle,
            status: status,
          );
        }
        return true;
      }
      return false;
    } on DioException catch (e) {
      _handleError(e);
      return false;
    } catch (e) {
      print('Lỗi không xác định khi cập nhật profile: $e');
      return false;
    }
  }

  // Lấy lịch sử chat
  Future<List<dynamic>> getOrderChatHistory(int orderId) async {
    try {
      final response = await _dio.get('/chat/order_messages', queryParameters: {'order_id': orderId});
      if (response.statusCode == 200 && response.data?['messages'] != null) {
        return response.data['messages'] as List;
      }
    } catch (e) {
      print("Error fetching chat history: $e");
    }
    return [];
  }

  void _handleError(dynamic e) {
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Kết nối tới máy chủ quá lâu. Vui lòng kiểm tra mạng hoặc thử lại sau.');
      } else if (e.type == DioExceptionType.connectionError) {
         throw Exception('Không thể kết nối tới máy chủ. Hãy chắc chắn rằng Server đang chạy và cùng mạng Wifi.');
      } else if (e.response != null) {
        final message = e.response?.data['message'] ?? 'Lỗi kết nối: ${e.response?.statusCode}';
        throw Exception(message);
      }
    }
    throw Exception("Lỗi không xác định: $e");
  }
}
