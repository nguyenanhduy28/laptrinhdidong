import 'package:flutter/material.dart';
import '../services/api_service.dart';

class FoodEditScreen extends StatefulWidget {
  final Map<String, dynamic>? food; // null = create new
  const FoodEditScreen({super.key, this.food});

  @override
  State<FoodEditScreen> createState() => _FoodEditScreenState();
}

class _FoodEditScreenState extends State<FoodEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _imageController = TextEditingController();
  
  String _category = 'Đồ ăn'; 
  List<Map<String, dynamic>> _options = [];

  @override
  void initState() {
    super.initState();
    if (widget.food != null) {
      _nameController.text = widget.food!['name'];
      _descController.text = widget.food!['description'];
      _priceController.text = widget.food!['price'].toString();
      _category = widget.food!['category'] ?? 'Đồ ăn'; // Load category cũ
      
      List<dynamic> imgs = widget.food!['image_urls'] ?? [];
      if (imgs.isNotEmpty) _imageController.text = imgs.first;

      List<dynamic> opts = widget.food!['options'] ?? [];
      _options = opts.map((o) => {'name': o['name'], 'price': o['price']}).toList();
    }
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'name': _nameController.text,
      'description': _descController.text,
      'price': double.tryParse(_priceController.text) ?? 0,
      'image_url': _imageController.text,
      'category': _category, // Lưu category đã chọn
    };

    bool success;
    if (widget.food == null) {
      success = await ApiService().createFood(data);
    } else {
      data['id'] = widget.food!['id'];
      success = await ApiService().updateFood(data);
      if (success) {
        await ApiService().updateFoodOptions(widget.food!['id'], _options);
      }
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.food == null ? "Thêm Món" : "Sửa Món")),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: "Tên món"), validator: (v) => v!.isEmpty ? "Nhập tên" : null),
            const SizedBox(height: 10),
            
            // DROPDOWN DANH MỤC
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(labelText: "Danh mục", border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'Đồ ăn', child: Text('Đồ ăn')),
                DropdownMenuItem(value: 'Nước uống', child: Text('Nước uống')),
                DropdownMenuItem(value: 'Khác', child: Text('Khác')),
              ],
              onChanged: (val) => setState(() => _category = val!),
            ),
            const SizedBox(height: 10),

            TextFormField(controller: _descController, decoration: const InputDecoration(labelText: "Mô tả")),
            TextFormField(controller: _priceController, decoration: const InputDecoration(labelText: "Giá"), keyboardType: TextInputType.number),
            TextFormField(controller: _imageController, decoration: const InputDecoration(labelText: "URL Ảnh (ví dụ: images/pho.jpg)")),
            const SizedBox(height: 20),
            
            const Text("Tùy chọn (Topping):", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ..._options.asMap().entries.map((entry) {
              int idx = entry.key;
              Map<String, dynamic> opt = entry.value;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: opt['name'],
                          decoration: const InputDecoration(labelText: "Tên"),
                          onChanged: (val) => _options[idx]['name'] = val,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          initialValue: opt['price'].toString(),
                          decoration: const InputDecoration(labelText: "Giá"),
                          keyboardType: TextInputType.number,
                          onChanged: (val) => _options[idx]['price'] = double.tryParse(val) ?? 0,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          setState(() {
                            _options.removeAt(idx);
                          });
                        },
                      )
                    ],
                  ),
                ),
              );
            }),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _options.add({'name': '', 'price': 0});
                });
              },
              icon: const Icon(Icons.add),
              label: const Text("Thêm tùy chọn"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
              child: const Text("LƯU"),
            )
          ],
        ),
      ),
    );
  }
}
