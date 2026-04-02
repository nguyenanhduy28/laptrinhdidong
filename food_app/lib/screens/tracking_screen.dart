import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../services/api_service.dart';

class TrackingScreen extends StatefulWidget {
  final Map<String, dynamic> orderInfo;
  const TrackingScreen({super.key, required this.orderInfo});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  late String _currentStatus;
  WebSocketChannel? _channel;

  @override
  void initState() {
    super.initState();
    // Khởi tạo trạng thái ban đầu từ orderInfo, nếu không có thì mặc định pending
    _currentStatus = widget.orderInfo['status'] ?? 'pending'; 
    _connectWebSocket();
  }

  void _connectWebSocket() {
    try {
      final orderId = widget.orderInfo['order_id'] ?? widget.orderInfo['id'];
      if (orderId == null) return;

      final uri = Uri.parse('${ApiService.baseUrl.replaceFirst('http', 'ws')}/ws/tracking/$orderId');
      
      _channel = WebSocketChannel.connect(uri);
      
      _channel!.stream.listen((message) {
        final data = jsonDecode(message);
        if (mounted && data['status'] != null) {
          setState(() {
            _currentStatus = data['status'];
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Trạng thái đơn hàng: ${_getStatusText(_currentStatus)}"),
              backgroundColor: Colors.blue,
              duration: const Duration(seconds: 2),
            )
          );
        }
      }, onError: (e) {
        print("Tracking WS Error: $e");
      });

    } catch (e) {
      print("Error setup tracking WS: $e");
    }
  }

  @override
  void dispose() {
    _channel?.sink.close();
    super.dispose();
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending': return 'Đang chờ';
      case 'accepted': return 'Đã xác nhận';
      case 'shipping': return 'Đang giao';
      case 'delivered': return 'Đã giao';
      case 'cancelled': return 'Đã hủy';
      case 'cancelled_by_shipper': return 'Đã hủy (Tài xế)';
      default: return status;
    }
  }
  
  Widget _buildTimeline() {
    int currentStep = 0;
    if (_currentStatus == 'accepted') currentStep = 1;
    if (_currentStatus == 'shipping') currentStep = 2;
    if (_currentStatus == 'delivered') currentStep = 3;
    
    if (_currentStatus.contains('cancel')) {
       return Container(
         padding: const EdgeInsets.all(16),
         color: Colors.red.shade100,
         child: Row(
           children: [
             const Icon(Icons.error, color: Colors.red),
             const SizedBox(width: 10),
             Text(_getStatusText(_currentStatus), style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
           ],
         ),
       );
    }

    return Column(
      children: [
        _buildStep(0, "Đang chờ", currentStep >= 0),
        _buildStep(1, "Đã xác nhận", currentStep >= 1),
        _buildStep(2, "Đang giao", currentStep >= 2),
        _buildStep(3, "Đã giao", currentStep >= 3, isLast: true),
      ],
    );
  }

  Widget _buildStep(int index, String title, bool isActive, {bool isLast = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              isActive ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isActive ? Colors.green : Colors.grey,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 30,
                color: isActive ? Colors.green : Colors.grey[300],
              ),
          ],
        ),
        const SizedBox(width: 10),
        Text(title, style: TextStyle(
          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          color: isActive ? Colors.black : Colors.grey,
        )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final shipperInfo = widget.orderInfo['shipper'] as Map<String, dynamic>?;
    // Xử lý ID đơn hàng có thể nằm ở key 'order_id' hoặc 'id' tùy vào API trả về
    final orderId = widget.orderInfo['order_id'] ?? widget.orderInfo['id'];

    return Scaffold(
      appBar: AppBar(
        title: Text("Theo dõi đơn hàng #$orderId"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_getStatusText(_currentStatus), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
            const SizedBox(height: 20),
            
            _buildTimeline(),

            const Divider(height: 40),
            
            if (shipperInfo != null)
              _buildShipperInfo(shipperInfo)
            else
              const Text("Đang tìm kiếm tài xế...", style: TextStyle(fontStyle: FontStyle.italic)),
            
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                child: const Text("Quay về trang chủ"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShipperInfo(Map<String, dynamic> shipper) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Thông tin tài xế:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(children: [const Icon(Icons.person, color: Colors.orange), const SizedBox(width: 10), Text(shipper['name'] ?? 'Unknown')]),
            const SizedBox(height: 5),
            Row(children: [const Icon(Icons.phone, color: Colors.orange), const SizedBox(width: 10), Text(shipper['phone'] ?? 'Unknown')]),
            const SizedBox(height: 5),
            Row(children: [const Icon(Icons.delivery_dining, color: Colors.orange), const SizedBox(width: 10), Text(shipper['vehicle'] ?? 'Xe máy')]),
          ],
        ),
      ),
    );
  }
}
