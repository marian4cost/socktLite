// Guardo os dados de cada produto do catálogo. fromJson monta o produto a
// partir da resposta. toJson prepara os mesmos dados para salvar uma cópia.

// No roteiro — Abra um resultado de phone. O nome e o preço que aparecem
// vieram de fromJson. Ao guardar a lista, toJson prepara esses dados para o
// banco.

// prepara os dados dos produtos para serem copiados para meu sqlite
// 

class RemoteProduct {
  /// Cria um produto imutável com dados obrigatórios e informações comerciais opcionais.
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

  /// Lê o JSON da API, normaliza números e define valores padrão para campos ausentes.
  factory RemoteProduct.fromJson(Map<String, dynamic> json) {
    return RemoteProduct(
      id: json['id'] as int,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      category: json['category'] as String,
      // O JSON pode trazer um inteiro ou decimal. O app usa double nos dois casos.
      price: (json['price'] as num).toDouble(),
      stock: json['stock'] as int? ?? 0,
      thumbnail: json['thumbnail'] as String? ?? '',
      // Desconto, avaliação e marca são opcionais na resposta.
      discountPercentage: (json['discountPercentage'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toDouble(),
      brand: json['brand'] as String?,
    );
  }

  /// Serializa os campos do produto para preservar suas informações no cache local.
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
