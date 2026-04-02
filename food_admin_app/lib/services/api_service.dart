import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

class ApiService {
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:8090';
    if (Platform.isAndroid) return 'http://10.0.2.2:8090';
    return 'http://localhost:8090';
  }

  static String? adminToken;
  static int? adminId;

  late final Dio _dio;

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  ApiService._internal() : _dio = Dio() {
    _dio.options = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (adminToken != null) {
          options.headers['Authorization'] = 'Bearer $adminToken';
        }
        return handler.next(options);
      },
      onError: (DioException e, handler) {
        print("Admin API Error: ${e.message}");
        return handler.next(e);
      },
    ));
  }

  // --- LOGIN ---
  Future<bool> login(String username, String password) async {
    try {
      final response = await _dio.post('/login', data: {'username': username, 'password': password});
      if (response.statusCode == 200) {
        final data = response.data;
        if (data['user']['role'] == 'admin') {
          adminToken = data['token'];
          adminId = int.tryParse(data['user']['id'].toString());
          return true;
        }
      }
    } catch (e) {
      print("Login failed: $e");
    }
    return false;
  }

  // --- STATS ---
  Future<Map<String, dynamic>> getStats() async {
    try {
      final response = await _dio.get('/admin/stats');
      return response.data;
    } catch (e) {
      return {};
    }
  }

  // --- FOODS CRUD ---
  Future<List<dynamic>> getFoods() async {
    try {
      final response = await _dio.get('/foods');
      return response.data['foods'] ?? [];
    } catch (e) { return []; }
  }

  Future<bool> createFood(Map<String, dynamic> data) async {
    try {
      await _dio.post('/admin/foods', data: data);
      return true;
    } catch (e) { return false; }
  }

  Future<bool> updateFood(Map<String, dynamic> data) async {
    try {
      await _dio.put('/admin/foods', data: data);
      return true;
    } catch (e) { return false; }
  }

  Future<bool> deleteFood(int id) async {
    try {
      await _dio.delete('/admin/foods', queryParameters: {'id': id});
      return true;
    } catch (e) { return false; }
  }

  Future<bool> updateFoodOptions(int foodId, List<Map<String, dynamic>> options) async {
    try {
      await _dio.post('/admin/food_options', data: {'food_id': foodId, 'options': options});
      return true;
    } catch (e) { return false; }
  }

  // --- USERS CRUD ---
  Future<List<dynamic>> getUsers() async {
    try {
      final response = await _dio.get('/admin/users');
      return response.data['users'] ?? [];
    } catch (e) { return []; }
  }

  Future<bool> createUser(Map<String, dynamic> data) async {
    try {
      await _dio.post('/admin/users', data: data);
      return true;
    } catch (e) { return false; }
  }

  Future<bool> updateUser(Map<String, dynamic> data) async {
    try {
      await _dio.put('/admin/users', data: data);
      return true;
    } catch (e) { return false; }
  }

  Future<bool> deleteUser(int id) async {
    try {
      await _dio.delete('/admin/users', queryParameters: {'id': id});
      return true;
    } catch (e) { return false; }
  }

  // --- ORDERS ---
  Future<List<dynamic>> getOrders() async {
    try {
      final response = await _dio.get('/admin_orders');
      return response.data['orders'] ?? [];
    } catch (e) { return []; }
  }

  // Cập nhật trạng thái đơn hàng (Mới thêm)
  Future<bool> updateOrderStatus(int id, String status) async {
    try {
      await _dio.put('/admin_orders', data: {'id': id, 'status': status});
      return true;
    } catch (e) {
      print("Update order failed: $e");
      return false;
    }
  }

  // --- CHAT ---
  Future<List<dynamic>> getConversations() async {
    try {
      final response = await _dio.get('/admin/chat_conversations');
      return response.data['conversations'] ?? [];
    } catch (e) { return []; }
  }

  Future<List<dynamic>> getChatHistory(int userId) async {
    try {
      final response = await _dio.get('/chat/history', queryParameters: {'user_id': userId});
      return response.data['messages'] ?? [];
    } catch (e) { return []; }
  }
}
