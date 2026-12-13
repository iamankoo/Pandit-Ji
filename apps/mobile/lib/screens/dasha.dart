import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/widgets.dart';

/// Periods nested by parent; children are built only when opened (there are hundreds).
class DashaTree extends StatelessWidget {
  const DashaTree({
    super.key,
    required this.periods,
    required this.currentIds,
    this.parent,
  });

  final List<DashaPeriod> periods;
  final Set<String> currentIds;
  final String? parent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in periods.where((p) => p.parentId == parent))
          _tile(context, p),
      ],
    );
  }

  Widget _tile(BuildContext context, DashaPeriod p) {
    final strings = context.strings;
    final current = currentIds.contains(p.id);
    final title = Text(
      '${strings.term(p.lord)} · ${strings.t('dasha.${p.level}')}'
      '${current ? ' · ${strings.t('timeline.now')}' : ''}',
      style: TextStyle(fontWeight: current ? FontWeight.w700 : FontWeight.w400),
    );
    final subtitle = Text(
      '${strings.date(p.start)} – ${strings.date(p.end)}'
      '${p.truncatedAtBirth ? ' · ${strings.t('dasha.atBirth')}' : ''}',
    );
    if (!periods.any((child) => child.parentId == p.id)) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: title,
        subtitle: subtitle,
      );
    }
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(left: 16),
      title: title,
      subtitle: subtitle,
      children: [
        DashaTree(periods: periods, currentIds: currentIds, parent: p.id),
      ],
    );
  }
}

/// The next three years of changes, from the start of today.
String transitionsQuery(DateTime now) {
  final start = DateTime.utc(now.year, now.month, now.day);
  final end = DateTime.utc(now.year + 3, now.month, now.day);
  return 'start_utc=${start.toIso8601String()}&end_utc=${end.toIso8601String()}&depth=2';
}

class DashaScreen extends StatelessWidget {
  const DashaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.app.api;
    return AppPage(
      children: [
        ProfileGate(
          builder: (context, profile) => Load<(Dasha, List<DashaPeriod>)>(
            request: 'dasha:${profile.id}:${profile.version}',
            fetch: () async {
              final base = 'birth-profiles/${profile.id}/dasha';
              final dasha = Dasha.fromJson(
                await api.get('$base?depth=3') as Json,
              );
              final changes =
                  await api.get(
                        '$base/transitions?${transitionsQuery(DateTime.now())}',
                      )
                      as Json;
              return (
                dasha,
                [
                  for (final p in changes['transitions'] as List? ?? const [])
                    DashaPeriod.fromJson(p as Json),
                ],
              );
            },
            builder: (context, data) => _view(context, data.$1, data.$2),
          ),
        ),
      ],
    );
  }

  Widget _view(BuildContext context, Dasha dasha, List<DashaPeriod> changes) {
    final strings = context.strings;
    if (!dasha.evaluable) {
      return Notice(strings.t('error.birthTimeRequired'), tone: Tone.warn);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(
          title: strings.t('dasha.current'),
          children: [
            Facts([
              for (final level in const [
                'mahadasha',
                'antardasha',
                'pratyantar',
              ])
                if (dasha.current[level] case final p?)
                  (
                    strings.t('dasha.$level'),
                    '${strings.term(p.lord)}\n${strings.date(p.start)} – ${strings.date(p.end)}',
                  ),
            ]),
            Muted(strings.t('dasha.fact')),
          ],
        ),
        Section(
          title: strings.t('dasha.upcoming'),
          children: [
            Facts([
              for (final p in changes)
                (
                  strings.date(p.start),
                  '${strings.t('dasha.${p.level}')}: ${strings.term(p.lord)}',
                ),
            ]),
          ],
        ),
        Section(
          title: strings.t('dasha.all'),
          children: [
            DashaTree(
              periods: dasha.periods,
              currentIds: {for (final p in dasha.current.values) p.id},
            ),
          ],
        ),
      ],
    );
  }
}

class TimelineScreen extends StatelessWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final api = context.app.api;
    return AppPage(
      note: strings.t('timeline.body'),
      children: [
        ProfileGate(
          builder: (context, profile) => Load<Dasha>(
            request: 'timeline:${profile.id}:${profile.version}',
            fetch: () async => Dasha.fromJson(
              await api.get('birth-profiles/${profile.id}/dasha?depth=2')
                  as Json,
            ),
            builder: (context, dasha) => dasha.evaluable
                ? Section(
                    children: [
                      DashaTree(
                        periods: dasha.periods,
                        currentIds: {
                          for (final p in dasha.current.values) p.id,
                        },
                      ),
                      Muted(strings.t('dasha.fact')),
                    ],
                  )
                : Notice(strings.t('error.birthTimeRequired'), tone: Tone.warn),
          ),
        ),
      ],
    );
  }
}
