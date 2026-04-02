import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';
import 'chat_detail_screen.dart';
import 'login_screen.dart';
import 'food_edit_screen.dart';
import 'user_edit_screen.dart';
import 'order_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final SocketService _socketService = SocketService();
  
  // Notifier để báo hiệu cần refresh
  final ValueNotifier<int> _refreshTrigger = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    
    _socketService.connect();
    _socketService.stream.listen((message) {
      try {
        final data = jsonDecode(message);
        if (data['type'] == 'new_order') {
          _refreshTrigger.value++;
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("🔔 Đơn hàng mới! #${data['order']['id']}"),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
                action: SnackBarAction(
                  label: "Xem ngay",
                  textColor: Colors.white,
                  onPressed: () => _tabController.animateTo(2),
                ),
              ),
            );
          }
        }
      } catch (e) {
        print("Socket error: $e");
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _socketService.close();
    _refreshTrigger.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Food Admin", style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.red[800],
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart), text: "Stats"),
            Tab(icon: Icon(Icons.fastfood), text: "Foods"),
            Tab(icon: Icon(Icons.receipt), text: "Orders"),
            Tab(icon: Icon(Icons.people), text: "Users"),
            Tab(icon: Icon(Icons.chat), text: "Chat"),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _refreshTrigger.value++,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              ApiService.adminToken = null;
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          )
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          StatsTab(refreshNotifier: _refreshTrigger),
          const FoodTab(),
          OrderTab(refreshNotifier: _refreshTrigger), // Truyền notifier vào
          const UserTab(),
          const ChatListTab(),
        ],
      ),
    );
  }
}

// --- 1. STATS TAB (Auto Refresh) ---
class StatsTab extends StatefulWidget {
  final ValueNotifier<int> refreshNotifier;
  const StatsTab({super.key, required this.refreshNotifier});

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().getStats();
    widget.refreshNotifier.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.refreshNotifier.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _future = ApiService().getStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final data = snapshot.data as Map<String, dynamic>;
        if (data.isEmpty) return const Center(child: Text("Không có dữ liệu"));

        final revenue = NumberFormat('#,##0', 'vi_VN').format(data['revenue']);
        final topFoods = data['top_foods'] as List<dynamic>;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildStatCard("Doanh thu", "$revenue đ", Colors.green),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _buildStatCard("Đơn hàng", "${data['total_orders']}", Colors.blue)),
                const SizedBox(width: 10),
                Expanded(child: _buildStatCard("Người dùng", "${data['total_users']}", Colors.orange)),
              ],
            ),
            const SizedBox(height: 20),
            const Text("Top món bán chạy:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ...topFoods.map((f) => ListTile(
              title: Text(f['name']),
              trailing: Text("${f['sold']} đã bán", style: const TextStyle(fontWeight: FontWeight.bold)),
            )),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Card(
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}

// --- 3. ORDER TAB (Auto Refresh) ---
class OrderTab extends StatefulWidget {
  final ValueNotifier<int> refreshNotifier;
  const OrderTab({super.key, required this.refreshNotifier});

  @override
  State<OrderTab> createState() => _OrderTabState();
}

class _OrderTabState extends State<OrderTab> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().getOrders();
    widget.refreshNotifier.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.refreshNotifier.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _future = ApiService().getOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          final orders = snapshot.data as List? ?? [];
          if (orders.isEmpty) return const Center(child: Text("Chưa có đơn hàng nào."));

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final o = orders[index];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text("Order #${o['id']} - ${o['full_name']}"),
                  subtitle: Text("Status: ${o['status']} - Total: ${o['total_amount']}"),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => OrderDetailScreen(order: o)),
                    );
                    _refresh();
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// --- OTHER TABS (KEEP SAME LOGIC, JUST COPY-PASTE TO ENSURE FILE INTEGRITY) ---

// --- 2. FOOD TAB ---
class FoodTab extends StatefulWidget {
  const FoodTab({super.key});
  @override
  State<FoodTab> createState() => _FoodTabState();
}

class _FoodTabState extends State<FoodTab> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().getFoods();
  }

  void _refresh() {
    setState(() {
      _future = ApiService().getFoods();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => const FoodEditScreen()));
          if (res == true) _refresh();
        },
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final foods = snapshot.data as List;
          return ListView.builder(
            itemCount: foods.length,
            itemBuilder: (context, index) {
              final f = foods[index];
              return ListTile(
                leading: Image.network(f['image_urls']?[0] ?? '', width: 50, height: 50, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.fastfood)),
                title: Text(f['name']),
                subtitle: Text("${f['price']}đ"),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () async {
                        final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => FoodEditScreen(food: f)));
                        if (res == true) _refresh();
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        final confirm = await showDialog(context: context, builder: (_) => AlertDialog(
                          title: const Text("Xác nhận xóa?"),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Hủy")),
                            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Xóa")),
                          ],
                        ));
                        if (confirm == true) {
                          await ApiService().deleteFood(f['id']);
                          _refresh();
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// --- 4. USER TAB ---
class UserTab extends StatefulWidget {
  const UserTab({super.key});
  @override
  State<UserTab> createState() => _UserTabState();
}

class _UserTabState extends State<UserTab> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().getUsers();
  }

  void _refresh() {
    setState(() {
      _future = ApiService().getUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => const UserEditScreen()));
          if (res == true) _refresh();
        },
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final users = snapshot.data as List;
          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final u = users[index];
              return ListTile(
                leading: CircleAvatar(child: Text(u['username'][0].toUpperCase())),
                title: Text("${u['full_name']} (${u['role']})"),
                subtitle: Text(u['phone_number'] ?? ''),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () async {
                        final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => UserEditScreen(user: u)));
                        if (res == true) _refresh();
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        final confirm = await showDialog(context: context, builder: (_) => AlertDialog(
                          title: const Text("Xác nhận xóa?"),
                          content: const Text("Hành động này không thể hoàn tác."),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Hủy")),
                            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Xóa")),
                          ],
                        ));
                        if (confirm == true) {
                          await ApiService().deleteUser(u['id']);
                          _refresh();
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// --- 5. CHAT LIST TAB ---
class ChatListTab extends StatelessWidget {
  const ChatListTab({super.key});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: ApiService().getConversations(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final convs = snapshot.data as List;
        if (convs.isEmpty) return const Center(child: Text("No conversations"));

        return ListView.builder(
          itemCount: convs.length,
          itemBuilder: (context, index) {
            final c = convs[index];
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(c['full_name'] ?? 'User ${c['user_id']}'),
              subtitle: Text(c['phone_number'] ?? ''),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ChatDetailScreen(userId: c['user_id'], userName: c['full_name'])),
                );
              },
            );
          },
        );
      },
    );
  }
}
