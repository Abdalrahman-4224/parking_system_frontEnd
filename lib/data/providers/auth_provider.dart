import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nahdat_aliraq/data/models/api_models.dart';
import '../services/api_service.dart';
import '../models/auth_state.dart';

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final token = await ApiService().getToken();
    return AuthState(token: token, isAuthenticated: token != null);
  }

  Future<void> logout() async {
    // 1. call ApiService logout
    await ApiService().logout();
    state = const AsyncData(AuthState(token: null, isAuthenticated: false));
    // 2. update state to → token: null, isAuthenticated: false
  }

  Future<void> login(String phoneNumber, String password) async {
    state = const AsyncLoading();
    try {
      final loginResponse = await ApiService().login(phoneNumber, password);
      state = AsyncData(
        AuthState(token: loginResponse.token, isAuthenticated: true),
      );
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
    }
  }

  void setToken(String token) {
    state = AsyncData(AuthState(token: token, isAuthenticated: true));
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
