import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/places.dart';
import '../ui/widgets.dart';
import 'chat.dart';
import 'life.dart';
import 'shell.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _question = TextEditingController();

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  void _ask() {
    final question = _question.text.trim();
    if (question.isEmpty) return;
    _question.clear();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(context.strings.t('chat.title'))),
          body: ChatScreen(question: question),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final state = context.app;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'dash.morning'
        : hour < 17
        ? 'dash.afternoon'
        : 'dash.evening';
    final name = state.user?.displayName;
    final profile = state.profile;
    return AppPage(
      children: [
        Semantics(
          header: true,
          child: Text(
            '${strings.t(greeting)}${name == null ? '' : ', $name'}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 12),
        Section(
          title: strings.t('chat.title'),
          children: [
            TextField(
              controller: _question,
              maxLength: 2000,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _ask(),
              decoration: InputDecoration(
                labelText: strings.t('chat.message'),
                hintText: strings.t('dash.askPlaceholder'),
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _ask, child: Text(strings.t('dash.ask'))),
          ],
        ),
        const ProfilePicker(),
        if (profile != null)
          _Today(key: ValueKey(profile.id), profile: profile),
        Section(
          title: strings.t('life.title'),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final domain in domains)
                  OutlinedButton(
                    onPressed: () =>
                        Navigator.of(context).push(domainRoute(domain)),
                    child: Text(strings.t('domain.$domain')),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// Today's facts from the Panchang and transit endpoints; nothing is interpreted here.
class _Today extends StatelessWidget {
  const _Today({super.key, required this.profile});

  final BirthProfile profile;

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
