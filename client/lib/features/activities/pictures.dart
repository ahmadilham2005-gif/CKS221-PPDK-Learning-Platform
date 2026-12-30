import 'package:flutter/material.dart';

/// Vector pictures stay crisp without a font download or an image service.
class Picture extends StatelessWidget {
  const Picture(this.label, {super.key, this.size = 92});
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _Drawing(label)),
  );
}

class _Drawing extends CustomPainter {
  const _Drawing(this.label);
  final String label;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    const ink = Color(0xff163750),
        water = Color(0xff38b8ed),
        foam = Color(0xffd6f6ff),
        skin = Color(0xffffbe82),
        pink = Color(0xffff869b),
        green = Color(0xff38b38a);
    final border = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    void draw(Path p, Color color) {
      canvas.drawPath(p, Paint()..color = color);
      canvas.drawPath(p, border);
    }

    void dot(double x, double y, double r, Color color) => draw(
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
      color,
    );
    void box(double x, double y, double w, double h, double r, Color color) =>
        draw(
          Path()..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, w, h),
              Radius.circular(r),
            ),
          ),
          color,
        );
    void line(double x, double y, double a, double b) =>
        canvas.drawLine(Offset(x, y), Offset(a, b), border);
    void drop(double x, double y) => draw(
      Path()
        ..moveTo(x, y)
        ..relativeCubicTo(-24, 32, 24, 32, 0, 0)
        ..close(),
      water,
    );
    void palm() => draw(
      Path()
        ..moveTo(14, 62)
        ..lineTo(31, 62)
        ..lineTo(47, 51)
        ..quadraticBezierTo(62, 45, 56, 58)
        ..lineTo(49, 65)
        ..lineTo(84, 57)
        ..quadraticBezierTo(98, 57, 89, 69)
        ..lineTo(60, 87)
        ..lineTo(15, 87)
        ..close(),
      skin,
    );
    switch (label) {
      case 'Apple':
        line(50, 37, 43, 12);
        draw(
          Path()
            ..moveTo(48, 27)
            ..quadraticBezierTo(51, 4, 76, 10)
            ..quadraticBezierTo(72, 29, 48, 27),
          green,
        );
        draw(
          Path()
            ..moveTo(50, 34)
            ..cubicTo(-6, 9, 11, 103, 50, 88)
            ..cubicTo(89, 103, 106, 9, 50, 34),
          const Color(0xfff45458),
        );
        canvas.drawLine(
          const Offset(30, 53),
          const Offset(34, 46),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round,
        );
      case 'Ball':
        dot(50, 50, 40, const Color(0xffff993e));
        line(10, 50, 90, 50);
        line(50, 10, 50, 90);
        for (final x in [20.0, 80.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, 24)
              ..quadraticBezierTo(100 - x, 50, x, 76),
            border,
          );
        }
      case 'Soap':
        box(15, 43, 71, 40, 17, pink);
        box(25, 49, 50, 16, 8, const Color(0xffffced7));
        dot(36, 29, 10, foam);
        dot(59, 19, 7, foam);
        dot(73, 34, 5, foam);
      case 'Wet hands':
        palm();
        drop(24, 25);
        drop(49, 12);
        drop(74, 25);
      case 'Rinse':
        box(10, 9, 57, 16, 6, water);
        box(51, 19, 20, 10, 3, water);
        palm();
        for (final x in [54.0, 62.0, 70.0]) {
          canvas.drawLine(
            Offset(x, 33),
            Offset(x, 64),
            Paint()
              ..color = water
              ..strokeWidth = 5,
          );
        }
        dot(37, 60, 7, foam);
        dot(26, 51, 5, foam);
      case 'Dry':
        line(7, 18, 93, 18);
        box(19, 13, 62, 75, 6, const Color(0xffffcd65));
        line(20, 70, 80, 70);
        line(20, 77, 80, 77);
        line(30, 24, 30, 52);
      case 'Scrub':
        palm();
        canvas.save();
        canvas.translate(100, 105);
        canvas.rotate(3.14159);
        palm();
        canvas.restore();
        dot(35, 51, 9, foam);
        dot(56, 48, 12, foam);
        dot(74, 52, 6, foam);
      case 'Finish':
        dot(50, 50, 39, green);
        line(28, 50, 43, 66);
        line(43, 66, 74, 33);
    }
  }

  @override
  bool shouldRepaint(_Drawing oldDelegate) => oldDelegate.label != label;
}
