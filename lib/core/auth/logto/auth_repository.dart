import 'package:flutter_reference/core/auth/logto/user.dart';
import 'package:flutter_reference/core/env/env.dart';
import 'package:logto_dart_sdk/logto_dart_sdk.dart';

class AuthRepository {
  AuthRepository(this._client);

  final LogtoClient _client;

  Future<bool> isSignedIn() => _client.isAuthenticated;

  Future<User?> currentUser() async {
    if (!await _client.isAuthenticated) return null;
    final claims = await _client.idTokenClaims;
    return claims == null
        ? null
        : User(id: claims.subject, email: claims.email, name: claims.name, picture: claims.picture);
  }

  Future<void> signIn() => _client.signIn(Env.authRedirectUri);

  Future<void> signOut() => _client.signOut(Env.authPostSignOutUri);

  Future<String?> backendToken() async {
    final token = await _client.getAccessToken();
    return token?.token;
  }
}
