import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/user.dart';
import '../models/food.dart';

class ApiService {
  static User? currentUser;
  final Dio _dio;

  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:8090';
    if (Platform.isAndroid) return 'http://10.0.2.2:8090';
    return 'http://localhost:8090';
  }

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  ApiService._internal() : _dio = Dio() {
    _dio.options = BaseOptions(
      baseUrl: ApiService.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (currentUser?.token != null) {
          options.headers['Authorization'] = 'Bearer ${currentUser!.token}';
        }
        return handler.next(options);
      },
      onError: (DioException e, handler) {
        print("[API ERROR] Path: ${e.requestOptions.path}, Message: ${e.message}");
        if (e.response != null) print("[API ERROR Detail] ${e.response?.data}");
        return handler.next(e);
      },
    ));
  }

  // --- AUTH METHODS ---
  Future<User?> login(String username, String password) async {
    final response = await _dio.post('/login', data: {'username': username, 'password': password});
    if (response.statusCode == 200 && response.data != null) {
      final user = User.fromJson(response.data['user']);
      user.token = response.data['token'];
      currentUser = user;
      return user;
    }
    return null;
  }

  Future<User?> register(String username, String password, String fullName, String phone) async {
    final response = await _dio.post('/register', data: {
      'username': username, 'password': password, 'full_name': fullName, 'phone_number': phone,
    });
     if (response.statusCode == 200 && response.data != null) {
      final user = User.fromJson(response.data['user']);
      user.token = response.data['token'];
      currentUser = user;
      return user;
    }
    return null;
  }

  // --- USER METHODS ---
  Future<bool> updateProfile(int userId, String fullName, String phoneNumber, String address) async {
    final response = await _dio.post('/update_profile', data: {
      'id': userId, 'full_name': fullName, 'phone_number': phoneNumber, 'address': address,
    });
    return response.statusCode == 200;
  }

  // --- FOODS ---
  Future<List<Food>> getFoods() async {
    final response = await _dio.get('/foods');
    if (response.statusCode == 200 && response.data?['foods'] != null) {
      return (response.data['foods'] as List).map((e) => Food.fromJson(e)).toList();
    }
    return [];
  }

  // --- ORDERS ---
  Future<Map<String, dynamic>?> createOrder(int userId, String address, String paymentMethod, List<Map<String, dynamic>> items) async {
    final response = await _dio.post('/orders', data: {
      'user_id': userId, 'address': address, 'payment_method': paymentMethod, 'items': items,
    });
    if (response.statusCode == 200) {
      return response.data;
    }
    return null;
  }

  Future<List<dynamic>> getOrderHistory(int userId) async {
    final response = await _dio.get('/order_history', queryParameters: {'user_id': userId});
    if (response.statusCode == 200 && response.data?['orders'] != null) {
      return response.data['orders'] as List;
    }
    return [];
  }
  
  // --- CHAT (User <-> Shipper) ---
  Future<List<dynamic>> getOrderChatHistory(int orderId) async {
    try {
      final response = await _dio.get('/chat/order_messages', queryParameters: {'order_id': orderId});
      if (response.statusCode == 200 && response.data?['messages'] != null) {
        return response.data['messages'] as List;
      }
    } catch (e) {
      print("Error fetching order chat history: $e");
    }
    return [];
  }

  // --- ADMIN METHODS ---
  
  // Lấy danh sách tất cả đơn hàng
  Future<List<dynamic>> getAdminOrders() async {
    try {
      final response = await _dio.get('/admin_orders');
      if (response.statusCode == 200 && response.data?['orders'] != null) {
        return response.data['orders'] as List;
      }
    } catch (e) {
      print("Admin Orders Error: $e");
    }
    return [];
  }

  // Lấy danh sách tất cả user
  Future<List<dynamic>> getAdminUsers() async {
    try {
      final response = await _dio.get('/users');
      if (response.statusCode == 200 && response.data?['users'] != null) {
        return response.data['users'] as List;
      }
    } catch (e) {
      print("Admin Users Error: $e");
    }
    return [];
  }

  // Lấy danh sách hội thoại chat (User <-> Admin)
  Future<List<dynamic>> getAdminConversations() async {
    try {
      final response = await _dio.get('/admin/chat_conversations');
      if (response.statusCode == 200 && response.data?['conversations'] != null) {
        return response.data['conversations'] as List;
      }
    } catch (e) {
      print("Admin Conversations Error: $e");
    }
    return [];
  }

  // Lấy lịch sử chat với một user cụ thể (Admin xem)
  Future<List<dynamic>> getAdminChatHistory(int userId) async {
    final response = await _dio.get('/chat/history', queryParameters: {'user_id': userId});
     if (response.statusCode == 200 && response.data?['messages'] != null) {
      return response.data['messages'] as List;
    }
    return [];
  }
}
