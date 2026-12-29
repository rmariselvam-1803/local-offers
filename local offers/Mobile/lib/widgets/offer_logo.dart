import 'package:flutter/material.dart';

class OfferLogo extends StatelessWidget {
  const OfferLogo({super.key, this.size = 76});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _OfferLogoPainter(),
    );
  }
}

class _OfferLogoPainter extends CustomPainter {
  const _OfferLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint handle = Paint()
      ..color = const Color(0xFF2FCB71)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round;
    final Path handlePath = Path()
      ..moveTo(w * 0.28, h * 0.34)
      ..cubicTo(w * 0.28, h * 0.06, w * 0.72, h * 0.06, w * 0.72, h * 0.34);
    canvas.drawPath(handlePath, handle);

    final RRect bag = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.10, h * 0.30, w * 0.78, h * 0.58),
      topLeft: Radius.circular(w * 0.08),
      topRight: Radius.circular(w * 0.08),
      bottomLeft: Radius.circular(w * 0.16),
      bottomRight: Radius.circular(w * 0.16),
    );
    final Paint bagPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFE082), Color(0xFFFFB300), Color(0xFFFFA000)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(bag.outerRect);
    canvas.drawShadow(Path()..addRRect(bag), Colors.black54, 5, false);
    canvas.drawRRect(bag, bagPaint);

    final Paint lip = Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.02
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.22, h * 0.42),
      Offset(w * 0.76, h * 0.42),
      lip,
    );

    final Offset badgeCenter = Offset(w * 0.76, h * 0.64);
    final double badgeRadius = w * 0.19;
    canvas.drawCircle(
      badgeCenter,
      badgeRadius,
      Paint()..color = const Color(0xFFE53935),
    );
    canvas.drawCircle(
      badgeCenter.translate(-badgeRadius * 0.25, -badgeRadius * 0.28),
      badgeRadius * 0.28,
      Paint()..color = const Color(0x33FFFFFF),
    );

    final TextPainter percent = TextPainter(
      text: TextSpan(
        text: '%',
        style: TextStyle(
          color: Colors.white,
          fontSize: w * 0.22,
          fontWeight: FontWeight.w800,
          fontFamily: 'Poppins',
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    percent.paint(
      canvas,
      badgeCenter - Offset(percent.width / 2, percent.height / 2 + 1),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
