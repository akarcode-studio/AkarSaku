import '../../core/utils/currency_formatter.dart';

/// Teks notifikasi lokal. Saat Privacy Mode aktif, nominal TIDAK BOLEH
/// muncul (SPEC.md §4, SECURITY.md §3).
class NotificationCopy {
  const NotificationCopy({required this.title, required this.body});
  final String title;
  final String body;

  /// Tagihan jatuh tempo H-1 / hari-H.
  static NotificationCopy billDue({
    required String billTitle,
    required int amount,
    required bool dueToday,
    required bool privacyMode,
  }) {
    final when = dueToday ? 'hari ini' : 'besok';
    final body = privacyMode
        ? 'Tagihan $billTitle jatuh tempo $when.'
        : 'Tagihan $billTitle ${CurrencyFormatter.format(amount)} jatuh tempo $when.';
    return NotificationCopy(title: 'Pengingat Tagihan', body: body);
  }

  /// Alert budget 80% / 100%.
  static NotificationCopy budgetAlert({
    required String categoryName,
    required int spent,
    required int limit,
    required bool privacyMode,
  }) {
    final pct = limit <= 0 ? 100 : (spent * 100 ~/ limit);
    final over = pct >= 100;
    final title = over ? 'Budget Terlampaui' : 'Budget Hampir Habis';
    final body = privacyMode
        ? 'Budget $categoryName sudah terpakai $pct%.'
        : 'Budget $categoryName terpakai ${CurrencyFormatter.format(spent)} '
              'dari ${CurrencyFormatter.format(limit)} ($pct%).';
    return NotificationCopy(title: title, body: body);
  }
}
