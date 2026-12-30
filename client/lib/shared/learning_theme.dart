import 'dart:math' as math;

import 'package:flutter/material.dart';

const sky = Color(0xffeff7ff);
const ocean = Color(0xff1656ad);
const navy = Color(0xff142d52);
const mintInk = Color(0xff086548);

ThemeData learningTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: ocean).copyWith(
    primary: ocean,
    onPrimary: Colors.white,
    surface: Colors.white,
    surfaceContainerLow: Colors.white,
    onSurface: navy,
    secondaryContainer: const Color(0xffdbeaff),
    onSecondaryContainer: navy,
  );
  final base = ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: sky,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xfff6faff),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        color: ocean, fontWeight: FontWeight.bold,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        color: navy, fontWeight: FontWeight.bold,
      ),
    ),
  );
}

/// Profiles are decorative. The enclosing button supplies the accessible name.
class ProfilePicture extends StatelessWidget {
  const ProfilePicture({super.key, required this.sun, required this.size});

  final bool sun;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: _SkyFriend(sun),
        ),
      );
}

class _SkyFriend extends CustomPainter {
  const _SkyFriend(this.sun);
  final bool sun;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    final paint = Paint()..strokeCap = StrokeCap.round;
    if (sun) {
      paint
        ..color = const Color(0xffc06300)
        ..strokeWidth = 5;
      for (var i = 0; i < 12; i++) {
        final ray = Offset.fromDirection(i * math.pi / 6);
        canvas.drawLine(const Offset(50, 50) + ray * 39,
            const Offset(50, 50) + ray * 46, paint);
      }
      canvas.drawCircle(const Offset(50, 50), 33,
          paint..color = const Color(0xffffc43d));
    } else {
      final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(const Rect.fromLTWH(8, 7, 84, 84)),
        Path()..addOval(const Rect.fromLTWH(43, -8, 66, 66)),
      );
      canvas.drawPath(moon, paint..color = const Color(0xff5746ae));
      canvas.drawCircle(const Offset(69, 24), 7, paint..color = ocean);
      canvas.drawCircle(const Offset(84, 40), 4, paint);
    }
    canvas.translate(sun ? 50 : 37, sun ? 48 : 56);
    paint.color = sun ? navy : Colors.white;
    canvas.drawCircle(const Offset(-11, 0), 3, paint);
    canvas.drawCircle(const Offset(11, 0), 3, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawArc(const Rect.fromLTWH(-8, 0, 16, 14), .3, math.pi - .6,
        false, paint);
  }

  @override
  bool shouldRepaint(_SkyFriend oldDelegate) => oldDelegate.sun != sun;
}
