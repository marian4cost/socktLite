# StockLite

Aplicativo Flutter para consultar o catálogo público da DummyJSON e organizar
um estoque pessoal no dispositivo. Projeto de Programação para Dispositivos
Móveis do IFS, Campus Lagarto.

## Como executar

Use Flutter 3.47.4 com Dart 3.13.3, versões usadas no desenvolvimento.

```bash
flutter pub get
flutter devices
flutter run -d <id-do-dispositivo>
```

Para Android, selecione um emulador ou aparelho configurado no Flutter. Para
Linux, com o ambiente de desenvolvimento desktop configurado, rode
`flutter run -d linux`. A primeira consulta ao catálogo precisa de internet.
O estoque pode ser usado offline desde o primeiro acesso.

Para verificar o código e os fluxos automatizados, rode:

```bash
flutter analyze
flutter test
```

Os testes usam SQLite real e respostas HTTP controladas. Eles cobrem o cache
offline, a gravação em disco, o formulário e as operações de estoque.

## Etapa 1 — Base do aplicativo

- [main.dart](lib/main.dart) inicia o `ProviderScope` do Riverpod.
  [app.dart](lib/app.dart) configura o Material 3, a navegação e as rotas com
  argumentos tipados. O Android usa o plugin sqflite e o Linux usa SQLite por FFI.
- [ApiClient](lib/core/network/api_client.dart) configura o Dio, a URL da
  DummyJSON, os tempos limite e os logs de depuração por interceptor.
- [DatabaseHelper](lib/core/storage/database_helper.dart) abre o banco e cria
  `local_products`, `favorites` e `products_cache`. O cache guarda a última
  listagem completa em uma linha que é substituída atomicamente.
- [SessionStorage](lib/core/storage/session_storage.dart) oferece leitura,
  gravação e remoção do token com SharedPreferences para a futura integração
  com o login.

## Etapa 2 — Catálogo e estoque

A organização é **Feature-First MVVM**. Cada funcionalidade tem sua pasta em
`lib/features`, com modelos em `domain`, acesso a dados em `data` e telas e
ViewModels em `presentation`.

- **Catálogo.** A tela observa o estado do
  [CatalogViewModel](lib/features/catalog/presentation/catalog_viewmodel.dart).
  O [CatalogRepository](lib/features/catalog/data/catalog_repository.dart)
  decide entre a API e o cache. O
  [CatalogRemoteDataSource](lib/features/catalog/data/catalog_remote_datasource.dart)
  usa Dio para listar, buscar, filtrar por categoria e consultar detalhes.
  A busca aguarda uma pausa de 350 ms na digitação. Se a conexão falhar,
  o repositório consulta o cache completo e filtra os dados no dispositivo.
  A ficha de detalhes pode usar os campos já carregados no card. Os preços
  do catálogo são exibidos em USD.
- **Estoque.** O [formulário](lib/features/inventory/presentation/local_product_form_page.dart)
  recebe um `LocalProduct` para edição ou abre vazio para cadastro. O
  [InventoryViewModel](lib/features/inventory/presentation/inventory_viewmodel.dart)
  chama o repositório, que valida os dados e grava por meio do
  [InventoryLocalDataSource](lib/features/inventory/data/inventory_local_datasource.dart).
  Depois da gravação, o ViewModel solicita ao Riverpod uma nova leitura da
  lista. A busca filtra por nome, categoria ou descrição. O preço em reais
  aceita vírgula ou ponto e a quantidade aceita zero. A exclusão exige
  confirmação.

O cronograma prevê o CRUD remoto e os favoritos na etapa 3, o fluxo JWT na
etapa 4 e a homologação integrada na etapa 5.

## Roteiro para apresentação

1. Abra o **Catálogo** com internet. Busque por `phone` e abra um resultado.
   Mostre como a rota leva um `RemoteProduct` à tela de detalhes, que consulta
   o ID na API.
2. Abra **Explorar**, escolha uma categoria e ordene pelo menor preço.
   Volte ao **Catálogo**, limpe a busca, desligue a internet e toque em
   **Atualizar**. Mostre o aviso de conexão e a lista que veio do SQLite.
3. Em **Estoque**, tente salvar um formulário vazio. Depois cadastre
   `Caderno`, categoria `Papelaria`, preço `12,50` e quantidade `3`.
   Busque por `papelaria`, edite a quantidade para `0` e reinicie o app
   para demonstrar a persistência. Abra o menu do item e confirme a exclusão.
4. No código, siga o caminho da tela para o ViewModel, do ViewModel para o
   repositório e do repositório para o DataSource. No catálogo, mostre a escolha
   entre a API e o cache. No estoque, mostre como a gravação atualiza a lista.

Os fluxos de requisição, navegação e validação usam os exemplos estudados
nos materiais de Dio, programação assíncrona, passagem de parâmetros e
validação de formulário. Consulte a [referência de produtos da DummyJSON](https://dummyjson.com/docs/products).
