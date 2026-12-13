import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandit_ji_mobile/config.dart';
import 'package:pandit_ji_mobile/core/detect.dart';
import 'package:pandit_ji_mobile/core/i18n.dart';
import 'package:pandit_ji_mobile/core/models.dart';
import 'package:pandit_ji_mobile/screens/profiles.dart';

import 'support.dart';

void main() {
  group('configuration', () {
    test('release builds refuse a missing or plain-http server', () {
      for (final (api, issuer) in [
        ('', ''),
        ('http://localhost:8000', 'https://id.test/realms/pandit-ji'),
      ]) {
        expect(
          () => AppConfig.resolve(api: api, issuer: issuer, debug: false),
          throwsStateError,
        );
      }
      final release = AppConfig.resolve(
        api: 'https://api.test',
        issuer: 'https://id.test/realms/pandit-ji',
        debug: false,
      );
      expect(release.insecure, isFalse);
      expect(
        AppConfig.resolve(api: '', issuer: '', debug: true).insecure,
        isTrue,
      );
    });

    test('no client secret is configured anywhere', () {
      final sources = Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>();
      for (final file in sources) {
        expect(
          file.readAsStringSync(),
          isNot(contains('client_secret')),
          reason: file.path,
        );
      }
    });
  });

  // Without it the app crashes as sign-in returns from the browser; only a device shows that.
  test('the Android sign-in return screen has the theme it needs', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final receiver = manifest.substring(
      manifest.indexOf('RedirectUriReceiverActivity'),
    );
    expect(
      receiver.substring(0, receiver.indexOf('>')),
      contains('@style/Theme.AppCompat'),
    );
  });

  group('translations', () {
    final table = messages();

    test('has the same text as the shared source for the web app', () {
      final web = File('../web/lib/i18n/messages.json').readAsStringSync();
      expect(File('assets/i18n/messages.json').readAsStringSync(), web);
    });

    test('has three languages for every key and defines every key the app uses', () {
      expect(
        table.values.every(
          (v) => v.length == 3 && v.every((t) => t.isNotEmpty),
        ),
        isTrue,
      );
      final used = <String>{};
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>()) {
        for (final match in RegExp(
          r"'((?:nav|error|state|common|auth|onb|account|profile|location|dash|kundli|dignity|"
          r'dasha|timeline|transit|panchang|muhurta|chat|disclaimer|life|report|compat|num|'
          r"remedies|memory|notif|lang|landing|legal|privacy|terms|app)\.[A-Za-z0-9_.]+)'",
        ).allMatches(file.readAsStringSync())) {
          used.add(match[1]!);
        }
      }
      expect(used.length, greaterThan(100));
      expect(
        used.where((key) => !key.endsWith('.dart') && !table.containsKey(key)),
        isEmpty,
      );
    });

    test('formats terms, placeholders and place-local clock times', () async {
      await makeState(FakeBackend());
      final strings = Strings(table, AppLocale.hi);
      expect(strings.term('aries'), 'मेष');
      expect(strings.term('something_new'), 'Something New');
      expect(strings.t('onb.step', {'n': 1, 'total': 4}), contains('4'));
      expect(
        Strings(table).time('2026-12-13T07:06:30.5+05:30'),
        contains('7:06'),
      );
      expect(formatDegree(29.999), '29°59′');
    });

    test('reads the language of a question from its text', () {
      expect(detectLanguage('How is my career looking?'), 'EN');
      expect(detectLanguage('मेरा करियर कैसा रहेगा?'), 'HI');
      expect(detectLanguage('Meri shaadi kab hogi?'), 'HG');
    });
  });

  test('a profile request never fills in a missing birth time', () {
    Json body(TimeOfDay? time, String precision, [String minutes = '']) =>
        profileBody(
          label: ' Self ',
          birthDate: '1990-01-02',
          time: time,
          precision: precision,
          uncertaintyMinutes: minutes,
          latitude: 28.6,
          longitude: 77.2,
          timezone: 'Asia/Kolkata',
        );
    expect(body(null, 'exact'), containsPair('birth_time', null));
    expect(body(null, 'exact'), containsPair('time_precision', 'unknown'));
    const time = TimeOfDay(hour: 7, minute: 5);
    expect(body(time, 'minute'), containsPair('birth_time', '07:05:00'));
    expect(
      body(time, 'approximate', '15'),
      containsPair('time_uncertainty_seconds', 900),
    );
    expect(
      body(time, 'minute', '15'),
      containsPair('time_uncertainty_seconds', null),
    );
  });

  test('typed models read the recorded backend responses', () {
    final kundli = Kundli.fromJson(fixture('kundli') as Json);
    expect(kundli.charts.map((c) => c.varga), containsAll([1, 9]));
    expect(kundli.planets, hasLength(9));
    expect(kundli.houses, hasLength(12));
    final dasha = Dasha.fromJson(fixture('dasha') as Json);
    expect(
      dasha.current.keys,
      containsAll(['mahadasha', 'antardasha', 'pratyantar']),
    );
    final panchang = Panchang.fromJson(fixture('panchang') as Json);
    expect(Panchang.atSunrise(panchang.tithis), isNotNull);
    expect(Transit.fromJson(fixture('transits') as Json).states, isNotEmpty);
    final match = Compatibility.fromJson(fixture('compatibility') as Json);
    expect(match.factors, isNotEmpty);
    expect(match.hasTotal, isTrue);
    expect(
      Numerology.fromJson(fixture('numerology') as Json).moolank,
      isNotNull,
    );
    final report = Report.fromJson(fixture('report') as Json);
    expect(report.status, 'ready');
    expect(report.sections, isNotEmpty);
  });
}
