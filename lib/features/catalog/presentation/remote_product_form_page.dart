import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_error_handler.dart';
import '../domain/remote_product.dart';
import 'catalog_viewmodel.dart';

class RemoteProductFormPage extends ConsumerStatefulWidget {
  const RemoteProductFormPage({super.key, this.product});
  final RemoteProduct? product;
  @override
  ConsumerState<RemoteProductFormPage> createState() =>
      _RemoteProductFormPageState();
}

class _RemoteProductFormPageState extends ConsumerState<RemoteProductFormPage> {
  final form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> fields;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final p = widget.product;
    fields = {
      for (final e in <String, String>{
        'title': p?.title ?? '',
        'description': p?.description ?? '',
        'category': p?.category ?? '',
        'price': p?.price.toString() ?? '',
        'stock': p?.stock.toString() ?? '0',
        'thumbnail': p?.thumbnail ?? '',
      }.entries)
        e.key: TextEditingController(text: e.value),
    };
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? validate(String key, String? value) {
    final v = value?.trim() ?? '';
    if (key == 'price') {
      final n = double.tryParse(v.replaceAll(',', '.'));
      return n == null || !n.isFinite || n <= 0
          ? 'Informe preço positivo.'
          : null;
    }
    if (key == 'stock') {
      final n = int.tryParse(v);
      return n == null || n < 0 ? 'Informe quantidade válida.' : null;
    }
    return (key == 'title' || key == 'category') && v.isEmpty
        ? 'Campo obrigatório.'
        : null;
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final data = <String, dynamic>{
        for (final e in fields.entries) e.key: e.value.text.trim(),
      };
      data['price'] = double.parse(
        (data['price'] as String).replaceAll(',', '.'),
      );
      data['stock'] = int.parse(data['stock'] as String);
      await ref.read(catalogMutationProvider).save(widget.product, data);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(readableError(e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.product == null ? 'Novo produto do catálogo' : 'Editar produto',
      ),
    ),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final e in const {
            'title': 'Título',
            'description': 'Descrição',
            'category': 'Categoria',
            'price': 'Preço (USD)',
            'stock': 'Quantidade',
            'thumbnail': 'URL da imagem',
          }.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TextFormField(
                controller: fields[e.key],
                decoration: InputDecoration(labelText: e.value),
                validator: (v) => validate(e.key, v),
              ),
            ),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Salvando...' : 'Salvar produto'),
          ),
        ],
      ),
    ),
  );
}
