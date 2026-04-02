import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'dart:math';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/shipper.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';
import 'shipper_order_detail_screen.dart';
import 'login_screen.dart';
import 'shipper_profile_screen.dart';

class ShipperHomeScreen extends StatefulWidget {
  const ShipperHomeScreen({super.key});

  @override
  State<ShipperHomeScreen> createState() => _ShipperHomeScreenState();
}

class _ShipperHomeScreenState extends State<ShipperHomeScreen> {
  Future<List<dynamic>>? _ordersFuture;
  final ApiService _apiService = ApiService();
  final SocketService _socketService = SocketService();
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _loadOrders();
    _initNotifications();
    _socketService.connect();
    _listenToSocket();
  }

  void _initNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings();

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        if (response.payload != null) {
          try {
            final orderData = jsonDecode(response.payload!);
            // Tải lại danh sách để đảm bảo có đơn mới nhất
            await _loadOrders(); 
            if (mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ShipperOrderDetailScreen(order: orderData),
                ),
              );
            }
          } catch (e) {
            print("Payload error: $e");
          }
        }
      }
    );
  }

  void _listenToSocket() {
    _socketService.stream.listen((message) async {
      print("🔔 Shipper Received: $message");
      try {
        final data = jsonDecode(message);
        
        // Kiểm tra đúng loại thông báo
        if (data['type'] == 'new_order') {
          final order = data['order'];
          
          // Logic lọc: Nếu đơn hàng được gán cụ thể cho shipper khác thì bỏ qua
          // Nếu assigned_shipper_id == null (broadcast chung) hoặc trùng ID shipper hiện tại thì nhận
          final myId = ApiService.currentShipper?.id;
          final assignedId = order['assigned_shipper_id'];
          
          if (assignedId == null || (myId != null && assignedId == myId)) {
             // 1. Hiển thị thông báo
             await _showNotification(order);
             
             // 2. Rung điện thoại (Thay thế thư viện Vibration bằng HapticFeedback để fix lỗi build)
             await HapticFeedback.heavyImpact();
             await Future.delayed(const Duration(milliseconds: 500));
             await HapticFeedback.heavyImpact();

             // 3. Tải lại danh sách đơn
             _loadOrders();
             
             // 4. Hiển thị SnackBar trong app
             if (mounted) {
               ScaffoldMessenger.of(context).showSnackBar(
                 SnackBar(
                   content: Text("📦 Đơn hàng mới! #${order['id']} từ ${order['user_name']}"),
                   backgroundColor: Colors.green,
                   duration: const Duration(seconds: 5),
                   action: SnackBarAction(
                     label: 'XEM',
                     textColor: Colors.white,
                     onPressed: () {
                        // Logic mở chi tiết (cần fetch full details nếu payload thiếu)
                        // Ở đây ta load lại list rồi user bấm vào list là an toàn nhất
                        _loadOrders();
                     },
                   ),
                 )
               );
             }
          }
        }
      } catch (e) {
        print("Socket decode error: $e");
      }
    });
  }

  Future<void> _showNotification(Map<String, dynamic> order) async {
    final int notificationId = Random().nextInt(100000);
    
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'new_order_channel',
      'Đơn hàng mới',
      channelDescription: 'Thông báo khi có đơn hàng mới',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await flutterLocalNotificationsPlugin.show(
      notificationId,
      'Đơn hàng mới #${order['id']}',
      'Khách hàng: ${order['user_name']} - ${NumberFormat('#,##0', 'vi_VN').format(order['total_amount'])}đ',
      platformChannelSpecifics,
      payload: jsonEncode(order),
    );
  }

  Future<void> _loadOrders() async {
    setState(() {
      _ordersFuture = _apiService.getShipperOrders();
    });
  }
  
  void _handleLogout() {
    ApiService.currentShipper = null;
    _socketService.close();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  void _navigateToOrderDetail(Map<String, dynamic> order) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ShipperOrderDetailScreen(order: order),
      ),
    );

    if (result == true) {
      _loadOrders();
    }
  }

  void _navigateToProfile() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ShipperProfileScreen(),
      ),
    );
    
    if (result == true) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _socketService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shipperName = ApiService.currentShipper?.fullName ?? 'Shipper';
    final shipperVehicle = ApiService.currentShipper?.vehicle ?? 'Chưa cập nhật';
    final shipperStatus = ApiService.currentShipper?.status ?? 'Không rõ';
    final formatter = NumberFormat('#,##0', 'vi_VN');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Chào ${shipperName}", style: const TextStyle(fontSize: 18)),
            Text("Xe: ${shipperVehicle} • ${shipperStatus}", style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadOrders),
          IconButton(icon: const Icon(Icons.person), onPressed: _navigateToProfile),
          IconButton(icon: const Icon(Icons.logout), onPressed: _handleLogout),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Lỗi tải đơn: ${snapshot.error}"));
          }
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_shipping_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 10),
                  const Text("Chưa có đơn hàng nào.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final double totalAmount = double.tryParse(order['total_amount'].toString()) ?? 0.0;
              final status = order['status'].toString();
              
              String statusText = status;
              Color statusColor = Colors.grey;
              if (status == 'pending') { statusText = 'Đang chờ'; statusColor = Colors.blue; }
              if (status == 'accepted') { statusText = 'Đang thực hiện'; statusColor = Colors.orange; }
              if (status == 'shipping') { statusText = 'Đang giao'; statusColor = Colors.purple; }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: statusColor.withOpacity(0.2),
                    child: Text('#${order['id']}', style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
                  ),
                  title: Text("Khách: ${order['user_name'] ?? 'Ẩn danh'}"),
                  subtitle: Text("${formatter.format(totalAmount)}đ • $statusText"),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _navigateToOrderDetail(order),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
