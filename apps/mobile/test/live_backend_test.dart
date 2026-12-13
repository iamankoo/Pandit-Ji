/// The real screens and API client against a running backend and Keycloak. Skipped unless asked for:
///
///   flutter test test/live_backend_test.dart --dart-define=LIVE_API=http://localhost:8000
///     --dart-define=LIVE_ISSUER=http://localhost:8081/realms/pandit-ji
///     --dart-define=LIVE_PASSWORD=(the local test user's password, see the realm file)
///
/// It uses the local realm's test-only client, creates synthetic profiles and removes them again.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:pandit_ji_mobile/app.dart';
import 'package:pandit_ji_mobile/core/api_client.dart';
import 'package:pandit_ji_mobile/core/app_state.dart';
import 'package:pandit_ji_mobile/core/auth.dart';
import 'package:pandit_ji_mobile/core/i18n.dart';
import 'package:pandit_ji_mobile/core/models.dart';
import 'package:pandit_ji_mobile/screens/profiles.dart';
import 'package:pandit_ji_mobile/ui/kundli_chart.dart';
import 'package:pandit_ji_mobile/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

const api = String.fromEnvironment('LIVE_API');
const issuer = String.fromEnvironment('LIVE_ISSUER');
const password = String.fromEnvironment('LIVE_PASSWORD');

Future<void> waitFor(
  WidgetTester tester,
  bool Function() done,
  String what,
) async {
  for (var i = 0; i < 300; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (done()) return;
  }
  fail('Timed out waiting for $what');
}

Future<void> idle(WidgetTester tester, String what) async {
  await tester.pump(const Duration(milliseconds: 500));
  await waitFor(tester, () => find.byType(Loading).evaluate().isEmpty, what);
  await tester.pump(const Duration(milliseconds: 300));
  final errors = tester
      .widgetList<ErrorNotice>(find.byType(ErrorNotice))
      .map((n) => n.error);
  expect(errors, isEmpty, reason: what);
  expect(tester.takeException(), isNull, reason: what);
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 200));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  if (api.isEmpty) {
    test('live backend', () {}, skip: 'set --dart-define=LIVE_API to run');
    return;
  }
  LiveTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'every module works against the running backend',
    (tester) async {
      HttpOverrides.global = null;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final response = await http.post(
        Uri.parse('$issuer/protocol/openid-connect/token'),
        body: {
          'client_id': 'pandit-it',
          'grant_type': 'password',
          'username': 'it-user@pandit.test',
          'password': password,
        },
      );
      final token =
          (jsonDecode(response.body) as Json)['access_token'] as String;
      SharedPreferences.setMockInitialValues({});
      await initializeDateFormatting();
      final session = Session(
        MemoryTokenStore(
          Tokens(
            access: token,
            refresh: 'none',
            expiresAt: DateTime.now().add(const Duration(minutes: 5)),
          ),
        ),
        FakeIdentity(),
      );
      final client = ApiClient(baseUrl: api, tokens: session);
      final state = AppState(
        session: session,
        api: client,
        strings: Strings(messages()),
      );

      final stamp = DateTime.now().millisecondsSinceEpoch;
      final created = <String>[];
      Future<String> createProfile(
        String label,
        String date,
        TimeOfDay? time,
      ) async {
        final body = profileBody(
          label: '$label $stamp',
          birthDate: date,
          time: time,
          precision: 'minute',
          uncertaintyMinutes: '',
          latitude: 28.6139,
          longitude: 77.209,
          timezone: 'Asia/Kolkata',
          placeLabel: 'Delhi',
        );
        final saved =
            await client.post(
                  'birth-profiles',
                  body,
                  idempotencyKey: '$label-$stamp',
                )
                as Json;
        created.add(saved['id'] as String);
        return saved['id'] as String;
      }

      try {
        final first = await createProfile(
          'Live A',
          '1990-04-12',
          const TimeOfDay(hour: 6, minute: 45),
        );
        await createProfile(
          'Live B',
          '1992-09-30',
          const TimeOfDay(hour: 21, minute: 10),
        );
        final untimed = await createProfile('Live C', '1988-01-05', null);
        await client.put('users/me/privacy', {'memory_consent': true});

        await state.start();
        expect(state.status, AuthStatus.signedIn);
        state.select(first);
        await tester.pumpWidget(PanditJiApp(state: state));
        await idle(tester, 'home');

        Finder tab(String label) => find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        );
        Future<void> open(String label) async {
          await press(tester, tab('More'));
          await press(tester, find.widgetWithText(ListTile, label));
          await idle(tester, label);
        }

        Future<void> back() async {
          await tester.tap(find.byType(BackButton).last);
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(milliseconds: 600));
        }

        await press(tester, tab('Kundli'));
        await idle(tester, 'kundli');
        expect(find.byType(KundliChart), findsOneWidget);

        await press(tester, tab('Panchang'));
        await idle(tester, 'panchang');

        await press(tester, tab('Ask'));
        await tester.enterText(
          find.byType(TextField).last,
          'How is my career looking?',
        );
        await press(tester, find.widgetWithText(FilledButton, 'Send'));
        await waitFor(
          tester,
          () => find
              .textContaining('language model is not available')
              .evaluate()
              .isNotEmpty,
          'chat answer',
        );

        for (final label in [
          'Dasha',
          'Transits',
          'Life timeline',
          'Life areas',
          'Remedies',
        ]) {
          await open(label);
          await back();
        }

        await open('Numerology');
        await press(tester, find.widgetWithText(FilledButton, 'Calculate'));
        await idle(tester, 'numerology result');
        expect(find.text('Moolank (root number)'), findsOneWidget);
        await back();

        await open('Compatibility');
        await press(tester, find.byType(Checkbox));
        await press(tester, find.widgetWithText(FilledButton, 'Compare'));
        await waitFor(
          tester,
          () => find.textContaining('no overall').evaluate().isNotEmpty,
          'compatibility result',
        );
        expect(find.byType(ErrorNotice), findsNothing);
        await back();

        await open('Muhurta');
        await press(tester, find.widgetWithText(FilledButton, 'Find windows'));
        await idle(tester, 'muhurta search');
        await back();

        await open('Reports');
        await press(tester, find.widgetWithText(CheckboxListTile, 'Career'));
        await press(tester, find.widgetWithText(FilledButton, 'Create report'));
        await waitFor(
          tester,
          () => find.textContaining('Status: Ready').evaluate().isNotEmpty,
          'report ready',
        );
        await back();
        await idle(tester, 'report list');
        await back();

        for (final label in [
          'Birth profiles',
          'Memory',
          'Notifications',
          'Account',
        ]) {
          await open(label);
          await back();
        }

        // Without a birth time no chart is requested or shown.
        state.select(untimed);
        await press(tester, tab('Kundli'));
        await idle(tester, 'kundli without birth time');
        expect(find.byType(KundliChart), findsNothing);
        await tester.pumpWidget(const SizedBox());
      } finally {
        for (final id in created) {
          await client.delete('birth-profiles/$id');
        }
        await client.put('users/me/privacy', {'memory_consent': false});
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
