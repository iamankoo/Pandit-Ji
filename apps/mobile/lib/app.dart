import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_state.dart';
import 'core/i18n.dart';
import 'screens/shell.dart';
import 'screens/sign_in.dart';
import 'ui/brand.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

class PanditJiApp extends StatelessWidget {
  const PanditJiApp({super.key, required this.state, this.online});

  final AppState state;
  final Stream<bool>? online;

  @override
  Widget build(BuildContext context) {
    return StringsScope(
      strings: state.strings,
      child: AppScope(
        state: state,
        child: Builder(
          builder: (context) => MaterialApp(
            title: 'Pandit Ji',
            theme: appTheme(),
            locale: context.strings.locale.materialLocale,
            supportedLocales: const [Locale('en'), Locale('hi')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) =>
                OfflineBanner(online: online, child: child!),
            // A deep link (`pandit-ji://app/...`) arrives as a route name; the home screen
            // decides what may be shown, so a link never skips sign-in.
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => Root(link: settings.name),
            ),
          ),
        ),
      ),
    );
  }
}

/// Splash, sign-in or the app, according to the session.
class Root extends StatelessWidget {
  const Root({super.key, this.link});

  final String? link;

  @override
  Widget build(BuildContext context) {
    final state = context.app;
    switch (state.status) {
      case AuthStatus.starting:
      case AuthStatus.loading:
        return const Scaffold(body: _Splash());
      case AuthStatus.signedOut:
        return const SignInScreen();
      case AuthStatus.failed:
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ErrorNotice(error: state.error!, onRetry: state.load),
              ),
            ),
          ),
        );
      case AuthStatus.signedIn:
        return AppShell(link: link);
    }
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const NightSky(
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [BrandHeading(), SizedBox(height: 32), Loading()],
          ),
        ),
      ),
    ),
  );
}
