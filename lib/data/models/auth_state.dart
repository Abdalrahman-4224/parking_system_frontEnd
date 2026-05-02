class AuthState {
  final String? token;
  final bool isAuthenticated;

  const AuthState({this.token, this.isAuthenticated = false});

  AuthState copyWith({String? token, bool? isAuthenticated}) {
    return AuthState(
      token: token ?? this.token,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}
