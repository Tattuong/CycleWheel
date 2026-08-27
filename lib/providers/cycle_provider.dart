import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/services/storage_service.dart';
import '../models/cycle_models.dart';
import 'shop_provider.dart';

class CycleProvider extends ChangeNotifier {
  static const _dataKey = 'cw_data_v2';
  static const _legacyDataKey = 'cw_wheels';
  static const _onboardKey = 'cw_onboarding_done';
  static const _activeKey = 'cw_active_wheel';
  static const _streakKey = 'cw_streak_days';
  static const _seedWheelIds = {
    'wheel_meals',
    'wheel_outfits',
    'wheel_chores',
    'wheel_study',
  };

  ShopProvider? _shop;
  bool _initialized = false;
  Timer? _widgetDebounce;
  final math.Random _rng = math.Random();

  bool onboardingComplete = false;
  List<WheelBoard> wheels = [];
  List<RotationEvent> history = [];
  Set<String> _streakDays = {};
  String? activeWheelId;
  String? selectedSegmentId;

  void bindShop(ShopProvider shop) {
    if (_shop == shop) return;
    _shop?.removeListener(_onShopChanged);
    _shop = shop;
    _shop!.addListener(_onShopChanged);
  }

  void _onShopChanged() {
    unawaited(pushHomeWidget());
    _emit();
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    onboardingComplete = await StorageService.instance.getBool(_onboardKey) ?? false;
    await StorageService.instance.remove(_legacyDataKey);
    await _load();
    final stripped = _stripSeededWheels();
    if (stripped) {
      if (wheels.isEmpty) {
        _streakDays = {};
        await StorageService.instance.remove(_streakKey);
        await StorageService.instance.remove(_activeKey);
      }
      await _save();
    }
    if (wheels.isEmpty) {
      activeWheelId = null;
    } else {
      activeWheelId ??= wheels.first.id;
    }
    _emit();
    unawaited(pushHomeWidget());
  }

  Future<void> completeOnboarding() async {
    onboardingComplete = true;
    await StorageService.instance.saveBool(_onboardKey, true);
    _emit();
  }

  int get maxSegments => _shop?.hasFocusPlus == true ? 8 : 6;
  int get maxWheels => _shop?.hasHabitPlus == true ? 6 : 4;
  int get minInterval => _shop?.hasSpaces == true ? 1 : 2;
  int get historyWindow => _shop?.hasCockpitPlus == true ? 90 : 30;
  bool get canAddSegment => (active?.segments.length ?? 0) < maxSegments;
  bool get canAddWheel => wheels.length < maxWheels;

  WheelBoard? get active {
    if (wheels.isEmpty) return null;
    for (final w in wheels) {
      if (w.id == activeWheelId) return w;
    }
    return wheels.first;
  }

  WheelSegment? get selectedSegment {
    final board = active;
    if (board == null || selectedSegmentId == null) return board?.current;
    for (final s in board.segments) {
      if (s.id == selectedSegmentId) return s;
    }
    return board.current;
  }

  int get streak {
    var n = 0;
    final now = DateTime.now();
    for (var i = 0; i < 60; i++) {
      final key = _dateKey(now.subtract(Duration(days: i)));
      if (_streakDays.contains(key)) {
        n++;
      } else if (i > 0) {
        break;
      }
    }
    return n;
  }

  List<RotationEvent> eventsForWindow() {
    final slice = history.length <= historyWindow ? history : history.sublist(history.length - historyWindow);
    return slice.reversed.toList();
  }

  HistoryStats stats() {
    final events = history.length <= historyWindow ? history : history.sublist(history.length - historyWindow);
    var completed = 0, skipped = 0;
    final byName = <String, int>{};
    for (final e in events) {
      if (e.status == RotationStatus.completed) completed++;
      if (e.status == RotationStatus.skipped) skipped++;
      byName[e.segmentName] = (byName[e.segmentName] ?? 0) + 1;
    }
    final upcoming = (historyWindow - events.length).clamp(0, historyWindow);
    return HistoryStats(
      completed: completed,
      skipped: skipped,
      upcoming: upcoming,
      window: historyWindow,
      byName: byName,
    );
  }

  void selectWheel(String id) {
    activeWheelId = id;
    selectedSegmentId = active?.current?.id;
    unawaited(_persist());
  }

  void selectSegment(String? id) {
    selectedSegmentId = id;
    _emit();
  }

