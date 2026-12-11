// Reúno os nomes das rotas. Quando o usuário toca num produto ou abre o
// formulário, o app usa um desses nomes para escolher a próxima tela.

// No roteiro — Mostre dois destinos do teste: o card de phone abre detalhes,
// e Novo produto abre o formulário do estoque.

// rotas do meu app/telas

/// Nomes compartilhados pelas chamadas e pela configuração de navegação.
abstract final class AppRoutes {
  static const home = '/';
  static const productDetails = '/catalogo/detalhes';
  static const inventoryForm = '/estoque/formulario';
}
