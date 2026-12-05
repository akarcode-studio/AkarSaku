/// Helper tanggal (semua kalkulasi berbasis tanggal lokal, tanpa jam).
abstract final class DateHelpers {
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static int daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day)
          .difference(DateTime.utc(from.year, from.month, from.day))
          .inDays;

  /// Jarak absolut dalam hari kalender.
  static int absDayDistance(DateTime a, DateTime b) => daysBetween(a, b).abs();

  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// Tanggal dengan hari `day` di bulan tsb, dijepit ke akhir bulan
  /// (mis. tgl 31 di Februari → 28/29).
  static DateTime clampedDate(int year, int month, int day) {
    final normalized = DateTime(year, month);
    final last = daysInMonth(normalized.year, normalized.month);
    return DateTime(normalized.year, normalized.month, day.clamp(1, last));
  }

  /// Tanggal gajian berikutnya (> hari ini). Jika hari ini adalah hari gajian,
  /// gajian berikutnya adalah bulan depan.
  static DateTime nextPayday(DateTime today, int paydayDate) {
    final t = dateOnly(today);
    final thisMonth = clampedDate(t.year, t.month, paydayDate);
    if (thisMonth.isAfter(t)) return thisMonth;
    return clampedDate(t.year, t.month + 1, paydayDate);
  }

  /// Sisa hari s/d gajian (termasuk hari ini, minimal 1).
  static int daysUntilPayday(DateTime today, int paydayDate) {
    final d = daysBetween(today, nextPayday(today, paydayDate));
    return d < 1 ? 1 : d;
  }
}
