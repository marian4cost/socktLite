import '../../catalog/domain/remote_product.dart';

class FavoriteProduct {
  const FavoriteProduct({
    required this.productId,
    required this.title,
    required this.price,
    required this.thumbnail,
    required this.category,
  });
  final int productId;
  final String title, thumbnail, category;
  final double price;
  factory FavoriteProduct.fromMap(Map<String, dynamic> m) => FavoriteProduct(
    productId: m['product_id'] as int,
    title: m['title'] as String,
    price: (m['price'] as num).toDouble(),
    thumbnail: m['thumbnail'] as String,
    category: m['category'] as String,
  );
  factory FavoriteProduct.fromProduct(RemoteProduct p) => FavoriteProduct(
    productId: p.id,
    title: p.title,
    price: p.price,
    thumbnail: p.thumbnail,
    category: p.category,
  );
  Map<String, dynamic> toMap() => {
    'product_id': productId,
    'title': title,
    'price': price,
    'thumbnail': thumbnail,
    'category': category,
  };
  RemoteProduct toPreview() => RemoteProduct(
    id: productId,
    title: title,
    description: '',
    category: category,
    price: price,
    stock: 0,
    thumbnail: thumbnail,
  );
}
