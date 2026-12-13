import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/widgets.dart';
import 'shell.dart';

const _systems = {
  'ASHTAKOOT_MUHURTA_CHINTAMANI_VIVAHA_21_37_V1': 'compat.ashtakoot',
  'TEN_PORUTHAM_KALAPRAKASIKA_IYER_1917_XIII_V1': 'compat.porutham',
};

class CompatibilityScreen extends StatefulWidget {
  const CompatibilityScreen({super.key});

  @override
  State<CompatibilityScreen> createState() => _CompatibilityScreenState();
}

class _CompatibilityScreenState extends State<CompatibilityScreen> {
  String? _a;
  String? _b;
  String _system = _systems.keys.first;
  bool _consent = false;
  bool _busy = false;
  Object? _error;
  Compatibility? _result;

  Future<void> _compare(String a, String b) async {
    final api = context.app.api;
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final result = Compatibility.fromJson(
        await api.post('compatibility', {
              'profile_a_id': a,
              'profile_b_id': b,
              'profile': _system,
              'participant_consent_attested': true,
            })
            as Json,
      );
      if (mounted) setState(() => _result = result);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _select(
    String label,
    String value,
    Map<String, String> options,
    ValueChanged<String> set,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final o in options.entries)
          DropdownMenuItem(value: o.key, child: Text(o.value)),
      ],
      onChanged: (v) => setState(() {
        set(v!);
        _result = null;
      }),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final usable = context.app.profiles
        .where((p) => p.birthTime != null)
        .toList();
    if (usable.length < 2) {
      return AppPage(
        children: [
          Empty(
            strings.t('compat.needTwo'),
            action: FilledButton(
              onPressed: () => openDestination(context, 'profiles'),
              child: Text(strings.t('profile.add')),
            ),
          ),
        ],
      );
    }
    final a = _a ?? usable[0].id;
    final b = _b ?? usable[1].id;
    final names = {for (final p in usable) p.id: p.label};
    return AppPage(
      children: [
        Section(
          children: [
            _select(strings.t('compat.first'), a, names, (v) => _a = v),
            _select(strings.t('compat.second'), b, names, (v) => _b = v),
            _select(strings.t('compat.system'), _system, {
              for (final s in _systems.entries) s.key: strings.t(s.value),
            }, (v) => _system = v),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(strings.t('compat.consent')),
              value: _consent,
              onChanged: (v) => setState(() => _consent = v!),
            ),
            if (_error case final error?) ErrorNotice(error: error),
            FilledButton(
              onPressed: _busy || !_consent || a == b
                  ? null
                  : () => _compare(a, b),
              child: Text(strings.t('compat.compare')),
            ),
          ],
        ),
        if (_result case final result?) CompatibilityResult(result),
      ],
    );
  }
}

class CompatibilityResult extends StatelessWidget {
  const CompatibilityResult(this.result, {super.key});

  final Compatibility result;

  static String _plain(String? code) => code?.replaceAll('_', ' ') ?? '';

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    String state(String value) => switch (value) {
      'present' => strings.t('compat.present'),
      'absent' => strings.t('compat.absent'),
      _ => _plain(value),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Notice(strings.t('compat.noVerdict')),
        if (result.reason != null)
          Notice(_plain(result.reason), tone: Tone.warn),
        if (result.hasTotal)
          Section(
            title: strings.t('compat.total'),
            children: [
              Text(
                result.total == null
                    ? strings.t('compat.totalUnavailable', {
                        'factors': result.missing.join(', '),
                      })
                    : '${result.total} / ${result.maxTotal}',
              ),
            ],
          ),
        Section(
          title: strings.t('compat.factors'),
          children: [
            for (final f in result.factors)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(f.name),
                subtitle: Text(
                  f.status != 'evaluated'
                      ? strings.t('muhurta.notEvaluated')
                      : f.points != null
                      ? '${f.points}${f.maxPoints == null ? '' : ' / ${f.maxPoints}'}'
                      : _plain(f.classification),
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (f.reason != null) Muted(_plain(f.reason)),
                  Muted(f.note),
                ],
              ),
          ],
        ),
        if (result.doshas.isNotEmpty)
          Section(
            title: strings.t('compat.doshas'),
            children: [
              Facts([for (final d in result.doshas) (d.name, state(d.state))]),
            ],
          ),
      ],
    );
  }
}
