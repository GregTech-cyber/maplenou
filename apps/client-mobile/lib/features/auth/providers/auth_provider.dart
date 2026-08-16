import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/auth_models.dart';

// ── États ─────────────────────────────────────────────────────────────

sealed class AuthState { const AuthState(); }
class AuthInitial extends AuthState { const AuthInitial(); }
class AuthLoading extends AuthState { const AuthLoading(); }
class AuthSuccess extends AuthState {
  final AuthUser user;
  const AuthSuccess(this.user);
}
class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}

class AuthChangeNotifier extends ChangeNotifier {
  AuthState _state;
  AuthState get state => _state;

  AuthChangeNotifier(this._state);

  void update(AuthState next) {
    _state = next;
    notifyListeners();
  }
}

final authChangeNotifierProvider = Provider<AuthChangeNotifier>((ref) {
  final notifier = AuthChangeNotifier(ref.read(authProvider));
  ref.listen<AuthState>(authProvider, (_, next) => notifier.update(next));
  return notifier;
});

// ── Provider principal ────────────────────────────────────────────────

final authProvider =
StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(dioClientProvider));
});

// ── Notifier ──────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final DioClient _client;

  AuthNotifier(this._client) : super(const AuthInitial()) {
    _checkStoredToken();
  }

  Future<void> _checkStoredToken() async {
    final token = await _client.getToken();
    if (token == null) return;

    state = const AuthLoading();
    try {
      final res  = await _client.dio.get(ApiEndpoints.profile);
      final data = res.data['data'] as Map<String, dynamic>;
      final user = AuthUser.fromJson({...data, 'token': token});
      state = AuthSuccess(user);
    } catch (_) {
      await _client.deleteToken();
      state = const AuthInitial();
    }
  }

  Future<void> login(LoginRequest request) async {
    state = const AuthLoading();
    try {
      final response = await _client.dio.post(
        ApiEndpoints.login,
        data: request.toJson(),
      );
      final user = AuthUser.fromJson(
          response.data['data'] as Map<String, dynamic>);
      await _client.saveToken(user.token);
      state = AuthSuccess(user);
    } catch (e) {
      // ← sans "on Exception" : capture TOUT (DioException, TypeError, etc.)
      state = AuthError(_parseError(e));
    }
  }

  Future<void> register(RegisterRequest request) async {
    state = const AuthLoading();
    try {
      final response = await _client.dio.post(
        ApiEndpoints.register,
        data: request.toJson(),
      );
      final user = AuthUser.fromJson(
          response.data['data'] as Map<String, dynamic>);
      await _client.saveToken(user.token);
      state = AuthSuccess(user);
    } catch (e) {
      state = AuthError(_parseError(e));
    }
  }

  Future<void> logout() async {
    await _client.deleteToken();
    state = const AuthInitial();
  }

  // Traduit n'importe quelle exception en message lisible.
  String _parseError(Object e) {
    if (e is DioException) {
      // Pas de connexion réseau
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        return 'Impossible de joindre le serveur. Vérifiez votre connexion.';
      }
      // Réponse HTTP avec corps JSON
      try {
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          return data['message'] as String;
        }
      } catch (_) {}
      // Codes HTTP connus
      switch (e.response?.statusCode) {
        case 400: return 'Données invalides. Vérifiez le formulaire.';
        case 401: return 'Email ou mot de passe incorrect.';
        case 403: return 'Accès refusé.';
        case 404: return 'Compte introuvable.';
        case 500:
        case 502:
        case 503: return 'Erreur serveur. Réessayez dans quelques instants.';
      }
    }
    debugPrint('[AuthNotifier] Erreur inattendue : $e');
    return 'Une erreur inattendue est survenue.';
  }
}

// ── Providers dérivés ─────────────────────────────────────────────────

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authProvider) is AuthSuccess;
});

final currentUserProvider = Provider<AuthUser?>((ref) {
  final s = ref.watch(authProvider);
  return s is AuthSuccess ? s.user : null;
});