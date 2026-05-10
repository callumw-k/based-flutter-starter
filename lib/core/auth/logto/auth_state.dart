import 'package:flutter_reference/core/auth/logto/auth_user.dart';

sealed class AuthState {
  const AuthState();
}

class SignedIn extends AuthState {
  const SignedIn(this.user);
  final AuthUser user;
}

class SignedOut extends AuthState {
  const SignedOut();
}
