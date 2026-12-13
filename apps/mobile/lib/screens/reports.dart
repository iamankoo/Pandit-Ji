import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/places.dart';
import '../ui/claims.dart';
import '../ui/widgets.dart';
import 'profiles.dart';

/// Hands a copy of the person's own data to an app they choose.
Future<void> shareJson(String filename, Object data) async {
  final bytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(data));
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'application/json')],
      fileNameOverrides: [filename],
    ),
  );
}

/// One report, checked again while the background job is still preparing it.
class ReportView extends StatefulWidget {
  const ReportView({super.key, required this.id, this.domain, this.onDeleted});

  final String id;
  final String? domain;
  final VoidCallback? onDeleted;

  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  static const _delay = Duration(seconds: 2);
  static const _maxPolls =
      90; // about three minutes; after that the person can refresh
  Report? _report;
  Object? _error;
  Timer? _timer;
  int _polls = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    _timer?.cancel();
    if (!mounted) return;
    final api = context.app.api;
    try {
      final report = Report.fromJson(
        await api.get('reports/${widget.id}') as Json,
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _error = null;
      });
      if (report.status == 'pending' && ++_polls < _maxPolls) {
        _timer = Timer(_delay, _load);
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _delete() async {
    final api = context.app.api;
    final title = context.strings.t('report.title');
    if (!await confirmDelete(context, title)) return;
    try {
      await api.delete('reports/${widget.id}');
      widget.onDeleted?.call();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final report = _report;
    if (_error case final error?) {
      return ErrorNotice(error: error, onRetry: _load);
    }
    if (report == null) return const Loading();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Notice(
          '${strings.t('report.status')}: ${strings.t('report.${report.status}')}',
          tone: report.status == 'failed' ? Tone.error : Tone.info,
        ),
        if (report.status == 'pending')
          OutlinedButton(
            onPressed: _load,
            child: Text(strings.t('common.refresh')),
          ),
        if (report.generatedAt != null)
          Muted(
            strings.t('report.created', {
              'date': strings.dateTime(report.generatedAt),
            }),
          ),
        for (final section in report.sections)
          if (widget.domain == null || section.domain == widget.domain)
            ReportSectionView(section),
        if (report.sections.isNotEmpty) ...[
          Muted(
            '${strings.t('disclaimer.TRADITIONAL_INTERPRETIVE')} '
            '${strings.t('disclaimer.NO_GUARANTEED_OUTCOME')} '
            '${strings.t('disclaimer.NOT_PROFESSIONAL_ADVICE')}',
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () =>
                shareJson('pandit-ji-report-${report.id}.json', report.raw),
            child: Text(strings.t('report.download')),
          ),
        ],
        if (widget.onDeleted != null)
          TextButton(
            onPressed: _delete,
            child: Text(strings.t('common.delete')),
          ),
      ],
    );
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _chosen = <String>{};
  bool _adult = false;
  bool _busy = false;
  Object? _error;
  int _version = 0;

  Future<void> _open(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => AppPage(
          title: context.strings.t('report.title'),
          children: [
            ReportView(id: id, onDeleted: () => Navigator.of(context).pop()),
          ],
        ),
      ),
    );
    if (mounted) setState(() => _version++);
  }

  Future<void> _create(BirthProfile profile) async {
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
              'domains': [
                for (final d in domains)
                  if (_chosen.contains(d)) d,
              ],
              'language': language,
              'subject_adult_confirmed': _adult ? true : null,
            })
            as Json,
      );
      if (mounted) await _open(report.id);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _check(String label, bool value, ValueChanged<bool> set) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(label),
        value: value,
        onChanged: (v) => setState(() => set(v!)),
      );

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final state = context.app;
    final needsAdult = _chosen.any(adultDomains.contains);
    final blocked = _chosen.isEmpty || (needsAdult && !_adult);
    String label(String profileId) =>
        state.profiles.where((p) => p.id == profileId).firstOrNull?.label ??
        '—';
    return AppPage(
      children: [
        ProfileGate(
          builder: (context, profile) => Section(
            title: strings.t('report.new'),
            children: [
              Text(strings.t('report.areas')),
              for (final d in domains)
                _check(
                  strings.t('domain.$d'),
                  _chosen.contains(d),
                  (v) => v ? _chosen.add(d) : _chosen.remove(d),
                ),
              if (needsAdult)
                _check(strings.t('chat.adult'), _adult, (v) => _adult = v),
              if (_chosen.isEmpty) Muted(strings.t('report.chooseArea')),
              if (needsAdult && !_adult) Muted(strings.t('report.adultNeeded')),
              if (_error case final error?) ErrorNotice(error: error),
              FilledButton(
                onPressed: _busy || blocked ? null : () => _create(profile),
                child: Text(strings.t('report.create')),
              ),
            ],
          ),
        ),
        Load<List<Report>>(
          request: 'reports:$_version',
          fetch: () async {
            final list = await state.api.get('reports') as Json;
            return [
              for (final r in list['items'] as List) Report.fromJson(r as Json),
            ];
          },
          builder: (context, reports) => reports.isEmpty
              ? Empty(strings.t('report.none'))
              : Column(
                  children: [
                    for (final r in reports)
                      Card(
                        child: ListTile(
                          title: Text(
                            r.domains
                                .map((d) => strings.t('domain.$d'))
                                .join(', '),
                          ),
                          subtitle: Text(
                            [
                              label(r.profileId),
                              strings.t('report.${r.status}'),
                              strings.date(r.createdAt),
                            ].join(' · '),
                          ),
                          onTap: () => _open(r.id),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
