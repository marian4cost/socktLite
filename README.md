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
O primeiro login também precisa de internet. Depois da validação do perfil,
o estoque e o catálogo em cache podem ser usados offline enquanto a sessão
gravada estiver dentro do prazo de validade.

Para verificar o código e os fluxos automatizados, rode:

```bash
flutter analyze
flutter test
```

Os testes automatizados usam SQLite real e respostas HTTP controladas. Eles
cobrem a migração do banco, o cache offline, as telas de catálogo e estoque,
as mutações do catálogo, os favoritos e o ciclo da sessão.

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
  gravação e remoção do token e do perfil com SharedPreferences. A etapa 4
  usa esse armazenamento para restaurar uma sessão validada.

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

## Guia de estudo por arquivo

Abra os links abaixo para estudar o código comentado no checkout atual. Os
commits `673011e` e `2073a88` registram as entregas das etapas 1 e 2. A base
do app, a API e o SQLite surgiram na etapa 1. A etapa 2 acrescentou as rotas
que levam às telas, o catálogo e o CRUD do estoque. Os comentários indicam
onde login, favoritos e alterações remotas foram integrados mais tarde.

### Inicialização e código compartilhado

| Arquivo | Papel no app |
| --- | --- |
| [main.dart](lib/main.dart) | Inicia o Flutter e o Riverpod. Usa SQLite nativo no Android e configura a fábrica FFI no Linux. |
| [app.dart](lib/app.dart) | Configura o MaterialApp e o idioma. Define as abas e as rotas que recebem os produtos selecionados. |
| [app_theme.dart](lib/core/theme/app_theme.dart) | Define o tema Material 3, as cores e a aparência dos campos. |
| [app_routes.dart](lib/core/navigation/app_routes.dart) | Centraliza os nomes da rota inicial, dos detalhes e do formulário de estoque. |
| [api_client.dart](lib/core/network/api_client.dart) | Configura o Dio, o endereço da DummyJSON, os tempos limite e os logs de depuração. |
| [dio_error_handler.dart](lib/core/network/dio_error_handler.dart) | Identifica falhas de conexão e transforma erros HTTP em mensagens de tela. |
| [database_helper.dart](lib/core/storage/database_helper.dart) | Abre o SQLite, cria as tabelas e lê ou substitui a listagem completa salva no cache. |
| [session_storage.dart](lib/core/storage/session_storage.dart) | Lê, grava e remove o token nas preferências. O perfil validado foi acrescentado na etapa 4. |
| [product_image.dart](lib/core/widgets/product_image.dart) | Carrega a imagem e mostra um indicador ou ícone enquanto aguarda, se a URL estiver vazia ou se houver erro. |
| [status_view.dart](lib/core/widgets/status_view.dart) | Exibe mensagens de erro ou de lista vazia, com botão de nova tentativa quando a tela fornece essa ação. |

### Catálogo da etapa 2

| Arquivo | Papel no app |
| --- | --- |
| [remote_product.dart](lib/features/catalog/domain/remote_product.dart) | Representa um produto da API e converte seus atributos de e para JSON. |
| [catalog_category.dart](lib/features/catalog/domain/catalog_category.dart) | Representa a categoria pelo identificador usado na API e pelo nome exibido. |
| [catalog_remote_datasource.dart](lib/features/catalog/data/catalog_remote_datasource.dart) | Envia os GETs de lista, busca, categorias e detalhes e converte as respostas. |
| [catalog_repository.dart](lib/features/catalog/data/catalog_repository.dart) | Atualiza o cache na consulta completa e recupera os dados locais quando falta conexão. |
| [catalog_viewmodel.dart](lib/features/catalog/presentation/catalog_viewmodel.dart) | Liga o Riverpod ao repositório e acompanha as consultas de produtos, categorias e detalhes. |
| [catalog_page.dart](lib/features/catalog/presentation/catalog_page.dart) | Monta Catálogo e Explorar com busca, filtros, ordenação, grade e abertura dos detalhes. |
| [product_details_page.dart](lib/features/catalog/presentation/product_details_page.dart) | Carrega a ficha pelo ID e exibe os dados do produto selecionado. |
| [offline_notice.dart](lib/features/catalog/presentation/offline_notice.dart) | Avisa que a tela está mostrando dados guardados no dispositivo. |

