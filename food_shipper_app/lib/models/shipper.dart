class Shipper {
  final int id;
  final String username;
  final String fullName;
  final String role;
  final String phoneNumber;
  String? token;
  String? vehicle;
  String? status;

  Shipper({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.phoneNumber,
    this.token,
    this.vehicle,
    this.status,
  });

  factory Shipper.fromJson(Map<String, dynamic> json) {
    return Shipper(
      id: int.parse(json['id'].toString()),
      username: json['username'].toString(),
      fullName: json['full_name']?.toString() ?? '',
      role: json['role'].toString(),
      phoneNumber: json['phone_number']?.toString() ?? '',
      token: json['token']?.toString(),
      vehicle: json['vehicle']?.toString(), // Thêm trường vehicle
      status: json['status']?.toString(),   // Thêm trường status
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'full_name': fullName,
      'role': role,
      'phone_number': phoneNumber,
      'token': token,
      'vehicle': vehicle,
      'status': status,
    };
  }

  // Phương thức copyWith để tạo một instance mới với các giá trị cập nhật
  Shipper copyWith({
    int? id,
    String? username,
    String? fullName,
    String? role,
    String? phoneNumber,
    String? token,
    String? vehicle,
    String? status,
  }) {
    return Shipper(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      token: token ?? this.token,
      vehicle: vehicle ?? this.vehicle,
      status: status ?? this.status,
    );
  }
}