  bool get hasPick {
    final board = active;
    if (board == null) return false;
    return history.any((e) => e.wheelId == board.id);
  }

  bool get canSpin {
    if (!hasPick) return true;
    return active!.isDue;
  }

  Future<void> completeToday() async {
    if (!canSpin) return;
    await _advance(RotationStatus.completed);
  }

  Future<void> skipToday() => _advance(RotationStatus.skipped);

  Future<void> _advance(RotationStatus status) async {
    final board = active;
    if (board == null || board.segments.isEmpty) return;
    final current = board.current;
    if (current == null) return;
    final nextIndex = _pickSpinIndex(board);
    final landed = board.segments[nextIndex];
    final recorded = status == RotationStatus.skipped ? current : landed;
    final event = RotationEvent(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      wheelId: board.id,
      segmentId: recorded.id,
      segmentName: recorded.name,
      colorValue: recorded.colorValue,
      iconCodePoint: recorded.iconCodePoint,
      dateKey: _dateKey(DateTime.now()),
      status: status,
    );
    history = [...history, event];
    _streakDays.add(event.dateKey);
    _replaceBoard(board.copyWith(
      activeIndex: nextIndex,
      lastAdvanceIso: DateTime.now().toIso8601String(),
    ));
    selectedSegmentId = active?.current?.id;
    await _persist();
    if (status == RotationStatus.completed) {
      unawaited(_shop?.rewardForJobSave());
    }
  }

  /// Weighted landing, never the slice already at 12 o'clock when another exists.
  int _pickSpinIndex(WheelBoard board) {
    final segs = board.segments;
    if (segs.isEmpty) return 0;
    if (segs.length == 1) return 0;
    final currentId = board.current?.id;
    final indices = <int>[];
    final weights = <int>[];
    for (var i = 0; i < segs.length; i++) {
      if (segs[i].id == currentId) continue;
      indices.add(i);
      weights.add(math.max(1, segs[i].weight));
    }
    final total = weights.fold<int>(0, (s, w) => s + w);
    if (total <= 0) return (board.activeIndex + 1) % segs.length;
    var tick = _rng.nextInt(total);
    for (var i = 0; i < indices.length; i++) {
      tick -= weights[i];
      if (tick < 0) return indices[i];
    }
    return indices.last;
  }

  Future<void> setInterval(int days) async {
    final board = active;
    if (board == null) return;
    final clamped = days.clamp(minInterval, 14);
    _replaceBoard(board.copyWith(intervalDays: clamped));
    await _persist();
  }

  Future<void> updateSegment(WheelSegment segment) async {
    final board = active;
    if (board == null) return;
    final next = [...board.segments];
    final i = next.indexWhere((e) => e.id == segment.id);
    if (i < 0) return;
    next[i] = segment;
    _replaceBoard(board.copyWith(segments: next));
    await _persist();
  }

