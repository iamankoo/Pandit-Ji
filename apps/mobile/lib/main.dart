import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'config.dart';
import 'core/api_client.dart';
import 'core/app_state.dart';
import 'core/auth.dart';
import 'core/i18n.dart';

/// Pandit Ji mobile app entry point.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final config = AppConfig.fromEnvironment(debug: !kReleaseMode);
  final strings = Strings(
    Strings.parse(await rootBundle.loadString('assets/i18n/messages.json')),
  );
  await strings.restore();
  final session = Session(const SecureTokenStore(), AppAuthGateway(config));
  final state = AppState(
    session: session,
    api: ApiClient(baseUrl: config.apiBaseUrl, tokens: session),
    strings: strings,
  );
  state.start();
  runApp(
    PanditJiApp(
      state: state,
      online: Connectivity().onConnectivityChanged.map(
        (results) => !results.contains(ConnectivityResult.none),
      ),
    ),
  );
}
