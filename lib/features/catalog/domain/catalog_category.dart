class CatalogCategory {
  const CatalogCategory({required this.slug, required this.name});

  final String slug;
  final String name;

  factory CatalogCategory.fromJson(Map<String, dynamic> json) {
    return CatalogCategory(
      slug: json['slug'] as String,
      name: json['name'] as String,
    );
  }
}
