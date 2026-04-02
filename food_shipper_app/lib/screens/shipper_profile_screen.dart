import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Để sử dụng input formatters
import '../models/shipper.dart';
import '../services/api_service.dart';

class ShipperProfileScreen extends StatefulWidget {
  const ShipperProfileScreen({super.key});

  @override
  State<ShipperProfileScreen> createState() => _ShipperProfileScreenState();
}

class _ShipperProfileScreenState extends State<ShipperProfileScreen> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _fullNameController;
  late TextEditingController _phoneController;
  late TextEditingController _vehicleController;
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    final shipper = ApiService.currentShipper;
    if (shipper != null) {
      _fullNameController = TextEditingController(text: shipper.fullName);
      _phoneController = TextEditingController(text: shipper.phoneNumber);
      _vehicleController = TextEditingController(text: shipper.vehicle ?? '');
      _selectedStatus = shipper.status ?? 'available'; // Giá trị mặc định nếu null
    } else {
      // Trường hợp không có shipper đăng nhập (không nên xảy ra ở đây)
      _fullNameController = TextEditingController();
      _phoneController = TextEditingController();
      _vehicleController = TextEditingController();
      _selectedStatus = 'available';
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      setState(() {
        // Có thể thêm loading indicator ở đây nếu cần
      });

      try {
        final success = await _apiService.updateShipperProfile(
          _fullNameController.text,
          _phoneController.text,
          _vehicleController.text,
          _selectedStatus ?? 'available', // Đảm bảo có giá trị
        );

        if (!mounted) return;

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cập nhật thông tin thành công!'), backgroundColor: Colors.green),
          );
          // Quay lại màn hình trước đó và báo hiệu đã có thay đổi
          Navigator.pop(context, true); 
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cập nhật thông tin thất bại. Vui lòng thử lại.'), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: ${e.toString().replaceAll('Exception: ', '')}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông tin Shipper'),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form( 
          key: _formKey,
          child: ListView( // Sử dụng ListView để có thể scroll nếu nội dung dài
            children: [
              // Tên đầy đủ
              TextFormField(
                controller: _fullNameController,
                decoration: const InputDecoration(
                  labelText: 'Tên đầy đủ',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập tên.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Số điện thoại
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Số điện thoại',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly], // Chỉ cho phép nhập số
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập số điện thoại.';
                  }
                  // Có thể thêm validation số điện thoại ở đây nếu cần
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Biển số xe
              TextFormField(
                controller: _vehicleController,
                decoration: const InputDecoration(
                  labelText: 'Biển số xe',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.directions_car), // Hoặc Icon xe máy
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    // return 'Vui lòng nhập biển số xe.'; // Nếu biển số xe là bắt buộc
                    return null; // Nếu biển số xe là tùy chọn
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Trạng thái shipper
              DropdownButtonFormField<String>(
                value: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Trạng thái hoạt động',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.check_circle_outline),
                ),
                items: [
                  DropdownMenuItem(value: 'available', child: Text('Có sẵn (Available)')),
                  DropdownMenuItem(value: 'unavailable', child: Text('Không có sẵn (Unavailable)')),
                  // Thêm các trạng thái khác nếu có
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedStatus = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng chọn trạng thái.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Nút Lưu
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey, foregroundColor: Colors.white),
                  onPressed: _saveProfile,
                  child: const Text('LƯU THAY ĐỔI', style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
