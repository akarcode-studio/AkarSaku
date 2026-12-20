import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../providers/privacy_mode_provider.dart';
import 'notification_copy.dart';

/// Pembungkus notifikasi lokal. Selalu membaca [privacyModeProvider] saat
/// menyusun teks, sehingga nominal otomatis disamarkan.
class NotificationService {
  NotificationService(this._ref);
  final Ref _ref;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'akarsaku_reminders',
      'Pengingat AkarSaku',
      channelDescription: 'Tagihan jatuh tempo & alert budget',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    _ready = true;
  }

  bool get _privacy => _ref.read(privacyModeProvider);

  /// Jadwalkan pengingat tagihan H-3, H-1 & hari-H pukul 09:00.
  Future<void> scheduleBillReminders({
    required int baseId,
    required String billTitle,
    required int amount,
    required DateTime dueDate,
  }) async {
    await init();
    for (final (offset, dueToday) in [(3, false), (1, false), (0, true)]) {
      final day = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day - offset,
        9,
      );
      final when = tz.TZDateTime.from(day, tz.local);
      if (when.isBefore(tz.TZDateTime.now(tz.local))) continue;
      final copy = NotificationCopy.billDue(
        billTitle: billTitle,
        amount: amount,
        dueToday: dueToday,
        privacyMode: _privacy,
      );
      await _plugin.zonedSchedule(
        id: baseId * 10 + offset,
        scheduledDate: when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: copy.title,
        body: copy.body,
      );
    }
  }

  static const _dailyReminderId = 9000001;

  /// Jadwalkan (atau batalkan) pengingat harian pukul 20:00 WIB.
  Future<void> scheduleDailyReminder(bool enabled) async {
    await init();
    await _plugin.cancel(id: _dailyReminderId);
    if (!enabled) return;
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, 20);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      title: 'Hei, sudah catat pengeluaran hari ini?',
      body: 'Jangan lupa update AkarSaku sebelum tidur.',
      scheduledDate: scheduled,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Kirim notifikasi uji coba.
  Future<void> testNotification() async {
    await init();
    await _plugin.show(
      id: _dailyReminderId + 1,
      title: 'Notifikasi AkarSaku Aktif!',
      body: 'Pengingat tagihan & harian akan muncul di sini.',
      notificationDetails: _details,
    );
  }

  Future<void> showBudgetAlert({
    required int id,
    required String categoryName,
    required int spent,
    required int limit,
  }) async {
    await init();
    final copy = NotificationCopy.budgetAlert(
      categoryName: categoryName,
      spent: spent,
      limit: limit,
      privacyMode: _privacy,
    );
    await _plugin.show(
      id: id,
      title: copy.title,
      body: copy.body,
      notificationDetails: _details,
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}

final notificationServiceProvider = Provider<NotificationService>(
  NotificationService.new,
);
