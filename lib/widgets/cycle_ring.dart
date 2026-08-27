import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_strings.dart';
import '../models/app_theme_preset.dart';
import '../models/cycle_models.dart';
import '../providers/shop_provider.dart';

class CycleRing extends StatefulWidget {
  final WheelBoard board;
  final String? selectedId;
  final bool compact;
  final bool editing;
  final bool fortuneSpin;
  final String? hubHint;
  final String? hubName;
  final VoidCallback? onHubTap;
  final ValueChanged<WheelSegment>? onSegmentTap;
  final AppThemePreset? previewTheme;
  final CardStyle? previewSkin;

  const CycleRing({
    super.key,
    required this.board,
    this.selectedId,
    this.compact = false,
    this.editing = false,
    this.fortuneSpin = false,
    this.hubHint,
    this.hubName,
    this.onHubTap,
    this.onSegmentTap,
    this.previewTheme,
    this.previewSkin,
  });

  @override
  State<CycleRing> createState() => _CycleRingState();
}

class _CycleRingState extends State<CycleRing> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late Animation<double> _spin;
  String? _aimedId;
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _aimedId = _focusId;
    final rest = _targetTurn(widget.board);
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 780))
      ..addListener(() {
        if (mounted) setState(() {});
      });
    _spin = AlwaysStoppedAnimation(rest);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CycleRing old) {
    super.didUpdateWidget(old);
    final next = _targetTurn(widget.board);
    final id = _focusId;
    if (old.board.id != widget.board.id) {
      _aimedId = id;
      _spin = AlwaysStoppedAnimation(next);
      _ctrl.stop();
      _ctrl.reset();
      return;
    }
    if (id == _aimedId) return;
    _aimedId = id;
    if (widget.compact) {
      _spin = AlwaysStoppedAnimation(next);
      return;
    }
    final extra = widget.fortuneSpin ? (4 + _rng.nextInt(3)) : 0;
    final dest = _spinForward(_spin.value, next) - extra * math.pi * 2;
    _ctrl.duration = Duration(milliseconds: extra == 0 ? 720 : 1500 + extra * 280);
    _spin = Tween<double>(begin: _spin.value, end: dest).animate(
      CurvedAnimation(parent: _ctrl, curve: extra == 0 ? Curves.easeInOutCubic : Curves.easeOutCubic),
    );
    _ctrl.forward(from: 0);
  }

  String? get _focusId => widget.editing ? (widget.selectedId ?? widget.board.current?.id) : widget.board.current?.id;

  double _targetTurn(WheelBoard board) {
    final layout = _layoutOf(board);
    if (layout.isEmpty) return 0;
    final id = _focusId;
    for (final slice in layout) {
      if (slice.seg.id == id) return -slice.midFromStart;
    }
    return -layout.first.midFromStart;
  }

  /// Keep spinning the same way (counter-clockwise) so the next slice rises to 12 o'clock.
  double _spinForward(double from, double toNorm) {
    const twoPi = math.pi * 2;
    var dest = toNorm;
    dest += ((from - dest) / twoPi).floorToDouble() * twoPi;
    if (dest > from - 1e-8) dest -= twoPi;
    return dest;
  }

  List<_SliceLayout> _layoutOf(WheelBoard board) {
    final segs = board.segments;
    if (segs.isEmpty) return const [];
    final total = math.max(1, segs.fold<int>(0, (s, e) => s + e.weight));
    final out = <_SliceLayout>[];
    var start = 0.0;
    for (final seg in segs) {
      final sweep = (math.pi * 2) * (seg.weight / total);
      out.add(_SliceLayout(seg: seg, startFromZero: start, sweep: sweep));
      start += sweep;
    }
    return out;
  }

  WheelSegment? _sliceAtPointer(double turn) {
    final layout = _layoutOf(widget.board);
    if (layout.isEmpty) return null;
    var pos = -turn;
    const twoPi = math.pi * 2;
    pos %= twoPi;
    if (pos < 0) pos += twoPi;
    for (final slice in layout) {
      if (pos >= slice.startFromZero && pos < slice.startFromZero + slice.sweep) return slice.seg;
    }
    return layout.last.seg;
  }

  @override
  Widget build(BuildContext context) {
    CardStyle style;
    AppThemePreset preset;
    try {
      preset = widget.previewTheme ?? context.select<ShopProvider, AppThemePreset>((s) => s.activeTheme);
      style = widget.previewSkin ?? context.select<ShopProvider, CardStyle>((s) => s.activeCardStyle);
    } catch (_) {
      preset = widget.previewTheme ?? AppThemePresets.defaultPreset;
      style = widget.previewSkin ?? CardStyle.defaultStyle;
    }

    final turn = _spin.value;
    final top = _sliceAtPointer(turn);
    final layout = _layoutOf(widget.board);

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(constraints.maxWidth, constraints.maxHeight);
        final c = Offset(side / 2, side / 2);
        final rOut = side * 0.48;
        final rIn = side * (widget.compact ? 0.20 : 0.205);
        final rIcon = (rIn + rOut) * 0.46;
        final rLabel = rOut * 0.82;
        final hubSize = rIn * 2 - 8;

        return SizedBox(
          width: side,
          height: side,
          child: Stack(
            alignment: Alignment.center,
            children: [
              GestureDetector(
                onTapUp: widget.onSegmentTap == null ? null : (d) => _onSliceTap(d.localPosition, side, turn),
                child: CustomPaint(
                  size: Size.square(side),
                  painter: _RingPainter(
                    layout: layout,
                    preset: preset,
                    style: style,
                    compact: widget.compact,
                    editing: widget.editing,
                    turn: turn,
                  ),
                ),
              ),
              if (!widget.compact)
                for (final slice in layout)
                  ..._sliceMarks(slice, c, rIcon, rLabel, turn, side),
              if (!widget.compact)
                Positioned(
                  top: (side / 2 - rOut) - 6,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: preset.primaryLight,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: preset.primaryLight.withValues(alpha: 0.85), blurRadius: 12, spreadRadius: 1),
                      ],
                    ),
                  ),
                ),
              if (!widget.compact)
                _Hub(
                  size: hubSize,
                  name: _ctrl.isAnimating ? (top?.name ?? '') : (widget.hubName ?? top?.name ?? ''),
                  today: widget.editing ? '' : AppStrings.t(context, 'todayLabel'),
                  hint: widget.editing ? '' : (widget.hubHint ?? AppStrings.t(context, 'tapCenter')),
                  accent: preset.primary,
                  hubFill: preset.darkSurface,
                  showChevron: !widget.editing && widget.onHubTap != null,
                  onTap: widget.onHubTap == null
                      ? null
                      : () {
                          if (_ctrl.isAnimating) return;
                          HapticFeedback.selectionClick();
                          widget.onHubTap!();
                        },
                )
              else
                Container(
                  width: rIn * 2 - 4,
                  height: rIn * 2 - 4,
                  decoration: BoxDecoration(
                    color: preset.darkSurface,
                    shape: BoxShape.circle,
                    border: Border.all(color: preset.primary.withValues(alpha: 0.55), width: 2),
                    boxShadow: [
                      BoxShadow(color: preset.glowColor.withValues(alpha: 0.45), blurRadius: 16),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _sliceMarks(_SliceLayout slice, Offset c, double rIcon, double rLabel, double turn, double side) {
    final mid = -math.pi / 2 + turn + slice.midFromStart;
    final iconAt = Offset(c.dx + math.cos(mid) * rIcon, c.dy + math.sin(mid) * rIcon);
    final labelAt = Offset(c.dx + math.cos(mid) * rLabel, c.dy + math.sin(mid) * rLabel);
    final iconSize = side * 0.052;
    final labelW = side * 0.28;
    return [
      Positioned(
        left: iconAt.dx - iconSize,
        top: iconAt.dy - iconSize,
        width: iconSize * 2,
        height: iconSize * 2,
        child: IgnorePointer(
          child: Icon(slice.seg.icon, color: Colors.white, size: iconSize, shadows: const [
            Shadow(color: Color(0x88000000), blurRadius: 8),
          ]),
        ),
      ),
      Positioned(
        left: labelAt.dx - labelW / 2,
        top: labelAt.dy - side * 0.028,
        width: labelW,
        child: IgnorePointer(
          child: Text(
            slice.seg.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.nunito(
              fontSize: math.max(10, side * 0.032),
              fontWeight: FontWeight.w800,
              height: 1.05,
              color: Colors.white,
              shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 6, offset: Offset(0, 1))],
            ),
          ),
        ),
      ),
    ];
  }

  void _onSliceTap(Offset local, double side, double turn) {
    final layout = _layoutOf(widget.board);
    if (layout.isEmpty || widget.onSegmentTap == null) return;
    final c = Offset(side / 2, side / 2);
    final delta = local - c;
    final dist = delta.distance;
    if (dist < side * 0.24 || dist > side * 0.5) return;
    var a = math.atan2(delta.dy, delta.dx) + math.pi / 2 - turn;
    const twoPi = math.pi * 2;
    a %= twoPi;
    if (a < 0) a += twoPi;
    for (final slice in layout) {
      if (a >= slice.startFromZero && a < slice.startFromZero + slice.sweep) {
        widget.onSegmentTap!(slice.seg);
        return;
      }
    }
  }
}

