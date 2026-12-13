import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/brand.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'shell.dart';

/// The features on the home screen, each with its own tint.
const _tiles = [
  ('kundli', Icons.auto_awesome_outlined, Color(0xFFB9A6F5)),
  ('compatibility', Icons.favorite_border, Color(0xFFF59AA8)),
  ('chat', Icons.chat_bubble_outline, Color(0xFF6FE0C0)),
  ('reports', Icons.description_outlined, Color(0xFFF5A86B)),
  ('panchang', Icons.calendar_today_outlined, Color(0xFF8FC2F7)),
  ('remedies', Icons.spa_outlined, Color(0xFF9AE08A)),
  ('muhurta', Icons.schedule, Color(0xFFF2CC7A)),
  ('numerology', Icons.tag, Color(0xFFD7A6E8)),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final state = context.app;
    final name = state.user?.displayName;
    final profile = state.profile;
    final tiles = _Tiles();
    final banner = _Banner();
    return AppPage(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.t('app.name'),
                    style: Brand.serif.copyWith(fontSize: 34),
                  ),
                  Text(
                    strings.t('home.slogan').toUpperCase(),
                    style: TextStyle(
                      color: Brand.muted,
                      fontSize: 10,
                      letterSpacing: tracking(
                        strings.locale.materialLocale.languageCode,
                        2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: Text(
                      name == null
                          ? strings.t('home.namasteNoName')
                          : strings.t('home.namaste', {'name': name}),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Muted(strings.t('home.subtitle')),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              children: [
                IconButton(
                  onPressed: () => openDestination(context, 'notifications'),
                  tooltip: strings.t('nav.notifications'),
                  icon: const Icon(
                    Icons.notifications_none,
                    color: Brand.goldLight,
                  ),
                ),
                const ZodiacWheel(size: 112),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        const ProfilePicker(),
        if (profile == null) ...[
          tiles,
          banner,
        ] else
          _Today(
            key: ValueKey(profile.id),
            profile: profile,
            middle: [tiles, banner],
          ),
      ],
    );
  }
}

class _Tiles extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, box) {
          // Two to a row on a phone, more when there is room for them.
          final columns = (box.maxWidth / 170).floor().clamp(2, 4);
          final width = (box.maxWidth - (columns - 1) * 10) / columns;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (name, icon, tint) in _tiles)
                SizedBox(
                  width: width,
                  child: _Tile(
                    icon: icon,
                    tint: tint,
                    title: strings.t('home.$name'),
                    note: strings.t('home.${name}Note'),
                    onTap: () => openDestination(context, name),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.note,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Color.alphaBlend(tint.withValues(alpha: 0.11), Brand.navy),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: tint.withValues(alpha: 0.25)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: tint.withValues(alpha: 0.6)),
              ),
              child: Icon(icon, color: tint),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              note,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Banner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Section(
      title: strings.t('home.bannerTitle'),
      children: [
        Muted(strings.t('home.bannerBody')),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: () => openDestination(context, 'life'),
            child: Text(strings.t('home.bannerAction')),
          ),
        ),
      ],
    );
  }
}

/// Today's facts from the Panchang and transit endpoints; nothing is interpreted here.
class _Today extends StatelessWidget {
  const _Today({super.key, required this.profile, required this.middle});

  final BirthProfile profile;

  /// Shown between the Moon and the rest, so the features stay near the top.
  final List<Widget> middle;

  @override
  Widget build(BuildContext context) {
    final api = context.app.api;
    final today = isoDate(DateTime.now());
    return Load<(Panchang, Transit?)>(
      request: 'today:${profile.id}:${profile.version}:$today',
      fetch: () async {
        final panchang = Panchang.fromJson(
          await api.post('panchang', {
                'date': today,
                'latitude': profile.latitude,
                'longitude': profile.longitude,
                'timezone': profile.timezone,
              })
              as Json,
        );
        final transit = profile.birthTime == null
            ? null
            : Transit.fromJson(
                await api.post(
                      'birth-profiles/${profile.id}/transits',
                      <String, Object>{},
                    )
                    as Json,
              );
        return (panchang, transit);
      },
      placeholder: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: middle,
      ),
      builder: (context, data) => _summary(context, data.$1, data.$2),
    );
  }

  Widget _summary(BuildContext context, Panchang day, Transit? transit) {
    final strings = context.strings;
    final moon = transit?.states.where((s) => s.body == 'moon').firstOrNull;
    const slowBodies = {'jupiter', 'saturn', 'rahu', 'ketu'};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Section(
          title: strings.t('dash.moon'),
          children: [
            if (moon != null)
              Text(strings.t('dash.moonIn', {'sign': strings.term(moon.sign)})),
            if (moon?.houseFromMoon case final house?)
              Muted(strings.t('dash.fromNatal', {'house': house})),
            Facts([
              (
                strings.t('panchang.nakshatra'),
                strings.term(Panchang.atSunrise(day.nakshatras)),
              ),
              (
                strings.t('panchang.tithi'),
                strings.term(Panchang.atSunrise(day.tithis)),
              ),
            ]),
          ],
        ),
        ...middle,
        Section(
          title: strings.t('dash.transit'),
          trailing: TextButton(
            onPressed: () => openDestination(context, 'transits'),
            child: Text(strings.t('common.open')),
          ),
          children: [
            if (transit == null)
              Muted(strings.t('error.birthTimeRequired'))
            else ...[
              Facts([
                for (final s in transit.states.where(
                  (s) => slowBodies.contains(s.body),
                ))
                  (
                    strings.term(s.body),
                    '${strings.term(s.sign)}'
                        '${s.houseFromMoon == null ? '' : ' · ${s.houseFromMoon}'}',
                  ),
              ]),
              Muted(strings.t('transit.raw')),
            ],
          ],
        ),
        Section(
          title: strings.t('dash.panchang'),
          trailing: TextButton(
            onPressed: () => openDestination(context, 'panchang'),
            child: Text(strings.t('common.open')),
          ),
          children: [
            Muted(strings.t('dash.placeNote', {'place': profile.place})),
            Facts([
              (strings.t('panchang.vara'), strings.term(day.weekday)),
              (
                strings.t('panchang.yoga'),
                strings.term(Panchang.atSunrise(day.yogas)),
              ),
              (strings.t('dash.sunrise'), strings.time(day.sunrise)),
              (strings.t('dash.sunset'), strings.time(day.sunset)),
            ]),
          ],
        ),
      ],
    );
  }
}
