import 'package:flutter/material.dart';

/// Three interlocking planes. The native launch drawable uses the same paths.
class AbstraMark extends StatelessWidget {
  const AbstraMark({super.key, this.size = 128});

  static const background = Color(0xFF141329);
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: _MarkPainter()),
      );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 128, size.height / 128);
    final paint = Paint()..color = const Color(0xFFB9AAFF);
    canvas.drawPath(
      Path()
        ..moveTo(64, 8)
        ..lineTo(78, 32)
        ..lineTo(47, 86)
        ..lineTo(19, 86)
        ..close(),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(83, 41)
        ..lineTo(128, 118)
        ..lineTo(100, 118)
        ..lineTo(69, 65)
        ..close(),
      paint..color = const Color(0xFF7C6DE8),
    );
    canvas.drawPath(
      Path()
        ..moveTo(14, 94)
        ..lineTo(76, 94)
        ..lineTo(90, 118)
        ..lineTo(0, 118)
        ..close(),
      paint..color = const Color(0xFF80DCCA),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
