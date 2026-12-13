import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/kundli_chart.dart';
import '../ui/widgets.dart';

class KundliScreen extends StatelessWidget {
  const KundliScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.app.api;
    return AppPage(
      children: [
        ProfileGate(
          builder: (context, profile) => Load<Kundli>(
            request: 'kundli:${profile.id}:${profile.version}',
            fetch: () async => Kundli.fromJson(
              await api.get('birth-profiles/${profile.id}/kundli') as Json,
            ),
            builder: (context, kundli) => _KundliView(profile, kundli),
          ),
        ),
      ],
    );
  }
}

class _KundliView extends StatefulWidget {
  const _KundliView(this.profile, this.kundli);

  final BirthProfile profile;
  final Kundli kundli;

  @override
  State<_KundliView> createState() => _KundliViewState();
}

class _KundliViewState extends State<_KundliView> {
  int _chart = 1; // 0 is the Chandra chart

  String _name(Strings strings, int varga, String label) => switch (varga) {
    0 => strings.t('kundli.chandra'),
    1 => strings.term('d1'),
    9 => strings.term('d9'),
    _ => label,
  };

  String _status(Strings strings, KundliPlanet planet) {
    final parts = [
      if (planet.dignity != null && planet.dignity != 'neutral')
        strings.t('dignity.${planet.dignity}'),
      if (planet.retrograde) strings.t('kundli.retrograde'),
      if (planet.combust == true) strings.t('kundli.combust'),
    ];
    return parts.isEmpty ? '—' : parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final k = widget.kundli;
    final p = widget.profile;
    final chart = _chart == 0
        ? k.chandra
        : k.charts.firstWhere((c) => c.varga == _chart);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p.timePrecision == 'approximate')
          Notice(strings.t('kundli.nearBoundary'), tone: Tone.warn),
        Section(
          title: strings.t('kundli.chart'),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _chart,
              isExpanded: true,
              decoration: InputDecoration(labelText: strings.t('kundli.chart')),
              items: [
                for (final c in k.charts)
                  DropdownMenuItem(
                    value: c.varga,
                    child: Text(_name(strings, c.varga, c.label)),
                  ),
                DropdownMenuItem(
                  value: 0,
                  child: Text(strings.t('kundli.chandra')),
                ),
              ],
              onChanged: (v) => setState(() => _chart = v!),
            ),
            const SizedBox(height: 12),
            KundliChart(
              chart: chart,
              label: _name(strings, _chart, chart.label),
            ),
          ],
        ),
        Section(
          title: strings.t('kundli.planets'),
          children: [
            Text(
              '${strings.t('kundli.lagna')}: ${strings.term(k.lagnaRashi)} '
              '${formatDegree(k.lagnaDegree)}',
            ),
            for (final planet in k.planets)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  '${strings.term(planet.body)} · ${strings.term(planet.rashi)}',
                ),
                subtitle: Text(
                  '${formatDegree(planet.degree)} · ${strings.t('kundli.house')} ${planet.house}',
                ),
                children: [
                  Facts([
                    (
                      strings.t('kundli.nakshatra'),
                      strings.term(planet.nakshatra),
                    ),
                    (strings.t('kundli.pada'), '${planet.pada}'),
                    (strings.t('kundli.status'), _status(strings, planet)),
                  ]),
                  if (planet.nearBoundary)
                    Muted(strings.t('kundli.nearBoundary')),
                ],
              ),
          ],
        ),
        Section(
          title: strings.t('kundli.houses'),
          children: [
            Facts([
              for (final h in k.houses)
                (
                  '${strings.t('kundli.house')} ${h.house}',
                  '${strings.term(h.rashi)} · ${strings.term(h.lord)}',
                ),
            ]),
          ],
        ),
        Section(
          title: strings.t('kundli.birth'),
          children: [
            Facts([
              (strings.t('profile.date'), strings.date(p.birthDate)),
              (
                strings.t('profile.time'),
                p.shortTime ?? strings.t('profile.unknown'),
              ),
              (strings.t('location.timezone'), p.timezone),
              (strings.t('profile.place'), p.place),
            ]),
          ],
        ),
        Section(
          title: strings.t('kundli.method'),
          children: [
            Facts([
              (strings.t('kundli.ayanamsa'), strings.term(k.ayanamsa)),
              (strings.t('kundli.nodes'), strings.term(k.nodes)),
              (strings.t('kundli.houseSystem'), strings.term(k.houseSystem)),
              (
                strings.t('kundli.precision'),
                strings.t('profile.${k.timePrecision}'),
              ),
              (
                strings.t('kundli.ephemeris'),
                k.ephemeris == 'moshier'
                    ? strings.t('kundli.moshier')
                    : k.ephemeris,
              ),
              ('Engine', '${k.engineVersion} / ${k.standardsVersion}'),
            ]),
          ],
        ),
      ],
    );
  }
}
