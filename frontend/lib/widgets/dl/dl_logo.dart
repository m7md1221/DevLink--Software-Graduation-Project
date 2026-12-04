import '../../l10n/language.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/dl_context.dart';

/// The DevLink mark: a code bracket and a curve that meet as a "D".
/// Painted from the same 64-unit geometry as assets/brand/logo.svg, so no SVG package is needed.
class DLLogo extends StatelessWidget {
  final double size;

  /// One colour, no tile: for places where colour is not available or would compete.
  final bool mono;
  final Color? monoColor;

  const DLLogo({super.key, this.size = 32, this.mono = false, this.monoColor});

  @override
  Widget build(BuildContext context) {
    final glyph = mono ? (monoColor ?? context.cs.onSurface) : context.cs.onPrimary;
    return Semantics(
      label: tr('DevLink'),
      image: true,
      excludeSemantics: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _LogoPainter(
          tile: mono ? null : context.cs.primary,
          bracket: glyph,
          curve: mono ? glyph : context.dl.brandAccent,
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color? tile;
  final Color bracket;
  final Color curve;

  _LogoPainter({required this.tile, required this.bracket, required this.curve});

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 64;
    canvas.scale(u);
    if (tile != null) {
      canvas.drawRRect(RRect.fromLTRBR(0, 0, 64, 64, const Radius.circular(14)), Paint()..color = tile!);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // The bracket: M25 17 H18 V47 H25.
    canvas.drawPath(
      Path()
        ..moveTo(25, 17)
        ..lineTo(18, 17)
        ..lineTo(18, 47)
        ..lineTo(25, 47),
      stroke..color = bracket,
    );
    // The curve: a half circle of radius 15 around (31, 32), from the top to the bottom.
    canvas.drawArc(Rect.fromCircle(center: const Offset(31, 32), radius: 15), -math.pi / 2, math.pi, false, stroke..color = curve);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.tile != tile || old.bracket != bracket || old.curve != curve;
}
