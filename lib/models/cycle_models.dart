import 'package:flutter/material.dart';

enum WheelPurpose { meals, outfits, chores, study, custom }

enum RotationStatus { completed, skipped, upcoming }

class WheelSegment {
  final String id;
  final String name;
  final int colorValue;
  final int iconCodePoint;
  final int weight;

  const WheelSegment({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
    this.weight = 1,
  });

  Color get color => Color(colorValue);
  IconData get icon {
    for (final i in WheelPalette.icons) {
      if (i.codePoint == iconCodePoint) return i;
    }
    return Icons.circle_outlined;
  }

  WheelSegment copyWith({
    String? name,
    int? colorValue,
    int? iconCodePoint,
    int? weight,
  }) {
    return WheelSegment(
      id: id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      weight: (weight ?? this.weight).clamp(1, 6),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorValue': colorValue,
        'iconCodePoint': iconCodePoint,
        'weight': weight,
      };

  factory WheelSegment.fromJson(Map<String, dynamic> json) {
    return WheelSegment(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      colorValue: json['colorValue'] as int? ?? 0xFFF26B2C,
      iconCodePoint: json['iconCodePoint'] as int? ?? Icons.circle.codePoint,
      weight: json['weight'] as int? ?? 1,
    );
  }
}

class WheelBoard {
  final String id;
  final String name;
  final WheelPurpose purpose;
  final int intervalDays;
  final List<WheelSegment> segments;
  final int activeIndex;
  final String? lastAdvanceIso;

  const WheelBoard({
    required this.id,
    required this.name,
    required this.purpose,
    this.intervalDays = 3,
    this.segments = const [],
    this.activeIndex = 0,
    this.lastAdvanceIso,
  });

  WheelSegment? get current {
    if (segments.isEmpty) return null;
    return segments[activeIndex.clamp(0, segments.length - 1)];
  }

  WheelSegment? get next {
    if (segments.length < 2) return current;
    return segments[(activeIndex + 1) % segments.length];
  }

  /// Highest-weight slice besides today — hint, not a promise.
  WheelSegment? get likeliest {
    if (segments.length < 2) return current;
    WheelSegment? best;
    for (final s in segments) {
      if (s.id == current?.id) continue;
      if (best == null || s.weight > best.weight) best = s;
    }
    return best ?? next;
  }

  DateTime? get lastAdvanceAt => lastAdvanceIso == null ? null : DateTime.tryParse(lastAdvanceIso!);

  DateTime get nextDate {
    final from = lastAdvanceAt ?? DateTime.now();
    return DateTime(from.year, from.month, from.day).add(Duration(days: intervalDays));
  }

  bool get isDue {
    final last = lastAdvanceAt;
    if (last == null) return true;
    final due = DateTime(last.year, last.month, last.day).add(Duration(days: intervalDays));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return !today.isBefore(due);
  }

  int get daysLeft {
    if (isDue) return 0;
    final last = lastAdvanceAt;
    if (last == null) return 0;
    final due = DateTime(last.year, last.month, last.day).add(Duration(days: intervalDays));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return due.difference(today).inDays.clamp(0, 99);
  }

