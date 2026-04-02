class User {
  final int? id;
  final String username;
  String? fullName;
  final String role;
  String? phoneNumber;
  String? address; // Thêm cột address
  String? token;

  User({
    this.id,
    required this.username,
    this.fullName,
    required this.role,
    this.phoneNumber,
    this.address,
    this.token,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.tryParse(json['id'].toString()),
      username: json['username'],
      fullName: json['full_name'],
      role: json['role'] ?? 'user',
      phoneNumber: json['phone_number'],
      address: json['address'],
      token: json['token'],
    );
  }

  // Hàm copyWith để tạo ra một bản sao của User với các giá trị được cập nhật
  // Rất hữu ích khi cập nhật state
  User copyWith({
    int? id,
    String? username,
    String? fullName,
    String? role,
    String? phoneNumber,
    String? address,
    String? token,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      token: token ?? this.token,
    );
  }
}
