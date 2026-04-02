import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final ApiService _apiService = ApiService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final currentUser = ApiService.currentUser;
    if (currentUser != null) {
      _nameController.text = currentUser.fullName ?? '';
      _phoneController.text = currentUser.phoneNumber ?? '';
      _addressController.text = currentUser.address ?? '';
    }
  }
  
  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    final currentUser = ApiService.currentUser;
    if (currentUser?.id == null) return;
    
    setState(() => _isLoading = true);
    try {
      final success = await _apiService.updateProfile(
        currentUser!.id!,
        _nameController.text,
        _phoneController.text,
        _addressController.text,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(success ? "Cập nhật thành công!" : "Cập nhật thất bại."),
          backgroundColor: success ? Colors.green : Colors.red,
        ));
        if (success) {
          setState(() {
            ApiService.currentUser = currentUser.copyWith(
              fullName: _nameController.text,
              phoneNumber: _phoneController.text,
              address: _addressController.text,
            );
          });
        }
      }
    } catch(e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: ${e.toString()}")));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Thông Tin Cá Nhân")),
      body: ApiService.currentUser == null
          ? const Center(child: Text("Vui lòng đăng nhập để xem thông tin."))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: 'Họ và tên'), validator: (v) => v!.isEmpty ? 'Vui lòng nhập tên' : null),
                  const SizedBox(height: 16),
                  TextFormField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Số điện thoại'), keyboardType: TextInputType.phone),
                  const SizedBox(height: 16),
                  TextFormField(controller: _addressController, decoration: const InputDecoration(labelText: 'Địa chỉ')),
                  const SizedBox(height: 32),
                  _isLoading 
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                        onPressed: _updateProfile,
                        child: const Text('Lưu thay đổi'),
                      ),
                ],
              ),
            ),
    );
  }
}
