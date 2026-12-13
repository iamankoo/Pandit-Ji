import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/places.dart';
import '../ui/widgets.dart';
import 'reports.dart';

Route<void> domainRoute(String domain) =>
    MaterialPageRoute<void>(builder: (context) => DomainScreen(domain));

class LifeScreen extends StatelessWidget {
  const LifeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return AppPage(
      note: strings.t('life.body'),
      children: [
        for (final domain in domains)
          Card(
            child: ListTile(
              title: Text(strings.t('domain.$domain')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(domainRoute(domain)),
            ),
          ),
      ],
    );
  }
}

class DomainScreen extends StatefulWidget {
  const DomainScreen(this.domain, {super.key});

  final String domain;

  @override
  State<DomainScreen> createState() => _DomainScreenState();
}

class _DomainScreenState extends State<DomainScreen> {
  String? _created;
  bool _adult = false;
  bool _busy = false;
  Object? _error;

  Future<void> _generate(BirthProfile profile) async {
    final api = context.app.api;
    final language = context.strings.locale.name.toUpperCase();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final report = Report.fromJson(
        await api.post('reports', {
              'profile_id': profile.id,
              'domains': [widget.domain],
              'language': language,
              'subject_adult_confirmed': _adult ? true : null,
            })
            as Json,
      );
      if (mounted) setState(() => _created = report.id);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final api = context.app.api;
    final needsAdult = adultDomains.contains(widget.domain);
    return AppPage(
      title: strings.t('domain.${widget.domain}'),
      note: strings.t('life.body'),
      children: [
        ProfileGate(
          builder: (context, profile) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (needsAdult)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(strings.t('chat.adult')),
                  value: _adult,
                  onChanged: (v) => setState(() => _adult = v!),
                ),
              FilledButton(
                onPressed: _busy || (needsAdult && !_adult)
                    ? null
                    : () => _generate(profile),
                child: Text(strings.t('life.generate')),
              ),
              const SizedBox(height: 12),
              if (_error case final error?) ErrorNotice(error: error),
              if (_created case final id?)
                ReportView(key: ValueKey(id), id: id, domain: widget.domain)
              else
                Load<List<Report>>(
                  request: 'domain:${profile.id}:${widget.domain}',
                  fetch: () async {
                    final list = await api.get('reports') as Json;
                    return [
                          for (final r in list['items'] as List)
                            Report.fromJson(r as Json),
                        ]
                        .where(
                          (r) =>
                              r.profileId == profile.id &&
                              r.domains.contains(widget.domain),
                        )
                        .toList();
                  },
                  builder: (context, reports) => reports.isEmpty
                      ? Muted(strings.t('life.none'))
                      : ReportView(id: reports.first.id, domain: widget.domain),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
