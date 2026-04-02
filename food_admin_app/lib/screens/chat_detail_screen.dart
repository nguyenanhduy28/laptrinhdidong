import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../services/api_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final int userId;
  final String? userName;

  const ChatDetailScreen({super.key, required this.userId, this.userName});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  WebSocketChannel? _channel;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _connect();
  }

  void _loadHistory() async {
    final history = await ApiService().getChatHistory(widget.userId);
    if (mounted) {
      setState(() {
        _messages.addAll(history.reversed.map((e) => e as Map<String, dynamic>));
      });
    }
  }

  void _connect() {
    try {
      final uri = Uri.parse('${ApiService.baseUrl.replaceFirst('http', 'ws')}/ws/support/${widget.userId}');
      _channel = WebSocketChannel.connect(uri);
      _channel!.stream.listen((message) {
        final decoded = jsonDecode(message);
        if (mounted) {
          setState(() => _messages.insert(0, decoded));
        }
      });
    } catch (e) {
      print("WS Error: $e");
    }
  }

  void _sendMessage() {
    if (_controller.text.isEmpty) return;
    final msg = {'sender_role': 'admin', 'message': _controller.text};
    _channel?.sink.add(jsonEncode(msg));
    setState(() => _messages.insert(0, msg));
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
      appBar: AppBar(title: Text("Chat: ${widget.userName}")),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isAdmin = msg['sender_role'] == 'admin';
                return Align(
                  alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isAdmin ? Colors.blue[100] : Colors.grey[200],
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
                Expanded(child: TextField(controller: _controller)),
                IconButton(icon: const Icon(Icons.send), onPressed: _sendMessage),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
