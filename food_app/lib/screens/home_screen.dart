import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/food.dart';
import '../models/cart.dart';
import '../services/api_service.dart';
import 'cart_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'chat_screen.dart';
import 'food_detail_screen.dart';
import 'order_history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  
  final List<Widget> _screens = [
    const FoodListTab(),
    const OrderHistoryScreen(),
    const ProfileScreen(),
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        selectedItemColor: Colors.deepOrange,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Trang chủ"),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: "Đơn hàng"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Cá nhân"),
        ],
      ),
    );
  }
}

class FoodListTab extends StatefulWidget {
  const FoodListTab({super.key});

  @override
  State<FoodListTab> createState() => _FoodListTabState();
}

class _FoodListTabState extends State<FoodListTab> {
  late Future<List<Food>> _foodsFuture;
  final ApiService _apiService = ApiService();
  
  String _searchQuery = "";
  String _selectedCategory = "Tất cả";
  final List<String> _categories = ["Tất cả", "Đồ ăn", "Nước uống", "Khác"];

  @override
  void initState() {
    super.initState();
    _foodsFuture = _apiService.getFoods();
  }

  void _logout() {
    ApiService.currentUser = null;
    CartManager().clearCart();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  String _getFullImageUrl(String url) {
    String finalUrl = url;
    if (!url.startsWith('http')) {
      var cleanUrl = url;
      if (cleanUrl.startsWith('/')) cleanUrl = cleanUrl.substring(1);
      if (!cleanUrl.startsWith('images/')) {
        cleanUrl = 'images/$cleanUrl';
      }
      finalUrl = '${ApiService.baseUrl}/$cleanUrl';
    }
    
    // Thêm tham số ngẫu nhiên để tránh cache trình duyệt (Fix lỗi không hiện ảnh)
    final cacheBuster = DateTime.now().millisecondsSinceEpoch;
    return '$finalUrl?v=$cacheBuster';
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width > 600 ? 3 : 2;

    return Scaffold(
      appBar: AppBar(
        title: Text("Thực Đơn Hôm Nay", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 22)),
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: "Chat Hỗ trợ",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ChatScreen())),
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.deepOrange),
          ),
          IconButton(
            tooltip: "Giỏ hàng",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CartScreen())),
            icon: const Icon(Icons.shopping_cart_outlined, color: Colors.black87),
          ),
          IconButton(
            tooltip: "Đăng xuất",
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: Colors.grey),
          ),
        ],
      ),
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            color: Colors.white,
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Tìm kiếm món ngon...",
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 20),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
              ),
            ),
          ),

          Container(
            height: 50,
            color: Colors.white,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    selectedColor: Colors.deepOrange,
                    labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? Colors.deepOrange : Colors.grey.shade300)),
                    onSelected: (selected) { if (selected) setState(() => _selectedCategory = category); },
                  ),
                );
              },
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Food>>(
              future: _foodsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.deepOrange));
                if (snapshot.hasError) return Center(child: Text("Lỗi tải dữ liệu", style: GoogleFonts.roboto()));
                
                final allFoods = snapshot.data ?? [];
                
                final filteredFoods = allFoods.where((food) {
                  final matchesSearch = food.name.toLowerCase().contains(_searchQuery);
                  bool matchesCategory = true;
                  if (_selectedCategory != "Tất cả") {
                    matchesCategory = food.category == _selectedCategory;
                  }
                  return matchesSearch && matchesCategory;
                }).toList();

                if (filteredFoods.isEmpty) return const Center(child: Text("Không tìm thấy món ăn nào."));

                return RefreshIndicator(
                  color: Colors.deepOrange,
                  onRefresh: () async { setState(() { _foodsFuture = _apiService.getFoods(); }); },
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: 0.85, 
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: filteredFoods.length,
                    itemBuilder: (context, index) => _buildFoodCard(context, filteredFoods[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFoodCard(BuildContext context, Food food) {
    final imageUrl = food.firstImageUrl;
    Widget imageWidget;

    if (imageUrl.startsWith('data:')) {
      try {
        final base64String = imageUrl.split(',').last;
        imageWidget = Image.memory(
          base64Decode(base64String),
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => Container(color: Colors.grey[200], child: const Icon(Icons.broken_image)),
        );
      } catch (e) {
        imageWidget = Container(color: Colors.grey[200], child: const Icon(Icons.error));
      }
    } else {
      imageWidget = Image.network(
        _getFullImageUrl(imageUrl), // Sử dụng hàm getFullURL đã sửa ở trên để fix cache
        fit: BoxFit.cover,
        errorBuilder: (c, e, s) => Container(color: Colors.grey[200], child: const Icon(Icons.image_not_supported)),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => FoodDetailScreen(food: food))),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 60, // Ảnh 60%
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: Hero(tag: 'food_${food.id}', child: imageWidget),
                  ),
                  Positioned(
                    bottom: 8, right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]),
                      child: const Icon(Icons.add, color: Colors.deepOrange, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 40, // Nội dung 40% để đủ chỗ cho text to
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.name,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 18, color: Colors.black87), // Font to hơn, đậm hơn (w700)
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6), // Tăng khoảng cách
                    Text(
                      food.description.isNotEmpty ? food.description : "Món ngon...",
                      style: GoogleFonts.roboto(fontSize: 14, color: Colors.black54), // Font to hơn, màu đậm hơn
                      maxLines: 2, // Cho phép 2 dòng
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(), // Đẩy giá tiền xuống đáy
                    Center( // Căn giữa giá tiền
                      child: Text(
                        "${food.price.toStringAsFixed(0)}đ",
                        style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
