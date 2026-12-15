import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/finance_providers.dart';
import '../../../shared/providers/preferences_provider.dart';

enum WishlistStatus { waiting, cancelled, bought }

/// Item Wishlist dengan masa tunggu (cooling-off period 1 / 3 / 7 hari).
@immutable
class WishlistItem {
  const WishlistItem({
    required this.id,
    required this.title,
    required this.price,
    required this.createdAt,
    this.waitDays = 3,
    this.status = WishlistStatus.waiting,
  });

  final String id;
  final String title;
  final int price;
  final DateTime createdAt;
  final int waitDays;
  final WishlistStatus status;

  DateTime get unlockAt => createdAt.add(Duration(days: waitDays));

  bool isUnlocked(DateTime now) => !now.isBefore(unlockAt);

  int remainingHours(DateTime now) {
    final diff = unlockAt.difference(now).inHours;
    return diff < 0 ? 0 : diff;
  }

  WishlistItem copyWith({WishlistStatus? status}) => WishlistItem(
    id: id,
    title: title,
    price: price,
    createdAt: createdAt,
    waitDays: waitDays,
    status: status ?? this.status,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'price': price,
    'createdAt': createdAt.toIso8601String(),
    'waitDays': waitDays,
    'status': status.name,
  };

  factory WishlistItem.fromJson(Map<String, dynamic> m) => WishlistItem(
    id: m['id'] as String,
    title: m['title'] as String,
    price: (m['price'] as num).round(),
    createdAt: DateTime.parse(m['createdAt'] as String),
    waitDays: (m['waitDays'] as num?)?.round() ?? 3,
    status: WishlistStatus.values.firstWhere(
      (s) => s.name == m['status'],
      orElse: () => WishlistStatus.waiting,
    ),
  );
}

/// State Tantangan Hemat 7 Hari.
@immutable
class SevenDayChallenge {
  const SevenDayChallenge({this.startedAt, this.completedDays = const {}});

  final DateTime? startedAt;
  final Set<int> completedDays;

  bool get isActive => startedAt != null;
  int get streakCount => completedDays.length;
  bool get isCompleted => completedDays.length >= 7;

  Map<String, Object?> toJson() => {
    'startedAt': startedAt?.toIso8601String(),
    'completedDays': completedDays.toList()..sort(),
  };

  factory SevenDayChallenge.fromJson(Map<String, dynamic> m) =>
      SevenDayChallenge(
        startedAt: m['startedAt'] == null
            ? null
            : DateTime.parse(m['startedAt'] as String),
        completedDays: {
          for (final v in (m['completedDays'] as List?) ?? const [])
            (v as num).round(),
        },
      );
}

@immutable
class ImpulseBrakeState {
  const ImpulseBrakeState({
    this.wishlist = const [],
    this.challenge = const SevenDayChallenge(),
  });

  final List<WishlistItem> wishlist;
  final SevenDayChallenge challenge;

  /// Total uang yang berhasil dihemat dari wishlist yang dibatalkan.
  int get totalSavedFromCancelled => wishlist
      .where((w) => w.status == WishlistStatus.cancelled)
      .fold<int>(0, (s, w) => s + w.price);

  List<WishlistItem> get activeWishlist =>
      wishlist.where((w) => w.status == WishlistStatus.waiting).toList();
}

const _kImpulseBrakeKey = 'impulse_brake_state';

final impulseBrakeProvider =
    NotifierProvider<ImpulseBrakeNotifier, ImpulseBrakeState>(
      ImpulseBrakeNotifier.new,
    );

class ImpulseBrakeNotifier extends Notifier<ImpulseBrakeState> {
  @override
  ImpulseBrakeState build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(_kImpulseBrakeKey);
    if (raw == null || raw.isEmpty) return const ImpulseBrakeState();
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = [
        for (final item in (decoded['wishlist'] as List?) ?? const [])
          WishlistItem.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
      final challenge = decoded['challenge'] is Map
          ? SevenDayChallenge.fromJson(
              Map<String, dynamic>.from(decoded['challenge'] as Map),
            )
          : const SevenDayChallenge();
      return ImpulseBrakeState(wishlist: list, challenge: challenge);
    } catch (_) {
      return const ImpulseBrakeState();
    }
  }

  Future<void> _save(ImpulseBrakeState next) async {
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(
          _kImpulseBrakeKey,
          jsonEncode({
            'wishlist': [for (final w in next.wishlist) w.toJson()],
            'challenge': next.challenge.toJson(),
          }),
        );
  }

  Future<void> addWishlist({
    required String title,
    required int price,
    int waitDays = 3,
  }) async {
    final now = ref.read(clockProvider)();
    final item = WishlistItem(
      id: 'wl-${now.microsecondsSinceEpoch}',
      title: title.trim(),
      price: price,
      createdAt: now,
      waitDays: waitDays,
    );
    await _save(
      ImpulseBrakeState(
        wishlist: [item, ...state.wishlist],
        challenge: state.challenge,
      ),
    );
  }

  Future<void> updateWishlistStatus(String id, WishlistStatus status) async {
    await _save(
      ImpulseBrakeState(
        wishlist: [
          for (final w in state.wishlist)
            w.id == id ? w.copyWith(status: status) : w,
        ],
        challenge: state.challenge,
      ),
    );
  }

  Future<void> startChallenge() async {
    final now = ref.read(clockProvider)();
    await _save(
      ImpulseBrakeState(
        wishlist: state.wishlist,
        challenge: SevenDayChallenge(startedAt: now, completedDays: const {}),
      ),
    );
  }

  Future<void> toggleChallengeDay(int day) async {
    if (day < 1 || day > 7) return;
    final nextDays = {...state.challenge.completedDays};
    if (nextDays.contains(day)) {
      nextDays.remove(day);
    } else {
      nextDays.add(day);
    }
    await _save(
      ImpulseBrakeState(
        wishlist: state.wishlist,
        challenge: SevenDayChallenge(
          startedAt: state.challenge.startedAt ?? ref.read(clockProvider)(),
          completedDays: nextDays,
        ),
      ),
    );
  }

  Future<void> clearAll() async {
    state = const ImpulseBrakeState();
    await ref.read(sharedPreferencesProvider).remove(_kImpulseBrakeKey);
  }

  /// Ekspor JSON untuk sinkronisasi ke Firestore `users/{uid}/app_data/impulse_brake`.
  String get json => jsonEncode({
    'wishlist': [for (final w in state.wishlist) w.toJson()],
    'challenge': state.challenge.toJson(),
  });

  /// Terapkan snapshot dari Firestore; JSON rusak diabaikan.
  Future<void> applyRemote(String raw) async {
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = [
        for (final item in (decoded['wishlist'] as List?) ?? const [])
          WishlistItem.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
      final challenge = decoded['challenge'] is Map
          ? SevenDayChallenge.fromJson(
              Map<String, dynamic>.from(decoded['challenge'] as Map),
            )
          : const SevenDayChallenge();
      await _save(ImpulseBrakeState(wishlist: list, challenge: challenge));
    } on Object {
      // Abaikan payload rusak.
    }
  }
}
