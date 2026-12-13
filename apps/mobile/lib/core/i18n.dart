import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The three interface languages. Questions may be asked in any of them at any time.
enum AppLocale {
  en('English'),
  hi('हिन्दी'),
  hg('Hinglish');

  const AppLocale(this.label);
  final String label;

  String get serverValue => this == hg ? 'hinglish' : name;
  Locale get materialLocale => Locale(this == hi ? 'hi' : 'en');
  String get intlName => this == hi ? 'hi_IN' : 'en_IN';

  static AppLocale parse(String? value) {
    if (value == 'hi') return hi;
    if (value == 'hg' || value == 'hinglish') return hg;
    return en;
  }
}

/// Labels from the same file the web app uses (`assets/i18n/messages.json`).
class Strings extends ChangeNotifier {
  Strings(this._table, [this._locale = AppLocale.en]);

  final Map<String, List<String>> _table;
  AppLocale _locale;
  static const _preference = 'pandit_ji_locale';

  AppLocale get locale => _locale;

  static Map<String, List<String>> parse(String source) =>
      (jsonDecode(source) as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, (value as List).cast<String>()),
      );

  Future<void> restore() async {
    final preferences = await SharedPreferences.getInstance();
    _locale = AppLocale.parse(preferences.getString(_preference));
    notifyListeners();
  }

  Future<void> setLocale(AppLocale locale) async {
    _locale = locale;
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_preference, locale.name);
  }

  bool has(String key) => _table.containsKey(key);

  String t(String key, [Map<String, Object> vars = const {}]) {
    final text = _table[key]?[_locale.index];
    if (text == null) return key;
    return text.replaceAllMapped(
      RegExp(r'\{([a-z]+)\}'),
      (m) => '${vars[m[1]] ?? m[0]}',
    );
  }

  /// An astrology term by the engine's identifier; an unknown one is shown as written.
  String term(String? id, [String group = 'term']) {
    if (id == null || id.isEmpty) return '—';
    if (has('$group.$id')) return t('$group.$id');
    return id
        .split('_')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  String date(String? iso) {
    final value = DateTime.tryParse(iso ?? '');
    if (value == null) return '—';
    return DateFormat.yMMMd(_locale.intlName).format(value.toLocal());
  }

  String dateTime(String? iso) {
    final value = DateTime.tryParse(iso ?? '');
    if (value == null) return '—';
    final local = value.toLocal();
    return '${DateFormat.yMMMd(_locale.intlName).format(local)}, '
        '${DateFormat.jm(_locale.intlName).format(local)}';
  }

  /// The clock time of an instant in the place it was calculated for, taken from its `local`
  /// form (`2026-12-13T07:06:30+05:30`), so the device's own time zone plays no part.
  static DateTime? wallClock(String? local) =>
      local == null || local.length < 19
      ? null
      : DateTime.tryParse(local.substring(0, 19));

  String time(String? local) {
    final value = wallClock(local);
    return value == null ? '—' : DateFormat.jm(_locale.intlName).format(value);
  }

  String localDateTime(String? local) {
    final value = wallClock(local);
    if (value == null) return '—';
    return '${DateFormat.MMMd(_locale.intlName).format(value)}, '
        '${DateFormat.jm(_locale.intlName).format(value)}';
  }
}

class StringsScope extends InheritedNotifier<Strings> {
  const StringsScope({
    super.key,
    required Strings strings,
    required super.child,
  }) : super(notifier: strings);

  static Strings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StringsScope>()!.notifier!;
}

extension StringsContext on BuildContext {
  Strings get strings => StringsScope.of(this);
}

String formatDegree(double degrees) {
  final minutes = (degrees * 60).floor();
  return '${minutes ~/ 60}°${(minutes % 60).toString().padLeft(2, '0')}′';
}

/// `yyyy-mm-dd`, as the backend reads dates.
String isoDate(DateTime date) => date.toIso8601String().substring(0, 10);
