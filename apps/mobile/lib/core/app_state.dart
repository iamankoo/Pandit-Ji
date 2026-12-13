import 'package:flutter/widgets.dart';

import 'api_client.dart';
import 'auth.dart';
import 'i18n.dart';
import 'models.dart';

enum AuthStatus { starting, signedOut, loading, signedIn, failed }

/// Who is signed in, their birth profiles and which one is selected.
class AppState extends ChangeNotifier {
  AppState({required this.session, required this.api, required this.strings}) {
    api.onSignedOut = _expired;
  }

  final Session session;
  final ApiClient api;
  final Strings strings;

  AuthStatus status = AuthStatus.starting;
  Object? error;
  User? user;
  List<BirthProfile> profiles = const [];
  String? _selectedId;

  BirthProfile? get profile =>
      profiles.where((p) => p.id == _selectedId).firstOrNull ??
      profiles.firstOrNull;

  Future<void> start() async {
    if (await session.restore()) {
      await load();
    } else {
      _set(AuthStatus.signedOut);
    }
  }

  Future<void> signIn({bool register = false}) async {
    error = null;
    _set(AuthStatus.loading);
    try {
      await session.signIn(register: register);
    } catch (cause) {
      error = cause;
      _set(AuthStatus.signedOut);
      return;
    }
    await load();
  }

  Future<void> load() async {
    error = null;
    _set(AuthStatus.loading);
    try {
      await reloadUser();
      await reloadProfiles();
      _set(AuthStatus.signedIn);
    } catch (cause) {
      if (cause is ApiException && cause.status == 401) return;
      error = cause;
      _set(AuthStatus.failed);
    }
  }

  Future<void> reloadUser() async {
    user = User.fromJson(await api.get('users/me') as Json);
    notifyListeners();
  }

  Future<void> reloadProfiles() async {
    final page = await api.get('birth-profiles?limit=50') as Json;
    profiles = [
      for (final p in page['items'] as List) BirthProfile.fromJson(p as Json),
    ];
    notifyListeners();
  }

  void select(String id) {
    _selectedId = id;
    notifyListeners();
  }

  Future<void> setLocale(AppLocale locale) async {
    await strings.setLocale(locale);
    if (status != AuthStatus.signedIn) return;
    try {
      await api.patch('users/me', {'locale': locale.serverValue});
    } catch (_) {
      // The choice is kept on the device; the account copy follows next time.
    }
  }

  Future<void> signOut() async {
    await session.signOut();
    _clear();
  }

  void _expired() {
    session.store.clear();
    _clear();
  }

  void _clear() {
    user = null;
    profiles = const [];
    _selectedId = null;
    _set(AuthStatus.signedOut);
  }

  void _set(AuthStatus next) {
    status = next;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension AppContext on BuildContext {
  AppState get app => AppScope.of(this);
}
