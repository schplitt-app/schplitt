import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/brand/mark_geometry.dart';

/// Schplitt's mark (docs/brand/README.md): a split coin with an S cut out
/// of it. Drawn in [color], the primary colour unless given. Decorative:
/// the name beside it says what it is.
class SchplittMark extends StatelessWidget {
  const SchplittMark({super.key, this.size = 32, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(color ?? Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 64, size.height / 64)
      ..drawPath(_path(markFull), Paint()..color = color)
      ..drawPath(
        _path(markShare),
        Paint()..color = color.withValues(alpha: color.a * markShareOpacity),
      );
  }

  static Path _path(MarkHalf half) {
    final hole = [
      for (var i = 0; i < half.hole.length; i += 2)
        Offset(half.hole[i], half.hole[i + 1]),
    ];
    return Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(half.start.dx, half.start.dy)
      ..arcToPoint(
        half.end,
        radius: const Radius.circular(markRadius),
        clockwise: half.clockwise,
      )
      ..close()
      ..addPolygon(hole, true);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.color != color;
}
