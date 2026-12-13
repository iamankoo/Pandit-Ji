import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pandit_ji_mobile/app.dart';
import 'package:pandit_ji_mobile/core/api_client.dart';
import 'package:pandit_ji_mobile/core/app_state.dart';
import 'package:pandit_ji_mobile/core/auth.dart';
import 'package:pandit_ji_mobile/core/i18n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Responses recorded from the Phase 18 backend with its test user (synthetic birth details).
dynamic fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync());

Map<String, List<String>> messages() =>
    Strings.parse(File('assets/i18n/messages.json').readAsStringSync());

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.tokens]);

  Tokens? tokens;

  @override
  Future<Tokens?> read() async => tokens;
  @override
  Future<void> write(Tokens value) async => tokens = value;
  @override
  Future<void> clear() async => tokens = null;
}

class FakeIdentity implements IdentityGateway {
  int refreshes = 0;
  int signOuts = 0;
  Object? refreshError;

  Tokens _tokens(String access) => Tokens(
    access: access,
    refresh: 'refresh',
    id: 'id',
    expiresAt: DateTime.now().add(const Duration(minutes: 5)),
  );

  @override
  Future<Tokens> signIn({bool register = false}) async => _tokens('access-1');

  @override
  Future<Tokens> refresh(String refreshToken) async {
    refreshes++;
    await Future<void>.delayed(const Duration(milliseconds: 1));
    final error = refreshError;
    if (error != null) throw error;
    return _tokens('access-2');
  }

  @override
  Future<void> signOut(String? idToken) async => signOuts++;
}

Tokens freshTokens() => Tokens(
  access: 'access-1',
  refresh: 'refresh',
  id: 'id',
  expiresAt: DateTime.now().add(const Duration(minutes: 5)),
);

http.Response json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

/// A stand-in backend for tests only: answers from the recorded responses and keeps a log.
class FakeBackend {
  FakeBackend({
    this.profiles,
    Map<String, http.Response Function(http.Request)>? overrides,
  }) : overrides = overrides ?? {};

  List<dynamic>? profiles;
  final Map<String, http.Response Function(http.Request)> overrides;
  final requests = <http.Request>[];

  http.Client get client => MockClient((request) async {
    requests.add(request);
    final path = request.url.path.replaceFirst('/api/v1/', '');
    final override = overrides['${request.method} $path'];
    if (override != null) return override(request);
    final list = profiles ??= (fixture('profiles') as Map)['items'] as List;
    if (path == 'users/me') return json(fixture('me') as Object);
    if (path == 'birth-profiles') {
      return json({
        'items': list,
        'total': list.length,
        'limit': 50,
        'offset': 0,
      });
    }
    if (path.endsWith('/kundli')) return json(fixture('kundli') as Object);
    if (path.endsWith('/dasha')) return json(fixture('dasha') as Object);
    if (path.endsWith('/transitions')) return json({'transitions': <Object>[]});
    if (path.endsWith('/transits')) return json(fixture('transits') as Object);
    if (path == 'panchang') return json(fixture('panchang') as Object);
    if (path == 'compatibility') {
      return json(fixture('compatibility') as Object);
    }
    if (path == 'numerology') return json(fixture('numerology') as Object);
    if (path == 'reports' && request.method == 'GET') {
      return json({'items': <Object>[]});
    }
    if (path.startsWith('reports')) return json(fixture('report') as Object);
    return json({
      'error': {'code': 'not_found'},
    }, 404);
  });
}

Future<AppState> makeState(
  FakeBackend backend, {
  Tokens? tokens,
  bool signedIn = true,
  AppLocale locale = AppLocale.en,
  FakeIdentity? identity,
}) async {
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting();
  final session = Session(
    MemoryTokenStore(signedIn ? tokens ?? freshTokens() : null),
    identity ?? FakeIdentity(),
  );
  return AppState(
    session: session,
    api: ApiClient(
      baseUrl: 'https://api.test',
      tokens: session,
      client: backend.client,
    ),
    strings: Strings(messages(), locale),
  );
}

/// The whole app at a phone size, started as `main` starts it.
Future<AppState> pumpApp(
  WidgetTester tester,
  FakeBackend backend, {
  bool signedIn = true,
  AppLocale locale = AppLocale.en,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final state = await makeState(backend, signedIn: signedIn, locale: locale);
  await tester.runAsync(state.start);
  await tester.pumpWidget(PanditJiApp(state: state));
  await settle(tester);
  return state;
}

/// Lets fake responses arrive, then finishes animations.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}
