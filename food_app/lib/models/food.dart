import '../services/api_service.dart';

class FoodOption {
  final String name;
  final double price;

  FoodOption({required this.name, required this.price});

  factory FoodOption.fromJson(Map<String, dynamic> json) {
    return FoodOption(
      name: json['name'],
      price: (json['price'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'price': price,
    };
  }
}

class Food {
  final int? id;
  final String name;
  final String description;
  final double price;
  final List<String> imageUrls;
  final bool isAvailable;
  final List<FoodOption> options;
  final String category;

  Food({
    this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrls,
    this.isAvailable = true,
    this.options = const [],
    this.category = 'Chưa phân loại',
  });

  factory Food.fromJson(Map<String, dynamic> json) {
    var rawImages = List<String>.from(json['image_urls'] ?? []);
    if (rawImages.isEmpty) rawImages = ['https://via.placeholder.com/150'];

    // Xử lý URL ảnh để đi qua API Route mới (có CORS)
    final processedImages = rawImages.map((url) {
      if (url.startsWith('http')) return url;
      
      var cleanUrl = url;
      if (cleanUrl.startsWith('/')) cleanUrl = cleanUrl.substring(1);
      
      // Nếu là đường dẫn cũ "images/...", chuyển sang "api/images/..."
      if (cleanUrl.startsWith('images/')) {
        cleanUrl = cleanUrl.replaceFirst('images/', 'api/images/');
      } 
      // Nếu chỉ là tên file "pho.jpg", thêm "api/images/"
      else if (!cleanUrl.startsWith('api/images/')) {
        cleanUrl = 'api/images/$cleanUrl';
      }
      
      return '${ApiService.baseUrl}/$cleanUrl';
    }).toList();

    return Food(
      id: json['id'],
      name: json['name'] ?? 'Món chưa đặt tên',
      description: json['description'] ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      imageUrls: processedImages,
      isAvailable: json['is_available'] ?? true,
      options: (json['options'] as List<dynamic>?)
              ?.map((optionJson) => FoodOption.fromJson(optionJson))
              .toList() ??
          [],
      category: json['category'] ?? 'Chưa phân loại',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'image_urls': imageUrls,
      'is_available': isAvailable,
      'options': options.map((option) => option.toJson()).toList(),
      'category': category,
    };
  }

  String get firstImageUrl => imageUrls.isNotEmpty ? imageUrls.first : 'https://via.placeholder.com/150';
}
