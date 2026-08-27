import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/navigation/app_navigator.dart';
import '../../core/services/iap_config_service.dart';
import '../../models/app_theme_preset.dart';
import '../../models/cycle_models.dart';
import '../../models/shop_item.dart';
import '../../providers/shop_provider.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/cycle_ring.dart';
import '../../widgets/coin_balance_chip.dart';
import '../../widgets/coin_purchase_sheet.dart';

enum ShopRewardsTab { themes, backgrounds, skins, features }

class ShopScreen extends StatefulWidget {
  final ShopRewardsTab? initialTab;

  const ShopScreen({super.key, this.initialTab});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late ShopRewardsTab _tab;
  late final PageController _pager;
  int _page = 0;

  static const _moons = [
    (ShopRewardsTab.themes, 'shopMenuThemes', Icons.palette_outlined),
    (ShopRewardsTab.backgrounds, 'shopMenuBackgrounds', Icons.texture_outlined),
    (ShopRewardsTab.skins, 'shopMenuSkins', Icons.auto_awesome_outlined),
    (ShopRewardsTab.features, 'shopMissions', Icons.auto_awesome_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab ??
        (AppTabs.shopFeatures.value ? ShopRewardsTab.features : ShopRewardsTab.themes);
    _pager = PageController(viewportFraction: 0.86);
    AppTabs.shopFeatures.addListener(_onShopTab);
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToActive());
  }

  void _onShopTab() {
    if (!mounted || !AppTabs.shopFeatures.value) return;
    setState(() => _tab = ShopRewardsTab.features);
  }

  @override
  void dispose() {
    AppTabs.shopFeatures.removeListener(_onShopTab);
    _pager.dispose();
    super.dispose();
  }

  List<ShopItem> _itemsFor(ShopRewardsTab tab) {
    return ShopCatalog.items.where((item) {
      return switch (tab) {
        ShopRewardsTab.themes => item.category == ShopItemCategory.themes,
        ShopRewardsTab.backgrounds => item.category == ShopItemCategory.backgrounds,
        ShopRewardsTab.skins => item.category == ShopItemCategory.skins,
        ShopRewardsTab.features =>
          item.category == ShopItemCategory.features || item.category == ShopItemCategory.premium,
      };
    }).toList();
  }

