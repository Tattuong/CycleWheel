import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../providers/cycle_provider.dart';
import '../../widgets/cycle_ring.dart';
import 'build_wheel_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final board = cycle.active;
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final primary = Theme.of(context).colorScheme.primary;
    final now = DateTime.now();
    final dateLabel = DateFormat('d MMM').format(now);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => AppTabs.goCategories(),
                  icon: Icon(Icons.menu_rounded, color: ink),
                ),
                Expanded(
                  child: Column(
                    children: [
                      RichText(
                        text: TextSpan(
                          style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w800, color: ink),
                          children: [
                            TextSpan(text: 'Cycle', style: TextStyle(color: primary)),
                            const TextSpan(text: 'Wheel'),
                          ],
                        ),
                      ),
                      Text(
                        'Today  •  $dateLabel',
                        style: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600, color: muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => AppTabs.goMore(),
                  icon: Icon(Icons.settings_outlined, color: ink),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (board != null)
              Text(
                '${AppStrings.t(context, 'todayRotation')}:  ${board.name}  (${AppStrings.t(context, 'everyNDays', {'n': '${board.intervalDays}'})})',
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: muted),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: board == null
                  ? _EmptyWheels(onCreate: () => _createFirstWheel(context))
                  : CycleRing(
                      board: board,
                      fortuneSpin: true,
                      hubName: cycle.hasPick ? board.current?.name : AppStrings.t(context, 'ready'),
                      hubHint: !cycle.hasPick
                          ? AppStrings.t(context, 'tapCenter')
                          : cycle.canSpin
                              ? AppStrings.t(context, 'readyToSpin')
                              : AppStrings.t(context, 'untilDate', {
                                  'date': DateFormat('d MMM').format(board.nextDate),
                                }),
                      onHubTap: () {
                        final c = context.read<CycleProvider>();
                        if (!c.canSpin) {
                          final until = DateFormat('d MMM').format(board.nextDate);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(AppStrings.t(context, 'pickLocked', {'date': until}))),
                          );
                          return;
                        }
                        c.completeToday();
                      },
                    ),
            ),
            if (board != null)
              Row(
                children: [
                  Expanded(
                    child: _InfoCard(
                      label: AppStrings.t(context, 'thisPick'),
                      title: cycle.hasPick ? (board.current?.name ?? '—') : AppStrings.t(context, 'ready'),
                      subtitle: !cycle.hasPick
                          ? AppStrings.t(context, 'spinFirst')
                          : cycle.canSpin
                              ? AppStrings.t(context, 'readyToSpin')
                              : AppStrings.t(context, 'heldUntil', {
                                  'date': DateFormat('d MMM').format(board.nextDate),
                                }),
                      icon: board.current?.icon ?? Icons.flag_rounded,
                      color: board.current?.color ?? primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _InfoCard(
                      label: AppStrings.t(context, 'interval'),
                      title: AppStrings.t(context, 'nDays', {'n': '${board.intervalDays}'}),
                      subtitle: !cycle.hasPick
                          ? AppStrings.t(context, 'tapToChange')
                          : cycle.canSpin
                              ? AppStrings.t(context, 'readyToSpin')
                              : AppStrings.t(context, 'daysLeft', {'n': '${board.daysLeft}'}),
                      icon: Icons.autorenew_rounded,
                      color: primary,
                      onTap: () => _editInterval(context, cycle),
                    ),
                  ),
                ],
              ),
            if (board != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.read<CycleProvider>().skipToday(),
                      child: Text(AppStrings.t(context, cycle.hasPick ? 'drawAgain' : 'skip')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const BuildWheelScreen())),
                      child: Text(AppStrings.t(context, 'buildWheel')),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _createFirstWheel(BuildContext context) async {
    final cycle = context.read<CycleProvider>();
    final board = await cycle.addCustomWheel('My wheel');
    if (board == null || !context.mounted) return;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const BuildWheelScreen()));
  }

  Future<void> _editInterval(BuildContext context, CycleProvider cycle) async {
    final board = cycle.active;
    if (board == null) return;
    var days = board.intervalDays;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppStrings.t(ctx, 'repeatEvery'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () => setLocal(() => days = (days - 1).clamp(cycle.minInterval, 14)),
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Text('$days', style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800)),
                      IconButton(
                        onPressed: () => setLocal(() => days = (days + 1).clamp(cycle.minInterval, 14)),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () {
                      context.read<CycleProvider>().setInterval(days);
                      Navigator.pop(ctx);
                    },
                    child: Text(AppStrings.t(ctx, 'save')),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _EmptyWheels extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyWheels({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final primary = Theme.of(context).colorScheme.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.donut_large_rounded, size: 72, color: primary.withValues(alpha: 0.85)),
            const SizedBox(height: 16),
            Text(
              AppStrings.t(context, 'emptyWheelsTitle'),
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.t(context, 'emptyWheelsBody'),
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w600, color: muted, height: 1.35),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onCreate,
              child: Text(AppStrings.t(context, 'createWheel')),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _InfoCard({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF182233),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: const Color(0xFF8A93A3))),
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white)),
                    Text(subtitle, style: GoogleFonts.nunito(fontSize: 11, color: const Color(0xFF8A93A3))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
