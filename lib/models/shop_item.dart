import 'package:flutter/material.dart';

enum ShopItemType {
  theme,
  background,
  skin,
  feature,
  removeAds,
}

enum ShopItemCategory {
  themes,
  backgrounds,
  skins,
  features,
  premium,
}

class ShopItem {
  final String id;
  final String nameKey;
  final String descKey;
  final int price;
  final ShopItemType type;
  final ShopItemCategory category;
  final IconData icon;
  final bool oneTime;

  const ShopItem({
    required this.id,
    required this.nameKey,
    required this.descKey,
    required this.price,
    required this.type,
    required this.category,
    required this.icon,
    this.oneTime = true,
  });
}

class ShopCatalog {
  ShopCatalog._();

  static const String defaultThemeId = 'theme_default';
  static const String defaultBackgroundId = 'bg_default';
  static const String defaultSkinId = 'skin_default';

  static bool isDefaultId(String id) =>
      id == defaultThemeId || id == defaultBackgroundId || id == defaultSkinId;

  static const List<ShopItem> items = [
    ShopItem(
      id: defaultThemeId,
      nameKey: 'shopThemeDefault',
      descKey: 'shopThemeDefaultDesc',
      price: 0,
      type: ShopItemType.theme,
      category: ShopItemCategory.themes,
      icon: Icons.grid_view_rounded,
    ),
    ShopItem(
      id: defaultBackgroundId,
      nameKey: 'shopBgDefault',
      descKey: 'shopBgDefaultDesc',
      price: 0,
      type: ShopItemType.background,
      category: ShopItemCategory.backgrounds,
      icon: Icons.crop_square_rounded,
    ),
    ShopItem(
      id: defaultSkinId,
      nameKey: 'shopSkinDefault',
      descKey: 'shopSkinDefaultDesc',
      price: 0,
      type: ShopItemType.skin,
      category: ShopItemCategory.skins,
      icon: Icons.texture_outlined,
    ),
    ShopItem(
      id: 'remove_ads',
      nameKey: 'shopRemoveAds',
      descKey: 'shopRemoveAdsDesc',
      price: 500,
      type: ShopItemType.removeAds,
      category: ShopItemCategory.premium,
      icon: Icons.block_outlined,
    ),
    ShopItem(
      id: 'theme_emerald',
      nameKey: 'shopThemeEmerald',
      descKey: 'shopThemeEmeraldDesc',
      price: 450,
      type: ShopItemType.theme,
      category: ShopItemCategory.themes,
      icon: Icons.eco_outlined,
    ),
    ShopItem(
      id: 'theme_gold',
      nameKey: 'shopThemeGold',
      descKey: 'shopThemeGoldDesc',
      price: 550,
      type: ShopItemType.theme,
      category: ShopItemCategory.themes,
      icon: Icons.star_outline_rounded,
    ),
    ShopItem(
      id: 'theme_midnight',
      nameKey: 'shopThemeMidnight',
      descKey: 'shopThemeMidnightDesc',
      price: 650,
      type: ShopItemType.theme,
      category: ShopItemCategory.themes,
      icon: Icons.dark_mode_outlined,
    ),
    ShopItem(
      id: 'bg_forest',
      nameKey: 'shopBgForest',
      descKey: 'shopBgForestDesc',
      price: 150,
      type: ShopItemType.background,
      category: ShopItemCategory.backgrounds,
      icon: Icons.forest_outlined,
    ),
    ShopItem(
      id: 'bg_aurora',
      nameKey: 'shopBgAurora',
      descKey: 'shopBgAuroraDesc',
      price: 180,
      type: ShopItemType.background,
      category: ShopItemCategory.backgrounds,
      icon: Icons.auto_awesome_outlined,
    ),
    ShopItem(
      id: 'bg_sunset',
      nameKey: 'shopBgSunset',
      descKey: 'shopBgSunsetDesc',
      price: 180,
      type: ShopItemType.background,
      category: ShopItemCategory.backgrounds,
      icon: Icons.wb_twilight_outlined,
    ),
    ShopItem(
      id: 'skin_soft',
      nameKey: 'shopSkinSoft',
      descKey: 'shopSkinSoftDesc',
      price: 150,
      type: ShopItemType.skin,
      category: ShopItemCategory.skins,
      icon: Icons.rounded_corner,
    ),
    ShopItem(
      id: 'skin_neon',
      nameKey: 'shopSkinNeon',
      descKey: 'shopSkinNeonDesc',
      price: 200,
      type: ShopItemType.skin,
      category: ShopItemCategory.skins,
      icon: Icons.bolt_outlined,
    ),
    ShopItem(
      id: 'feat_double_coins',
      nameKey: 'shopFeatDoubleCoins',
      descKey: 'shopFeatDoubleCoinsDesc',
      price: 450,
      type: ShopItemType.feature,
      category: ShopItemCategory.features,
      icon: Icons.monetization_on_outlined,
    ),
    ShopItem(
      id: 'feat_focus_plus',
      nameKey: 'shopFeatFocus',
      descKey: 'shopFeatFocusDesc',
      price: 280,
      type: ShopItemType.feature,
      category: ShopItemCategory.features,
      icon: Icons.donut_large_outlined,
    ),
    ShopItem(
      id: 'feat_habit_plus',
      nameKey: 'shopFeatHabits',
      descKey: 'shopFeatHabitsDesc',
      price: 260,
      type: ShopItemType.feature,
      category: ShopItemCategory.features,
      icon: Icons.add_circle_outline,
    ),
    ShopItem(
      id: 'feat_spaces',
      nameKey: 'shopFeatSpaces',
      descKey: 'shopFeatSpacesDesc',
      price: 220,
      type: ShopItemType.feature,
      category: ShopItemCategory.features,
      icon: Icons.today_outlined,
    ),
    ShopItem(
      id: 'feat_cockpit_plus',
      nameKey: 'shopFeatCockpit',
      descKey: 'shopFeatCockpitDesc',
      price: 300,
      type: ShopItemType.feature,
      category: ShopItemCategory.features,
      icon: Icons.insights_outlined,
    ),
    ShopItem(
      id: 'feat_note_vault',
      nameKey: 'shopFeatVault',
      descKey: 'shopFeatVaultDesc',
      price: 180,
      type: ShopItemType.feature,
      category: ShopItemCategory.features,
      icon: Icons.push_pin_outlined,
    ),
  ];

  static ShopItem? find(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