  void _selectTab(ShopRewardsTab tab, ShopProvider shop) {
    final items = _itemsFor(tab);
    final activeId = switch (tab) {
      ShopRewardsTab.themes => shop.activeThemeId,
      ShopRewardsTab.backgrounds => shop.activeBackgroundId,
      ShopRewardsTab.skins => shop.activeSkinId,
      ShopRewardsTab.features => '',
    };
    final i = items.indexWhere((e) => e.id == activeId);
    setState(() {
      _tab = tab;
      _page = i < 0 ? 0 : i;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || tab == ShopRewardsTab.features) return;
      if (_pager.hasClients) _pager.jumpToPage(_page);
    });
  }

  void _jumpToActive() {
    if (!mounted) return;
    _selectTab(_tab, context.read<ShopProvider>());
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    final items = _itemsFor(_tab);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: FtrBackground(
        child: SafeArea(
          child: Column(
            children: [
              _TopBar(shop: shop),
              const SizedBox(height: 8),
              _MoonRow(
                tab: _tab,
                moons: _moons,
                onSelect: (t) => _selectTab(t, shop),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _tab == ShopRewardsTab.features
                      ? _MissionDeck(key: const ValueKey('missions'), shop: shop, items: items)
                      : _LookStage(
                          key: ValueKey(_tab),
                          shop: shop,
                          items: items,
                          page: _page,
                          pager: _pager,
                          onPage: (i) => setState(() => _page = i),
                        ),
                ),
              ),
              const _FuelDock(),
              if (!shop.isBillingDisabled)
                TextButton(
                  onPressed: shop.restorePurchases,
                  child: Text(
                    AppStrings.t(context, 'restorePurchases'),
                    style: GoogleFonts.nunito(color: muted, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                )
              else
                const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final ShopProvider shop;
  const _TopBar({required this.shop});

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
      child: Row(
        children: [
          if (Navigator.canPop(context))
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: Icon(Icons.close_rounded, color: ink),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t(context, 'shopMarket'),
                  style: GoogleFonts.playfairDisplay(
                    color: ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                  ),
                ),
                Text(
                  AppStrings.t(context, 'shopTagline'),
                  style: GoogleFonts.nunito(color: muted, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          CoinBalanceChip(
            variant: CoinChipVariant.header,
            onTap: shop.isBillingDisabled ? () {} : () => CoinPurchaseSheet.show(context),
          ),
        ],
      ),
    );
  }
}

class _MoonRow extends StatelessWidget {
  final ShopRewardsTab tab;
  final List<(ShopRewardsTab, String, IconData)> moons;
  final ValueChanged<ShopRewardsTab> onSelect;

  const _MoonRow({required this.tab, required this.moons, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final moon in moons)
            _Moon(
              label: AppStrings.t(context, moon.$2),
              icon: moon.$3,
              selected: tab == moon.$1,
              onTap: () => onSelect(moon.$1),
            ),
        ],
      ),
    );
  }
}

class _Moon extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _Moon({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: selected ? 52 : 44,
            height: selected ? 52 : 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? primary : Colors.white.withValues(alpha: 0.78),
              border: Border.all(
                color: selected ? primary : AppColors.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Icon(icon, size: selected ? 22 : 18, color: selected ? onPrimary : muted),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? ink : muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _LookStage extends StatelessWidget {
  final ShopProvider shop;
  final List<ShopItem> items;
  final int page;
  final PageController pager;
  final ValueChanged<int> onPage;

  const _LookStage({
    super.key,
    required this.shop,
    required this.items,
    required this.page,
    required this.pager,
    required this.onPage,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final item = items[page.clamp(0, items.length - 1)];
    final look = ShopLook.of(context, item);
    final owned = shop.ownsItem(item.id);
    final active = ShopActions.isActive(shop, item);
    final status = shop.configStatus;
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: pager,
            itemCount: items.length,
            onPageChanged: onPage,
            itemBuilder: (context, i) {
              return _TrayPreview(item: items[i], selected: i == page);
            },
          ),
        ),
        Text(
          AppStrings.t(context, item.nameKey),
          textAlign: TextAlign.center,
          style: GoogleFonts.playfairDisplay(color: ink, fontSize: 26, fontWeight: FontWeight.w700, height: 1.1),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            AppStrings.t(context, item.descKey),
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(color: muted, fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 16),
        _Cta(
          owned: owned,
          active: active,
          price: item.price,
          busy: shop.isPurchasing,
          onTap: () {
            if (!owned) {
              ShopActions.buy(context, shop, item);
            } else if (ShopActions.canApply(item) && !active) {
              ShopActions.apply(context, shop, item);
            }
          },
        ),
        if (status == IapConfigStatus.timeout || status == IapConfigStatus.networkError)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              AppStrings.t(context, status == IapConfigStatus.timeout ? 'configTimeout' : 'configNetworkError'),
              style: GoogleFonts.nunito(color: muted, fontSize: 11),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < items.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: i == page ? 16 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i == page ? look.core : AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _TrayPreview extends StatelessWidget {
  final ShopItem item;
  final bool selected;
  const _TrayPreview({required this.item, required this.selected});

  static final _demo = WheelTemplates.starters().first;

  @override
  Widget build(BuildContext context) {
    final theme = item.type == ShopItemType.theme ? AppThemePresets.get(item.id) : null;
    final skin = item.type == ShopItemType.skin ? CardStyle.get(item.id) : null;
    final bg = item.type == ShopItemType.background ? AppBackground.get(item.id) : null;
    final paper = item.type == ShopItemType.theme && theme != null
        ? BoxDecoration(gradient: theme.shopPreviewGradient, borderRadius: BorderRadius.circular(28))
        : bg != null && bg.id != ShopCatalog.defaultBackgroundId
            ? BoxDecoration(gradient: bg.gradient, borderRadius: BorderRadius.circular(28))
            : BoxDecoration(
                color: const Color(0xFF121A2A).withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(28),
                border: skin?.neonGlow == true
                    ? Border.all(color: const Color(0xFFF4C430).withValues(alpha: 0.7), width: 1.4)
                    : skin?.glassEffect == true
                        ? Border.all(color: Colors.white.withValues(alpha: 0.28))
                        : null,
              );

    return AnimatedScale(
      duration: const Duration(milliseconds: 220),
      scale: selected ? 1 : 0.9,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
        child: DecoratedBox(
          decoration: paper,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: IgnorePointer(
              child: CycleRing(
                compact: true,
                board: _demo,
                previewTheme: theme,
                previewSkin: skin,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cta extends StatelessWidget {
  final bool owned;
  final bool active;
  final int price;
  final bool busy;
  final VoidCallback onTap;

  const _Cta({
    required this.owned,
    required this.active,
    required this.price,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final label = !owned
        ? '${AppStrings.t(context, 'shopUnlock')}  $price'
        : active
            ? AppStrings.t(context, 'shopInOrbit')
            : AppStrings.t(context, 'shopSetOrbit');
    final gold = !owned;
    return GestureDetector(
      onTap: busy || active ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(
          color: active
              ? Colors.white.withValues(alpha: 0.55)
              : gold
                  ? AppColors.coin
                  : primary,
          borderRadius: BorderRadius.circular(999),
          border: active ? Border.all(color: AppColors.border) : null,
          boxShadow: active
              ? null
              : [
                  BoxShadow(
                    color: (gold ? AppColors.coin : primary).withValues(alpha: 0.35),
                    blurRadius: 18,
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!owned) const Icon(Icons.monetization_on_rounded, size: 18, color: AppColors.onGold),
            if (!owned) const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: active
                    ? muted
                    : gold
                        ? AppColors.onGold
                        : onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionDeck extends StatelessWidget {
  final ShopProvider shop;
  final List<ShopItem> items;
  const _MissionDeck({super.key, required this.shop, required this.items});

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final primary = Theme.of(context).colorScheme.primary;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        final owned = shop.ownsItem(item.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: owned ? null : () => ShopActions.buy(context, shop, item),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: const Color(0xFF182233),
                border: Border(
                  left: BorderSide(color: owned ? primary : AppColors.coin, width: 3),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    (i + 1).toString().padLeft(2, '0'),
                    style: GoogleFonts.nunito(
                      color: muted.withValues(alpha: 0.55),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(item.icon, color: owned ? primary : AppColors.coin, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.t(context, item.nameKey),
                          style: GoogleFonts.nunito(color: ink, fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        Text(
                          AppStrings.t(context, item.descKey),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.nunito(color: muted, fontSize: 12, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    owned ? AppStrings.t(context, 'unlocked') : '${item.price}',
                    style: GoogleFonts.nunito(
                      color: owned ? primary : AppColors.coin,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FuelDock extends StatefulWidget {
  const _FuelDock();

  @override
  State<_FuelDock> createState() => _FuelDockState();
}

class _FuelDockState extends State<_FuelDock> {
  bool _daily = false;
  bool _spin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    final shop = context.read<ShopProvider>();
    final daily = await shop.hasClaimedDailyToday();
    final spin = await shop.hasSpunToday();
    if (!mounted) return;
    setState(() {
      _daily = daily;
      _spin = spin;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopProvider>();
    final ink = Theme.of(context).colorScheme.onSurface;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF182233),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(Icons.local_dining_rounded, color: Theme.of(context).colorScheme.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppStrings.t(context, 'shopFuel'),
              style: GoogleFonts.nunito(color: ink, fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FuelBtn(
                    label: _daily ? AppStrings.t(context, 'dailyClaimed') : AppStrings.t(context, 'claimDaily'),
                    dim: _daily,
                    onTap: _daily
                        ? null
                        : () async {
                            await shop.claimDailyReward();
                            if (mounted) _refresh();
                          },
                  ),
                  const SizedBox(width: 6),
                  _FuelBtn(
                    label: _spin ? AppStrings.t(context, 'dailyClaimed') : AppStrings.t(context, 'spinNow'),
                    dim: _spin,
                    onTap: _spin
                        ? null
                        : () async {
                            await shop.spinDailyWheel();
                            if (mounted) _refresh();
                          },
                  ),
                  if (!shop.isBillingDisabled) ...[
                    const SizedBox(width: 6),
                    _FuelBtn(
                      label: AppStrings.t(context, 'shopRefuel'),
                      dim: false,
                      accent: true,
                      onTap: () => CoinPurchaseSheet.show(context),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FuelBtn extends StatelessWidget {
  final String label;
  final bool dim;
  final bool accent;
  final VoidCallback? onTap;

  const _FuelBtn({required this.label, required this.dim, this.accent = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final ink = Theme.of(context).colorScheme.onSurface;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: accent ? primary : Colors.white.withValues(alpha: dim ? 0.4 : 0.95),
          borderRadius: BorderRadius.circular(999),
          border: accent ? null : Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: accent ? onPrimary : ink.withValues(alpha: dim ? 0.4 : 0.9),
          ),
        ),
      ),
    );
  }
}

class ShopLook {
  final Color core;
  final Color mid;
  final Color deep;
  final Color glow;

  const ShopLook({required this.core, required this.mid, required this.deep, required this.glow});

  @override
  bool operator ==(Object other) =>
      other is ShopLook && other.core == core && other.mid == mid && other.deep == deep;

  @override
  int get hashCode => Object.hash(core, mid, deep);

  static ShopLook of(BuildContext context, ShopItem item) {
    if (item.type == ShopItemType.theme) {
      final p = AppThemePresets.get(item.id);
      return ShopLook(core: p.primaryLight, mid: p.primary, deep: p.darkBackground, glow: p.glowColor);
    }
    if (item.type == ShopItemType.background) {
      final bg = AppBackground.get(item.id);
      final colors = bg.gradient.colors;
      return ShopLook(
        core: colors.length > 2 ? colors[2] : colors.last,
        mid: colors.first,
        deep: colors.length > 1 ? colors[1] : colors.first,
        glow: colors.first,
      );
    }
    if (item.type == ShopItemType.skin) {
      final skin = CardStyle.get(item.id);
      return ShopLook(
        core: skin.accentColor,
        mid: Theme.of(context).colorScheme.primary,
        deep: AppColors.primaryMuted,
        glow: skin.accentColor,
      );
    }
    final primary = Theme.of(context).colorScheme.primary;
    return ShopLook(
      core: Theme.of(context).colorScheme.secondary,
      mid: primary,
      deep: AppColors.primaryMuted,
      glow: primary,
    );
  }
}

class ShopActions {
  static bool isActive(ShopProvider shop, ShopItem item) {
    return switch (item.type) {
      ShopItemType.theme => shop.activeThemeId == item.id,
      ShopItemType.background => shop.activeBackgroundId == item.id,
      ShopItemType.skin => shop.activeSkinId == item.id,
      _ => false,
    };
  }

  static bool canApply(ShopItem item) =>
      item.type == ShopItemType.theme || item.type == ShopItemType.background || item.type == ShopItemType.skin;

  static Future<void> apply(BuildContext context, ShopProvider shop, ShopItem item) async {
    switch (item.type) {
      case ShopItemType.theme:
        await shop.selectTheme(item.id);
      case ShopItemType.background:
        await shop.selectBackground(item.id);
      case ShopItemType.skin:
        await shop.selectSkin(item.id);
      default:
        break;
    }
    if (context.mounted) AppToast.show(context, title: AppStrings.t(context, 'applied'));
  }

  static void buy(BuildContext context, ShopProvider shop, ShopItem item) {
    if (item.type == ShopItemType.removeAds &&
        !shop.isBillingDisabled &&
        shop.billing.removeAdsProduct != null &&
        !shop.hasRemoveAds) {
      shop.buyRemoveAdsViaBilling().then((ok) {
        if (!context.mounted) return;
        if (ok) {
          AppToast.show(context, title: AppStrings.t(context, 'openingBilling'));
        } else if (shop.lastMessage != null) {
          AppToast.show(context, title: AppStrings.t(context, shop.lastMessage!));
        }
      });
      return;
    }
    final result = shop.buyWithCoins(item.id);
    switch (result) {
      case ShopPurchaseResult.success:
        AppToast.show(
          context,
          title: AppStrings.t(context, item.type == ShopItemType.removeAds ? 'removeAdsUnlocked' : 'purchaseSuccess'),
        );
      case ShopPurchaseResult.insufficientCoins:
        AppToast.show(context, title: AppStrings.t(context, 'insufficientCoins'));
        if (!shop.isBillingDisabled) CoinPurchaseSheet.show(context);
      case ShopPurchaseResult.alreadyOwned:
        AppToast.show(context, title: AppStrings.t(context, 'alreadyOwned'));
      default:
        AppToast.show(context, title: AppStrings.t(context, 'purchaseFailed'));
    }
  }
}
