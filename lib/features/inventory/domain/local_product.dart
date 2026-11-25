class LocalProduct {
  const LocalProduct({
    this.id,
    required this.name,
    this.description,
    required this.category,
    required this.price,
    required this.quantity,
    this.imageUrl,
  });

  final int? id;
  final String name;
  final String? description;
  final String category;
  final double price;
  final int quantity;
  final String? imageUrl;

  factory LocalProduct.fromMap(Map<String, Object?> map) {
    return LocalProduct(
      id: map['id'] as int,
      name: map['name'] as String,
      description: map['description'] as String?,
      category: map['category'] as String,
      price: (map['price'] as num).toDouble(),
      quantity: map['quantity'] as int,
      imageUrl: map['imageUrl'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'description': description,
    'category': category,
    'price': price,
    'quantity': quantity,
    'imageUrl': imageUrl,
  };
}
