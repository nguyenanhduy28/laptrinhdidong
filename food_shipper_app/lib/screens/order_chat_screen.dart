import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/shipper.dart';
import '../services/api_service.dart';

class OrderChatScreen extends StatefulWidget {
  final int orderId;
  
  const OrderChatScreen({super.key, required this.orderId});

  @override
  State<OrderChatScreen> createState() => _OrderChatScreenState();
}

class _OrderChatScreenState extends State<OrderChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  WebSocketChannel? _channel;
  final Shipper? currentShipper = ApiService.currentShipper;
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Đã kết nối tới chat server"), backgroundColor: Colors.green, duration: Duration(seconds: 1)),
      );

      _channel!.stream.listen(
        (message) {
          try {
            final decodedMessage = jsonDecode(message);
            setState(() {
              _messages.insert(0, decodedMessage); // Chèn vào đầu
            });
          } catch (e) {
            print("Lỗi decode message: $e");
          }
        },
        onDone: () {
          if (mounted) {
            setState(() {
              _isConnected = false;
              _channel = null;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Mất kết nối. Đang thử lại..."), backgroundColor: Colors.orange, duration: Duration(seconds: 2)),
            );
            Future.delayed(const Duration(seconds: 3), () {
              if (mounted && !_isConnected) _connect();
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
      print("Error connecting to WebSocket: $e");
      if (mounted) {
         setState(() => _isConnected = false);
      }
    }
  }

  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;
    
    if (!_isConnected || _channel == null) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Chưa kết nối. Vui lòng đợi..."), backgroundColor: Colors.red),
      );
      _connect();
      return;
    }

    if (currentShipper != null) {
      final message = {
        'order_id': widget.orderId,
        'sender_id': currentShipper!.id,
        'sender_role': 'shipper', 
        'message': _controller.text.trim(),
      };
      
      try {
        _channel!.sink.add(jsonEncode(message));
        setState(() {
          _messages.insert(0, message); // Chèn vào đầu
        });
        _controller.clear();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gửi lỗi: $e")),
        );
      }
    }
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Chat - Đơn #${widget.orderId}"),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isConnected ? Colors.greenAccent : Colors.redAccent,
                  boxShadow: [
                    BoxShadow(color: Colors.black26, blurRadius: 2, offset: Offset(0, 1))
                  ]
                ),
              ),
            ),
          )
        ],
      ),
      body: Column(
        children: [
          if (!_isConnected)
            Container(
              color: Colors.red[100],
              padding: const EdgeInsets.all(8),
              width: double.infinity,
              child: const Text("Đang mất kết nối tới máy chủ chat...", style: TextStyle(color: Colors.red, fontSize: 12), textAlign: TextAlign.center),
            ),

          Expanded(
            child: _isLoadingHistory
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(8.0),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isMe = message['sender_id'] == currentShipper?.id && message['sender_role'] == 'shipper';

                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.blueGrey[600] : Colors.grey[300],
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
                        bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message['message'],
                          style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.2), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, -1))
        ]
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Nhập tin nhắn...',
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: _isConnected ? Colors.blueGrey : Colors.grey,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white, size: 20),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }
}
