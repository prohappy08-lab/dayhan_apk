enum AppCategory { hemmesi, gokOnumler, etOnumler, tohumlar }

class Product {
  final String id;
  final String name;
  final String? userNumber;
  final double price;
  final String description;
  final AppCategory category;
  final String location;      // Сюда пишется цепочка "Welayat / Görnüş / Etrap"
  final String? imageUrl;     // Ссылка на обложку (первое фото) для обратной совместимости
  final List<String> images;  // Массив всех ссылок на фотографии товара
  final DateTime createdAt;

  Product({
    required this.id,
    this.imageUrl,
    this.images = const [], // По умолчанию пустой список
    required this.name,
    required this.userNumber,
    required this.price,
    required this.description,
    required this.category,
    required this.location,
    DateTime? createdAt,
  }) : this.createdAt = createdAt ?? DateTime.now();

  // Обновленный copyWith для поддержки работы с массивом изображений и локацией
  Product copyWith({
    String? imageUrl,
    List<String>? images,
    double? price,
    String? name,
    String? location,
    String? description,
    AppCategory? category,
  }) {
    return Product(
      id: this.id,
      name: name ?? this.name,
      userNumber: this.userNumber,
      price: price ?? this.price,
      description: description ?? this.description,
      category: category ?? this.category,
      location: location ?? this.location,
      imageUrl: imageUrl ?? this.imageUrl,
      images: images ?? this.images,
      createdAt: this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "id": id.startsWith("temp_") ? null : id,
      "name": name,
      "price": price,
      "description": description,
      "category": category.name,
      "location": location,
      "image_url": imageUrl,
      "images": images, // Отправляем массив строк на бэкенд
      "userNumber": userNumber,
      "createdAt": createdAt.toIso8601String(),
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    // Безопасно вытягиваем массив картинок из JSON
    List<String> parsedImages = [];
    if (json["images"] != null) {
      parsedImages = List<String>.from(json["images"].map((item) => item.toString()));
    } else if (json["imageUrls"] != null) {
      parsedImages = List<String>.from(json["imageUrls"].map((item) => item.toString()));
    } else if ((json["imageUrl"] ?? json["image_url"]) != null) {
      // Если сервер вернул только одну строку, оборачиваем её в массив
      parsedImages = [json["imageUrl"] ?? json["image_url"]];
    }

    return Product(
      id: json["id"]?.toString() ?? "",
      name: json["name"] ?? "",
      userNumber: json["userNumber"] ?? json["user_number"],
      price: _readDouble(json["price"]),
      description: json["description"] ?? "",
      imageUrl: json['imageUrl'] ?? json['image_url'] ?? (parsedImages.isNotEmpty ? parsedImages.first : null),
      images: parsedImages,
      location: json["location"] ?? "",
      createdAt: _readDate(json["createdAt"] ?? json["created_at"]),
      category: AppCategory.values.firstWhere(
            (e) => e.name == json['category'],
        orElse: () => AppCategory.tohumlar,
      ),
    );
  }

  static double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? "") ?? 0.0;
  }

  static DateTime _readDate(dynamic value) {
    return DateTime.tryParse(value?.toString() ?? "") ?? DateTime.now();
  }
}
