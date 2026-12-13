import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/widgets.dart';

class TransitsScreen extends StatefulWidget {
  const TransitsScreen({super.key});

  @override
  State<TransitsScreen> createState() => _TransitsScreenState();
}

class _TransitsScreenState extends State<TransitsScreen> {
  DateTime? _date;

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final api = context.app.api;
    final date = _date == null ? null : isoDate(_date!);
    return AppPage(
      children: [
        Notice(strings.t('transit.raw')),
        OutlinedButton.icon(
          onPressed: _pick,
          icon: const Icon(Icons.event),
          label: Text(
            '${strings.t('common.date')}: '
            '${date == null ? strings.t('timeline.now') : strings.date(date)}',
          ),
        ),
        const SizedBox(height: 12),
        ProfileGate(
          builder: (context, profile) => Load<Transit>(
            request: 'transit:${profile.id}:${profile.version}:$date',
            fetch: () async => Transit.fromJson(
              await api.post('birth-profiles/${profile.id}/transits', {
                    'include_sade_sati': true,
                    if (date != null) 'at_utc': '${date}T06:30:00Z',
                  })
                  as Json,
            ),
            builder: _view,
          ),
        ),
      ],
    );
  }

  Widget _view(BuildContext context, Transit transit) {
    final strings = context.strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(
          title: '${strings.t('transit.at')} ${strings.dateTime(transit.at)}',
          children: [
            Facts([
              for (final s in transit.states)
                (
                  strings.term(s.body),
                  [
                    '${strings.term(s.sign)} ${formatDegree(s.degree)}',
                    '${strings.term(s.nakshatra)} · ${strings.t('kundli.pada')} ${s.pada}',
                    if (s.houseFromMoon != null)
                      '${strings.t('transit.fromMoon')}: ${s.houseFromMoon}',
                    if (s.retrograde) strings.t('kundli.retrograde'),
                  ].join('\n'),
                ),
            ]),
          ],
        ),
        if (transit.sadeSatiInBand case final inBand?)
          Section(
            title: strings.t('transit.sadeSati'),
            children: [
              Text(
                inBand
                    ? strings.t('transit.sadeSatiIn', {
                        'phase': transit.sadeSatiPhase ?? '—',
                      })
                    : strings.t('transit.sadeSatiOut'),
              ),
            ],
          ),
        Section(
          title: strings.t('transit.contacts'),
          children: [
            for (final c in transit.contacts)
              Text(
                '${strings.term(c.transit)} · '
                '${strings.t(c.kind == 'conjunction' ? 'transit.conjunction' : 'transit.aspect')}'
                ' · ${strings.term(c.natal)} (${strings.term(c.sign)})',
              ),
          ],
        ),
      ],
    );
  }
}
