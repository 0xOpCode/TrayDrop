import 'dart:math' as math;

import 'package:flutter/material.dart';

class HeroLinkIllustration extends StatelessWidget {
  const HeroLinkIllustration({
    super.key,
    required this.inkColor,
    required this.accentColor,
    required this.isServing,
  });

  final Color inkColor;
  final Color accentColor;
  final bool isServing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 124,
      height: 76,
      child: CustomPaint(
        painter: _HeroLinkPainter(
          inkColor: inkColor,
          accentColor: accentColor,
          isServing: isServing,
        ),
      ),
    );
  }
}

class _HeroLinkPainter extends CustomPainter {
  const _HeroLinkPainter({
    required this.inkColor,
    required this.accentColor,
    required this.isServing,
  });

  final Color inkColor;
  final Color accentColor;
  final bool isServing;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Paint accentStroke = Paint()
      ..color = isServing ? accentColor : inkColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // Left: stack of 3 angled paper sheets.
    canvas.save();
    canvas.translate(22, 40);
    canvas.rotate(-0.14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -16, 22, 28),
        const Radius.circular(2.5),
      ),
      stroke,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(27, 41);
    canvas.rotate(-0.04);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -16, 22, 28),
        const Radius.circular(2.5),
      ),
      stroke,
    );
    canvas.restore();

    // Top sheet with subtle text lines.
    canvas.save();
    canvas.translate(32, 42);
    canvas.rotate(0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-12, -16, 22, 28),
        const Radius.circular(2.5),
      ),
      stroke,
    );
    canvas.drawLine(const Offset(-7, -8), const Offset(5, -8), stroke);
    canvas.drawLine(const Offset(-7, -2), const Offset(5, -2), stroke);
    canvas.drawLine(const Offset(-7, 4), const Offset(1, 4), stroke);
    canvas.restore();

    // Organic curved cord from paper stack to laptop.
    final Path cord = Path()
      ..moveTo(45, 48)
      ..cubicTo(56, 60, 66, 28, 76, 44);
    canvas.drawPath(cord, accentStroke);

    // Right: open laptop.
    // Screen.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(78, 22, 32, 22),
        const Radius.circular(2.5),
      ),
      stroke,
    );
    // Base.
    final Path base = Path()
      ..moveTo(74, 44)
      ..lineTo(114, 44)
      ..lineTo(118, 51)
      ..lineTo(70, 51)
      ..close();
    canvas.drawPath(base, stroke);

    // Subtle radiating signal ticks above laptop.
    canvas.drawArc(
      const Rect.fromLTWH(86, 10, 16, 12),
      -math.pi * 0.85,
      math.pi * 0.7,
      false,
      accentStroke,
    );
    canvas.drawArc(
      const Rect.fromLTWH(82, 5, 24, 18),
      -math.pi * 0.82,
      math.pi * 0.64,
      false,
      accentStroke,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroLinkPainter oldDelegate) {
    return oldDelegate.inkColor != inkColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.isServing != isServing;
  }
}

class EditorialFolderGlyph extends StatelessWidget {
  const EditorialFolderGlyph({
    super.key,
    required this.iconName,
    required this.inkColor,
    this.size = 32,
  });

  final String iconName;
  final Color inkColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EditorialFolderPainter(
          iconName: iconName,
          inkColor: inkColor,
        ),
      ),
    );
  }
}

class _EditorialFolderPainter extends CustomPainter {
  const _EditorialFolderPainter({
    required this.iconName,
    required this.inkColor,
  });

  final String iconName;
  final Color inkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double w = size.width;
    final double h = size.height;