  WheelBoard copyWith({
    String? name,
    int? intervalDays,
    List<WheelSegment>? segments,
    int? activeIndex,
    String? lastAdvanceIso,
    bool clearAdvance = false,
  }) {
    return WheelBoard(
      id: id,
      name: name ?? this.name,
      purpose: purpose,
      intervalDays: intervalDays ?? this.intervalDays,
      segments: segments ?? this.segments,
      activeIndex: activeIndex ?? this.activeIndex,
      lastAdvanceIso: clearAdvance ? lastAdvanceIso : (lastAdvanceIso ?? this.lastAdvanceIso),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'purpose': purpose.name,
        'intervalDays': intervalDays,
        'segments': segments.map((e) => e.toJson()).toList(),
        'activeIndex': activeIndex,
        'lastAdvanceIso': lastAdvanceIso,
      };

  factory WheelBoard.fromJson(Map<String, dynamic> json) {
    final purpose = WheelPurpose.values.firstWhere(
      (p) => p.name == json['purpose'],
      orElse: () => WheelPurpose.custom,
    );
    final segs = (json['segments'] as List? ?? [])
        .whereType<Map>()
        .map((e) => WheelSegment.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return WheelBoard(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      purpose: purpose,
      intervalDays: json['intervalDays'] as int? ?? 3,
      segments: segs,
      activeIndex: json['activeIndex'] as int? ?? 0,
      lastAdvanceIso: json['lastAdvanceIso'] as String?,
    );
  }
}

class RotationEvent {
  final String id;
  final String wheelId;
  final String segmentId;
  final String segmentName;
  final int colorValue;
  final int iconCodePoint;
  final String dateKey;
  final RotationStatus status;

  const RotationEvent({
    required this.id,
    required this.wheelId,
    required this.segmentId,
    required this.segmentName,
    required this.colorValue,
    required this.iconCodePoint,
    required this.dateKey,
    required this.status,
  });

  Color get color => Color(colorValue);
  IconData get icon {
    for (final i in WheelPalette.icons) {
      if (i.codePoint == iconCodePoint) return i;
    }
    return Icons.circle_outlined;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'wheelId': wheelId,
        'segmentId': segmentId,
        'segmentName': segmentName,
        'colorValue': colorValue,
        'iconCodePoint': iconCodePoint,
        'dateKey': dateKey,
        'status': status.name,
      };

  factory RotationEvent.fromJson(Map<String, dynamic> json) {
    final status = RotationStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => RotationStatus.completed,
    );
    return RotationEvent(
      id: json['id'] as String? ?? '',
      wheelId: json['wheelId'] as String? ?? '',
      segmentId: json['segmentId'] as String? ?? '',
      segmentName: json['segmentName'] as String? ?? '',
      colorValue: json['colorValue'] as int? ?? 0xFFF26B2C,
      iconCodePoint: json['iconCodePoint'] as int? ?? Icons.circle.codePoint,
      dateKey: json['dateKey'] as String? ?? '',
      status: status,
    );
  }
}

class HistoryStats {
  final int completed;
  final int skipped;
  final int upcoming;
  final int window;
  final Map<String, int> byName;

  const HistoryStats({
    this.completed = 0,
    this.skipped = 0,
    this.upcoming = 0,
    this.window = 30,
    this.byName = const {},
  });

  int get total => completed + skipped + upcoming;
  double get onTrack => total == 0 ? 0 : completed / total;

  String? get topName {
    if (byName.isEmpty) return null;
    return byName.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  double topShare() {
    final n = byName.values.fold<int>(0, (s, v) => s + v);
    if (n == 0 || topName == null) return 0;
    return (byName[topName] ?? 0) / n;
  }
}

class WheelPalette {
  static const italian = Color(0xFFF26B2C);
  static const mexican = Color(0xFF2A9B8F);
  static const med = Color(0xFFE6B325);
  static const grill = Color(0xFF6B4FE0);
  static const comfort = Color(0xFF3B6FE0);
  static const asian = Color(0xFF5A3DA8);

  static const colors = [
    italian,
    mexican,
    med,
    grill,
    comfort,
    asian,
    Color(0xFFE85D4C),
    Color(0xFF2EC4B6),
  ];

  static const icons = [
    Icons.ramen_dining_outlined,
    Icons.lunch_dining_outlined,
    Icons.eco_outlined,
    Icons.local_fire_department_outlined,
    Icons.soup_kitchen_outlined,
    Icons.rice_bowl_outlined,
    Icons.checkroom_outlined,
    Icons.weekend_outlined,
    Icons.directions_run_outlined,
    Icons.nightlight_outlined,
    Icons.kitchen_outlined,
    Icons.local_laundry_service_outlined,
    Icons.cleaning_services_outlined,
    Icons.bathtub_outlined,
    Icons.delete_outline_rounded,
    Icons.desk_outlined,
    Icons.menu_book_outlined,
    Icons.calculate_outlined,
    Icons.headphones_outlined,
    Icons.edit_note_outlined,
    Icons.science_outlined,
    Icons.language_outlined,
    Icons.work_outline,
    Icons.palette_outlined,
    Icons.star_outline,
    Icons.favorite_border,
    Icons.bolt_outlined,
  ];
}

class WheelTemplates {
  WheelTemplates._();

