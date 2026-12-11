import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

typedef ChartPoint = (String, double);

String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

class BarChart extends StatelessWidget {
  const BarChart(this.data, {super.key, this.color = AppColors.secondary, this.suffix = ''});
  final List<ChartPoint> data;
  final Color color;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final max = data.map((d) => d.$2).reduce(math.max);
    return SizedBox(
      height: 190,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final d in data)
          Expanded(
            child: Tooltip(
              message: '${d.$1}: ${_fmt(d.$2)}$suffix',
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('${_fmt(d.$2)}$suffix', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Container(
                  width: 30,
                  height: max == 0 ? 0 : 130 * d.$2 / max,
                  decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(5))),
                ),
                const SizedBox(height: 6),
                Text(d.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class LineChart extends StatelessWidget {
  const LineChart(this.data, {super.key, required this.min, required this.max, this.suffix = ''});
  final List<ChartPoint> data;
  final double min, max;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(height: 160, width: double.infinity, child: CustomPaint(painter: _LinePainter(data, min, max))),
      const SizedBox(height: 6),
      Row(children: [
        for (final d in data)
          Expanded(
            child: Column(children: [
              Text(d.$1, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              Text('${_fmt(d.$2)}$suffix', maxLines: 1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
          ),
      ]),
    ]);
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.data, this.min, this.max);
  final List<ChartPoint> data;
  final double min, max;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final step = size.width / data.length;
    final points = [
      for (var i = 0; i < data.length; i++)
        Offset(step * (i + .5), size.height - (data[i].$2 - min) / (max - min) * (size.height - 12) - 6),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = const Color(0xFFE8EEF8));
    canvas.drawPath(
        line,
        Paint()
          ..color = AppColors.secondary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
    for (final p in points) {
      canvas.drawCircle(p, 3.5, Paint()..color = AppColors.primary);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.data != data || old.min != min || old.max != max;
}

class DonutChart extends StatelessWidget {
  const DonutChart(this.data, {super.key, required this.unit});
  final List<ChartPoint> data;
  final String unit;

  static const colors = [
    AppColors.primary, AppColors.secondary, Color(0xFF7497CC), Color(0xFFA9C0E4),
    AppColors.success, AppColors.warning, AppColors.danger, Color(0xFF8C96A8),
  ];

  @override
  Widget build(BuildContext context) {
    final total = data.fold<double>(0, (a, d) => a + d.$2);
    return Wrap(spacing: 20, runSpacing: 14, crossAxisAlignment: WrapCrossAlignment.center, children: [
      SizedBox(
        width: 140,
        height: 140,
        child: CustomPaint(
          painter: _DonutPainter(data),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_fmt(total), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
              Text(unit, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ]),
          ),
        ),
      ),
      SizedBox(
        width: 200,
        child: Column(children: [
          for (var i = 0; i < data.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Container(width: 10, height: 10, color: colors[i % colors.length]),
                const SizedBox(width: 8),
                Expanded(child: Text(data[i].$1, maxLines: 1, overflow: TextOverflow.ellipsis)),
                Text(_fmt(data[i].$2), style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.data);
  final List<ChartPoint> data;

  @override
  void paint(Canvas canvas, Size size) {
    final total = data.fold<double>(0, (a, d) => a + d.$2);
    if (total == 0) return;
    final rect = (Offset.zero & size).deflate(11);
    var start = -math.pi / 2;
    for (var i = 0; i < data.length; i++) {
      final sweep = data[i].$2 / total * math.pi * 2;
      canvas.drawArc(
          rect,
          start,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 22
            ..color = DonutChart.colors[i % DonutChart.colors.length]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.data != data;
}
