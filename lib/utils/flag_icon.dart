import 'dart:math' as math;
import 'package:flutter/material.dart';

class FlagIcon extends StatelessWidget {
  final String code;
  final double width;
  final double height;

  const FlagIcon(this.code, {super.key, this.width = 28, this.height = 20});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.35), width: 0.8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3.2),
        child: CustomPaint(painter: _FlagPainter(code)),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  final String code;
  _FlagPainter(this.code);

  Paint _p(int hex) => Paint()..color = Color(hex);

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    switch (code) {
      case 'id':
        c.drawRect(Rect.fromLTWH(0, 0, w, h / 2), _p(0xFFCE1126));
        c.drawRect(Rect.fromLTWH(0, h / 2, w, h / 2), _p(0xFFFFFFFF));
        break;
      case 'en':
        for (int i = 0; i < 7; i++) {
          c.drawRect(Rect.fromLTWH(0, i * h / 7, w, h / 7 + 0.5), _p(i.isEven ? 0xFFB22234 : 0xFFFFFFFF));
        }
        c.drawRect(Rect.fromLTWH(0, 0, w * 0.45, h * 0.57), _p(0xFF3C3B6E));
        for (int r = 0; r < 3; r++) {
          for (int col = 0; col < 3; col++) {
            c.drawCircle(Offset(w * (0.09 + col * 0.13), h * (0.12 + r * 0.16)), 0.9, _p(0xFFFFFFFF));
          }
        }
        break;
      case 'ms':
        for (int i = 0; i < 7; i++) {
          c.drawRect(Rect.fromLTWH(0, i * h / 7, w, h / 7 + 0.5), _p(i.isEven ? 0xFFCC0001 : 0xFFFFFFFF));
        }
        c.drawRect(Rect.fromLTWH(0, 0, w * 0.48, h * 0.57), _p(0xFF010066));
        c.drawCircle(Offset(w * 0.19, h * 0.28), h * 0.17, _p(0xFFFFCC00));
        c.drawCircle(Offset(w * 0.23, h * 0.28), h * 0.14, _p(0xFF010066));
        c.drawCircle(Offset(w * 0.34, h * 0.28), h * 0.07, _p(0xFFFFCC00));
        break;
      case 'ar':
        c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(0xFF006C35));
        c.drawRect(Rect.fromLTWH(w * 0.2, h * 0.36, w * 0.6, h * 0.12), _p(0xFFFFFFFF));
        c.drawRect(Rect.fromLTWH(w * 0.25, h * 0.62, w * 0.5, h * 0.07), _p(0xFFFFFFFF));
        break;
      case 'zh':
        c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(0xFFDE2910));
        c.drawCircle(Offset(w * 0.22, h * 0.28), h * 0.13, _p(0xFFFFDE00));
        for (final o in [Offset(0.38, 0.16), Offset(0.44, 0.25), Offset(0.44, 0.36), Offset(0.38, 0.44)]) {
          c.drawCircle(Offset(w * o.dx, h * o.dy), h * 0.045, _p(0xFFFFDE00));
        }
        break;
      case 'ja':
        c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(0xFFFFFFFF));
        c.drawCircle(Offset(w / 2, h / 2), h * 0.30, _p(0xFFBC002D));
        break;
      case 'ko':
        c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(0xFFFFFFFF));
        final rect = Rect.fromCircle(center: Offset(w / 2, h / 2), radius: h * 0.25);
        c.drawArc(rect, math.pi, math.pi, true, _p(0xFFCD2E3A));
        c.drawArc(rect, 0, math.pi, true, _p(0xFF0047A0));
        final bar = _p(0xFF111111);
        for (final pos in [Offset(0.18, 0.24), Offset(0.74, 0.24), Offset(0.18, 0.72), Offset(0.74, 0.72)]) {
          c.drawRect(Rect.fromLTWH(w * pos.dx, h * pos.dy, w * 0.09, h * 0.08), bar);
        }
        break;
      case 'es':
        c.drawRect(Rect.fromLTWH(0, 0, w, h * 0.25), _p(0xFFAA151B));
        c.drawRect(Rect.fromLTWH(0, h * 0.25, w, h * 0.50), _p(0xFFF1BF00));
        c.drawRect(Rect.fromLTWH(0, h * 0.75, w, h * 0.25), _p(0xFFAA151B));
        break;
      case 'fr':
        c.drawRect(Rect.fromLTWH(0, 0, w / 3, h), _p(0xFF002395));
        c.drawRect(Rect.fromLTWH(w / 3, 0, w / 3, h), _p(0xFFFFFFFF));
        c.drawRect(Rect.fromLTWH(w * 2 / 3, 0, w / 3 + 0.5, h), _p(0xFFED2939));
        break;
      case 'de':
        c.drawRect(Rect.fromLTWH(0, 0, w, h / 3), _p(0xFF000000));
        c.drawRect(Rect.fromLTWH(0, h / 3, w, h / 3), _p(0xFFDD0000));
        c.drawRect(Rect.fromLTWH(0, h * 2 / 3, w, h / 3 + 0.5), _p(0xFFFFCE00));
        break;
      default:
        c.drawRect(Rect.fromLTWH(0, 0, w, h), _p(0xFF0F766E));
    }
  }

  @override
  bool shouldRepaint(covariant _FlagPainter old) => old.code != code;
}
