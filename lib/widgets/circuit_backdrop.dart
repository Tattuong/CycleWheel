import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_theme_preset.dart';
import '../providers/shop_provider.dart';

class CircuitBackdrop extends StatelessWidget {
  final Widget child;
  const CircuitBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    AppThemePreset preset;
    try {
      preset = context.select<ShopProvider, AppThemePreset>((s) => s.activeTheme);
    } catch (_) {
      preset = AppThemePresets.defaultPreset;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final paper = isDark ? preset.darkBackground : preset.background;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: paper),
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _RingFieldPainter(color: preset.primary.withValues(alpha: isDark ? 0.14 : 0.10)),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _RingFieldPainter extends CustomPainter {
  final Color color;
  const _RingFieldPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final c = Offset(size.width * 0.5, size.height * 0.38);
    for (var r = 40.0; r < size.shortestSide; r += 56) {
      canvas.drawCircle(c, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingFieldPainter oldDelegate) => oldDelegate.color != color;
}
