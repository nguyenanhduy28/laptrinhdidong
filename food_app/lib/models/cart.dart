import 'package:flutter/foundation.dart';
import 'food.dart';

// Model cho một món hàng trong giỏ, có kèm tùy chọn và ghi chú
class CartItem {
  final Food food;
  int quantity;
  final List<FoodOption> selectedOptions;
  final String note;

  CartItem({
    required this.food,
    this.quantity = 1,
    this.selectedOptions = const [],
    this.note = '',
  });

  // Tính tổng tiền cho món hàng này (giá món + giá các tùy chọn) * số lượng
  double get totalPrice {
    final optionsPrice = selectedOptions.fold<double>(0, (sum, option) => sum + option.price);
    return (food.price + optionsPrice) * quantity;
  }
}

// Lớp quản lý giỏ hàng (Singleton và ChangeNotifier)
class CartManager extends ChangeNotifier {
  static final CartManager _instance = CartManager._internal();
  factory CartManager() => _instance;
  CartManager._internal();

  final List<CartItem> items = [];

  // Thêm một món vào giỏ với logic gộp thông minh
  void addToCart(Food food, {List<FoodOption> selectedOptions = const [], String note = ''}) {
    try {
      // Tìm món hàng y hệt (cùng món, cùng tùy chọn, cùng ghi chú)
      final existingItem = items.firstWhere((item) =>
          item.food.id == food.id &&
          listEquals(item.selectedOptions, selectedOptions) &&
          item.note == note);
      // Nếu tìm thấy, chỉ tăng số lượng
      existingItem.quantity++;
    } catch (e) {
      // Nếu không tìm thấy, thêm một item mới hoàn toàn
      items.add(CartItem(
        food: food,
        quantity: 1,
        selectedOptions: selectedOptions,
        note: note,
      ));
    }
    notifyListeners();
  }
  
  void removeFromCart(CartItem item) {
    items.remove(item);
    notifyListeners();
  }

  // Cập nhật số lượng của một item trong giỏ
  void updateQuantity(CartItem item, int newQuantity) {
    if (newQuantity <= 0) {
      removeFromCart(item); // Hàm này đã gọi notifyListeners()
    } else {
      item.quantity = newQuantity;
      notifyListeners();
    }
  }

  void clearCart() {
    items.clear();
    notifyListeners();
  }

  double getTotalAmount() {
    return items.fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  List<Map<String, dynamic>> getItemsForApi() {
    return items.map((item) => {
      'food_id': item.food.id,
      'quantity': item.quantity,
      'price': item.food.price, // Giá gốc của món ăn
      'note': item.note,
      'options': item.selectedOptions.map((opt) => opt.toJson()).toList(),
    }).toList();
  }
}
