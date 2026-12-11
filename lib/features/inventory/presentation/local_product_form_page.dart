// Uso o mesmo formulário para criar e editar. Na edição, preencho os campos e
// mantenho o ID. Ao salvar, confiro os campos e envio o produto ao ViewModel.

// No roteiro — Tente salvar em branco e mostre os avisos. Cadastre Caderno
// com preço 12,50 e quantidade 3. Na edição, os campos já aparecem
// preenchidos.

// formulario para criação de um itm próprio (seja no catalogo ou no meu estoque), oo forms é mesmo pra criação e edição

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/local_product.dart';
import 'inventory_viewmodel.dart';

class LocalProductFormPage extends ConsumerStatefulWidget {
  /// Cria o formulário; receber um produto ativa o preenchimento para edição.
  const LocalProductFormPage({super.key, this.product});

  final LocalProduct? product;

  @override
  /// Cria o estado que controla os campos e a operação de salvar.
  ConsumerState<LocalProductFormPage> createState() =>
      _LocalProductFormPageState();
}

class _LocalProductFormPageState extends ConsumerState<LocalProductFormPage> {
  // A chave permite ao botão executar os validadores de todos os campos.
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _quantity;
  late final TextEditingController _imageUrl;
  bool _saving = false;

  @override
  /// Inicializa os controladores com o produto recebido ou os valores de um novo cadastro.
  void initState() {
    super.initState();
    // A presença de um produto preenche os campos e indica uma edição.
    final product = widget.product;
    _name = TextEditingController(text: product?.name);
    _category = TextEditingController(text: product?.category);
    _description = TextEditingController(text: product?.description);
    _price = TextEditingController(
      text: product?.price.toString().replaceAll('.', ','),
    );
    _quantity = TextEditingController(
      text: product?.quantity.toString() ?? '0',
    );
    _imageUrl = TextEditingController(text: product?.imageUrl);
  }

  @override
  /// Libera todos os controladores quando o formulário sai da árvore de widgets.
  void dispose() {
    _name.dispose();
    _category.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  /// Aceita preço com vírgula ou ponto e até duas casas decimais; retorna null se o formato falhar.
  double? _parsePrice(String text) {
    final input = text.trim();
    if (!RegExp(r'^\d+(?:[,.]\d{1,2})?$').hasMatch(input)) return null;
    return double.tryParse(input.replaceAll(',', '.'));
  }

  /// Converte apenas dígitos em quantidade inteira; entradas incompatíveis retornam null.
  int? _parseQuantity(String text) {
    final input = text.trim();
    if (!RegExp(r'^\d+$').hasMatch(input)) return null;
    return int.tryParse(input);
  }

  /// Retorna a mensagem de obrigatoriedade ou null quando o texto está preenchido.
  String? _required(String? value) {
    return value == null || value.trim().isEmpty ? 'Campo obrigatório.' : null;
  }

  /// Remove espaços das extremidades e transforma campos opcionais vazios em null.
  String? _optionalText(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  /// Valida os campos, grava pelo ViewModel e fecha a tela no sucesso; falhas permitem tentar novamente.
  Future<void> _save() async {
    // Não envia novamente enquanto salva nem persiste campos que falharam na validação.
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final product = LocalProduct(
      // Preservar o id faz a fonte atualizar o registro em vez de criar outro.
      id: widget.product?.id,
      name: _name.text.trim(),
      category: _category.text.trim(),
      description: _optionalText(_description),
      price: _parsePrice(_price.text)!,
      quantity: _parseQuantity(_quantity.text)!,
      imageUrl: _optionalText(_imageUrl),
    );

    try {
      await ref.read(inventoryViewModelProvider.notifier).save(product);
      if (!mounted) return;
      setState(() => _saving = false);
      // Fecha a tela somente depois da gravação e da verificação de mounted.
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produto salvo no estoque.')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível salvar o produto.')),
      );
    }
  }

  @override
  /// Monta os campos com validadores e bloqueia edição, botão e retorno durante a gravação.
  Widget build(BuildContext context) {
    return PopScope(
      // Impede a saída durante a operação de gravação.
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.product == null ? 'Novo produto' : 'Editar produto',
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    decoration: const InputDecoration(labelText: 'Nome'),
                    textInputAction: TextInputAction.next,
                    validator: _required,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _category,
                    enabled: !_saving,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    textInputAction: TextInputAction.next,
                    validator: _required,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _price,
                    enabled: !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Preço',
                      prefixText: 'R\$ ',
                      hintText: '0,00',
                    ),
                    validator: (value) {
                      // Primeiro converte o texto, depois exige um preço finito e maior que zero.
                      final price = _parsePrice(value ?? '');
                      if (price == null || !price.isFinite || price <= 0) {
                        return 'Use um valor maior que zero com até dois decimais.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _quantity,
                    enabled: !_saving,
                    decoration: const InputDecoration(labelText: 'Quantidade'),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      // O número zero indica um item sem unidades no momento e é permitido.
                      final quantity = _parseQuantity(value ?? '');
                      return quantity == null || quantity < 0
                          ? 'Informe uma quantidade inteira a partir de zero.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _description,
                    enabled: !_saving,
                    decoration: const InputDecoration(
                      labelText: 'Descrição (opcional)',
                    ),
                    minLines: 2,
                    maxLines: 4,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _imageUrl,
                    enabled: !_saving,
                    decoration: const InputDecoration(
                      labelText: 'URL da imagem (opcional)',
                    ),
                    keyboardType: TextInputType.url,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      // A imagem é opcional; quando preenchida, exige HTTPS e um host.
                      if (text.isEmpty) return null;
                      final url = Uri.tryParse(text);
                      if (url == null ||
                          url.scheme != 'https' ||
                          url.host.isEmpty) {
                        return 'Informe uma URL HTTPS válida.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    // A ação fica desativada durante a gravação para evitar envio duplo.
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: Text(_saving ? 'Salvando…' : 'Salvar produto'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
