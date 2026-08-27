import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../models/cycle_models.dart';
import '../../providers/cycle_provider.dart';

const _teal = Color(0xFF2EC4B6);
const _orange = Color(0xFFF26B2C);
const _purple = Color(0xFF7B5CFF);
const _card = Color(0xFF182233);
const _hub = Color(0xFF0B1522);

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _wheelId;

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final window = cycle.historyWindow;
    final events = _windowEvents(cycle, window);
    final board = _boardOf(cycle);
    final stats = _statsOf(events, window, hasWheel: board != null);
    final upcoming = _projectUpcoming(
      board,
      events.isEmpty ? (board?.segments.length ?? 0).clamp(0, 8) : math.min(8, stats.upcoming),
    );
    final slots = events.isEmpty ? upcoming : [...events, ...upcoming];
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => AppTabs.goToday(),
                icon: Icon(Icons.arrow_back_rounded, color: ink),
              ),
              Expanded(
                child: Text(
                  AppStrings.t(context, 'navHistory'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w800, color: ink),
                ),
              ),
              IconButton(
                onPressed: () => _pickWheel(context, cycle),
                icon: Icon(Icons.tune_rounded, color: ink),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
            child: _OverviewCard(stats: stats, muted: muted),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 340,
            child: _OrbitChart(
              slots: slots,
              totalLabel: AppStrings.t(context, 'totalRotations', {'n': '${stats.window}'}),
              completedLabel: '${AppStrings.t(context, 'completed').toUpperCase()}  ${stats.completed}',
              skippedLabel: '${AppStrings.t(context, 'skipped').toUpperCase()}  ${stats.skipped}',
              upcomingLabel: '${AppStrings.t(context, 'upcoming').toUpperCase()}  ${stats.upcoming}',
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _InsightCard(stats: stats, muted: muted),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              AppStrings.t(context, 'recentRotations'),
              style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: muted),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _RecentList(events: events.reversed.take(20).toList()),
          ),
        ],
      ),
    );
  }

  WheelBoard? _boardOf(CycleProvider cycle) {
    if (_wheelId == null) return cycle.active;
    for (final w in cycle.wheels) {
      if (w.id == _wheelId) return w;
    }
    return cycle.active;
  }

  List<RotationEvent> _windowEvents(CycleProvider cycle, int window) {
    final all = [
      for (final e in cycle.history)
        if (_wheelId == null || e.wheelId == _wheelId) e,
    ];
    if (all.length <= window) return all;
    return all.sublist(all.length - window);
  }

  HistoryStats _statsOf(List<RotationEvent> events, int window, {required bool hasWheel}) {
    var completed = 0, skipped = 0;
    final byName = <String, int>{};
    for (final e in events) {
      if (e.status == RotationStatus.completed) completed++;
      if (e.status == RotationStatus.skipped) skipped++;
      byName[e.segmentName] = (byName[e.segmentName] ?? 0) + 1;
    }
    return HistoryStats(
      completed: completed,
      skipped: skipped,
      upcoming: hasWheel ? (window - events.length).clamp(0, window) : 0,
      window: window,
      byName: byName,
    );
  }

  List<RotationEvent> _projectUpcoming(WheelBoard? board, int count) {
    if (board == null || board.segments.isEmpty || count <= 0) return const [];
    final segs = board.segments;
    var i = board.activeIndex;
    final out = <RotationEvent>[];
    for (var n = 0; n < count; n++) {
      final s = segs[i % segs.length];
      i++;
      out.add(
        RotationEvent(
          id: 'up_$n',
          wheelId: board.id,
          segmentId: s.id,
          segmentName: s.name,
          colorValue: s.colorValue,
          iconCodePoint: s.iconCodePoint,
          dateKey: '',
          status: RotationStatus.upcoming,
        ),
      );
    }
    return out;
  }

  Future<void> _pickWheel(BuildContext context, CycleProvider cycle) async {
    final picked = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.all_inclusive_rounded, color: Colors.white),
                title: Text(AppStrings.t(ctx, 'allWheels'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white)),
                onTap: () => Navigator.pop(ctx, ''),
              ),
              for (final board in cycle.wheels)
                ListTile(
                  leading: Icon(board.current?.icon ?? Icons.donut_large_rounded, color: board.current?.color ?? Colors.white),
                  title: Text(board.name, style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: Colors.white)),
                  onTap: () => Navigator.pop(ctx, board.id),
                ),
            ],
          ),
        );
      },
    );
    if (!mounted || picked == null) return;
    setState(() => _wheelId = picked.isEmpty ? null : picked);
  }
}

