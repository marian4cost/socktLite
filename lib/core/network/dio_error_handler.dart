import 'package:dio/dio.dart';

// Identifica as falhas que permitem consultar o catálogo em cache.
bool isConnectionFailure(DioException error) {
  return switch (error.type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => true,
    _ => false,
  };
}

// Traduz exceções e status HTTP em mensagens para a interface.
String readableError(Object error) {
  // Falhas de outras origens também recebem uma mensagem apropriada à interface.
  if (error is! DioException) {
    return 'Algo deu errado. Tente novamente.';
  }

  if (isConnectionFailure(error)) {
    return 'Sem conexão com o catálogo. Verifique sua internet e tente novamente.';
  }

  // Se o servidor respondeu, o status identifica a mensagem que será mostrada.
  return switch (error.response?.statusCode) {
    400 => 'A solicitação não pôde ser processada.',
    401 => 'O servidor recusou o acesso.',
    404 => 'O item solicitado não foi encontrado.',
    final int status when status >= 500 =>
      'O catálogo está indisponível no momento. Tente novamente.',
    _ => 'Não foi possível consultar o catálogo.',
  };
}
