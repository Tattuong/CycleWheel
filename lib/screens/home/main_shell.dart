import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../models/app_theme_preset.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/shop_provider.dart';
import '../../widgets/app_scaffold.dart';
import 'build_wheel_screen.dart';
import 'categories_screen.dart';
import 'history_screen.dart';
import 'insights_screen.dart';
import 'today_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  Future<void> _onAdd(BuildContext context) async {
    final cycle = context.read<CycleProvider>();
    if (cycle.active == null) {
      final board = await cycle.addCustomWheel('My wheel');
      if (board == null || !context.mounted) return;
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const BuildWheelScreen()));
      return;
    }
    if (!cycle.canAddSegment) {
      AppTabs.goShop(features: true);
      return;
    }
    await cycle.addSegment();
    if (!context.mounted) return;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const BuildWheelScreen()));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ShopProvider>().claimDailyReward();
    });
  }

  @override
  Widget build(BuildContext context) {
    context.select<ShopProvider, String>((s) => '${s.activeThemeId}|${s.activeBackgroundId}|${s.activeSkinId}');

    return ValueListenableBuilder<int>(
      valueListenable: AppTabs.index,
      builder: (context, raw, _) {
        final index = raw.clamp(0, 3);
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          resizeToAvoidBottomInset: false,
          body: FtrBackground(
            child: [
              const TodayScreen(),
              const CategoriesScreen(),
              const HistoryScreen(),
              const InsightsScreen(),
            ][index],
          ),
          bottomNavigationBar: _Dock(index: index, onAdd: () => _onAdd(context)),
        );
      },
    );
  }
}

class _Dock extends StatelessWidget {
  final int index;
  final VoidCallback onAdd;

  const _Dock({required this.index, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final ftr = context.ftrTheme;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 8),
          child: SizedBox(
            height: 62,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ftr.surfaceElevated,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: ftr.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Row(
                        children: [
                          _Item(icon: Icons.today_rounded, label: AppStrings.t(context, 'navToday'), selected: index == 0, onTap: () => AppTabs.goToday()),
                          _Item(icon: Icons.grid_view_rounded, label: AppStrings.t(context, 'navCategories'), selected: index == 1, onTap: () => AppTabs.goCategories()),
                          const SizedBox(width: 48),
                          _Item(icon: Icons.history_rounded, label: AppStrings.t(context, 'navHistory'), selected: index == 2, onTap: () => AppTabs.goHistory()),
                          _Item(icon: Icons.insights_rounded, label: AppStrings.t(context, 'navInsights'), selected: index == 3, onTap: () => AppTabs.goInsights()),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -16,
                  child: _AddButton(onTap: onAdd),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = context.ftrTheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).scaffoldBackgroundColor,
        ),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(primary, Colors.white, 0.28)!,
                primary,
              ],
            ),
            boxShadow: [
              BoxShadow(color: primary.withValues(alpha: 0.45), blurRadius: 10, offset: const Offset(0, 3)),
            ],
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Item({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ftr = context.ftrTheme;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected ? ftr.primary.withValues(alpha: 0.18) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: selected ? ftr.primary : ftr.navActive.withValues(alpha: 0.45)),
              const SizedBox(height: 2),
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? ftr.primary : const Color(0xFF8A93A3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
