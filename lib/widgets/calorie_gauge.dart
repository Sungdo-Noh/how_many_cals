// ─────────────────────────────────────────────────────────────────────────────
// CalorieGauge  ·  Component: "CalorieGauge"
// Figma: Custom SVG cylinder — CustomPainter equivalent in Flutter
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

class CalorieGauge extends StatelessWidget {
  final int kcal;
  final int target;

  const CalorieGauge({super.key, required this.kcal, required this.target});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CylinderPainter(kcal: kcal, target: target),
      size: const Size(140, 300),
    );
  }
}

class _CylinderPainter extends CustomPainter {
  final int kcal;
  final int target;

  const _CylinderPainter({required this.kcal, required this.target});

  @override
  void paint(Canvas canvas, Size size) {
    final fillFrac = target > 0 ? (kcal / target).clamp(0.0, 1.0) : 0.0;
    final pctLabel = (fillFrac * 100).round();

    // Cylinder geometry (in pixel coords)
    const cx     = 70.0;
    const cyTop  = 28.0;
    const cyBot  = 272.0;
    const rx     = 50.0;
    const ry     = 18.0;
    const bodyH  = cyBot - cyTop;
    final fillH  = bodyH * fillFrac;
    final fillY  = cyBot - fillH;

    // ── Empty body ─────────────────────────────────────────────────────────
    final emptyPaint = Paint()..color = const Color(0xFFF3F4F6);
    final bodyRect   = Rect.fromLTWH(cx - rx, cyTop, rx * 2, bodyH);
    canvas.clipRect(bodyRect, doAntiAlias: false);
    canvas.drawRect(bodyRect, emptyPaint);
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height)); // restore

    // Bottom ellipse (empty)
    final emptyBotPaint = Paint()..color = const Color(0xFFEBEBEB);
    canvas.drawOval(Rect.fromCenter(center: const Offset(cx, cyBot), width: rx * 2, height: ry * 2), emptyBotPaint);

    // ── Yellow fill ────────────────────────────────────────────────────────
    if (fillFrac > 0) {
      final fillGradient = LinearGradient(
        colors: [const Color(0xFFFFE033), const Color(0xFFFFD600)],
      );
      final fillPaint = Paint()
        ..shader = fillGradient.createShader(
          Rect.fromLTWH(cx - rx, fillY, rx * 2, fillH),
        );

      // Clip to cylinder shape
      final clipPath = Path()
        ..addOval(Rect.fromCenter(center: const Offset(cx, cyTop), width: rx * 2, height: ry * 2))
        ..addRect(Rect.fromLTWH(cx - rx, cyTop, rx * 2, bodyH))
        ..addOval(Rect.fromCenter(center: const Offset(cx, cyBot), width: rx * 2, height: ry * 2));

      canvas.save();
      canvas.clipPath(clipPath);
      canvas.drawRect(
        Rect.fromLTWH(cx - rx, fillY, rx * 2, fillH + ry),
        fillPaint,
      );
      canvas.restore();

      // Fill top ellipse
      final fillTopPaint = Paint()..color = const Color(0xFFFFE033);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, fillY), width: rx * 2, height: ry * 2),
        fillTopPaint,
      );
    }

    // ── Tick marks ─────────────────────────────────────────────────────────
    final tickPaint = Paint()..strokeWidth = 1.5..style = PaintingStyle.stroke;
    final ticks     = [0.25, 0.50, 0.75];
    for (final t in ticks) {
      final ty       = cyBot - bodyH * t;
      final aboveFill = ty < fillY;
      tickPaint.color = aboveFill ? const Color(0xFFCCCCCC) : const Color(0xFFE8A800);
      canvas.drawLine(Offset(cx + rx - 8, ty), Offset(cx + rx + 4, ty), tickPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: '${(t * 100).round()}%',
          style: const TextStyle(
            fontSize: 9, color: AppColors.textMuted,
            fontFamily: AppTypography.fontFamily,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx + rx + 8, ty - 5));
    }

    // ── Cylinder walls ─────────────────────────────────────────────────────
    final wallPaint = Paint()
      ..color       = const Color(0xFFD0D0D0)
      ..strokeWidth = 2
      ..style       = PaintingStyle.stroke;

    canvas.drawLine(Offset(cx - rx, cyTop), Offset(cx - rx, cyBot), wallPaint);
    canvas.drawLine(Offset(cx + rx, cyTop), Offset(cx + rx, cyBot), wallPaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(cx, cyBot), width: rx * 2, height: ry * 2), wallPaint);

    // Top ellipse border
    final topFill = Paint()
      ..color = fillFrac >= 1 ? const Color(0xFFFFE033) : const Color(0xFFF3F4F6)
      ..style = PaintingStyle.fill;
    canvas.drawOval(Rect.fromCenter(center: const Offset(cx, cyTop), width: rx * 2, height: ry * 2), topFill);
    canvas.drawOval(Rect.fromCenter(center: const Offset(cx, cyTop), width: rx * 2, height: ry * 2), wallPaint);

    // ── Percentage label ───────────────────────────────────────────────────
    final tp = TextPainter(
      text: TextSpan(
        text: '$pctLabel%',
        style: TextStyle(
          fontSize:   13,
          fontWeight: FontWeight.w700,
          color: fillFrac > 0.45 ? AppColors.textPrimary : AppColors.textHint,
          fontFamily: AppTypography.fontFamily,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, 152 - tp.height / 2));
  }

  @override
  bool shouldRepaint(_CylinderPainter old) =>
      old.kcal != kcal || old.target != target;
}
