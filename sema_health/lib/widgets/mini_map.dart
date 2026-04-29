import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/tokens.dart';

/// Subtle, light, modern map background. Light grey fill, soft white roads.
class MiniMap extends StatelessWidget {
  const MiniMap({super.key, this.markerLabel});
  final String? markerLabel;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MapPainter(label: markerLabel),
      size: Size.infinite,
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({this.label});
  final String? label;

  @override
  void paint(Canvas canvas, Size size) {
    // Base
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFEFEEE9),
    );

    // Park / green areas
    final park = Paint()..color = const Color(0xFFD9E2CB);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.55, size.height * 0.55,
          size.width * 0.55, size.height * 0.5,
        ),
        const Radius.circular(40),
      ),
      park,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          -20, -20, size.width * 0.35, size.height * 0.28,
        ),
        const Radius.circular(40),
      ),
      park,
    );

    // Roads — white
    final road = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final roads = <Path>[
      Path()
        ..moveTo(-20, size.height * 0.30)
        ..lineTo(size.width + 20, size.height * 0.30),
      Path()
        ..moveTo(-20, size.height * 0.62)
        ..cubicTo(
          size.width * 0.35, size.height * 0.6,
          size.width * 0.55, size.height * 0.7,
          size.width + 20, size.height * 0.66,
        ),
      Path()
        ..moveTo(size.width * 0.32, -20)
        ..lineTo(size.width * 0.32, size.height + 20),
      Path()
        ..moveTo(size.width * 0.72, -20)
        ..lineTo(size.width * 0.72, size.height + 20),
    ];
    for (final p in roads) {
      canvas.drawPath(p, road);
    }

    // Light secondary streets
    final r = math.Random(3);
    final street = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 6; i++) {
      final y = r.nextDouble() * size.height;
      final x1 = r.nextDouble() * size.width * 0.5;
      final x2 = x1 + 60 + r.nextDouble() * 120;
      canvas.drawLine(Offset(x1, y), Offset(x2, y), street);
    }

    // Marker — just a green pin with label, off-center
    final markerPos = Offset(size.width * 0.36, size.height * 0.42);
    _drawMarker(canvas, markerPos);

    // "You" pulse dot
    final youPos = Offset(size.width * 0.62, size.height * 0.74);
    canvas.drawCircle(
      youPos, 18, Paint()..color = SemaColors.forest.withValues(alpha: 0.16),
    );
    canvas.drawCircle(youPos, 9, Paint()..color = Colors.white);
    canvas.drawCircle(youPos, 6, Paint()..color = SemaColors.forest);
  }

  void _drawMarker(Canvas canvas, Offset c) {
    // Card with avatar + rating
    final cardW = 110.0;
    final cardH = 36.0;
    final rect = Rect.fromCenter(center: c, width: cardW, height: cardH);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(24));

    // Shadow
    canvas.drawRRect(
      rrect.shift(const Offset(0, 4)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawRRect(rrect, Paint()..color = Colors.white);

    // Avatar circle
    final avatarPos = Offset(rect.left + 18, rect.center.dy);
    canvas.drawCircle(avatarPos, 14, Paint()..color = SemaColors.card);
    canvas.drawCircle(avatarPos, 14,
        Paint()
          ..color = SemaColors.forest
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);

    // Star + rating text
    final starPos = Offset(rect.left + 40, rect.center.dy - 8);
    final tp = TextPainter(
      text: const TextSpan(
        text: '★ 4.9',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: SemaColors.coffee,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(starPos.dx, starPos.dy));

    final tp2 = TextPainter(
      text: const TextSpan(
        text: 'Auntie Akua',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: SemaColors.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 70);
    tp2.paint(canvas, Offset(starPos.dx, starPos.dy + 12));

    // Pin tail
    final tail = Path()
      ..moveTo(c.dx - 6, rect.bottom)
      ..lineTo(c.dx, rect.bottom + 8)
      ..lineTo(c.dx + 6, rect.bottom)
      ..close();
    canvas.drawPath(tail, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => false;
}
