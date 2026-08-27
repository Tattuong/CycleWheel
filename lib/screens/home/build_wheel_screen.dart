import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../models/cycle_models.dart';
import '../../providers/cycle_provider.dart';
import '../../widgets/cycle_ring.dart';

class BuildWheelScreen extends StatelessWidget {
  const BuildWheelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final board = cycle.active;
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final selected = cycle.selectedSegment;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: board == null
            ? const SizedBox.shrink()
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                    child: Row(
                      children: [
                        IconButton(onPressed: () => Navigator.maybePop(context), icon: Icon(Icons.arrow_back_rounded, color: ink)),
                        Expanded(
                          child: Text(
                            AppStrings.t(context, 'buildWheel'),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 18, color: ink),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.maybePop(context),
                          icon: Icon(Icons.check_rounded, color: Theme.of(context).colorScheme.secondary),
                        ),
                      ],
                    ),
                  ),
                  Text(AppStrings.t(context, 'tapSegment'), style: GoogleFonts.nunito(color: muted, fontSize: 12, fontWeight: FontWeight.w600)),
                  Text(AppStrings.t(context, 'dragHint'), style: GoogleFonts.nunito(color: muted, fontSize: 11)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: CycleRing(
                        board: board,
                        selectedId: selected?.id ?? board.current?.id,
                        editing: true,
                        onSegmentTap: (s) => context.read<CycleProvider>().selectSegment(s.id),
                      ),
                    ),
                  ),
                  if (selected != null) _Editor(segment: selected, cycle: cycle),
                ],
              ),
      ),
    );
  }
}

class _Editor extends StatefulWidget {
  final WheelSegment segment;
  final CycleProvider cycle;
  const _Editor({required this.segment, required this.cycle});

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.segment.name);
  }

  @override
  void didUpdateWidget(covariant _Editor old) {
    super.didUpdateWidget(old);
    if (old.segment.id != widget.segment.id) {
      _name.text = widget.segment.name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _commit(WheelSegment next) => widget.cycle.updateSegment(next);

  @override
  Widget build(BuildContext context) {
    final seg = widget.segment;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      decoration: const BoxDecoration(
        color: Color(0xFF121A2A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            onSubmitted: (v) => _commit(seg.copyWith(name: v)),
            onEditingComplete: () => _commit(seg.copyWith(name: _name.text)),
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: Colors.white),
            decoration: InputDecoration(
              labelText: AppStrings.t(context, 'segmentName'),
              filled: true,
              fillColor: const Color(0xFF182233),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(AppStrings.t(context, 'color'), style: GoogleFonts.nunito(color: const Color(0xFF8A93A3), fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final c in WheelPalette.colors)
                        GestureDetector(
                          onTap: () => _commit(seg.copyWith(colorValue: c.value)),
                          child: Container(
                            width: 26,
                            height: 26,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(color: seg.colorValue == c.value ? Colors.white : Colors.transparent, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(AppStrings.t(context, 'icon'), style: GoogleFonts.nunito(color: const Color(0xFF8A93A3), fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final icon in WheelPalette.icons)
                        IconButton(
                          onPressed: () => _commit(seg.copyWith(iconCodePoint: icon.codePoint)),
                          icon: Icon(icon, color: seg.iconCodePoint == icon.codePoint ? Colors.white : const Color(0xFF8A93A3)),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Text(AppStrings.t(context, 'weight'), style: GoogleFonts.nunito(color: const Color(0xFF8A93A3), fontWeight: FontWeight.w700)),
              IconButton(onPressed: () => _commit(seg.copyWith(weight: seg.weight - 1)), icon: const Icon(Icons.remove_rounded)),
              Text('${seg.weight}', style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: Colors.white)),
              IconButton(onPressed: () => _commit(seg.copyWith(weight: seg.weight + 1)), icon: const Icon(Icons.add_rounded)),
              const Spacer(),
              IconButton(onPressed: () => widget.cycle.moveSegment(seg.id, -1), icon: const Icon(Icons.keyboard_arrow_up_rounded)),
              IconButton(onPressed: () => widget.cycle.moveSegment(seg.id, 1), icon: const Icon(Icons.keyboard_arrow_down_rounded)),
            ],
          ),
          Row(
            children: [
              TextButton(
                onPressed: () => widget.cycle.deleteSegment(seg.id),
                child: Text(AppStrings.t(context, 'deleteSegment')),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () {
                  if (!widget.cycle.canAddSegment) {
                    AppTabs.goShop(features: true);
                    return;
                  }
                  widget.cycle.addSegment();
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(AppStrings.t(context, 'addSegment')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
