import 'package:flutter/material.dart';

import 'package:quoin/src/core/theme/quoin_colors.dart';

class QuoinMark extends StatelessWidget {
  const QuoinMark({super.key, this.extent = 72});

  final double extent;

  @override
  Widget build(BuildContext context) {
    final c = QuoinColors.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(extent),
        painter: _MarkPainter(tile: c.accent, ink: c.onAccent),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.tile, required this.ink});

  final Color tile;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32);
    final fill = Paint()..color = tile;
    canvas.drawRRect(
      RRect.fromLTRBR(0, 0, 32, 32, const Radius.circular(9)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(9.25, 9.25, 22.75, 22.75, const Radius.circular(3.5)),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawRect(const Rect.fromLTWH(18, 18, 10, 10), fill);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.tile != tile || old.ink != ink;
}