    switch (iconName) {
      case 'storage':
        // 3-tier cylinder.
        final Rect topOval = Rect.fromLTWH(w * 0.2, h * 0.16, w * 0.6, h * 0.2);
        canvas.drawOval(topOval, stroke);
        canvas.drawLine(
          Offset(w * 0.2, h * 0.26),
          Offset(w * 0.2, h * 0.74),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.8, h * 0.26),
          Offset(w * 0.8, h * 0.74),
          stroke,
        );
        canvas.drawArc(
          Rect.fromLTWH(w * 0.2, h * 0.40, w * 0.6, h * 0.2),
          0,
          math.pi,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromLTWH(w * 0.2, h * 0.64, w * 0.6, h * 0.2),
          0,
          math.pi,
          false,
          stroke,
        );
        break;
      case 'memory':
        // 8-tooth gear.
        final Offset center = Offset(w * 0.5, h * 0.5);
        final double outerR = w * 0.36;
        final double innerR = w * 0.27;
        final Path gear = Path();
        const int teeth = 8;
        for (int i = 0; i < teeth; i++) {
          final double a0 = (i * 2 * math.pi) / teeth;
          final double a1 = a0 + (math.pi / teeth) * 0.45;
          final double a2 = a0 + (math.pi / teeth) * 1.05;
          final double a3 = a0 + (math.pi / teeth) * 1.5;
          final Offset p0 =
              center + Offset(math.cos(a0), math.sin(a0)) * innerR;
          final Offset p1 =
              center + Offset(math.cos(a1), math.sin(a1)) * outerR;
          final Offset p2 =
              center + Offset(math.cos(a2), math.sin(a2)) * outerR;
          final Offset p3 =
              center + Offset(math.cos(a3), math.sin(a3)) * innerR;
          if (i == 0) {
            gear.moveTo(p0.dx, p0.dy);
          } else {
            gear.lineTo(p0.dx, p0.dy);
          }
          gear.lineTo(p1.dx, p1.dy);
          gear.lineTo(p2.dx, p2.dy);
          gear.lineTo(p3.dx, p3.dy);
        }
        gear.close();
        canvas.drawPath(gear, stroke);
        canvas.drawCircle(center, w * 0.12, stroke);
        break;
      case 'lan':
        // 3-node triangle.
        final Offset top = Offset(w * 0.5, h * 0.22);
        final Offset left = Offset(w * 0.22, h * 0.74);
        final Offset right = Offset(w * 0.78, h * 0.74);
        canvas.drawLine(top, left, stroke);
        canvas.drawLine(top, right, stroke);
        canvas.drawLine(left, right, stroke);
        final Paint fill = Paint()
          ..color = inkColor
          ..style = PaintingStyle.fill;
        canvas.drawCircle(top, 2.5, fill);
        canvas.drawCircle(left, 2.5, fill);
        canvas.drawCircle(right, 2.5, fill);
        break;
      case 'inbox':
        // Open desk tray with paper sheet.
        final Path tray = Path()
          ..moveTo(w * 0.16, h * 0.52)
          ..lineTo(w * 0.16, h * 0.80)
          ..lineTo(w * 0.84, h * 0.80)
          ..lineTo(w * 0.84, h * 0.52);
        canvas.drawPath(tray, stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.28, h * 0.20, w * 0.44, h * 0.42),
            const Radius.circular(2),
          ),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.36, h * 0.34),
          Offset(w * 0.64, h * 0.34),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.36, h * 0.46),
          Offset(w * 0.56, h * 0.46),
          stroke,
        );
        break;
      default:
        // Clean lined folder.
        final Path folder = Path()
          ..moveTo(w * 0.14, h * 0.26)
          ..lineTo(w * 0.40, h * 0.26)
          ..lineTo(w * 0.48, h * 0.34)
          ..lineTo(w * 0.86, h * 0.34)
          ..lineTo(w * 0.86, h * 0.78)
          ..lineTo(w * 0.14, h * 0.78)
          ..close();
        canvas.drawPath(folder, stroke);
        canvas.drawLine(
          Offset(w * 0.26, h * 0.52),
          Offset(w * 0.74, h * 0.52),
          stroke,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialFolderPainter oldDelegate) {
    return oldDelegate.iconName != iconName || oldDelegate.inkColor != inkColor;
  }
}

class EditorialDocGlyph extends StatelessWidget {
  const EditorialDocGlyph({
    super.key,
    required this.inkColor,
  });

  final Color inkColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 28,
      child: CustomPaint(
        painter: _EditorialDocPainter(inkColor: inkColor),
      ),
    );
  }
}

class _EditorialDocPainter extends CustomPainter {
  const _EditorialDocPainter({required this.inkColor});

  final Color inkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, 2, 20, 24),
        const Radius.circular(2.5),
      ),
      stroke,
    );
    canvas.drawLine(const Offset(6, 9), const Offset(18, 9), stroke);
    canvas.drawLine(const Offset(6, 14), const Offset(18, 14), stroke);
    canvas.drawLine(const Offset(6, 19), const Offset(13, 19), stroke);
  }

  @override
  bool shouldRepaint(covariant _EditorialDocPainter oldDelegate) {
    return oldDelegate.inkColor != inkColor;
  }
}

class EditorialNavGlyph extends StatelessWidget {
  const EditorialNavGlyph({
    super.key,
    required this.index,
    required this.color,
  });

  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(
        painter: _EditorialNavPainter(index: index, color: color),
      ),
    );
  }
}

class _EditorialNavPainter extends CustomPainter {
  const _EditorialNavPainter({
    required this.index,
    required this.color,
  });

  final int index;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (index) {
      case 0:
        // Open book (Library).
        final Path book = Path()
          ..moveTo(11, 6)
          ..lineTo(11, 18)
          ..moveTo(11, 6)
          ..quadraticBezierTo(7, 4, 3, 6)
          ..lineTo(3, 17)
          ..quadraticBezierTo(7, 15, 11, 18)
          ..moveTo(11, 6)
          ..quadraticBezierTo(15, 4, 19, 6)
          ..lineTo(19, 17)
          ..quadraticBezierTo(15, 15, 11, 18);
        canvas.drawPath(book, stroke);
        break;
      case 1:
        // Laptop (Devices).
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 5, 14, 10),
            const Radius.circular(1.5),
          ),
          stroke,
        );
        canvas.drawLine(const Offset(2, 17), const Offset(20, 17), stroke);
        break;
      default:
        // Sliders (Rules).
        canvas.drawLine(const Offset(4, 6), const Offset(18, 6), stroke);
        canvas.drawLine(const Offset(4, 11), const Offset(18, 11), stroke);
        canvas.drawLine(const Offset(4, 16), const Offset(18, 16), stroke);
        canvas.drawCircle(const Offset(8, 6), 2, stroke);
        canvas.drawCircle(const Offset(14, 11), 2, stroke);
        canvas.drawCircle(const Offset(9, 16), 2, stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialNavPainter oldDelegate) {
    return oldDelegate.index != index || oldDelegate.color != color;
  }
}
