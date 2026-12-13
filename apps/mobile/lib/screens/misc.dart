import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/widgets.dart';
import 'profiles.dart';
import 'reports.dart';

const privacyPoints = ['privacy.p1', 'privacy.p2', 'privacy.p3', 'privacy.p4'];
const termsPoints = ['terms.p1', 'terms.p2', 'terms.p3'];

class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return AppPage(
      title: strings.t('legal.terms'),
      children: [
        for (final (title, points) in [
          ('legal.privacy', privacyPoints),
          ('legal.terms', termsPoints),
        ])
          Section(
            title: strings.t(title),
            children: [
              for (final key in points)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('• ${strings.t(key)}'),
                ),
            ],
          ),
        Notice(strings.t('legal.draft'), tone: Tone.warn),
      ],
    );
  }
}

/// The backend returns no remedies (none is source-verified), so none is shown.
class RemediesScreen extends StatelessWidget {
  const RemediesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return AppPage(
      children: [
        Empty(
          '${strings.t('common.notAvailable')}\n\n${strings.t('remedies.body')}',
        ),
        Notice(strings.t('remedies.policy')),
      ],
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final api = context.app.api;
    return AppPage(
      children: [
        Notice(strings.t('notif.body')),
        Load<List<Json>>(
          request: 'notifications',
          fetch: () async =>
              ((await api.get('notifications') as Json)['items'] as List)
                  .cast<Json>(),
          builder: (context, items) => items.isEmpty
              ? Empty(strings.t('notif.none'))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final n in items)
                      Section(
                        title: n['topic'] as String,
                        children: [
                          Text(n['message'] as String),
                          Muted(
                            strings.dateTime(n['scheduled_for'] as String?),
                          ),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class MemoryScreen extends StatefulWidget {
  const MemoryScreen({super.key});

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  final _form = GlobalKey<FormState>();
  final _key = TextEditingController();
  final _note = TextEditingController();
  int _version = 0;
  Object? _error;

  @override
  void dispose() {
    _key.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _run(Future<dynamic> Function() action) async {
    setState(() => _error = null);
    try {
      await action();
      if (mounted) setState(() => _version++);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final api = context.app.api;
    _run(() async {
      await api.put('memory/${Uri.encodeComponent(_key.text)}', {
        'value': {'text': _note.text},
        'kind': 'note',
      });
      _key.clear();
      _note.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final state = context.app;
    final api = state.api;
    if (!(state.user?.memoryConsent ?? false)) {
      return AppPage(
        note: strings.t('memory.body'),
        children: [Notice(strings.t('memory.off'))],
      );
    }
    return AppPage(
      note: strings.t('memory.body'),
      children: [
        Section(
          title: strings.t('common.add'),
          children: [
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _key,
                    maxLength: 80,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: strings.t('memory.key'),
                      helperText: strings.t('memory.keyHint'),
                    ),
                    validator: (v) =>
                        RegExp(r'^[A-Za-z0-9_.\-]+$').hasMatch(v ?? '')
                        ? null
                        : strings.t('error.validation'),
                  ),
                  TextFormField(
                    controller: _note,
                    maxLength: 500,
                    decoration: InputDecoration(
                      labelText: strings.t('memory.value'),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? strings.t('error.validation')
                        : null,
                  ),
                  FilledButton(
                    onPressed: _save,
                    child: Text(strings.t('common.save')),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_error case final error?) ErrorNotice(error: error),
        Load<List<Json>>(
          request: 'memory:$_version',
          fetch: () async =>
              ((await api.get('memory') as Json)['items'] as List).cast<Json>(),
          builder: (context, items) => items.isEmpty
              ? Empty(strings.t('memory.none'))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in items)
                      Section(
                        title: item['key'] as String,
                        children: [
                          Text(
                            '${(item['value'] as Json)['text'] ?? item['value']}',
                          ),
                          TextButton(
                            onPressed: () => _run(
                              () => api.delete(
                                'memory/${Uri.encodeComponent(item['key'] as String)}',
                              ),
                            ),
                            child: Text(strings.t('common.delete')),
                          ),
                        ],
                      ),
                    TextButton(
                      onPressed: () async {
                        if (await confirmDelete(
                          context,
                          strings.t('memory.clear'),
                        )) {
                          await _run(() => api.delete('memory'));
                        }
                      },
                      child: Text(strings.t('memory.clear')),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _name = TextEditingController();
  final _confirm = TextEditingController();
  bool _filled = false;
  bool _saved = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _error = null;
      _saved = false;
    });
    try {
      await action();
      if (mounted) setState(() => _saved = true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final state = context.app;
    final user = state.user;
    if (user == null) return const SizedBox.shrink();
    if (!_filled) {
      _filled = true;
      _name.text = user.displayName ?? '';
    }
    Widget consent(String label, String field, bool value) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(strings.t(label)),
      value: value,
      onChanged: (v) => _run(() async {
        await state.api.put('users/me/privacy', {field: v});
        await state.reloadUser();
      }),
    );
    return AppPage(
      children: [
        if (_error case final error?) ErrorNotice(error: error),
        if (_saved) Notice(strings.t('common.saved')),
        Section(
          children: [
            TextField(
              controller: _name,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: strings.t('account.displayName'),
              ),
            ),
            FilledButton(
              onPressed: () => _run(() async {
                final name = _name.text.trim();
                await state.api.patch('users/me', {
                  'display_name': name.isEmpty ? null : name,
                });
                await state.reloadUser();
              }),
              child: Text(strings.t('common.save')),
            ),
            const SizedBox(height: 16),
            const LanguagePicker(),
            const SizedBox(height: 4),
            Muted(strings.t('lang.hint')),
          ],
        ),
        Section(
          title: strings.t('account.consents'),
          children: [
            consent(
              'account.memoryConsent',
              'memory_consent',
              user.memoryConsent,
            ),
            Muted(strings.t('account.memoryOffWarning')),
            consent(
              'account.notificationConsent',
              'notification_consent',
              user.notificationConsent,
            ),
            consent(
              'account.analyticsConsent',
              'analytics_consent',
              user.analyticsConsent,
            ),
          ],
        ),
        Section(
          title: strings.t('account.data'),
          children: [
            OutlinedButton(
              onPressed: () => _run(
                () async => shareJson(
                  'pandit-ji-my-data.json',
                  await state.api.get('users/me/export') as Object,
                ),
              ),
              child: Text(strings.t('account.export')),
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
        Section(
          title: strings.t('account.delete'),
          children: [
            Text(strings.t('account.deleteBody')),
            const SizedBox(height: 8),
            TextField(
              controller: _confirm,
              autocorrect: false,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: strings.t('account.deleteConfirm'),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _confirm.text != 'DELETE'
                  ? null
                  : () => _run(() async {
                      final navigator = Navigator.of(context);
                      await state.api.delete('users/me');
                      navigator.popUntil((route) => route.isFirst);
                      await state.signOut();
                    }),
              child: Text(strings.t('account.delete')),
            ),
          ],
        ),
      ],
    );
  }
}
