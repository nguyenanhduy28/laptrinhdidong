import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../models/cart.dart';
import '../services/api_service.dart';
import 'tracking_screen.dart';
import 'profile_screen.dart'; // Import Profile Screen

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final cart = CartManager();
  final ApiService _apiService = ApiService();
  bool _isLoading = false;

  Future<void> _placeOrder() async {
    if (cart.items.isEmpty) return;
    
    final user = ApiService.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập để đặt hàng!")));
      return;
    }

    final userId = user.id;
    if (userId == null) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi: Không tìm thấy ID người dùng.")));
      return;
    }

    // --- KIỂM TRA THÔNG TIN ---
    if (user.address == null || user.address!.trim().isEmpty || 
        user.phoneNumber == null || user.phoneNumber!.trim().isEmpty) {
      
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Thiếu thông tin"),
          content: const Text("Vui lòng cập nhật Số điện thoại và Địa chỉ giao hàng trong hồ sơ trước khi đặt hàng."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Để sau"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
              },
              child: const Text("Cập nhật ngay"),
            ),
          ],
        ),
      );
      return;
    }
    // ---------------------------

    setState(() => _isLoading = true);

    try {
      final orderItems = cart.getItemsForApi(); 

      final result = await _apiService.createOrder(
        userId,
        user.address!, // Chắc chắn không null
        "COD",
        orderItems
      );

      if (result != null && mounted) {
        Navigator.pushReplacement(
          context, 
          MaterialPageRoute(builder: (_) => TrackingScreen(orderInfo: result))
        );
        
        cart.clearCart();

      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đặt hàng thất bại!")));
      }
    } catch (e) {
      String errorMessage = "Có lỗi xảy ra";
      if (e is DioException && e.response?.data is Map) {
          errorMessage = e.response!.data['message'] ?? 'Đặt hàng thất bại từ server.';
      } else {
          errorMessage = "Lỗi: ${e.toString()}";
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage))
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cart,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(title: const Text("Giỏ Hàng")),
          body: cart.items.isEmpty
              ? const Center(child: Text("Giỏ hàng của bạn đang trống!"))
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: cart.items.length,
                        itemBuilder: (context, index) {
                          final item = cart.items[index];
                          final optionsText = item.selectedOptions.map((opt) => '+ ${opt.name}').join(', ');

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: Image.network(item.food.firstImageUrl, width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.restaurant, size: 40)),
                              title: Text(item.food.name),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("${item.totalPrice.toStringAsFixed(0)}đ"),
                                  if (optionsText.isNotEmpty)
                                    Text(optionsText, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                  if (item.note.isNotEmpty)
                                    Text('Ghi chú: "${item.note}"', style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey[600])),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(onPressed: () => cart.updateQuantity(item, item.quantity - 1), icon: const Icon(Icons.remove_circle_outline)),
                                  Text(item.quantity.toString(), style: const TextStyle(fontSize: 16)),
                                  IconButton(onPressed: () => cart.updateQuantity(item, item.quantity + 1), icon: const Icon(Icons.add_circle_outline)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _placeOrder,
                            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                            child: Text("Đặt hàng (${cart.getTotalAmount().toStringAsFixed(0)}đ)"),
                          ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
