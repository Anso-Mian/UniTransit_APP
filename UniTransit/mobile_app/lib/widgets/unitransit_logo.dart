import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class UniTransitLogo extends StatelessWidget {
  final double size;

  const UniTransitLogo({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryGreen,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: CustomPaint(
        painter: _LogoPainter(),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final pathPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.1
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.26, h * 0.72)
      ..cubicTo(
        w * 0.28,
        h * 0.50,
        w * 0.68,
        h * 0.52,
        w * 0.68,
        h * 0.28,
      );
    canvas.drawPath(path, pathPaint);

    // Arrowhead
    final arrowPath = Path()
      ..moveTo(w * 0.54, h * 0.36)
      ..lineTo(w * 0.68, h * 0.24)
      ..lineTo(w * 0.78, h * 0.38);
    canvas.drawPath(arrowPath, pathPaint);

    // Gold origin dot
    final dotPaint = Paint()..color = AppColors.accentGold;
    canvas.drawCircle(Offset(w * 0.28, h * 0.72), w * 0.11, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
