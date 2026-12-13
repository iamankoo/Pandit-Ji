import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../ui/widgets.dart';
import 'misc.dart';
import 'profiles.dart';

/// Welcome and disclosures, name and language, birth profile, consent.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _titles = [
    'onb.welcome',
    'onb.about',
    'onb.birth',
    'onb.consent',
  ];
  final _name = TextEditingController();
  int _step = 0;
  bool _accepted = false;
  bool _memory = false;
  bool _notifications = false;
  bool _analytics = false;
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveName() => _run(() async {
    final state = context.app;
    final name = _name.text.trim();
    if (name.isNotEmpty) {
      await state.api.patch('users/me', {'display_name': name});
      await state.reloadUser();
    }
    if (mounted) setState(() => _step = 2);
  });

  Future<void> _finish() => _run(() async {
    final state = context.app;
    final navigator = Navigator.of(context);
    await state.api.put('users/me/privacy', {
      'memory_consent': _memory,
      'notification_consent': _notifications,
      'analytics_consent': _analytics,
    });
    await state.reloadUser();
    navigator.pop();
  });

  Widget _check(String key, bool value, ValueChanged<bool> set) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(context.strings.t(key)),
        value: value,
        onChanged: (v) => setState(() => set(v!)),
      );

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final state = context.app;
    return AppPage(
      title: strings.t('onb.title'),
      note: strings.t('onb.step', {'n': _step + 1, 'total': _titles.length}),
      children: [
        Section(
          title: strings.t(_titles[_step]),
          children: [
            if (_step == 0) ...[
              Text(strings.t('onb.welcomeBody')),
              for (final key in [...termsPoints, ...privacyPoints])
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Muted('• ${strings.t(key)}'),
                ),
              _check('onb.accept', _accepted, (v) => _accepted = v),
              FilledButton(
                onPressed: _accepted ? () => setState(() => _step = 1) : null,
                child: Text(strings.t('common.next')),
              ),
            ],
            if (_step == 1) ...[
              TextField(
                controller: _name,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: strings.t('account.displayName'),
                ),
              ),
              const LanguagePicker(),
              const SizedBox(height: 8),
              Muted(strings.t('lang.hint')),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy ? null : _saveName,
                child: Text(strings.t('common.next')),
              ),
            ],
            if (_step == 2)
              if (state.profiles.isEmpty)
                ProfileForm(
                  onSaved: (saved) async {
                    state.select(saved.id);
                    await state.reloadProfiles();
                    if (mounted) setState(() => _step = 3);
                  },
                )
              else
                FilledButton(
                  onPressed: () => setState(() => _step = 3),
                  child: Text(strings.t('common.next')),
                ),
            if (_step == 3) ...[
              _check('account.memoryConsent', _memory, (v) => _memory = v),
              _check(
                'account.notificationConsent',
                _notifications,
                (v) => _notifications = v,
              ),
              _check(
                'account.analyticsConsent',
                _analytics,
                (v) => _analytics = v,
              ),
              FilledButton(
                onPressed: _busy ? null : _finish,
                child: Text(strings.t('common.finish')),
              ),
            ],
            if (_error case final error?) ErrorNotice(error: error),
          ],
        ),
        if (_step > 0)
          TextButton(
            onPressed: () => setState(() => _step--),
            child: Text(strings.t('common.back')),
          ),
      ],
    );
  }
}
