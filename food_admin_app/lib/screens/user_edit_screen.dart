import 'package:flutter/material.dart';
import '../services/api_service.dart';

class UserEditScreen extends StatefulWidget {
  final Map<String, dynamic>? user;
  const UserEditScreen({super.key, this.user});

  @override
  State<UserEditScreen> createState() => _UserEditScreenState();
}

class _UserEditScreenState extends State<UserEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _passwordController = TextEditingController(); // Only for create or reset
  String _role = 'user';

  @override
  void initState() {
    super.initState();
    if (widget.user != null) {
      _usernameController.text = widget.user!['username'];
      _fullNameController.text = widget.user!['full_name'];
      _role = widget.user!['role'];
    }
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'username': _usernameController.text,
      'full_name': _fullNameController.text,
      'role': _role,
      if (_passwordController.text.isNotEmpty) 'password': _passwordController.text,
    };

    bool success;
    if (widget.user == null) {
      success = await ApiService().createUser(data);
    } else {
      data['id'] = widget.user!['id'];
      success = await ApiService().updateUser(data);
    }

    if (mounted) {
      if (success) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi lưu dữ liệu")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.user != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? "Sửa User" : "Thêm User")),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: "Username"),
              enabled: !isEditing, // Username cannot change usually
              validator: (v) => v!.isEmpty ? "Nhập username" : null,
            ),
            TextFormField(
              controller: _fullNameController,
              decoration: const InputDecoration(labelText: "Họ tên"),
            ),
            TextFormField(
              controller: _passwordController,
              decoration: InputDecoration(labelText: isEditing ? "Mật khẩu mới (Để trống nếu không đổi)" : "Mật khẩu"),
              obscureText: true,
              validator: (v) => (!isEditing && v!.isEmpty) ? "Nhập mật khẩu" : null,
            ),
            DropdownButtonFormField<String>(
              value: _role,
              decoration: const InputDecoration(labelText: "Vai trò"),
              items: const [
                DropdownMenuItem(value: 'user', child: Text('User')),
                DropdownMenuItem(value: 'shipper', child: Text('Shipper')),
                DropdownMenuItem(value: 'admin', child: Text('Admin')),
              ],
              onChanged: (val) => setState(() => _role = val!),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _save,
              child: const Text("LƯU"),
            )
          ],
        ),
      ),
    );
  }
}
