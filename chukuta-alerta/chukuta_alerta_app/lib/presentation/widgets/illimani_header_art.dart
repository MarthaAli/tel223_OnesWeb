import 'package:flutter/material.dart';
import '../../model/app_constants.dart';


class IllimaniBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sky = Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFFF2F6FF), Color(0xFFD5E2FF)],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);
    final mountainPaint = Paint()..color = const Color(0xFFA7BDEB);
    final snowPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final cablePaint = Paint()
      ..color = AppConstants.azulPrimario.withValues(alpha: 0.45)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;


    // Silueta Illimani
    final mountainPath = Path()
      ..moveTo(0, size.height * 0.72)
      ..lineTo(size.width * 0.25, size.height * 0.56)
      ..lineTo(size.width * 0.42, size.height * 0.62)
      ..lineTo(size.width * 0.65, size.height * 0.52)
      ..lineTo(size.width * 0.85, size.height * 0.60)
      ..lineTo(size.width, size.height * 0.57)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(mountainPath, mountainPaint);
    final ridge = Path()..moveTo(0, size.height * .76)
      ..lineTo(size.width * .19, size.height * .67)
      ..lineTo(size.width * .37, size.height * .73)
      ..lineTo(size.width * .61, size.height * .64)
      ..lineTo(size.width, size.height * .75)
      ..lineTo(size.width, size.height)..lineTo(0, size.height)..close();
    canvas.drawPath(ridge, Paint()..color = const Color(0xFF90ACDF));
    final city = Paint()..color = const Color(0xFF7898D1);
    for (int i = 0; i < 24; i++) {
      final w = size.width / 24;
      final h = 8.0 + (i % 5) * 5;
      canvas.drawRect(Rect.fromLTWH(i * w, size.height * .79 - h, w - 2, h), city);
    }


    // Nevado en cumbres
    final snowPath = Path()
      ..moveTo(size.width * 0.25, size.height * 0.56)
      ..lineTo(size.width * 0.19, size.height * 0.60)
      ..lineTo(size.width * 0.31, size.height * 0.60)
      ..close()
      ..moveTo(size.width * 0.65, size.height * 0.52)
      ..lineTo(size.width * 0.56, size.height * 0.57)
      ..lineTo(size.width * 0.73, size.height * 0.57)
      ..close();
    canvas.drawPath(snowPath, snowPaint);


    // Línea de Teleférico y cabina
    canvas.drawLine(
      Offset(0, size.height * 0.64),
      Offset(size.width, size.height * 0.72),
      cablePaint,
    );
    final cabinRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.72, size.height * 0.715),
        width: 24,
        height: 16,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(cabinRect, Paint()..color = AppConstants.azulPrimario.withValues(alpha: 0.65));
  }


  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
