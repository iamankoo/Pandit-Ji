import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../core/models.dart';

const _signs = [
  'aries', 'taurus', 'gemini', 'cancer', 'leo', 'virgo', //
  'libra', 'scorpio', 'sagittarius', 'capricorn', 'aquarius', 'pisces',
];

const _bodies = [
  'sun',
  'moon',
  'mars',
  'mercury',
  'jupiter',
  'venus',
  'saturn',
  'rahu',
  'ketu', //
];

const _short = {
  AppLocale.en: ['Su', 'Mo', 'Ma', 'Me', 'Ju', 'Ve', 'Sa', 'Ra', 'Ke'],
  AppLocale.hi: ['सू', 'चं', 'मं', 'बु', 'गु', 'शु', 'श', 'रा', 'के'],
  AppLocale.hg: ['Su', 'Ch', 'Ma', 'Bu', 'Gu', 'Sk', 'Sh', 'Ra', 'Ke'],
};

// Centre of each house in the North Indian layout on a 400 x 400 square, house 1 at the top.
const _centres = [
  Offset(200, 100), Offset(100, 48), Offset(48, 100), Offset(100, 200), //
  Offset(48, 300), Offset(100, 352), Offset(200, 300), Offset(300, 352),
  Offset(352, 300), Offset(300, 200), Offset(352, 100), Offset(300, 48),
];

/// Draws exactly the houses, signs and planet placements the engine returned.
class KundliChart extends StatelessWidget {
  const KundliChart({super.key, required this.chart, required this.label});

  final Chart chart;
  final String label;

  String _describe(Strings strings) => [
    label,
    for (final house in chart.houses)
      [
        '${strings.t('kundli.house')} ${house.house}: ${strings.term(house.rashi)}',
        for (final p in chart.planets.where((p) => p.house == house.house))
          strings.term(p.body),
      ].join(', '),
  ].join('. ');

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Column(
      children: [
        Semantics(
          label: _describe(strings),
          image: true,
          child: AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _ChartPainter(
                chart,
                strings.locale,
                Theme.of(context).colorScheme,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '$label · ${strings.t('kundli.north')}',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.chart, this.locale, this.colors);

  final Chart chart;
  final AppLocale locale;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400, size.height / 400);
    final line = Paint()
      ..color = colors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(const Rect.fromLTWH(1, 1, 398, 398), line);
    canvas.drawPath(
      Path()
        ..moveTo(1, 1)
        ..lineTo(399, 399)
        ..moveTo(399, 1)
        ..lineTo(1, 399)
        ..moveTo(200, 1)
        ..lineTo(399, 200)
        ..lineTo(200, 399)
        ..lineTo(1, 200)
        ..close(),
      line,
    );
    for (final house in chart.houses) {
      if (house.house < 1 || house.house > 12) continue;
      final names = [
        for (final p in chart.planets.where((p) => p.house == house.house))
          _bodies.contains(p.body)
              ? _short[locale]![_bodies.indexOf(p.body)]
              : p.body,
      ];
      final rows = [
        for (var i = 0; i < names.length; i += 3)
          names.skip(i).take(3).join(' '),
      ];
      final centre = _centres[house.house - 1];
      var y = centre.dy - rows.length * 9 - 8;
      y += _text(
        canvas,
        '${_signs.indexOf(house.rashi) + 1}',
        centre.dx,
        y,
        colors.secondary,
        14,
      );
      for (final row in rows) {
        y += _text(
          canvas,
          row,
          centre.dx,
          y,
          colors.onSurface,
          17,
          FontWeight.w600,
        );
      }
    }
  }

  double _text(
    Canvas canvas,
    String value,
    double x,
    double y,
    Color color,
    double size, [
    FontWeight weight = FontWeight.w400,
  ]) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(color: color, fontSize: size, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(x - painter.width / 2, y));
    final height = painter.height;
    painter.dispose();
    return height;
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.chart != chart || old.locale != locale || old.colors != colors;
}
