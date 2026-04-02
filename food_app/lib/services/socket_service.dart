/// File này đang được tạm thời vô hiệu hóa để tập trung sửa lỗi API.
/// Code sẽ được hoàn thiện sau khi các chức năng chính hoạt động ổn định.

class SocketService {
  // Singleton pattern
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  // Các hàm giả để các file khác không báo lỗi
  Stream<String> get stream => Stream.empty();
  void connect() {}
  void close() {}
  void send(String data) {}
}
