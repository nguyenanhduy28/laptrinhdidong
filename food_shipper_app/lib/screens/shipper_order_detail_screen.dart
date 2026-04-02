import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/shipper.dart';
import '../services/api_service.dart';
import 'order_chat_screen.dart';

class ShipperOrderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  const ShipperOrderDetailScreen({super.key, required this.order});

  @override
  State<ShipperOrderDetailScreen> createState() => _ShipperOrderDetailScreenState();
}

class _ShipperOrderDetailScreenState extends State<ShipperOrderDetailScreen> {
  final ApiService _apiService = ApiService();
  late String _currentStatus;
  bool _isLoading = false;
  final formatter = NumberFormat('#,##0', 'vi_VN');

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.order['status'].toString();
  }

  Future<void> _updateStatus(String newStatus) async {
    if (_isLoading || _currentStatus == newStatus) return;
    
    setState(() {
      _isLoading = true;
    });

    final success = await _apiService.updateOrderStatus(
      widget.order['id'].toString(),
      newStatus,
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
    
    if (success) {
      setState(() {
        _currentStatus = newStatus;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Đã cập nhật trạng thái: ${_getStatusDisplay(newStatus)}"), backgroundColor: Colors.green),
      );
      
      if (newStatus == 'delivered' || newStatus == 'cancelled_by_shipper' || newStatus == 'cancelled') {
        Navigator.pop(context, true);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Cập nhật trạng thái thất bại!"), backgroundColor: Colors.red),
      );
    }
  }

  String _getStatusDisplay(String status) {
    switch (status) {
      case 'pending': return "Đang chờ";
      case 'accepted': return "Đã xác nhận";
      case 'shipping': return "Đang giao";
      case 'delivered': return "Đã giao";
      case 'cancelled': return "Đã hủy";
      case 'cancelled_by_shipper': return "Đã hủy (Tài xế)";
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final double totalAmount = double.tryParse(order['total_amount'].toString()) ?? 0.0;

    // Logic hiển thị địa chỉ: Ưu tiên địa chỉ thực tế (user_current_address) nếu có
    String displayAddress = order['address'] ?? 'N/A';
    if (order['user_current_address'] != null && 
        order['user_current_address'].toString().isNotEmpty &&
        (displayAddress == 'Địa chỉ mặc định' || displayAddress.isEmpty)) {
      displayAddress = order['user_current_address'];
    }

    final Color statusColor = switch (_currentStatus) {
      'pending' => Colors.blueAccent,
      'accepted' => Colors.lightBlue,
      'shipping' => Colors.orange,
      'delivered' => Colors.green,
      'cancelled' || 'cancelled_by_shipper' => Colors.red,
      _ => Colors.grey,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text("Đơn hàng #${order['id']}"),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                // THÔNG TIN TỔNG QUAN
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Tổng tiền: ${formatter.format(totalAmount)}đ", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                        const Divider(height: 20),
                        Text("Thanh toán: ${order['payment_method']}"),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Text("Trạng thái hiện tại: "),
                            Text(
                              _getStatusDisplay(_currentStatus),
                              style: TextStyle(fontWeight: FontWeight.bold, color: statusColor),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                
                // THÔNG TIN KHÁCH HÀNG
                const Text("Thông tin Khách hàng", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Tên: ${order['user_name'] ?? 'N/A'}", style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 5),
                        Text("SĐT: ${order['user_phone'] ?? 'N/A'}"),
                        const SizedBox(height: 5),
                        const Text("Địa chỉ giao hàng:"),
                        Text(displayAddress, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        if (order['user_current_address'] != null && order['user_current_address'] != displayAddress)
                           Text("(Đ/c hồ sơ: ${order['user_current_address']})", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                        const Divider(),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            icon: const Icon(Icons.chat_bubble_outline),
                            label: const Text("Chat với Khách hàng"),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => OrderChatScreen(orderId: order['id']),
                                ),
                              );
                            },
                          ),
                        )
                      ],
                    ),
                  ),
                ),
                
                // Nút hành động
                const SizedBox(height: 30),
                _buildActionButtons(context),
              ],
            ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    switch (_currentStatus) {
      case 'pending':
        return Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: const Text("Xác nhận đơn"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                onPressed: () => _updateStatus('accepted'),
              ),
            ),
            const SizedBox(height: 10),
            _buildCancelButton(),
          ],
        );
      case 'accepted':
        return Column(
          children: [
             SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.local_shipping),
                label: const Text("Bắt đầu giao hàng"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
                onPressed: () => _updateStatus('shipping'),
              ),
            ),
            const SizedBox(height: 10),
            _buildCancelButton(),
          ],
        );
      case 'shipping':
        return Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.done_all),
                label: const Text("Đã giao hàng"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                onPressed: () => _updateStatus('delivered'),
              ),
            ),
            const SizedBox(height: 10),
            _buildCancelButton(),
          ],
        );
      case 'delivered':
      case 'cancelled':
      case 'cancelled_by_shipper':
        return Center(
          child: Text(
            "Đơn đã kết thúc: ${_getStatusDisplay(_currentStatus)}",
            style: TextStyle(color: Colors.grey.shade700, fontStyle: FontStyle.italic),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCancelButton() {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        icon: const Icon(Icons.cancel, color: Colors.red),
        label: const Text("Hủy đơn hàng"),
        onPressed: () => _updateStatus('cancelled_by_shipper'),
      ),
    );
  }
}
