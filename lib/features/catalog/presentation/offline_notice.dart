// Mostro “Sem conexão. Exibindo informações salvas” quando a tela recebe um
// resultado marcado como vindo da cópia salva.

// No roteiro — Depois de carregar a lista completa, desligue a internet e
// toque em Atualizar. A tela mostra este aviso se recebeu os dados da cópia
// salva.

// notificação de que meu app esta trabalhando com notificações salvas

import 'package:flutter/material.dart';

class OfflineNotice extends StatelessWidget {
  /// Cria o aviso reutilizável de que os dados apresentados estão salvos no dispositivo.
  const OfflineNotice({super.key});

  @override
  /// Mostra ícone e mensagem offline com cores contrastantes obtidas do tema.
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_outlined, color: colors.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Sem conexão. Exibindo informações salvas.',
              style: TextStyle(color: colors.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
