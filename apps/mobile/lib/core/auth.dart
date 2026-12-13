import 'dart:convert';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config.dart';
import 'api_client.dart';

class Tokens {
  const Tokens({
    required this.access,
    required this.refresh,
    required this.expiresAt,
    this.id,
  });

  final String access;
  final String? refresh;
  final String? id;
  final DateTime expiresAt;

  Map<String, dynamic> toJson() => {
    'access': access,
    'refresh': refresh,
    'id': id,
    'expiresAt': expiresAt.toIso8601String(),
  };

  static Tokens? fromJson(String? source) {
    if (source == null) return null;
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return Tokens(
        access: map['access'] as String,
        refresh: map['refresh'] as String?,
        id: map['id'] as String?,
        expiresAt: DateTime.parse(map['expiresAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

abstract class TokenStore {
  Future<Tokens?> read();
  Future<void> write(Tokens tokens);
  Future<void> clear();
}

/// Tokens live in the Android Keystore / iOS Keychain, never in preferences or files.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;
  static const _key = 'pandit_ji_session';

  @override
  Future<Tokens?> read() async =>
      Tokens.fromJson(await _storage.read(key: _key));
  @override
  Future<void> write(Tokens tokens) =>
      _storage.write(key: _key, value: jsonEncode(tokens.toJson()));
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

/// The identity server refused the refresh token: the session is over.
class SessionRefused implements Exception {
  const SessionRefused();
}

/// The identity server, seen from the app.
abstract class IdentityGateway {
  Future<Tokens> signIn({bool register = false});
  Future<Tokens> refresh(String refreshToken);
  Future<void> signOut(String? idToken);
}

/// Authorization Code + PKCE in the system browser (AppAuth). The app never sees the password.
class AppAuthGateway implements IdentityGateway {
  AppAuthGateway(this.config, [this._appAuth = const FlutterAppAuth()]);

  final AppConfig config;
  final FlutterAppAuth _appAuth;
  static const _scopes = ['openid', 'profile', 'email'];

  Tokens _tokens(TokenResponse response, [String? previousRefresh]) {
    final access = response.accessToken;
    if (access == null) throw const ApiException(401, 'unauthorized');
    return Tokens(
      access: access,
      refresh: response.refreshToken ?? previousRefresh,
      id: response.idToken,
      expiresAt:
          response.accessTokenExpirationDateTime ??
          DateTime.now().add(const Duration(minutes: 1)),
    );
  }

  @override
  Future<Tokens> signIn({bool register = false}) async => _tokens(
    await _appAuth.authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        config.clientId,
        config.redirectUri,
        issuer: config.oidcIssuer,
        scopes: _scopes,
        promptValues: register ? ['create'] : null,
        allowInsecureConnections: config.insecure,
      ),
    ),
  );

  @override
  Future<Tokens> refresh(String refreshToken) async {
    try {
      final response = await _appAuth.token(
        TokenRequest(
          config.clientId,
          config.redirectUri,
          issuer: config.oidcIssuer,
          refreshToken: refreshToken,
          scopes: _scopes,
          allowInsecureConnections: config.insecure,
        ),
      );
      return _tokens(response, refreshToken);
    } catch (error) {
      if ('$error'.contains('invalid_grant')) throw const SessionRefused();
      rethrow;
    }
  }

  @override
  Future<void> signOut(String? idToken) async {
    if (idToken == null) return;
    await _appAuth.endSession(
      EndSessionRequest(
        idTokenHint: idToken,
        postLogoutRedirectUrl: config.redirectUri,
        issuer: config.oidcIssuer,
        // The plugin ignores the flag below on sign-out and, looking the endpoints up over a
        // local http server, crashes the app. Giving them directly avoids the lookup.
        serviceConfiguration: config.insecure ? _localEndpoints() : null,
        allowInsecureConnections: config.insecure,
      ),
    );
  }

  AuthorizationServiceConfiguration _localEndpoints() {
    final base = '${config.oidcIssuer}/protocol/openid-connect';
    return AuthorizationServiceConfiguration(
      authorizationEndpoint: '$base/auth',
      tokenEndpoint: '$base/token',
      endSessionEndpoint: '$base/logout',
    );
  }
}

/// The signed-in session: renews the access token shortly before it expires, one renewal at a time.
class Session implements TokenProvider {
  Session(this.store, this.identity, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final TokenStore store;
  final IdentityGateway identity;
  final DateTime Function() _now;
  Future<Tokens?>? _renewing;

  Future<bool> restore() async => await store.read() != null;

  Future<void> signIn({bool register = false}) async =>
      store.write(await identity.signIn(register: register));

  @override
  Future<String?> accessToken({bool forceRefresh = false}) async {
    final tokens = await store.read();
    if (tokens == null) return null;
    final fresh = tokens.expiresAt.isAfter(
      _now().add(const Duration(seconds: 30)),
    );
    if (fresh && !forceRefresh) return tokens.access;
    final renewed = await (_renewing ??= _renew(
      tokens,
    ).whenComplete(() => _renewing = null));
    return renewed?.access;
  }

  Future<Tokens?> _renew(Tokens tokens) async {
    final refresh = tokens.refresh;
    if (refresh != null) {
      try {
        final next = await identity.refresh(refresh);
        await store.write(next);
        return next;
      } on SessionRefused {
        // Falls through to the sign-out below.
      } catch (_) {
        // A network failure keeps the session.
        throw const ApiException(0, 'network');
      }
    }
    await store.clear();
    return null;
  }

  /// Local sign-out always succeeds, even when the identity server cannot be reached.
  Future<void> signOut() async {
    final tokens = await store.read();
    await store.clear();
    try {
      await identity.signOut(tokens?.id);
    } catch (_) {
      // The tokens are already gone from the device.
    }
  }
}