class _OverviewCard extends StatelessWidget {
  final HistoryStats stats;
  final Color muted;
  const _OverviewCard({required this.stats, required this.muted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2A3A52)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t(context, 'balanceOverview'),
                  style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: muted),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.t(context, 'lastN', {'n': '${stats.window}'}),
                  style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600, color: muted),
                ),
                const SizedBox(height: 10),
                _StatLine(icon: Icons.check_circle_outline_rounded, color: _teal, label: AppStrings.t(context, 'completed'), value: '${stats.completed}'),
                _StatLine(icon: Icons.reply_rounded, color: _orange, label: AppStrings.t(context, 'skipped'), value: '${stats.skipped}'),
                _StatLine(icon: Icons.schedule_rounded, color: _purple, label: AppStrings.t(context, 'upcoming'), value: '${stats.upcoming}'),
              ],
            ),
          ),
          SizedBox(
            width: 96,
            height: 96,
            child: CustomPaint(
              painter: _GaugePainter(value: stats.onTrack),
              child: Center(
                child: Text(
                  '${(stats.onTrack * 100).round()}%\n${AppStrings.t(context, 'onTrack')}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white, height: 1.15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _StatLine({required this.icon, required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: GoogleFonts.nunito(fontSize: 11, color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 0.4),
            ),
          ),
          Text(value, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: color, fontSize: 16)),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final HistoryStats stats;
  final Color muted;
  const _InsightCard({required this.stats, required this.muted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF2A3A52)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, size: 16, color: Color(0xFFF4C430)),
              const SizedBox(width: 6),
              Text(
                AppStrings.t(context, 'insight'),
                style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(AppStrings.t(context, 'greatVariety'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.bar_chart_rounded, size: 16, color: _teal),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  stats.topName == null
                      ? AppStrings.t(context, 'noHistory')
                      : AppStrings.t(context, 'mostFrequent', {
                          'name': stats.topName!,
                          'pct': '${(stats.topShare() * 100).round()}',
                        }),
                  style: GoogleFonts.nunito(color: muted, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrbitChart extends StatelessWidget {
  final List<RotationEvent> slots;
  final String totalLabel;
  final String completedLabel;
  final String skippedLabel;
  final String upcomingLabel;

  const _OrbitChart({
    required this.slots,
    required this.totalLabel,
    required this.completedLabel,
    required this.skippedLabel,
    required this.upcomingLabel,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(constraints.maxWidth, constraints.maxHeight);
        return SizedBox(
          width: side,
          height: side,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(side),
                painter: _OrbitPainter(slots: slots),
                child: const SizedBox.expand(),
              ),
              Container(
                width: side * 0.28,
                height: side * 0.28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _hub,
                  border: Border.all(color: const Color(0xFF2A3A52)),
                  boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 16)],
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      totalLabel,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 4,
                top: side * 0.38,
                child: _Pill(color: _teal, text: completedLabel),
              ),
              Positioned(
                left: 4,
                top: side * 0.18,
                child: _Pill(color: _purple, text: upcomingLabel),
              ),
              Positioned(
                left: 4,
                bottom: side * 0.28,
                child: _Pill(color: _orange, text: skippedLabel),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  final Color color;
  final String text;
  const _Pill({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(99),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 10)],
      ),
      child: Text(text, style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.4)),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  const _GaugePainter({required this.value});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2 - 8;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = const Color(0xFF2A3548),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value.clamp(0, 1),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = _teal,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) => old.value != value;
}

class _OrbitPainter extends CustomPainter {
  final List<RotationEvent> slots;
  const _OrbitPainter({required this.slots});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 8) return;
    final c = Offset(size.width / 2, size.height / 2);
    final maxR = size.shortestSide / 2;
    final cells = slots.isEmpty ? 12 : slots.length;
    _ring(canvas, c, maxR * 0.96, maxR * 0.78, RotationStatus.upcoming, _purple, cells, icons: true);
    _ring(canvas, c, maxR * 0.74, maxR * 0.56, RotationStatus.completed, _teal, cells, icons: true);
    _ring(canvas, c, maxR * 0.52, maxR * 0.36, RotationStatus.skipped, _orange, cells, icons: true);
    _dottedAxis(canvas, c, maxR);
  }

  void _ring(
    Canvas canvas,
    Offset c,
    double rOut,
    double rIn,
    RotationStatus status,
    Color color,
    int cells, {
    required bool icons,
  }) {
    final midR = (rOut + rIn) / 2;
    final thickness = rOut - rIn;
    final rect = Rect.fromCircle(center: c, radius: midR);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..color = color.withValues(alpha: 0.16),
    );
    if (slots.isEmpty) return;
    const gap = 0.03;
    final sweep = (math.pi * 2) / cells;
    var start = -math.pi / 2;
    for (var i = 0; i < cells; i++) {
      final e = slots[i % slots.length];
      final on = e.status == status;
      canvas.drawArc(
        rect,
        start + gap / 2,
        math.max(0.02, sweep - gap),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.butt
          ..color = on ? color : color.withValues(alpha: 0.10),
      );
      if (on && icons && sweep > 0.14) {
        final mid = start + sweep / 2;
        final at = Offset(c.dx + math.cos(mid) * midR, c.dy + math.sin(mid) * midR);
        _paintIcon(
          canvas,
          status == RotationStatus.skipped ? Icons.reply_rounded : e.icon,
          at,
          math.min(15, thickness * 0.55),
        );
      }
      start += sweep;
    }
  }

  void _dottedAxis(Canvas canvas, Offset c, double maxR) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.22);
    const step = 7.0;
    for (var y = c.dy - maxR; y < c.dy + maxR; y += step) {
      if ((y - c.dy).abs() < maxR * 0.14) continue;
      canvas.drawCircle(Offset(c.dx, y), 1.3, paint);
    }
    canvas.drawCircle(Offset(c.dx, c.dy - maxR * 0.96), 4, Paint()..color = const Color(0xFFF4C430));
  }

  void _paintIcon(Canvas canvas, IconData icon, Offset at, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: size,
          fontFamily: icon.fontFamily ?? 'MaterialIcons',
          package: icon.fontPackage,
          color: Colors.white,
          shadows: const [Shadow(color: Color(0x88000000), blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) => old.slots != slots;
}

class _RecentList extends StatelessWidget {
  final List<RotationEvent> events;
  const _RecentList({required this.events});

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Text(AppStrings.t(context, 'noHistory'), style: GoogleFonts.nunito(color: const Color(0xFF8A93A3)));
    }
    return Column(
      children: [
        for (final e in events)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF2A3A52)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: e.color.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(e.icon, color: e.color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.segmentName, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white)),
                        Text(
                          e.dateKey.isEmpty ? AppStrings.t(context, 'queued') : e.dateKey,
                          style: GoogleFonts.nunito(fontSize: 11, color: const Color(0xFF8A93A3)),
                        ),
                      ],
                    ),
                  ),
                  _StatusChip(status: e.status),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final RotationStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      RotationStatus.completed => (_teal, AppStrings.t(context, 'completed')),
      RotationStatus.skipped => (_orange, AppStrings.t(context, 'skipped')),
      RotationStatus.upcoming => (_purple, AppStrings.t(context, 'upcoming')),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(99)),
      child: Text(label, style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
    );
  }
}
