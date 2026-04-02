import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class OrderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late String _currentStatus;
  bool _isLoading = false;
  final formatter = NumberFormat('#,##0', 'vi_VN');

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.order['status'].toString();
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isLoading = true);
    final success = await ApiService().updateOrderStatus(widget.order['id'], newStatus);
    setState(() => _isLoading = false);

    if (success) {
      setState(() => _currentStatus = newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cập nhật thành công!"), backgroundColor: Colors.green));
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi cập nhật"), backgroundColor: Colors.red));
      }
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending': return 'Đang chờ';
      case 'accepted': return 'Đã xác nhận';
      case 'shipping': return 'Đang giao';
      case 'delivered': return 'Đã giao';
      case 'cancelled': return 'Đã hủy';
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final items = order['items'] as List<dynamic>? ?? [];
    final double total = double.tryParse(order['total_amount'].toString()) ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text("Đơn hàng #${order['id']}")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // TRẠNG THÁI
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  const Text("Trạng thái: ", style: TextStyle(fontSize: 16)),
                  Text(_getStatusText(_currentStatus), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // THÔNG TIN KHÁCH HÀNG
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Thông tin khách hàng", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const Divider(),
                  Text("Tên: ${order['full_name']}"),
                  const SizedBox(height: 5),
                  Text("SĐT: ${order['phone_number'] ?? 'N/A'}"),
                  const SizedBox(height: 5),
                  Text("Địa chỉ: ${order['address']}"),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // DANH SÁCH MÓN
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Chi tiết đơn hàng", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const Divider(),
                  if (items.isEmpty) const Text("Không có thông tin món ăn"),
                  ...items.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text("${item['quantity']}x ${item['food_name']}")),
                        Text("${formatter.format(item['price'])}đ"),
                      ],
                    ),
                  )),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("TỔNG CỘNG:", style: TextStyle(fontWeight: FontWeight.bold)),
                      Text("${formatter.format(total)}đ", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ACTIONS
          if (_currentStatus == 'pending')
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _updateStatus('accepted'),
                icon: const Icon(Icons.check),
                label: const Text("XÁC NHẬN ĐƠN"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
              ),
            ),
          
          if (_currentStatus == 'accepted')
             SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _updateStatus('shipping'),
                icon: const Icon(Icons.local_shipping),
                label: const Text("BẮT ĐẦU GIAO HÀNG"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
              ),
            ),

          if (_currentStatus == 'shipping')
             SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : () => _updateStatus('delivered'),
                icon: const Icon(Icons.done_all),
                label: const Text("HOÀN THÀNH ĐƠN"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
              ),
            ),

          if (_currentStatus != 'cancelled' && _currentStatus != 'delivered' && _currentStatus != 'cancelled_by_shipper')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: _isLoading ? null : () => _updateStatus('cancelled'),
                  icon: const Icon(Icons.cancel),
                  label: const Text("HỦY ĐƠN HÀNG"),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
