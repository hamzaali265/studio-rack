// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Line icons in the portfolio's style: a 24 unit grid, 2 unit strokes and
/// round caps and joins.
enum Glyph { bag, back, close, check, plus, minus, trash }

class GlyphIcon extends StatelessWidget {
  final Glyph glyph;
  final double size;
  const GlyphIcon(this.glyph, {super.key, this.size = 21});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        // Inherits its color from the button around it, like Icon does.
        painter: _GlyphPainter(
          glyph,
          IconTheme.of(context).color ?? const Color(0xff171a21),
        ),
      );
}

class _GlyphPainter extends CustomPainter {
  final Glyph glyph;
  final Color color;
  const _GlyphPainter(this.glyph, this.color);

  static Path _path(Glyph glyph) {
    final p = Path();
    switch (glyph) {
      case Glyph.bag:
        p
          ..moveTo(5, 8)
          ..lineTo(19, 8)
          ..lineTo(20, 20.5)
          ..lineTo(4, 20.5)
          ..close()
          ..moveTo(8.5, 11)
          ..lineTo(8.5, 6.5)
          ..arcToPoint(
            const Offset(15.5, 6.5),
            radius: const Radius.circular(3.5),
          )
          ..lineTo(15.5, 11);
      case Glyph.back:
        p
          ..moveTo(19.5, 12)
          ..lineTo(4.5, 12)
          ..moveTo(11, 5.5)
          ..lineTo(4.5, 12)
          ..lineTo(11, 18.5);
      case Glyph.close:
        p
          ..moveTo(6, 6)
          ..lineTo(18, 18)
          ..moveTo(18, 6)
          ..lineTo(6, 18);
      case Glyph.check:
        p
          ..moveTo(4.5, 12.5)
          ..lineTo(9.5, 17.5)
          ..lineTo(19.5, 7);
      case Glyph.plus:
        p
          ..moveTo(12, 5.5)
          ..lineTo(12, 18.5)
          ..moveTo(5.5, 12)
          ..lineTo(18.5, 12);
      case Glyph.minus:
        p
          ..moveTo(5.5, 12)
          ..lineTo(18.5, 12);
      case Glyph.trash:
        p
          ..moveTo(4, 7)
          ..lineTo(20, 7)
          ..moveTo(9, 7)
          ..lineTo(9, 3.5)
          ..lineTo(15, 3.5)
          ..lineTo(15, 7)
          ..moveTo(6, 7)
          ..lineTo(7, 20.5)
          ..lineTo(17, 20.5)
          ..lineTo(18, 7);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      _path(glyph),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      glyph != old.glyph || color != old.color;
}