  /// In-memory shop preview only. Never written to storage.
  static List<WheelBoard> starters() {
    return [
      WheelBoard(
        id: 'wheel_meals',
        name: 'Meal Theme',
        purpose: WheelPurpose.meals,
        intervalDays: 3,
        segments: [
          WheelSegment(id: 'm1', name: 'Italian', colorValue: 0xFFF26B2C, iconCodePoint: Icons.ramen_dining_outlined.codePoint),
          WheelSegment(id: 'm2', name: 'Mexican', colorValue: 0xFF2A9B8F, iconCodePoint: Icons.lunch_dining_outlined.codePoint),
          WheelSegment(id: 'm3', name: 'Mediterranean', colorValue: 0xFFE6B325, iconCodePoint: Icons.eco_outlined.codePoint),
          WheelSegment(id: 'm4', name: 'Grill Night', colorValue: 0xFF6B4FE0, iconCodePoint: Icons.local_fire_department_outlined.codePoint),
          WheelSegment(id: 'm5', name: 'Comfort Food', colorValue: 0xFF3B6FE0, iconCodePoint: Icons.soup_kitchen_outlined.codePoint),
          WheelSegment(id: 'm6', name: 'Asian', colorValue: 0xFF5A3DA8, iconCodePoint: Icons.rice_bowl_outlined.codePoint),
        ],
      ),
      WheelBoard(
        id: 'wheel_outfits',
        name: 'Outfits',
        purpose: WheelPurpose.outfits,
        intervalDays: 2,
        segments: [
          WheelSegment(id: 'o1', name: 'Casual', colorValue: 0xFF3B6FE0, iconCodePoint: Icons.checkroom_outlined.codePoint),
          WheelSegment(id: 'o2', name: 'Smart', colorValue: 0xFF6B4FE0, iconCodePoint: Icons.work_outline.codePoint),
          WheelSegment(id: 'o3', name: 'Sport', colorValue: 0xFF2A9B8F, iconCodePoint: Icons.directions_run_outlined.codePoint),
          WheelSegment(id: 'o4', name: 'Cozy', colorValue: 0xFFE6B325, iconCodePoint: Icons.weekend_outlined.codePoint),
          WheelSegment(id: 'o5', name: 'Color pop', colorValue: 0xFFF26B2C, iconCodePoint: Icons.palette_outlined.codePoint),
          WheelSegment(id: 'o6', name: 'Night out', colorValue: 0xFF5A3DA8, iconCodePoint: Icons.nightlight_outlined.codePoint),
        ],
      ),
      WheelBoard(
        id: 'wheel_chores',
        name: 'Housework',
        purpose: WheelPurpose.chores,
        intervalDays: 3,
        segments: [
          WheelSegment(id: 'c1', name: 'Kitchen', colorValue: 0xFFF26B2C, iconCodePoint: Icons.kitchen_outlined.codePoint),
          WheelSegment(id: 'c2', name: 'Laundry', colorValue: 0xFF3B6FE0, iconCodePoint: Icons.local_laundry_service_outlined.codePoint),
          WheelSegment(id: 'c3', name: 'Floors', colorValue: 0xFF2A9B8F, iconCodePoint: Icons.cleaning_services_outlined.codePoint),
          WheelSegment(id: 'c4', name: 'Bath', colorValue: 0xFFE6B325, iconCodePoint: Icons.bathtub_outlined.codePoint),
          WheelSegment(id: 'c5', name: 'Trash', colorValue: 0xFF6B4FE0, iconCodePoint: Icons.delete_outline_rounded.codePoint),
          WheelSegment(id: 'c6', name: 'Desk', colorValue: 0xFF5A3DA8, iconCodePoint: Icons.desk_outlined.codePoint),
        ],
      ),
      WheelBoard(
        id: 'wheel_study',
        name: 'Study topics',
        purpose: WheelPurpose.study,
        intervalDays: 2,
        segments: [
          WheelSegment(id: 's1', name: 'Language', colorValue: 0xFF3B6FE0, iconCodePoint: Icons.language_outlined.codePoint),
          WheelSegment(id: 's2', name: 'Math', colorValue: 0xFF6B4FE0, iconCodePoint: Icons.calculate_outlined.codePoint),
          WheelSegment(id: 's3', name: 'Reading', colorValue: 0xFFE6B325, iconCodePoint: Icons.menu_book_outlined.codePoint),
          WheelSegment(id: 's4', name: 'Practice', colorValue: 0xFF2A9B8F, iconCodePoint: Icons.headphones_outlined.codePoint),
          WheelSegment(id: 's5', name: 'Review', colorValue: 0xFFF26B2C, iconCodePoint: Icons.edit_note_outlined.codePoint),
          WheelSegment(id: 's6', name: 'Project', colorValue: 0xFF5A3DA8, iconCodePoint: Icons.science_outlined.codePoint),
        ],
      ),
    ];
  }
}
