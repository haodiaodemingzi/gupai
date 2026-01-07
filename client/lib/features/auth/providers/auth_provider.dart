import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/error_handler.dart';
import '../../../core/storage/token_storage.dart';

enum AuthState {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

class AuthStateNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthStateNotifier(this._ref) : super(AuthState.initial);

  UserModel? _currentUser;

  UserModel? get currentUser => _currentUser;

  bool get isAuthenticated => state == AuthState.authenticated;

  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  /// Login with username and password
  Future<void> login({
    required String username,
    required String password,
  }) async {
    _errorMessage = null;
    state = AuthState.loading;

    try {
      final authService = _ref.read(authServiceProvider);
      _currentUser = await authService.login(
        username: username,
        password: password,
      );
      state = AuthState.authenticated;
    } on AppException catch (e) {
      _errorMessage = e.message;
      state = AuthState.error;
    }
  }

  /// Guest login (keep mock for now)
  Future<void> guestLogin() async {
    _errorMessage = null;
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

  /// Register new user
  Future<void> register({
    required String username,
    required String password,
    required String phone,
    required String nickname,
  }) async {
    _errorMessage = null;
    state = AuthState.loading;

    try {
      final authService = _ref.read(authServiceProvider);
      _currentUser = await authService.register(
        username: username,
        password: password,
        phone: phone,
        nickname: nickname,
      );
      state = AuthState.authenticated;
    } on AppException catch (e) {
      _errorMessage = e.message;
      state = AuthState.error;
    }
  }

  /// Logout
  Future<void> logout() async {
    state = AuthState.loading;

    try {
      final authService = _ref.read(authServiceProvider);
      await authService.logout();
      _currentUser = null;
      _errorMessage = null;
      state = AuthState.unauthenticated;
    } catch (e) {
      _errorMessage = '退出登录失败';
      state = AuthState.error;
    }
  }

  /// Clear error state
  void clearError() {
    _errorMessage = null;
    state = AuthState.unauthenticated;
  }

  /// Initialize from storage
  Future<void> initialize() async {
    try {
      final authService = _ref.read(authServiceProvider);
      final user = await authService.getCurrentUser();
      if (user != null) {
        _currentUser = user;
        state = AuthState.authenticated;
      } else {
        state = AuthState.unauthenticated;
      }
    } catch (e) {
      state = AuthState.unauthenticated;
    }
  }
}

final authStateProvider = StateNotifierProvider<AuthStateNotifier, AuthState>((ref) {
  return AuthStateNotifier(ref);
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

/// SharedPreferences Provider
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences not initialized. Use override in main()');
});

/// Auth Service Provider
final authServiceProvider = Provider<AuthService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final apiClient = ApiClient(prefs);
  final tokenStorage = TokenStorage.create(prefs);
  return AuthService(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
    prefs: prefs,
  );
});
