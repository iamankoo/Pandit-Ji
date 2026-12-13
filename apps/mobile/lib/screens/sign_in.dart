import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../ui/widgets.dart';
import 'misc.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final state = context.app;
    return Scaffold(
      body: AppPage(
        children: [
          const LanguagePicker(),
          const SizedBox(height: 32),
          Semantics(
            header: true,
            child: Text(
              strings.t('app.name'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          Text(
            strings.t('app.tagline'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          Text(strings.t('landing.heroBody')),
          const SizedBox(height: 24),
          if (state.error != null)
            Notice(strings.t('auth.failed'), tone: Tone.error),
          FilledButton(
            onPressed: state.signIn,
            child: Text(strings.t('auth.signIn')),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => state.signIn(register: true),
            child: Text(strings.t('auth.signUp')),
          ),
          const SizedBox(height: 12),
          Muted(strings.t('auth.note')),
          const SizedBox(height: 24),
          Section(
            title: strings.t('landing.pricingTitle'),
            children: [
              Text(strings.t('landing.priceFree')),
              Text(strings.t('landing.priceThen')),
              Muted(strings.t('landing.priceNote')),
            ],
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PolicyScreen()),
            ),
            child: Text(
              '${strings.t('legal.privacy')} · ${strings.t('legal.terms')}',
            ),
          ),
        ],
      ),
    );
  }
}
