// O name é o texto que aparece no filtro de Explorar. O slug é o identificador
// que uso para pedir os produtos da categoria.

// No roteiro — Em Explorar, mostre Smartphones no filtro. A pessoa lê o nome
// na tela, e o app usa smartphones para pedir os produtos.

// são as categorias que aparecem em meu filtro da página de explorar, ta listando as minhas categorias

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
