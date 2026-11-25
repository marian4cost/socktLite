import 'package:dio/dio.dart';

bool isConnectionFailure(DioException error) {
  return switch (error.type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => true,
    _ => false,
  };
}

String readableError(Object error) {
  if (error is! DioException) {
    return 'Algo deu errado. Tente novamente.';
  }

  if (isConnectionFailure(error)) {
    return 'Sem conexão com o catálogo. Verifique sua internet e tente novamente.';
  }

  return switch (error.response?.statusCode) {
    400 => 'A solicitação não pôde ser processada.',
    401 => 'O servidor recusou o acesso.',
    404 => 'O item solicitado não foi encontrado.',
    final int status when status >= 500 =>
      'O catálogo está indisponível no momento. Tente novamente.',
    _ => 'Não foi possível consultar o catálogo.',
  };
}
