import 'package:flutter/material.dart';

/// CycleWheel — deep navy, ember orange, saturated slices.
class AppColors {
  static const Color primary = Color(0xFFF26B2C);
  static const Color primaryLight = Color(0xFFFF9A62);
  static const Color primarySoft = Color(0xFF3A2218);
  static const Color primaryMuted = Color(0xFFC24E1C);

  static const Color accent = Color(0xFF2EC4B6);
  static const Color accentLight = Color(0xFF7EE8DC);
  static const Color accentDeep = Color(0xFF6B4FE0);
  static const Color success = Color(0xFF3DDC97);
  static const Color successDeep = Color(0xFF1FA971);
  static const Color warning = Color(0xFFF4C430);
  static const Color error = Color(0xFFE85D4C);
  static const Color coin = Color(0xFFFFC14A);
  static const Color onGold = Color(0xFF3B1408);

  static const List<Color> subjects = [
    Color(0xFFF26B2C),
    Color(0xFF2A9B8F),
    Color(0xFFE6B325),
    Color(0xFF6B4FE0),
    Color(0xFF3B6FE0),
    Color(0xFF5A3DA8),
  ];

  static const Color background = Color(0xFFF4EEE8);
  static const Color surface = Color(0xFFFFF8F2);
  static const Color surfaceElevated = Color(0xFFFFFCF8);
  static const Color surfaceVariant = Color(0xFFE8DDD4);
  static const Color border = Color(0xFF2A3548);
  static const Color borderBright = Color(0xFFF26B2C);

  static const Color textPrimary = Color(0xFF1A2433);
  static const Color textSecondary = Color(0xFF6B7384);
  static const Color textMuted = Color(0xFF8A93A3);
  static const Color onPrimary = Color(0xFFFFF8F2);
  static const Color onSurface = Color(0xFFE8EEF8);
  static const Color onSurfaceVariant = Color(0xFF9AA6BC);

  static const Color navBar = Color(0xFF121A28);
  static const Color navActive = primary;
  static const Color navInactive = Color(0xFF7A8496);

  static const Color darkBackground = Color(0xFF07101C);
  static const Color darkSurface = Color(0xFF121A2A);
  static const Color darkCard = Color(0xFF182233);
  static const Color trueBlack = Color(0xFF05080F);
  static const Color darkInk = Color(0xFFE8EEF8);

  static const Color lightBackground = background;
  static const Color lightSurface = surface;
  static const Color lightPrimaryTint = Color(0xFFFFE4D6);
  static const Color lightWarmTint = Color(0xFFF8EEE6);
  static const Color lightTextPrimary = Color(0xFF1A2433);

  static const Color salon = Color(0xFF121A2A);
  static const Color salonCard = Color(0xFF182233);
  static const Color salonLine = Color(0xFF2A3548);

  static const List<Color> papers = [
    Color(0xFF121A2A),
    Color(0xFF182233),
    Color(0xFF1C2838),
    Color(0xFF15202E),
  ];

  static const List<Color> extraPapers = [
    Color(0xFF101828),
    Color(0xFF1A2234),
    Color(0xFF162030),
  ];

  static Color paperAt(int index, {bool extras = false}) {
    final all = extras ? [...papers, ...extraPapers] : papers;
    if (all.isEmpty) return surface;
    return all[index % all.length];
  }

  static Color brand(BuildContext context) => Theme.of(context).colorScheme.primary;

  static Color page(BuildContext context) => Theme.of(context).scaffoldBackgroundColor;

  static Color brandSoft(BuildContext context) =>
      Color.lerp(page(context), brand(context), 0.16) ?? primarySoft;

  static Color sheet(BuildContext context) => Theme.of(context).colorScheme.surface;

  static Color ink(BuildContext context) => Theme.of(context).colorScheme.onSurface;

  static Color muted(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? onSurfaceVariant : textSecondary;

  static Color card(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (Theme.of(context).brightness == Brightness.light) {
      return Color.lerp(Colors.white, scheme.surface, 0.35) ?? Colors.white;
    }
    return scheme.surface;
  }

  static Color line(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? salonLine : const Color(0xFFD9C8B6);

  static Color navBarColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurface : Colors.white;

  static Color paper(BuildContext context, int index) {
    if (Theme.of(context).brightness == Brightness.dark) return paperAt(index);
    return const [
      Color(0xFFFFF8F2),
      Color(0xFFF8EEE6),
      Color(0xFFFFE4D6),
    ][index % 3];
  }

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF121A2A), Color(0xFF07101C)],
  );

  static const LinearGradient gameGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0E1624), Color(0xFF07101C)],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9A62), Color(0xFFF26B2C), Color(0xFFC24E1C)],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7EE8DC), Color(0xFF2EC4B6)],
  );

  static const LinearGradient goldShimmer = LinearGradient(
    colors: [Color(0xFFFFC14A), Color(0xFFE6B325)],
  );

  static const LinearGradient shopPromoGradient = LinearGradient(
    colors: [Color(0xFF182233), Color(0xFF121A2A)],
  );

  static const LinearGradient vipGoldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFC14A), Color(0xFFF26B2C), Color(0xFFC24E1C)],
  );

  static const LinearGradient shopVipHeroGradient = LinearGradient(
    colors: [Color(0xFF182233), Color(0xFF07101C)],
  );

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF7EE8DC), Color(0xFF2EC4B6)],
  );

  static const LinearGradient cardGlow = LinearGradient(
    colors: [Color(0xFF1C2838), Color(0xFF121A2A)],
  );

  static List<BoxShadow> softShadow({double opacity = 0.22}) => [
        BoxShadow(
          color: const Color(0xFF02040A).withValues(alpha: opacity),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];
}
