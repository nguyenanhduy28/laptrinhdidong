import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'order_chat_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  // Future sẽ được quản lý bởi State
  late Future<List<dynamic>> _orderHistoryFuture;

  @override
  void initState() {
    super.initState();
    _orderHistoryFuture = _fetchOrderHistory();
  }

  // Hàm riêng biệt chuyên để gọi API
  Future<List<dynamic>> _fetchOrderHistory() {
    final userId = ApiService.currentUser?.id;
    if (userId != null) {
      return ApiService().getOrderHistory(userId);
    } else {
      return Future.error("Người dùng chưa đăng nhập!");
    }
  }

  // Hàm xử lý refresh đúng chuẩn
  Future<void> _handleRefresh() async {
    final newFuture = _fetchOrderHistory();
    setState(() {
      _orderHistoryFuture = newFuture;
    });
    await newFuture.catchError((_) => []);
  }

  Widget _buildStatusChip(String status) {
    Color chipColor;
    String statusText;
    switch (status.toLowerCase()) {
      case 'pending':
        chipColor = Colors.orange.shade100;
        statusText = 'Đang chờ';
        break;
      case 'accepted':
        chipColor = Colors.blue.shade100;
        statusText = 'Đã xác nhận';
        break;
      case 'shipping':
        chipColor = Colors.purple.shade100;
        statusText = 'Đang giao';
        break;
      case 'delivered':
        chipColor = Colors.green.shade100;
        statusText = 'Đã giao';
        break;
      case 'completed':
        chipColor = Colors.green.shade100;
        statusText = 'Hoàn thành';
        break;
      case 'cancelled':
      case 'cancelled_by_shipper':
        chipColor = Colors.red.shade100;
        statusText = 'Đã hủy';
        break;
      default:
        chipColor = Colors.grey.shade200;
        statusText = status;
    }
    return Chip(
      label: Text(statusText, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
      backgroundColor: chipColor,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    );
  }

  Widget _buildShipperInfo(dynamic shipperInfo, int orderId) {
    if (shipperInfo == null) {
      return const Text("Đang tìm tài xế...", style: TextStyle(fontStyle: FontStyle.italic));
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.delivery_dining)),
      title: Text('Tài xế: ${shipperInfo['name']}'),
      subtitle: Text('SĐT: ${shipperInfo['phone']}'),
      trailing: IconButton(
        icon: const Icon(Icons.chat_bubble_outline, color: Colors.blueAccent, size: 28),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OrderChatScreen(
                orderId: orderId,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch Sử Đơn Hàng'),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _orderHistoryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    Text('Lỗi tải dữ liệu: ${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _handleRefresh,
                      child: const Text('Thử lại'),
                    )
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Bạn chưa có đơn hàng nào.'));
          }

          final orders = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _handleRefresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(10.0),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];

                final DateTime createdAt = DateTime.tryParse(order['created_at'] ?? '') ?? DateTime.now();
                final String formattedDate = DateFormat('HH:mm, dd/MM/yyyy').format(createdAt);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Đơn hàng #${order['id']}',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            _buildStatusChip(order['status']),
                          ],
                        ),
                        Text(formattedDate, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        const Divider(height: 20),
                        
                        if (order['items'] != null)
                          ...List.generate(order['items'].length, (itemIndex) {
                            final item = order['items'][itemIndex];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4.0),
                              child: Text('${item['quantity']}x ${item['food_name']}'),
                            );
                          }),

                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'Tổng tiền: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(order['total_amount'])}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                        const Divider(height: 20),
                        _buildShipperInfo(order['shipper_info'], order['id']),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
