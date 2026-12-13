import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../ui/location_fields.dart';
import '../ui/widgets.dart';

/// The request body. A missing birth time stays missing; nothing is filled in.
Json profileBody({
  required String label,
  required String birthDate,
  required TimeOfDay? time,
  required String precision,
  required String uncertaintyMinutes,
  required double latitude,
  required double longitude,
  required String timezone,
  String? placeLabel,
  String disambiguation = 'strict',
}) {
  String two(int n) => n.toString().padLeft(2, '0');
  final minutes = int.tryParse(uncertaintyMinutes) ?? 0;
  return {
    'label': label.trim(),
    'birth_date': birthDate,
    'birth_time': time == null
        ? null
        : '${two(time.hour)}:${two(time.minute)}:00',
    'time_precision': time == null ? 'unknown' : precision,
    'time_uncertainty_seconds':
        time != null && precision == 'approximate' && minutes > 0
        ? minutes * 60
        : null,
    'timezone': timezone.trim(),
    'latitude': latitude,
    'longitude': longitude,
    'altitude_m': 0,
    'place_label': placeLabel,
    'disambiguation': disambiguation,
  };
}

class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, this.profile, required this.onSaved});

  final BirthProfile? profile;
  final void Function(BirthProfile saved) onSaved;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final BirthProfile? _old = widget.profile;
  late final _label = TextEditingController(text: _old?.label);
  late final _uncertainty = TextEditingController(
    text: _old?.uncertaintySeconds == null
        ? ''
        : '${_old!.uncertaintySeconds! ~/ 60}',
  );
  late final _place = PlaceController(
    latitude: _old?.latitude,
    longitude: _old?.longitude,
    timezone: _old?.timezone,
    name: _old?.placeLabel,
  );
  late String? _date = _old?.birthDate;
  late TimeOfDay? _time = _parseTime(_old?.birthTime);
  late bool _unknown = _old != null && _old.birthTime == null;
  late String _precision = switch (_old?.timePrecision) {
    'exact' => 'exact',
    'approximate' => 'approximate',
    _ => 'minute',
  };
  late String _disambiguation = _old?.disambiguation ?? 'strict';
  // One key per form, so a repeated submission cannot create the profile twice.
  final _key = List.generate(
    16,
    (_) => Random.secure().nextInt(16).toRadixString(16),
  ).join();
  bool _busy = false;
  bool _tried = false;
  Object? _error;

  static TimeOfDay? _parseTime(String? value) => value == null
      ? null
      : TimeOfDay(
          hour: int.parse(value.substring(0, 2)),
          minute: int.parse(value.substring(3, 5)),
        );

  @override
  void dispose() {
    _label.dispose();
    _uncertainty.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_date ?? '') ?? DateTime(1990),
      firstDate: DateTime(1800),
      lastDate: DateTime.now(),
      initialEntryMode: DatePickerEntryMode.input,
    );
    if (picked != null) setState(() => _date = isoDate(picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 12, minute: 0),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    setState(() => _tried = true);
    final valid = _form.currentState!.validate();
    if (!valid || _date == null || (!_unknown && _time == null)) return;
    final api = context.app.api;
    setState(() {
      _busy = true;
      _error = null;
    });
    final body = profileBody(
      label: _label.text,
      birthDate: _date!,
      time: _unknown ? null : _time,
      precision: _precision,
      uncertaintyMinutes: _uncertainty.text,
      latitude: double.parse(_place.latitude.text.trim()),
      longitude: double.parse(_place.longitude.text.trim()),
      timezone: _place.timezone.text,
      placeLabel: _place.name,
      disambiguation: _disambiguation,
    );
    try {
      final saved = _old == null
          ? await api.post(
              'birth-profiles',
              body,
              idempotencyKey: '$_key-${_date!}-${body['label'].hashCode}',
            )
          : await api.put('birth-profiles/${_old.id}', {
              ...body,
              'expected_version': _old.version,
            });
      widget.onSaved(BirthProfile.fromJson(saved as Json));
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _picker(String label, String? value, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      button: true,
      child: InkWell(
        key: ValueKey(label),
        onTap: onTap,
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: context.strings.t(label),
            errorText: _tried && value == null
                ? context.strings.t('error.validation')
                : null,
          ),
          child: Text(value ?? ''),
        ),
      ),
    ),
  );

  Widget _select(
    String label,
    String value,
    Map<String, String> options,
    ValueChanged<String> set,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: context.strings.t(label)),
      items: [
        for (final option in options.entries)
          DropdownMenuItem(
            value: option.key,
            child: Text(context.strings.t(option.value)),
          ),
      ],
      onChanged: (v) => setState(() => set(v!)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _label,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: strings.t('profile.label'),
              helperText: strings.t('profile.labelHint'),
            ),
            validator: (v) => v == null || v.trim().isEmpty
                ? strings.t('error.validation')
                : null,
          ),
          const SizedBox(height: 4),
          _picker('profile.date', _date, _pickDate),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(strings.t('profile.timeUnknown')),
            value: _unknown,
            onChanged: (v) => setState(() => _unknown = v!),
          ),
          if (_unknown)
            Notice(strings.t('profile.timeNote'))
          else ...[
            _picker('profile.time', _time?.format(context), _pickTime),
            _select('profile.precision', _precision, const {
              'exact': 'profile.exact',
              'minute': 'profile.minute',
              'approximate': 'profile.approximate',
            }, (v) => _precision = v),
            if (_precision == 'approximate')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  controller: _uncertainty,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: strings.t('profile.uncertainty'),
                  ),
                ),
              ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(strings.t('profile.place')),
          ),
          LocationFields(_place),
          const SizedBox(height: 12),
          if (!_unknown)
            _select('profile.disambiguation', _disambiguation, const {
              'strict': 'profile.strict',
              'earlier': 'profile.earlier',
              'later': 'profile.later',
            }, (v) => _disambiguation = v),
          if (_error case final error?) ErrorNotice(error: error),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(strings.t(_busy ? 'common.loading' : 'common.save')),
          ),
        ],
      ),
    );
  }
}

