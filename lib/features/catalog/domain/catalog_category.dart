class CatalogCategory {
  /// Cria a categoria com o slug usado na consulta e o nome mostrado na interface.
  const CatalogCategory({required this.slug, required this.name});

  final String slug;
  final String name;

  /// Converte os campos slug e name da resposta JSON em uma categoria tipada.
  factory CatalogCategory.fromJson(Map<String, dynamic> json) {
    return CatalogCategory(
      slug: json['slug'] as String,
      name: json['name'] as String,
    );
  }
}
