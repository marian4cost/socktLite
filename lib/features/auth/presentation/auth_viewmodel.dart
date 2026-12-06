import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
import '../domain/user_session.dart';

final authViewModelProvider =
    AsyncNotifierProvider<AuthViewModel, UserSession?>(
      AuthViewModel.new,
      retry: (_, _) => null,
    );

class AuthViewModel extends AsyncNotifier<UserSession?> {
  @override
  Future<UserSession?> build() {
    ref.listen(sessionExpiredProvider, (previous, next) {
      if (next > (previous ?? 0)) state = const AsyncData(null);
    });
    return ref.watch(authRepositoryProvider).restore();
  }

  Future<void> login(String username, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).login(username, password),
    );
    if (state.asData?.value != null) {
      ref.read(sessionExpiredProvider.notifier).clear();
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }
}
