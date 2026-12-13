import 'dart:async';
import 'dart:io';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pandit_ji_mobile/config.dart';
import 'package:pandit_ji_mobile/core/api_client.dart';
import 'package:pandit_ji_mobile/core/auth.dart';

import 'support.dart';

ApiClient client(
  Future<http.Response> Function(http.Request) handler, {
  Session? session,
  Duration timeout = const Duration(seconds: 5),
}) => ApiClient(
  baseUrl: 'https://api.test',
  tokens: session ?? Session(MemoryTokenStore(freshTokens()), FakeIdentity()),
  client: MockClient(handler),
  timeout: timeout,
);

Matcher failsWith(String code) =>
    throwsA(isA<ApiException>().having((e) => e.code, 'code', code));

void main() {
  test(
    'sends the token and versioned path and turns error bodies into typed errors',
    () async {
      late http.Request seen;
      final api = client((request) async {
        seen = request;
        return json({
          'error': {
            'code': 'label_exists',
            'message': 'internal',
            'request_id': 'r1',
          },
        }, 409);
      });
      await expectLater(
        api.post('birth-profiles', {'a': 1}, idempotencyKey: 'k'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.requestId, 'requestId', 'r1')
              .having(errorKey, 'key', 'error.labelExists'),
        ),
      );
      expect(seen.url.toString(), 'https://api.test/api/v1/birth-profiles');
      expect(seen.headers['Authorization'], 'Bearer access-1');
      expect(seen.headers['Idempotency-Key'], 'k');
    },
  );

  test('repeats a failed read once and never repeats a write', () async {
    var calls = 0;
    final api = client((request) async {
      calls++;
      if (calls == 1) throw http.ClientException('down');
      return json({'ok': true});
    });
    expect(await api.get('users/me'), {'ok': true});
    expect(calls, 2);

    calls = 0;
    await expectLater(
      api.post('reports', <String, Object>{}),
      failsWith('network'),
    );
    expect(calls, 1);
  });

  test(
    'renews a rejected token once and signs out if it stays rejected',
    () async {
      final identity = FakeIdentity();
      final used = <String>[];
      var signedOut = false;
      final api = client(
        (request) async {
          used.add(request.headers['Authorization']!);
          return used.length == 1 ? json({}, 401) : json({'ok': true});
        },
        session: Session(MemoryTokenStore(freshTokens()), identity),
      )..onSignedOut = () => signedOut = true;
      expect(await api.get('users/me'), {'ok': true});
      expect(used, ['Bearer access-1', 'Bearer access-2']);
      expect(signedOut, isFalse);

      final rejecting = client((_) async => json({}, 401))
        ..onSignedOut = () => signedOut = true;
      await expectLater(rejecting.get('users/me'), failsWith('unauthorized'));
      expect(signedOut, isTrue);
    },
  );

  test('times out and can be cancelled', () async {
    final never = Completer<http.Response>();
    ApiClient waiting() => ApiClient(
      baseUrl: 'https://api.test',
      tokens: Session(MemoryTokenStore(freshTokens()), FakeIdentity()),
      client: MockClient.streaming((request, _) async {
        await (request as http.Abortable).abortTrigger;
        throw http.RequestAbortedException();
      }),
      timeout: const Duration(milliseconds: 20),
    );
    await expectLater(
      waiting().post('reports', <String, Object>{}),
      failsWith('timeout'),
    );
    await expectLater(
      waiting().post('chat', <String, Object>{}, abort: Future<void>.value()),
      failsWith('cancelled'),
    );
    expect(never.isCompleted, isFalse);
  });

  test(
    'does not reuse a connection the server may already have closed',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final ports = <int>[];
      server.listen((request) async {
        ports.add(request.connectionInfo!.remotePort);
        request.response.headers.contentType = ContentType.json;
        request.response.write('{}');
        await request.response.close();
      });
      final api = ApiClient(
        baseUrl: 'http://127.0.0.1:${server.port}',
        tokens: Session(MemoryTokenStore(freshTokens()), FakeIdentity()),
      );
      await api.post('chat', <String, Object>{});
      await Future<void>.delayed(const Duration(seconds: 4));
      await api.post('chat', <String, Object>{});
      expect(ports.toSet(), hasLength(2));
      await server.close(force: true);
    },
  );

  test(
    'sign-out gives a local http server its endpoints and leaves https to discovery',
    () async {
      Future<EndSessionRequest> sent(String issuer) async {
        final plugin = _RecordingAppAuth();
        final config = AppConfig.resolve(
          api: issuer,
          issuer: issuer,
          debug: true,
        );
        await AppAuthGateway(config, plugin).signOut('id');
        return plugin.ended!;
      }

      final local = await sent('http://localhost:8081/realms/pandit-ji');
      expect(
        local.serviceConfiguration?.endSessionEndpoint,
        endsWith('/openid-connect/logout'),
      );
      expect(
        (await sent('https://id.test/realms/pandit-ji')).serviceConfiguration,
        isNull,
      );
    },
  );

  group('session', () {
    Tokens expired() =>
        Tokens(access: 'old', refresh: 'r', expiresAt: DateTime(2000));

    test('renews once for callers that arrive together', () async {
      final identity = FakeIdentity();
      final session = Session(MemoryTokenStore(expired()), identity);
      final tokens = await Future.wait([
        session.accessToken(),
        session.accessToken(),
      ]);
      expect(tokens, ['access-2', 'access-2']);
      expect(identity.refreshes, 1);
    });

    test('keeps the session when offline and ends it when refused', () async {
      final identity = FakeIdentity()..refreshError = Exception('socket');
      final store = MemoryTokenStore(expired());
      final session = Session(store, identity);
      await expectLater(session.accessToken(), failsWith('network'));
      expect(store.tokens, isNotNull);

      identity.refreshError = const SessionRefused();
      expect(await session.accessToken(), isNull);
      expect(store.tokens, isNull);
    });

    test(
      'signs out locally even when the identity server cannot be reached',
      () async {
        final store = MemoryTokenStore(freshTokens());
        await Session(store, _Unreachable()).signOut();
        expect(store.tokens, isNull);
      },
    );
  });
}

class _Unreachable extends FakeIdentity {
  @override
  Future<void> signOut(String? idToken) async => throw Exception('unreachable');
}

class _RecordingAppAuth implements FlutterAppAuth {
  EndSessionRequest? ended;

  @override
  Future<EndSessionResponse> endSession(EndSessionRequest request) async {
    ended = request;
    return EndSessionResponse(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
