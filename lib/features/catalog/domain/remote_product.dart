class RemoteProduct {
  const RemoteProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.stock,
    required this.thumbnail,
    this.discountPercentage,
    this.rating,
    this.brand,
  });

  final int id;
  final String title;
  final String description;
  final String category;
  final double price;
  final int stock;
  final String thumbnail;
  final double? discountPercentage;
  final double? rating;
  final String? brand;

  factory RemoteProduct.fromJson(Map<String, dynamic> json) {
    return RemoteProduct(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      category: json['category'] as String,
      price: (json['price'] as num).toDouble(),
      stock: json['stock'] as int? ?? 0,
      thumbnail: json['thumbnail'] as String? ?? '',
      discountPercentage: (json['discountPercentage'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toDouble(),
      brand: json['brand'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'category': category,
    'price': price,
    'stock': stock,
    'thumbnail': thumbnail,
    'discountPercentage': discountPercentage,
    'rating': rating,
    'brand': brand,
  };
}
