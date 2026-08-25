import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories_impl/auth_repository_impl.dart';
import '../../core/security/audit_logger.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl();
});

class AuthState {
  final User? currentUser;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.currentUser,
    this.isLoading = false,
    this.errorMessage,
  });

  bool get isAuthenticated => currentUser != null;

  AuthState copyWith({
    User? currentUser,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      currentUser: currentUser ?? this.currentUser,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState()) {
    checkCurrentSession();
  }

  Future<void> checkCurrentSession() async {
    final user = await _repository.getCurrentUser();
    if (user != null) {
      state = state.copyWith(currentUser: user);
    }
  }

  Future<bool> loginWithPin(String pin) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _repository.loginWithPin(pin);
      if (user != null) {
        state = AuthState(currentUser: user, isLoading: false);
        AuditLogger.logEvent(
          type: AuditEventType.userLogin,
          userId: user.id,
          message: 'User ${user.name} logged in successfully',
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Невірний PIN-код. Спробуйте ще раз.',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Помилка авторизації: $e',
      );
      return false;
    }
  }

  Future<void> logout() async {
    final user = state.currentUser;
    if (user != null) {
      AuditLogger.logEvent(
        type: AuditEventType.userLogout,
        userId: user.id,
        message: 'User ${user.name} logged out',
      );
    }
    await _repository.logout();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository);
});
