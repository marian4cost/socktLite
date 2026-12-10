import 'package:flutter/material.dart';

class StatusView extends StatelessWidget {
  // A tentativa é opcional para atender também a estados sem ação.
  const StatusView({
    super.key,
    required this.icon,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String message;
  final VoidCallback? onRetry;

  // Permite rolagem quando a mensagem não cabe na altura disponível.
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: colors.primary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            // O botão só aparece quando a tela forneceu uma ação para repetir a operação.
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