**Ordem para ler a busca.** Em `catalog_page.dart`, comece por
`_scheduleSearch`. Siga pelo ViewModel até `CatalogRepository.list` e
`CatalogRemoteDataSource.list`. No repositório, veja qual caminho é seguido
quando a API responde e qual é seguido quando falta conexão.

### Estoque da etapa 2

| Arquivo | Papel no app |
| --- | --- |
| [local_product.dart](lib/features/inventory/domain/local_product.dart) | Representa um item do estoque e converte seus campos de e para o formato gravado no SQLite. |
| [inventory_local_datasource.dart](lib/features/inventory/data/inventory_local_datasource.dart) | Lista, insere, atualiza e exclui registros na tabela local. |
| [inventory_repository.dart](lib/features/inventory/data/inventory_repository.dart) | Confere nome, categoria, preço e quantidade antes de encaminhar a gravação. |
| [inventory_viewmodel.dart](lib/features/inventory/presentation/inventory_viewmodel.dart) | Carrega e atualiza a lista depois que o SQLite confirma a gravação ou a exclusão. |
| [inventory_page.dart](lib/features/inventory/presentation/inventory_page.dart) | Mostra o estoque, filtra a lista, abre a edição e pede confirmação antes de excluir. |
| [local_product_form_page.dart](lib/features/inventory/presentation/local_product_form_page.dart) | Preenche os campos para edição, valida os dados e envia o produto ao ViewModel. |

**Ordem para ler o cadastro.** Comece por `_save` no formulário. Siga pelo
ViewModel e pelo repositório até `InventoryLocalDataSource.save`. Compare
`id == null`, que insere um produto, com a atualização de um ID existente.

### Testes e arquivos de apoio

| Arquivo | Papel no projeto |
| --- | --- |
| [repositories_test.dart](test/repositories_test.dart) | Simula conexão e falha de rede e verifica o cache, as validações e a persistência em SQLite. |
| [widget_test.dart](test/widget_test.dart) | Exercita os detalhes do catálogo e o fluxo de cadastro, busca, edição e exclusão no estoque. Recebeu verificações de favoritos depois. |
| [pubspec.yaml](pubspec.yaml) | Declara o projeto, as dependências e a configuração Flutter. |
| [pubspec.lock](pubspec.lock) | Registra as versões efetivamente resolvidas das dependências. |
| [analysis_options.yaml](analysis_options.yaml) | Configura as regras de análise estática do Dart. |
| [README.md](README.md) | Reúne instruções de execução, arquitetura e roteiro de demonstração. |

O projeto Flutter também inclui `android/` e `linux/`, com configurações de
compilação, recursos e código de inicialização das plataformas. Os
`.gitignore` tratam dos arquivos locais e de build, e `.metadata` registra
informações que o Flutter usa para manter o projeto.

## Roteiro para apresentação

1. Entre com a conta pública de demonstração da DummyJSON, usuário `emilys` e
   senha `emilyspass`. Abra o **Catálogo** com internet. Busque por `phone` e abra um resultado.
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

## Correções das etapas 3 e 4

### Etapa 3 — Edição e exclusão de favoritos

Ao criar um produto no catálogo, favoritar e editar, a ficha de detalhes
mostrava o produto atualizado e a aba **Favoritos** preservava os dados antigos.
A DummyJSON simula o cadastro e pode devolver o mesmo ID para produtos diferentes.
O StockLite atribui um ID negativo a cada criação e usa esse ID para manter as
edições e exclusões do produto no SQLite. A escolha do ID e a inserção ocorrem
na mesma transação para evitar que dois cadastros simultâneos se sobrescrevam.
A atualização do favorito era chamada
somente no fluxo dos produtos que já existem na API.

