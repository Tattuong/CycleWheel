import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../models/cycle_models.dart';
import '../../providers/cycle_provider.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final stats = cycle.stats();
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final entries = stats.byName.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final max = entries.isEmpty ? 1 : entries.first.value;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Text(AppStrings.t(context, 'navInsights'), style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(context, 'streak', {'n': '${cycle.streak}'}),
            style: GoogleFonts.nunito(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF182233), borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.t(context, 'greatVariety'), style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  Text(AppStrings.t(context, 'noHistory'), style: GoogleFonts.nunito(color: muted))
                else
                  for (final e in entries.take(8))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          SizedBox(width: 88, child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.w700))),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: e.value / max,
                                minHeight: 8,
                                backgroundColor: const Color(0xFF121A2A),
                                color: WheelPalette.colors[e.key.hashCode.abs() % WheelPalette.colors.length],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('${e.value}', style: GoogleFonts.nunito(color: muted, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final board in cycle.wheels)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFF182233), borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    Icon(Icons.donut_large_rounded, color: board.current?.color ?? muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(board.name, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white)),
                          Text(
                            '${board.current?.name ?? '—'}  ·  ${AppStrings.t(context, 'nDays', {'n': '${board.intervalDays}'})}',
                            style: GoogleFonts.nunito(color: muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
