import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Ribbed glass with a sun behind it. Until the shader is loaded, or where
/// shaders are unavailable, a plain gradient in the same colors stands in.
class Glass extends StatefulWidget {
  /// Rack position. Moving along the rack drifts the haze.
  final double drift;

  /// 0 is the orange sun, 1 the blue one.
  final double cool;

  /// Center of the sun as a fraction of the available space, from the top left.
  final Offset sun;

  const Glass({
    super.key,
    required this.drift,
    required this.cool,
    required this.sun,
  });

  static ui.FragmentProgram? _program;

  static Future<void> load() async {
    try {
      _program ??= await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    } catch (error) {
      debugPrint('Glass shader unavailable, using a gradient: $error');
    }
  }

  @override
  State<Glass> createState() => _GlassState();
}

class _GlassState extends State<Glass> {
  late final ui.FragmentShader? _shader = Glass._program?.fragmentShader();

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _GlassPainter(
            _shader,
            widget.drift,
            widget.cool,
            widget.sun,
          ),
        ),
      );
}

class _GlassPainter extends CustomPainter {
  final ui.FragmentShader? shader;
  final double drift;
  final double cool;
  final Offset sun;
  const _GlassPainter(this.shader, this.drift, this.cool, this.sun);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // The whole sun stays visible on a phone, unlike the wide hero.
    final radius = math.min(.325, size.width / size.height * .45);
    final shader = this.shader;
    final Shader fill;
    if (shader == null) {
      final core = Color.lerp(
        const Color(0xffff7a45),
        const Color(0xff4d7dff),
        cool,
      )!;
      final glow = Color.lerp(
        const Color(0xffffd2b8),
        const Color(0xffb8ccff),
        cool,
      )!;
      fill = RadialGradient(
        colors: [core, core, glow, const Color(0xffdce6fa)],
        stops: const [0, .5, .56, 1],
      ).createShader(
        Rect.fromCircle(
          center: Offset(sun.dx * size.width, sun.dy * size.height),
          radius: radius * size.height * 1.9,
        ),
      );
    } else {
      final values = [
        size.width,
        size.height,
        sun.dx,
        1 - sun.dy,
        radius,
        drift,
        cool,
        math.max(26.0, size.width / 32),
      ];
      for (var i = 0; i < values.length; i++) {
        shader.setFloat(i, values[i]);
      }
      fill = shader;
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = fill);
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      shader != old.shader ||
      drift != old.drift ||
      cool != old.cool ||
      sun != old.sun;
}
