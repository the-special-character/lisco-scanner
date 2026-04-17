import 'package:flutter/material.dart';

class CameraOverlayWidget extends StatelessWidget {
  const CameraOverlayWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _OverlayPainter(
          color: Colors.black.withValues(alpha: 0.55),
          borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.9),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter({required this.color, required this.borderColor});

  final Color color;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;

    // Business card aspect ratio ~ 85.6 × 53.98 mm -> ~1.586
    const cardAspect = 85.6 / 53.98;
    final width = size.width * 0.88;
    final height = width / cardAspect;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: width,
      height: height,
    );

    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(18));
    final path = Path()..addRect(Offset.zero & size);
    final cutout = Path()..addRRect(rrect);
    final overlayPath = Path.combine(PathOperation.difference, path, cutout);

    canvas.drawPath(overlayPath, paint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rrect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.borderColor != borderColor;
  }
}