class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key});

  void _edit(BuildContext context, BirthProfile? profile) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => AppPage(
          title: context.strings.t(
            profile == null ? 'profile.add' : 'profile.edit',
          ),
          children: [
            ProfileForm(
              profile: profile,
              onSaved: (saved) async {
                final state = context.app;
                final navigator = Navigator.of(context);
                state.select(saved.id);
                await state.reloadProfiles();
                navigator.pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _remove(BuildContext context, BirthProfile profile) async {
    final state = context.app;
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.strings.t('error.generic');
    if (!await confirmDelete(context, profile.label)) return;
    try {
      await state.api.delete('birth-profiles/${profile.id}');
      await state.reloadProfiles();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final profiles = context.app.profiles;
    return AppPage(
      children: [
        FilledButton(
          onPressed: () => _edit(context, null),
          child: Text(strings.t('profile.add')),
        ),
        const SizedBox(height: 12),
        if (profiles.isEmpty) Empty(strings.t('profile.none')),
        for (final p in profiles)
          Section(
            title: p.label,
            children: [
              Text(
                '${strings.date(p.birthDate)} · '
                '${p.shortTime ?? strings.t('profile.unknown')} · ${p.place}',
              ),
              Muted(
                '${p.timezone} · ${strings.t('profile.${p.timePrecision}')}',
              ),
              OverflowBar(
                children: [
                  TextButton(
                    onPressed: () => _edit(context, p),
                    child: Text(strings.t('common.edit')),
                  ),
                  TextButton(
                    onPressed: () => _remove(context, p),
                    child: Text(strings.t('common.delete')),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

Future<bool> confirmDelete(BuildContext context, String what) async {
  final strings = context.strings;
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.t('common.confirmDelete')),
          content: Text(what),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.t('common.cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.t('common.delete')),
            ),
          ],
        ),
      ) ??
      false;
}