  Future<void> moveSegment(String id, int delta) async {
    final board = active;
    if (board == null) return;
    final next = [...board.segments];
    final i = next.indexWhere((e) => e.id == id);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= next.length) return;
    final item = next.removeAt(i);
    next.insert(j, item);
    var activeIndex = board.activeIndex;
    if (activeIndex == i) {
      activeIndex = j;
    } else if (i < activeIndex && j >= activeIndex) {
      activeIndex -= 1;
    } else if (i > activeIndex && j <= activeIndex) {
      activeIndex += 1;
    }
    _replaceBoard(board.copyWith(segments: next, activeIndex: activeIndex));
    await _persist();
  }

  Future<WheelSegment?> addSegment({String name = 'New slice'}) async {
    final board = active;
    if (board == null || !canAddSegment) return null;
    final color = WheelPalette.colors[board.segments.length % WheelPalette.colors.length];
    final icon = WheelPalette.icons[board.segments.length % WheelPalette.icons.length];
    final segment = WheelSegment(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      colorValue: color.value,
      iconCodePoint: icon.codePoint,
    );
    _replaceBoard(board.copyWith(segments: [...board.segments, segment]));
    selectedSegmentId = segment.id;
    await _persist();
    unawaited(_shop?.rewardForJobSave());
    return segment;
  }

  Future<void> deleteSegment(String id) async {
    final board = active;
    if (board == null || board.segments.length <= 2) return;
    final next = board.segments.where((e) => e.id != id).toList();
    final activeIndex = board.activeIndex.clamp(0, next.length - 1);
    _replaceBoard(board.copyWith(segments: next, activeIndex: activeIndex));
    if (selectedSegmentId == id) selectedSegmentId = next[activeIndex].id;
    await _persist();
  }

  Future<WheelBoard?> addCustomWheel(String name) async {
    if (!canAddWheel) return null;
    final board = WheelBoard(
      id: 'wheel_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'My wheel' : name.trim(),
      purpose: WheelPurpose.custom,
      intervalDays: 3,
      segments: [
        WheelSegment(id: 'x1', name: 'A', colorValue: 0xFFF26B2C, iconCodePoint: Icons.star_outline.codePoint),
        WheelSegment(id: 'x2', name: 'B', colorValue: 0xFF2A9B8F, iconCodePoint: Icons.favorite_border.codePoint),
        WheelSegment(id: 'x3', name: 'C', colorValue: 0xFFE6B325, iconCodePoint: Icons.bolt_outlined.codePoint),
      ],
    );
    wheels = [...wheels, board];
    activeWheelId = board.id;
    await _persist();
    return board;
  }

  Future<void> renameWheel(String name) async {
    final board = active;
    if (board == null) return;
    _replaceBoard(board.copyWith(name: name.trim().isEmpty ? board.name : name.trim()));
    await _persist();
  }

  void _replaceBoard(WheelBoard board) {
    wheels = [
      for (final w in wheels)
        if (w.id == board.id) board else w,
    ];
  }

  void _emit() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle || phase == SchedulerPhase.postFrameCallbacks) {
      notifyListeners();
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (hasListeners) notifyListeners();
    });
  }

  Future<void> _persist() async {
    _emit();
    await _save();
    _widgetDebounce?.cancel();
    _widgetDebounce = Timer(const Duration(milliseconds: 400), () {
      unawaited(pushHomeWidget());
    });
  }

  Future<void> pushHomeWidget() async {
    final board = active;
    final current = board?.current;
    await CycleWidgetBridge.update(
      time: current?.name ?? 'CycleWheel',
      next: board == null ? '' : (board.isDue ? 'Spin now' : 'Hold · ${board.daysLeft}d'),
      glow: _shop?.hasNoteVault == true,
    );
  }

  bool _stripSeededWheels() {
    final beforeWheels = wheels.length;
    final beforeHistory = history.length;
    final beforeActive = activeWheelId;
    wheels = [for (final w in wheels) if (!_seedWheelIds.contains(w.id)) w];
    final keepIds = {for (final w in wheels) w.id};
    history = [for (final e in history) if (keepIds.contains(e.wheelId)) e];
    if (activeWheelId != null && !keepIds.contains(activeWheelId)) {
      activeWheelId = wheels.isEmpty ? null : wheels.first.id;
    }
    return wheels.length != beforeWheels ||
        history.length != beforeHistory ||
        activeWheelId != beforeActive;
  }

  String _dateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    final data = await StorageService.instance.getData(_dataKey);
    if (data == null) {
      activeWheelId = await StorageService.instance.getString(_activeKey);
      return;
    }
    wheels = (data['wheels'] as List? ?? [])
        .whereType<Map>()
        .map((e) => WheelBoard.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    history = (data['history'] as List? ?? [])
        .whereType<Map>()
        .map((e) => RotationEvent.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    activeWheelId = data['activeWheelId'] as String? ?? await StorageService.instance.getString(_activeKey);
    final streak = await StorageService.instance.getStringList(_streakKey);
    _streakDays = streak?.toSet() ?? {};
  }

  Future<void> _save() async {
    await StorageService.instance.saveData(_dataKey, {
      'wheels': wheels.map((e) => e.toJson()).toList(),
      'history': history.map((e) => e.toJson()).toList(),
      'activeWheelId': activeWheelId,
    });
    if (activeWheelId != null) {
      await StorageService.instance.saveString(_activeKey, activeWheelId!);
    }
    await StorageService.instance.saveStringList(_streakKey, _streakDays.toList());
  }
}

class CycleWidgetBridge {
  static const _channel = MethodChannel('cyclewheel/widget');

  static Future<void> update({required String time, required String next, bool glow = false}) async {
    try {
      await _channel.invokeMethod<void>('update', {'time': time, 'next': next, 'glow': glow});
    } catch (_) {}
  }
}