class _SliceLayout {
  final WheelSegment seg;
  final double startFromZero;
  final double sweep;

  const _SliceLayout({required this.seg, required this.startFromZero, required this.sweep});

  double get midFromStart => startFromZero + sweep / 2;
}

class _Hub extends StatelessWidget {
  final double size;
  final String name;
  final String today;
  final String hint;
  final Color accent;
  final Color hubFill;
  final bool showChevron;
  final VoidCallback? onTap;

  const _Hub({
    required this.size,
    required this.name,
    required this.today,
    required this.hint,
    required this.accent,
    required this.hubFill,
    this.showChevron = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nameSize = (size * 0.12).clamp(12.0, 22.0);
    final todaySize = (size * 0.065).clamp(8.0, 12.0);
    final hintSize = (size * 0.048).clamp(7.0, 10.0);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Ink(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hubFill,
            border: Border.all(color: const Color(0xFF2A3A52), width: 1.2),
            boxShadow: [
              BoxShadow(color: accent.withValues(alpha: 0.16), blurRadius: 22),
              const BoxShadow(color: Color(0x99000000), blurRadius: 16, offset: Offset(0, 8)),
            ],
          ),
          child: ClipOval(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.1, vertical: size * 0.08),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: size * 0.78),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (today.isNotEmpty)
                        Text(
                          today,
                          style: GoogleFonts.nunito(
                            fontSize: todaySize,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                            color: accent,
                          ),
                        ),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          fontSize: nameSize,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.05,
                        ),
                      ),
                      if (hint.isNotEmpty)
                        Text(
                          hint,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(
                            fontSize: hintSize,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF8A93A3),
                            height: 1.15,
                          ),
                        ),
                      if (showChevron) Icon(Icons.keyboard_arrow_down_rounded, color: accent, size: (size * 0.1).clamp(12.0, 18.0)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final List<_SliceLayout> layout;
  final AppThemePreset preset;
  final CardStyle style;
  final bool compact;
  final bool editing;
  final double turn;

  _RingPainter({
    required this.layout,
    required this.preset,
    required this.style,
    required this.compact,
    required this.editing,
    required this.turn,
  });

  Color _sliceFill(Color raw) {
    var c = raw;
    if (preset.isPremium) c = Color.lerp(c, preset.primary, 0.5)!;
    if (style.glassEffect) c = Color.lerp(c, const Color(0xFFE8F4FF), 0.28)!;
    if (style.neonGlow) c = Color.lerp(c, Colors.white, 0.12)!;
    return c;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final rOut = size.shortestSide * 0.48;
    final rIn = size.shortestSide * (compact ? 0.20 : 0.205);
    if (layout.isEmpty) return;
    final glow = preset.glowColor;

    canvas.drawCircle(
      c,
      rOut + 10,
      Paint()
        ..color = glow.withValues(alpha: preset.isPremium || style.neonGlow ? 0.32 : 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawCircle(
      c,
      rOut + 5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = style.neonGlow ? 3.2 : 1.6
        ..color = (style.neonGlow ? glow : preset.primary).withValues(alpha: style.neonGlow ? 0.9 : 0.45),
    );

    var gap = compact ? 0.018 : 0.02;
    if (style.glassEffect) gap += 0.016;
    final shaderRect = Rect.fromCircle(center: c, radius: rOut);
    for (final slice in layout) {
      final fill = _sliceFill(slice.seg.color);
      final start = -math.pi / 2 + turn + slice.startFromZero;
      final path = _annulus(c, rOut, rIn, start, slice.sweep, gap);
      final inner = style.glassEffect ? Color.lerp(fill, Colors.white, 0.35)! : Color.lerp(fill, const Color(0xFF05080F), 0.42)!;
      final outer = style.glassEffect ? Color.lerp(fill, Colors.white, 0.18)! : Color.lerp(fill, Colors.white, 0.24)!;
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            colors: [inner, fill, outer],
            stops: const [0.40, 0.72, 1],
          ).createShader(shaderRect),
      );
      if (style.neonGlow) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..color = glow.withValues(alpha: 0.95)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = Colors.white.withValues(alpha: 0.75),
        );
      } else if (style.glassEffect) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Colors.white.withValues(alpha: 0.35),
        );
      } else {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0xFF05080F).withValues(alpha: 0.35),
        );
      }
      if (editing) {
        final edge = Offset(c.dx + math.cos(start) * rOut, c.dy + math.sin(start) * rOut);
        canvas.drawCircle(edge, 4.5, Paint()..color = Colors.white);
      }
    }

    canvas.drawCircle(c, rIn - 0.8, Paint()..color = preset.darkSurface);

    if (!compact) {
      final highlight = Rect.fromCircle(center: c, radius: rOut - 2.5);
      final gold = Color.lerp(preset.primary, preset.primaryLight, 0.55)!;
      canvas.drawArc(
        highlight,
        -math.pi / 2 - 0.32,
        0.64,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5
          ..strokeCap = StrokeCap.round
          ..color = gold.withValues(alpha: 0.95),
      );
      canvas.drawArc(
        highlight,
        -math.pi / 2 - 0.32,
        0.64,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..color = gold.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
  }

  Path _annulus(Offset c, double rOut, double rIn, double start, double sweep, double gap) {
    final a0 = start + gap / 2;
    final a1 = start + sweep - gap / 2;
    return Path()
      ..moveTo(c.dx + math.cos(a0) * rOut, c.dy + math.sin(a0) * rOut)
      ..arcTo(Rect.fromCircle(center: c, radius: rOut), a0, a1 - a0, false)
      ..arcTo(Rect.fromCircle(center: c, radius: rIn), a1, -(a1 - a0), false)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.turn != turn ||
      old.editing != editing ||
      old.style != style ||
      old.preset.id != preset.id ||
      old.layout.length != layout.length ||
      old.layout.map((s) => '${s.seg.id}:${s.seg.colorValue}:${s.seg.weight}').join() !=
          layout.map((s) => '${s.seg.id}:${s.seg.colorValue}:${s.seg.weight}').join();
}