O [CatalogRepository](lib/features/catalog/data/catalog_repository.dart) monta
o produto final da edição para os dois tipos de ID. Para um produto da API,
o repositório chama o `PUT` e preserva os dados da edição local, incluindo os
campos omitidos em uma edição parcial. Para um produto recém-criado, a edição
usa o registro local. Os dois caminhos enviam o resultado para
`saveCatalogChange` no [DatabaseHelper](lib/core/storage/database_helper.dart).

O helper atualiza `catalog_changes` e, se existir um favorito para o mesmo ID,
atualiza título, preço, miniatura e categoria na mesma transação SQLite.
Na exclusão, a transação registra a remoção do catálogo e apaga o favorito.
Se uma gravação falhar, o SQLite desfaz a transação inteira. Depois do sucesso,
o [CatalogMutation](lib/features/catalog/presentation/catalog_viewmodel.dart)
solicita que o Riverpod atualize as consultas e a aba **Favoritos**.

O [teste de mutações](test/catalog_mutation_test.dart) cobre o fluxo de criar,
favoritar, editar e excluir, os produtos originais da API e o que acontece
quando uma gravação ou uma requisição falha.

### Etapa 4 — Login, sessão offline e aviso de expiração

**Compilação do login.** A árvore de widgets tinha um parêntese de fechamento
faltando, o que impedia a compilação do aplicativo e dos testes de tela.
Os widgets do formulário foram reorganizados em blocos legíveis em
[login_page.dart](lib/features/auth/presentation/login_page.dart).

**Reabertura offline.** A abertura do aplicativo parava no login se
`GET /auth/me` falhasse por falta de rede, mesmo com o SQLite disponível. Após
validar o perfil com a API, o [AuthRepository](lib/features/auth/data/auth_repository.dart)
salva o perfil junto ao token no [SessionStorage](lib/core/storage/session_storage.dart).
Em uma abertura com internet, o servidor continua confirmando o perfil.
Se houver erro de conexão ou tempo limite, o repositório pode restaurar o perfil
local que corresponde ao token, desde que o prazo indicado no JWT ainda seja
válido. Tokens guardados no formato anterior recebem o perfil na próxima
validação online. A validade no dispositivo permite o acesso ao cache e ao
estoque, e uma resposta de revogação ou expiração do servidor encerra a sessão.

**Resposta 401.** O [ApiClient](lib/core/network/api_client.dart) adiciona o
cabeçalho Bearer às requisições e verifica se o token rejeitado corresponde à
sessão atual antes de limpá-la. O [AuthViewModel](lib/features/auth/presentation/auth_viewmodel.dart)
reflete a mudança na navegação, e a tela de login informa que a sessão expirou.
O logout também limpa o token e o perfil salvo. Um novo login bem-sucedido
limpa o aviso de expiração, para que um logout posterior exiba a tela normal.

### Validação e roteiro das correções

- [Migração do SQLite](test/database_migration_test.dart) abre um banco da
  versão 1 e confirma que estoque, favoritos e cache continuam acessíveis.
  O [teste de consulta](test/catalog_consultation_regression_test.dart) confirma
  que uma falha ao ler alterações locais permite continuar consultando a API.
- [Teste de interface](test/widget_test.dart) exercita detalhes do catálogo,
  marcação de favorito, formulário, busca e CRUD do estoque.
- Os [testes de sessão](test/auth_session_test.dart) simulam o login e a
  restauração com token válido ou expirado, a resposta 401, o logout e o
  bloqueio das rotas protegidas. O [teste dos endpoints](test/auth_test.dart)
  verifica as chamadas de login e perfil e o cabeçalho de autorização.

Para demonstrar a correção dos favoritos, crie um produto pelo botão **Novo
produto** no catálogo, favorite pelos detalhes e edite o título e o preço.
Abra **Favoritos** e confira os valores. Exclua o item e confira a lista de novo.

Para demonstrar a sessão offline, entre com internet, aguarde o catálogo
carregar, desative a rede e reabra o app. Mostre o catálogo em cache e cadastre
um item no estoque. Depois toque em **Sair** para mostrar o retorno ao login.
