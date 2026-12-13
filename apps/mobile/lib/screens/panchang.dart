import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/places.dart';
import '../ui/location_fields.dart';
import '../ui/widgets.dart';

/// A place starting at the selected profile's birthplace, or Delhi.
PlaceController initialPlace(BirthProfile? profile) => profile == null
    ? (PlaceController()..choose(places.firstWhere((p) => p.name == 'Delhi')))
    : PlaceController(
        latitude: profile.latitude,
        longitude: profile.longitude,
        timezone: profile.timezone,
        name: profile.placeLabel,
      );

class PanchangScreen extends StatefulWidget {
  const PanchangScreen({super.key});

  @override
  State<PanchangScreen> createState() => _PanchangScreenState();
}

class _PanchangScreenState extends State<PanchangScreen> {
  final _form = GlobalKey<FormState>();
  PlaceController? _place;
  DateTime _date = DateTime.now();
  Map<String, Object>? _query;

  Map<String, Object> _current() => {
    'date': isoDate(_date),
    'latitude': double.parse(_place!.latitude.text.trim()),
    'longitude': double.parse(_place!.longitude.text.trim()),
    'timezone': _place!.timezone.text.trim(),
  };

  @override
  void dispose() {
    _place?.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1800),
      lastDate: DateTime(2400),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final api = context.app.api;
    _place ??= initialPlace(context.app.profile);
    final query = _query ??= _current();
    return AppPage(
      children: [
        Section(
          children: [
            OutlinedButton.icon(
              onPressed: _pick,
              icon: const Icon(Icons.event),
              label: Text(
                '${strings.t('common.date')}: ${strings.date(isoDate(_date))}',
              ),
            ),
            const SizedBox(height: 8),
            Form(
              key: _form,
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                maintainState: true,
                title: Text(strings.t('location.place')),
                children: [const SizedBox(height: 8), LocationFields(_place!)],
              ),
            ),
            FilledButton(
              onPressed: () {
                if (_form.currentState!.validate()) {
                  setState(() => _query = _current());
                }
              },
              child: Text(strings.t('common.show')),
            ),
          ],
        ),
        Load<Panchang>(
          request: 'panchang:$query',
          fetch: () async =>
              Panchang.fromJson(await api.post('panchang', query) as Json),
          builder: (context, day) => PanchangDay(day),
        ),
      ],
    );
  }
}

class PanchangDay extends StatelessWidget {
  const PanchangDay(this.day, {super.key});

  final Panchang day;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final elements = {
      'panchang.tithi': day.tithis,
      'panchang.nakshatra': day.nakshatras,
      'panchang.yoga': day.yogas,
      'panchang.karana': day.karanas,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (day.status != 'success')
          Notice(
            day.reason?.replaceAll('_', ' ') ?? day.status,
            tone: Tone.warn,
          ),
        Section(
          title: strings.date(day.date),
          children: [
            Facts([
              (strings.t('panchang.vara'), strings.term(day.weekday)),
              (
                strings.t('panchang.paksha'),
                day.paksha == null ? '—' : strings.t('panchang.${day.paksha}'),
              ),
              (
                strings.t('panchang.amanta'),
                strings.term(day.amantaMonth, 'month'),
              ),
              (
                strings.t('panchang.purnimanta'),
                strings.term(day.purnimantaMonth, 'month'),
              ),
              (strings.t('dash.sunrise'), strings.time(day.sunrise)),
              (strings.t('dash.sunset'), strings.time(day.sunset)),
              (strings.t('panchang.moonrise'), strings.time(day.moonrise)),
              (strings.t('panchang.moonset'), strings.time(day.moonset)),
            ]),
          ],
        ),
        for (final entry in elements.entries)
          Section(
            title: strings.t(entry.key),
            children: [
              Facts([
                for (final e in entry.value)
                  (
                    strings.term(e.name),
                    '${strings.localDateTime(e.start)}\n– ${strings.localDateTime(e.end)}',
                  ),
              ]),
            ],
          ),
        if (day.dayParts.isNotEmpty)
          Section(
            title: strings.t('panchang.dayParts'),
            children: [
              Facts([
                for (final p in day.dayParts)
                  (
                    '${strings.t('panchang.${p.kind}')} (${strings.t('panchang.${p.period}')})',
                    '${strings.time(p.start)} – ${strings.time(p.end)}',
                  ),
              ]),
            ],
          ),
        if (day.notIncluded.isNotEmpty)
          Section(
            title: strings.t('panchang.notIncluded'),
            children: [for (final item in day.notIncluded) Muted(item)],
          ),
        for (final warning in day.warnings) Muted(warning),
      ],
    );
  }
}
