import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../models/cycle_models.dart';
import '../../providers/cycle_provider.dart';
import '../../widgets/cycle_ring.dart';
import 'build_wheel_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Text(AppStrings.t(context, 'navCategories'), style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 6),
          Text(AppStrings.t(context, 'appTagline'), style: GoogleFonts.nunito(color: muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          if (cycle.wheels.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                AppStrings.t(context, 'emptyWheelsBody'),
                style: GoogleFonts.nunito(color: muted, fontWeight: FontWeight.w600, height: 1.35),
              ),
            ),
          for (final board in cycle.wheels)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _WheelCard(
                board: board,
                selected: board.id == cycle.activeWheelId,
                onTap: () {
                  context.read<CycleProvider>().selectWheel(board.id);
                  AppTabs.goToday();
                },
                onEdit: () {
                  context.read<CycleProvider>().selectWheel(board.id);
                  Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const BuildWheelScreen()));
                },
              ),
            ),
          if (cycle.canAddWheel)
            OutlinedButton.icon(
              onPressed: () async {
                final name = await _nameSheet(context);
                if (name == null || !context.mounted) return;
                await context.read<CycleProvider>().addCustomWheel(name);
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(AppStrings.t(context, 'newWheel')),
            )
          else
            TextButton(
              onPressed: () => AppTabs.goShop(features: true),
              child: Text(AppStrings.t(context, 'boardLimit')),
            ),
        ],
      ),
    );
  }

  Future<String?> _nameSheet(BuildContext context) async {
    final ctrl = TextEditingController();
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: InputDecoration(labelText: AppStrings.t(ctx, 'newWheel')),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, ctrl.text),
                child: Text(AppStrings.t(ctx, 'save')),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WheelCard extends StatelessWidget {
  final WheelBoard board;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  const _WheelCard({required this.board, required this.selected, required this.onTap, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF1C2838) : const Color(0xFF182233),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CycleRing(board: board, compact: true, selectedId: board.current?.id),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(board.name, style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white)),
                    Text(
                      '${board.segments.length} slices  ·  ${AppStrings.t(context, 'nDays', {'n': '${board.intervalDays}'})}',
                      style: GoogleFonts.nunito(color: const Color(0xFF8A93A3), fontSize: 12),
                    ),
                    if (board.current != null)
                      Text(
                        '${AppStrings.t(context, 'todayLabel')}: ${board.current!.name}',
                        style: GoogleFonts.nunito(color: board.current!.color, fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                  ],
                ),
              ),
              IconButton(onPressed: onEdit, icon: const Icon(Icons.tune_rounded, color: Color(0xFF8A93A3))),
            ],
          ),
        ),
      ),
    );
  }
}
