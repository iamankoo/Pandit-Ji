import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../core/places.dart';

/// Coordinates and time zone of a place, chosen from a city or typed.
class PlaceController {
  PlaceController({
    double? latitude,
    double? longitude,
    String? timezone,
    this.name,
  }) : latitude = TextEditingController(text: latitude?.toString() ?? ''),
       longitude = TextEditingController(text: longitude?.toString() ?? ''),
       timezone = TextEditingController(text: timezone ?? 'Asia/Kolkata');

  final TextEditingController latitude;
  final TextEditingController longitude;
  final TextEditingController timezone;
  String? name;

  void choose(Place place) {
    name = place.name;
    latitude.text = '${place.latitude}';
    longitude.text = '${place.longitude}';
    timezone.text = place.timezone;
  }

  void dispose() {
    latitude.dispose();
    longitude.dispose();
    timezone.dispose();
  }
}

class LocationFields extends StatefulWidget {
  const LocationFields(this.controller, {super.key});

  final PlaceController controller;

  @override
  State<LocationFields> createState() => _LocationFieldsState();
}

class _LocationFieldsState extends State<LocationFields> {
  Widget _coordinate(
    TextEditingController controller,
    String label,
    double limit,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(labelText: context.strings.t(label)),
      validator: (value) {
        final number = double.tryParse(value?.trim() ?? '');
        return number == null || number.abs() > limit
            ? context.strings.t('error.validation')
            : null;
      },
      onChanged: (_) => setState(() => widget.controller.name = null),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final controller = widget.controller;
    final known = places.where((p) => p.name == controller.name).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DropdownButtonFormField<String>(
            key: ValueKey(known?.name),
            initialValue: known?.name ?? '',
            isExpanded: true,
            decoration: InputDecoration(labelText: strings.t('location.city')),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(strings.t('location.custom')),
              ),
              for (final p in places)
                DropdownMenuItem(value: p.name, child: Text(p.name)),
            ],
            onChanged: (name) => setState(() {
              final place = places.where((p) => p.name == name).firstOrNull;
              place == null ? controller.name = null : controller.choose(place);
            }),
          ),
        ),
        _coordinate(controller.latitude, 'location.latitude', 90),
        _coordinate(controller.longitude, 'location.longitude', 180),
        TextFormField(
          controller: controller.timezone,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: strings.t('location.timezone'),
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? strings.t('error.invalidTimezone')
              : null,
        ),
      ],
    );
  }
}
