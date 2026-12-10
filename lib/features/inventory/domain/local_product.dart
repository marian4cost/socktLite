class LocalProduct {
  /// Cria um produto imutável; o id pode ficar ausente até o primeiro cadastro.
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

  /// Reconstrói um produto a partir das colunas do SQLite e normaliza o preço para double.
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

  /// Converte o produto para persistência, omitindo o id quando o banco deve gerá-lo.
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
