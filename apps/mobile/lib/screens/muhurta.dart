import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/location_fields.dart';
import '../ui/widgets.dart';
import 'panchang.dart';

const _purposes = ['vivaha', 'griha_pravesha', 'chaula'];

/// The engine's codes are S1 to S15, K1 to K14 and K30 (the new moon, the 15th of Krishna).
String tithiLabel(Strings strings, String code) {
  final number = int.tryParse(code.substring(1));
  if (number == null) return code;
  final paksha = strings.t(
    code.startsWith('S') ? 'panchang.shukla' : 'panchang.krishna',
  );
  return '$paksha ${number == 30 ? 15 : number}';
}

class MuhurtaScreen extends StatefulWidget {
  const MuhurtaScreen({super.key});

  @override
  State<MuhurtaScreen> createState() => _MuhurtaScreenState();
}

class _MuhurtaScreenState extends State<MuhurtaScreen> {
  final _form = GlobalKey<FormState>();
  final _days = TextEditingController(text: '14');
  PlaceController? _place;
  String _purpose = _purposes.first;
  DateTime _start = DateTime.now();
  bool _busy = false;
  Object? _error;
  List<MuhurtaWindow>? _windows;

  @override
  void dispose() {
    _days.dispose();
    _place?.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(1800),
      lastDate: DateTime(2400),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _search() async {
    if (!_form.currentState!.validate()) return;
    final api = context.app.api;
    setState(() {
      _busy = true;
      _error = null;
      _windows = null;
    });
    try {
      final body =
          await api.post('muhurta/search', {
                'purpose': _purpose,
                'start_date': isoDate(_start),
                'days': int.parse(_days.text),
                'latitude': double.parse(_place!.latitude.text.trim()),
                'longitude': double.parse(_place!.longitude.text.trim()),
                'timezone': _place!.timezone.text.trim(),
              })
              as Json;
      final windows = [
        for (final w in (body['muhurta'] as Json)['windows'] as List)
          MuhurtaWindow.fromJson(w as Json),
      ];
      if (mounted) setState(() => _windows = windows);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    _place ??= initialPlace(context.app.profile);
    final windows = _windows;
    return AppPage(
      note: strings.t('muhurta.note'),
      children: [
        Section(
          children: [
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _purpose,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: strings.t('muhurta.purpose'),
                    ),
                    items: [
                      for (final p in _purposes)
                        DropdownMenuItem(
                          value: p,
                          child: Text(strings.t('muhurta.$p')),
                        ),
                    ],
                    onChanged: (v) => setState(() => _purpose = v!),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _pick,
                    icon: const Icon(Icons.event),
                    label: Text(
                      '${strings.t('muhurta.start')}: ${strings.date(isoDate(_start))}',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _days,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: strings.t('muhurta.days'),
                    ),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n < 1 || n > 31
                          ? strings.t('error.validation')
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  LocationFields(_place!),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : _search,
                    child: Text(strings.t('muhurta.search')),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_busy) const Loading(),
        if (_error case final error?)
          ErrorNotice(error: error, onRetry: _search),
        if (windows != null && windows.isEmpty)
          Empty(strings.t('muhurta.none')),
        for (final w in windows ?? const <MuhurtaWindow>[])
          Section(
            title: '${strings.localDateTime(w.start)} – ${strings.time(w.end)}',
            children: [
              Facts([
                (strings.t('panchang.tithi'), tithiLabel(strings, w.tithi)),
                (strings.t('panchang.nakshatra'), strings.term(w.nakshatra)),
                (strings.t('kundli.lagna'), strings.term(w.lagna)),
                (strings.t('muhurta.favourable'), '${w.favourable}'),
                (strings.t('muhurta.middling'), '${w.middling}'),
                (strings.t('muhurta.notEvaluated'), '${w.notEvaluated}'),
              ]),
            ],
          ),
      ],
    );
  }
}
