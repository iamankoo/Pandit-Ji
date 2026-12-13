import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/widgets.dart';

const _systems = {
  'chaldean': {'profile': 'NUMEROLOGY_CHALDEAN_CHEIRO_1926_V1'},
  'pythagorean': {
    'profile': 'NUMEROLOGY_PYTHAGOREAN_BALLIETT_1908_V1',
    'master_number_policy': 'retain_11_22',
  },
};

class NumerologyScreen extends StatefulWidget {
  const NumerologyScreen({super.key});

  @override
  State<NumerologyScreen> createState() => _NumerologyScreenState();
}

class _NumerologyScreenState extends State<NumerologyScreen> {
  final _name = TextEditingController();
  String _system = 'chaldean';
  bool _busy = false;
  Object? _error;
  Numerology? _result;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _calculate(BirthProfile profile) async {
    final api = context.app.api;
    final name = _name.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = Numerology.fromJson(
        await api.post('numerology', {
              ..._systems[_system]!,
              'date_of_birth': profile.birthDate,
              'latin_name': name.isEmpty ? null : name,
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

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return AppPage(
      children: [
        ProfileGate(
          needsTime: false,
          builder: (context, profile) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Section(
                children: [
                  TextField(
                    controller: _name,
                    maxLength: 200,
                    decoration: InputDecoration(
                      labelText: strings.t('num.name'),
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _system,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: strings.t('num.system'),
                    ),
                    items: [
                      for (final s in _systems.keys)
                        DropdownMenuItem(
                          value: s,
                          child: Text(strings.t('num.$s')),
                        ),
                    ],
                    onChanged: (v) => setState(() {
                      _system = v!;
                      _result = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  if (_error case final error?) ErrorNotice(error: error),
                  FilledButton(
                    onPressed: _busy ? null : () => _calculate(profile),
                    child: Text(strings.t('num.calculate')),
                  ),
                ],
              ),
              if (_result case final result?)
                Section(
                  children: [
                    Facts([
                      (strings.t('num.moolank'), result.moolank ?? '—'),
                      (strings.t('num.bhagyank'), result.bhagyank ?? '—'),
                      if (result.nameNumber case final number?)
                        (strings.t('num.nameNumber'), number),
                    ]),
                  ],
                ),
              Notice(strings.t('num.note')),
            ],
          ),
        ),
      ],
    );
  }
}
