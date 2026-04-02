import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/user.dart';
import '../services/api_service.dart';

class OrderChatScreen extends StatefulWidget {
  final int orderId;
  const OrderChatScreen({super.key, required this.orderId});

  @override
  State<OrderChatScreen> createState() => _OrderChatScreenState();
}

class _OrderChatScreenState extends State<OrderChatScreen> {
  final TextEditingController _controller = TextEditingController();
  // List chứa tin nhắn: Index 0 là tin nhắn MỚI NHẤT (vì ListView reverse: true)
  final List<Map<String, dynamic>> _messages = [];
  WebSocketChannel? _channel;
  final User? currentUser = ApiService.currentUser;
  bool _isConnected = false;
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistoryAndConnect();
  }

  Future<void> _loadHistoryAndConnect() async {
    try {
      final history = await ApiService().getOrderChatHistory(widget.orderId);
      if (mounted) {
        setState(() {
          // History từ API trả về: [Cũ nhất -> Mới nhất]
          // ListView reverse cần: [Mới nhất -> Cũ nhất]
          // => Đảo ngược list history và gán vào _messages
          _messages.clear();
          _messages.addAll(history.reversed.map((e) => e as Map<String, dynamic>));
          _isLoadingHistory = false;
        });
      }
    } catch (e) {
      print("Lỗi tải lịch sử chat: $e");
      if (mounted) setState(() => _isLoadingHistory = false);
    }
    
    _connect();
  }
  
  void _connect() {
    if (_channel != null) return;

    try {
      final uri = Uri.parse('${ApiService.baseUrl.replaceFirst('http', 'ws')}/ws/chat/${widget.orderId}');
      _channel = WebSocketChannel.connect(uri);
      
      setState(() => _isConnected = true);
      
      _channel!.stream.listen(
        (message) {
          final decodedMessage = jsonDecode(message);
          if (mounted) {
            setState(() {
              // Tin nhắn mới đến -> Chèn vào đầu danh sách (đáy màn hình)
              _messages.insert(0, decodedMessage);
            });
          }
        },
        onDone: () {
          if (mounted) {
            setState(() {
              _isConnected = false;
              _channel = null;
            });
          }
        },
        onError: (error) {
          if (mounted) {
             setState(() {
              _isConnected = false;
              _channel = null;
            });
          }
        },
      );

    } catch(e) {
      print("Error creating WebSocket connection: $e");
      if (mounted) setState(() => _isConnected = false);
    }
  }

  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;
    
    if (_channel == null || !_isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mất kết nối. Đang kết nối lại...")));
      _connect();
      return;
    }

    if (currentUser != null) {
      final message = {
        'sender_id': currentUser!.id,
        'sender_role': 'user',
        'message': _controller.text.trim(),
      };
      
      try {
        _channel!.sink.add(jsonEncode(message));
        setState(() {
          _messages.insert(0, message); // Chèn vào đầu
        });
        _controller.clear();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi gửi tin nhắn")));
      }
    }
  }

  @override
  void dispose() {
    _channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Chat - Đơn #${widget.orderId}"),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Icon(Icons.circle, color: _isConnected ? Colors.green : Colors.red, size: 12),
          ),
        ],
      ),
      body: Column(
        children: [
           if (!_isConnected)
            Container(
              color: Colors.red[100],
              padding: const EdgeInsets.all(8),
              width: double.infinity,
              child: const Text("Đang mất kết nối...", style: TextStyle(color: Colors.red, fontSize: 12), textAlign: TextAlign.center),
            ),
          Expanded(
            child: _isLoadingHistory 
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
              reverse: true, // List cuộn từ dưới lên
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isMe = message['sender_id'] == currentUser?.id && message['sender_role'] == 'user';
                
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.blueAccent : Colors.grey[300],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      message['message'],
                      style: TextStyle(color: isMe ? Colors.white : Colors.black),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _controller, decoration: const InputDecoration(hintText: 'Nhập tin nhắn...'))),
                IconButton(icon: const Icon(Icons.send), onPressed: _sendMessage),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
