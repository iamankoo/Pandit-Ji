import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandit_ji_mobile/core/app_state.dart';
import 'package:pandit_ji_mobile/core/i18n.dart';
import 'package:pandit_ji_mobile/core/models.dart';
import 'package:pandit_ji_mobile/ui/claims.dart';
import 'package:pandit_ji_mobile/ui/kundli_chart.dart';

import 'support.dart';

Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

void main() {
  testWidgets('sign-in leads to the app and sign-out returns', (tester) async {
    final state = await pumpApp(tester, FakeBackend(), signedIn: false);
    expect(find.text('Sign in'), findsOneWidget);

    await tapOn(tester, find.text('Sign in'));
    expect(state.status, AuthStatus.signedIn);
    expect(find.textContaining('Integration User'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tapOn(tester, navItem('More'));
    await tapOn(tester, find.text('Sign out'));
    expect(state.status, AuthStatus.signedOut);
    expect(await state.session.accessToken(), isNull);
  });

  testWidgets('every destination opens without errors in all three languages', (
    tester,
  ) async {
    for (final locale in AppLocale.values) {
      final state = await pumpApp(tester, FakeBackend(), locale: locale);
      String nav(String name) => state.strings.t('nav.$name');
      for (final tab in ['kundli', 'chat', 'panchang']) {
        await tapOn(
          tester,
          navItem(tab == 'chat' ? state.strings.t('dash.ask') : nav(tab)),
        );
        expect(tester.takeException(), isNull, reason: '$locale $tab');
      }
      for (final name in [
        'dasha',
        'transits',
        'timeline',
        'life',
        'compatibility',
        'muhurta',
        'reports', //
        'numerology',
        'remedies',
        'profiles',
        'memory',
        'notifications',
        'account',
      ]) {
        await tapOn(tester, navItem(nav('more')));
        await tapOn(tester, find.widgetWithText(ListTile, nav(name)));
        expect(tester.takeException(), isNull, reason: '$locale $name');
        await tester.tap(find.byType(BackButton));
        await settle(tester);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a small phone with large text shows no overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(
      tester,
      FakeBackend(),
      size: const Size(320, 640),
      locale: AppLocale.hi,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide screen uses a side rail', (tester) async {
    await pumpApp(tester, FakeBackend(), size: const Size(1100, 800));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('a new account is taken through onboarding', (tester) async {
    final backend = FakeBackend(profiles: []);
    await pumpApp(tester, backend);
    expect(find.text('Set up Pandit Ji'), findsOneWidget);
    final next = find.widgetWithText(FilledButton, 'Next');
    expect(tester.widget<FilledButton>(next).onPressed, isNull);
    await tapOn(tester, find.byType(Checkbox));
    await tapOn(tester, next);
    await tapOn(tester, find.widgetWithText(FilledButton, 'Next'));
    expect(find.text('Profile name'), findsOneWidget);
    // Saving an empty form sends nothing.
    await tapOn(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(backend.requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('a deep link opens its screen only after sign-in', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/kundli';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    await pumpApp(tester, FakeBackend(), signedIn: false);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(KundliChart), findsNothing);
  });

  testWidgets('kundli draws the chart the engine returned', (tester) async {
    await pumpApp(tester, FakeBackend());
    await tapOn(tester, navItem('Kundli'));
    expect(find.byType(KundliChart), findsOneWidget);
    expect(find.text('Lahiri'), findsOneWidget);
  });

  testWidgets('no chart is requested without a birth time', (tester) async {
    final profiles = (fixture('profiles') as Json)['items'] as List;
    final noTime =
        profiles.firstWhere((p) => (p as Json)['birth_time'] == null) as Object;
    final backend = FakeBackend(profiles: [noTime]);
    await pumpApp(tester, backend);
    await tapOn(tester, navItem('Kundli'));
    expect(find.textContaining('birth time'), findsWidgets);
    expect(
      backend.requests.where((r) => r.url.path.endsWith('/kundli')),
      isEmpty,
    );
    expect(
      backend.requests.where((r) => r.url.path.endsWith('/transits')),
      isEmpty,
    );
  });

  testWidgets(
    'chat sends the question language and reports an unavailable model',
    (tester) async {
      final backend = FakeBackend(
        overrides: {
          'POST chat': (_) => json({
            'error': {'code': 'llm_unavailable'},
          }, 503),
        },
      );
      await pumpApp(tester, backend);
      await tapOn(tester, navItem('Ask'));
      await tester.enterText(
        find.byType(TextField).last,
        'Meri shaadi kab hogi?',
      );
      await tapOn(tester, find.widgetWithText(FilledButton, 'Send'));
      expect(
        find.textContaining('language model is not available'),
        findsOneWidget,
      );
      final sent = jsonDecode(backend.requests.last.body) as Json;
      expect(sent, containsPair('language', 'HG'));
      expect(sent, containsPair('subject_adult_confirmed', null));
    },
  );

  testWidgets('relationship reports need an adult confirmation', (
    tester,
  ) async {
    await pumpApp(tester, FakeBackend());
    await tapOn(tester, navItem('More'));
    await tapOn(tester, find.widgetWithText(ListTile, 'Reports'));
    final create = find.widgetWithText(FilledButton, 'Create report');
    expect(tester.widget<FilledButton>(create).onPressed, isNull);
    await tapOn(tester, find.widgetWithText(CheckboxListTile, 'Marriage'));
    expect(tester.widget<FilledButton>(create).onPressed, isNull);
    await tapOn(tester, find.textContaining('18 or older').first);
    expect(tester.widget<FilledButton>(create).onPressed, isNotNull);
  });

  testWidgets(
    'compatibility needs attested consent and gives no overall verdict',
    (tester) async {
      final backend = FakeBackend();
      await pumpApp(tester, backend);
      await tapOn(tester, navItem('More'));
      await tapOn(tester, find.widgetWithText(ListTile, 'Compatibility'));
      final compare = find.widgetWithText(FilledButton, 'Compare');
      expect(tester.widget<FilledButton>(compare).onPressed, isNull);
      await tapOn(tester, find.byType(Checkbox));
      await tapOn(tester, compare);
      expect(find.textContaining('no overall'), findsOneWidget);
      expect(
        jsonDecode(backend.requests.last.body),
        containsPair('participant_consent_attested', true),
      );
    },
  );

  testWidgets('only statements with a verifier are shown', (tester) async {
    final state = await makeState(FakeBackend());
    Claim claim(String text, String? verifier) => Claim.fromJson({
      'text': text,
      'verified_by': verifier,
      'references': <Object>[],
    });
    await tester.pumpWidget(
      StringsScope(
        strings: state.strings,
        child: MaterialApp(
          home: Scaffold(
            body: VerifiedClaims([
              claim('Released', 'rule'),
              claim('Held', null),
            ]),
          ),
        ),
      ),
    );
    expect(find.text('Released'), findsOneWidget);
    expect(find.text('Held'), findsNothing);
  });

  testWidgets('tap targets and labels meet the platform guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, FakeBackend(), signedIn: false);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
