import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../services/api_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  WebSocketChannel? _channel;
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _loadHistoryAndConnect();
  }

  Future<void> _loadHistoryAndConnect() async {
    final user = ApiService.currentUser;
    if (user == null || user.id == null) return; // Kiểm tra null safety cho ID

    // getAdminChatHistory expects non-nullable int
    final history = await ApiService().getAdminChatHistory(user.id!);
    if (mounted) {
      setState(() {
        _messages.addAll(history.reversed.map((e) => e as Map<String, dynamic>));
      });
    }
    _connect();
  }

  void _connect() {
    final user = ApiService.currentUser;
    if (user == null || user.id == null) return;

    try {
      final uri = Uri.parse('${ApiService.baseUrl.replaceFirst('http', 'ws')}/ws/support/${user.id}');
      _channel = WebSocketChannel.connect(uri);
      setState(() => _isConnected = true);

      _channel!.stream.listen((message) {
        final decoded = jsonDecode(message);
        if (mounted) {
          setState(() {
            _messages.insert(0, decoded);
          });
        }
      }, onDone: () {
        if(mounted) setState(() => _isConnected = false);
      });
    } catch (e) {
      print("WS Error: $e");
    }
  }

  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;
    
    final msg = {
      'sender_role': 'user',
      'message': _controller.text.trim(),
    };
    
    _channel?.sink.add(jsonEncode(msg));
    setState(() {
      _messages.insert(0, msg);
    });
    _controller.clear();
  }

  @override
  void dispose() {
    _channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Hỗ Trợ Khách Hàng")),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isMe = msg['sender_role'] == 'user';
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isMe ? Colors.blue[100] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(msg['message']),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _controller, decoration: const InputDecoration(hintText: "Nhập tin nhắn..."))),
                IconButton(icon: const Icon(Icons.send), onPressed: _sendMessage),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
