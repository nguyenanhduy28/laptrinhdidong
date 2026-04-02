import 'package:mysql1/mysql1.dart';

late MySqlConnection db;

Future<void> initDatabase() async {
  print("⏳ Đang kết nối tới MySQL bằng thư viện 'mysql1'...");

  try {
    final settings = ConnectionSettings(
      host: '127.0.0.1',
      port: 3307,
      user: 'app_user',
      password: '123456',
      db: 'doan',
    );
    
    db = await MySqlConnection.connect(settings);

    print("✅ Kết nối Database thành công!");
  } catch (e) {
    print("❌ LỖI KẾT NỐI DATABASE: $e");
    print("👉 Hãy kiểm tra lại thông tin kết nối trong file /lib/database.dart");
    rethrow;
  }
}
