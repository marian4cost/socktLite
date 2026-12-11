// Carrego a imagem do produto pelo endereço dela. Mostro um círculo enquanto
// espero ou um ícone se não houver imagem ou se o carregamento falhar.

// No roteiro — Ao abrir os detalhes, mostre a imagem. Se ela ainda estiver
// carregando, aparece um círculo. Se falhar, aparece um ícone no lugar.

// carregamento da imagem
import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  // Aceita uma URL opcional para que produtos sem imagem também sejam exibidos.
  const ProductImage({super.key, required this.url});

  final String? url;

  // Mantém o mesmo ícone para URL ausente e falha de carregamento.
  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(
      Icons.image_outlined,
      color: Theme.of(context).colorScheme.outline,
      size: 32,
    );
    final source = url;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Center(
        child: source == null || source.isEmpty
            ? placeholder
            : Image.network(
                source,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => placeholder,
                loadingBuilder: (context, child, progress) {
                  // O Flutter entrega o widget da imagem quando não há mais progresso para exibir.
                  if (progress == null) return child;
                  return const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  );
                },
              ),
      ),
    );
  }
}
