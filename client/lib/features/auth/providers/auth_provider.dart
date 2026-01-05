import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';

enum AuthState {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

class AuthStateNotifier extends StateNotifier<AuthState> {
  AuthStateNotifier() : super(AuthState.initial);

  UserModel? _currentUser;

  UserModel? get currentUser => _currentUser;

  bool get isAuthenticated => state == AuthState.authenticated;

  Future<void> mockLogin(String phone, String code) async {
    state = AuthState.loading;

    await Future.delayed(const Duration(seconds: 1));

    if (phone.isEmpty || code.isEmpty) {
      state = AuthState.error;
      return;
    }

    _currentUser = UserModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      phone: phone,
      nickname: '玩家${phone.substring(phone.length - 4)}',
      avatar: 'https://api.dicebear.com/7.x/avataaars/svg?seed=$phone',
      coins: 10000,
      gems: 100,
      vipLevel: 1,
      createdAt: DateTime.now(),
    );

    state = AuthState.authenticated;
  }

  Future<void> mockGuestLogin() async {
    state = AuthState.loading;

    await Future.delayed(const Duration(seconds: 1));

    _currentUser = UserModel(
      id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      phone: '',
      nickname: '游客${DateTime.now().millisecond % 1000}',
      avatar: 'https://api.dicebear.com/7.x/avataaars/svg?seed=guest',
      coins: 1000,
      gems: 10,
      vipLevel: 0,
      createdAt: DateTime.now(),
    );

    state = AuthState.authenticated;
  }

  Future<void> logout() async {
    state = AuthState.loading;
    await Future.delayed(const Duration(milliseconds: 500));
    _currentUser = null;
    state = AuthState.unauthenticated;
  }

  void clearError() {
    state = AuthState.unauthenticated;
  }
}

final authStateProvider = StateNotifierProvider<AuthStateNotifier, AuthState>((ref) {
  return AuthStateNotifier();
});

final currentUserProvider = Provider<UserModel?>((ref) {
  final authState = ref.watch(authStateProvider);
  if (authState == AuthState.authenticated) {
    return ref.watch(authStateProvider.notifier).currentUser;
  }
  return null;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider) == AuthState.authenticated;
});
