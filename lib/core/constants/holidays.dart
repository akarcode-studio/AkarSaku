import '../utils/date_helpers.dart';

/// Hari libur nasional & cuti bersama Indonesia 2026–2027.
///
/// Sumber: SKB 3 Menteri Libur Nasional & Cuti Bersama 2026 dan 2027
/// (setneg.go.id). Perbarui tiap tahun saat SKB baru terbit.
abstract final class IndonesianHolidays {
  static final Map<DateTime, String> nationalHolidays = {
    // ── 2026 ──
    DateTime(2026, 1, 1): 'Tahun Baru 2026 Masehi',
    DateTime(2026, 1, 16): 'Isra Mikraj Nabi Muhammad SAW',
    DateTime(2026, 2, 17): 'Tahun Baru Imlek 2577 Kongzili',
    DateTime(2026, 3, 19): 'Hari Suci Nyepi (Tahun Baru Saka 1948)',
    DateTime(2026, 3, 21): 'Idulfitri 1447 H',
    DateTime(2026, 3, 22): 'Idulfitri 1447 H',
    DateTime(2026, 4, 3): 'Wafat Yesus Kristus',
    DateTime(2026, 4, 5): 'Kebangkitan Yesus Kristus (Paskah)',
    DateTime(2026, 5, 1): 'Hari Buruh Internasional',
    DateTime(2026, 5, 14): 'Kenaikan Yesus Kristus',
    DateTime(2026, 5, 27): 'Iduladha 1447 H',
    DateTime(2026, 5, 31): 'Hari Raya Waisak 2570 BE',
    DateTime(2026, 6, 1): 'Hari Lahir Pancasila',
    DateTime(2026, 6, 16): '1 Muharam Tahun Baru Islam 1448 H',
    DateTime(2026, 8, 17): 'Proklamasi Kemerdekaan',
    DateTime(2026, 8, 25): 'Maulid Nabi Muhammad SAW',
    DateTime(2026, 12, 25): 'Kelahiran Yesus Kristus',
    // ── 2027 ──
    DateTime(2027, 1, 1): 'Tahun Baru 2027 Masehi',
    DateTime(2027, 1, 5): 'Isra Mikraj Nabi Muhammad SAW',
    DateTime(2027, 2, 6): 'Tahun Baru Imlek 2578 Kongzili',
    DateTime(2027, 3, 8): 'Hari Suci Nyepi (Tahun Baru Saka 1949)',
    DateTime(2027, 3, 10): 'Idulfitri 1448 H',
    DateTime(2027, 3, 11): 'Idulfitri 1448 H',
    DateTime(2027, 3, 26): 'Wafat Yesus Kristus',
    DateTime(2027, 3, 28): 'Kebangkitan Yesus Kristus (Paskah)',
    DateTime(2027, 5, 1): 'Hari Buruh Internasional',
    DateTime(2027, 5, 6): 'Kenaikan Yesus Kristus',
    DateTime(2027, 5, 17): 'Iduladha 1448 H',
    DateTime(2027, 5, 20): 'Hari Raya Waisak 2571 BE',
    DateTime(2027, 6, 1): 'Hari Lahir Pancasila',
    DateTime(2027, 6, 6): '1 Muharam Tahun Baru Islam 1449 H',
    DateTime(2027, 8, 15): 'Maulid Nabi Muhammad SAW',
    DateTime(2027, 8, 17): 'Proklamasi Kemerdekaan',
    DateTime(2027, 12, 25): 'Kelahiran Yesus Kristus',
    DateTime(2027, 12, 26): 'Isra Mikraj Nabi Muhammad SAW',
  };

  static final Map<DateTime, String> cutiBersama = {
    DateTime(2026, 2, 16): 'Cuti Bersama Imlek',
    DateTime(2026, 3, 18): 'Cuti Bersama Nyepi',
    DateTime(2026, 3, 20): 'Cuti Bersama Idulfitri',
    DateTime(2026, 3, 23): 'Cuti Bersama Idulfitri',
    DateTime(2026, 3, 24): 'Cuti Bersama Idulfitri',
    DateTime(2026, 5, 15): 'Cuti Bersama Kenaikan Yesus Kristus',
    DateTime(2026, 5, 28): 'Cuti Bersama Iduladha',
    DateTime(2026, 12, 24): 'Cuti Bersama Natal',
    DateTime(2027, 2, 5): 'Cuti Bersama Imlek',
    DateTime(2027, 3, 9): 'Cuti Bersama Idulfitri',
    DateTime(2027, 3, 12): 'Cuti Bersama Idulfitri',
    DateTime(2027, 3, 15): 'Cuti Bersama Idulfitri',
    DateTime(2027, 3, 25): 'Cuti Bersama Wafat Yesus Kristus',
    DateTime(2027, 5, 18): 'Cuti Bersama Iduladha',
    DateTime(2027, 5, 19): 'Cuti Bersama Waisak',
    DateTime(2027, 12, 24): 'Cuti Bersama Natal',
  };

  static bool isWeekend(DateTime d) =>
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

  static bool isNationalHoliday(DateTime d) =>
      nationalHolidays.containsKey(DateHelpers.dateOnly(d));

  static bool isCutiBersama(DateTime d) =>
      cutiBersama.containsKey(DateHelpers.dateOnly(d));

  /// Hari non-kerja bank: Sabtu, Minggu, tanggal merah, dan (opsional)
  /// cuti bersama — bank umumnya juga tutup saat cuti bersama.
  static bool isNonWorkingDay(DateTime d, {bool includeCutiBersama = true}) =>
      isWeekend(d) ||
      isNationalHoliday(d) ||
      (includeCutiBersama && isCutiBersama(d));
}

/// Hasil penggeseran jatuh tempo (SPEC.md §1.4).
class ShiftedDueDate {
  const ShiftedDueDate({required this.original, required this.effective});
  final DateTime original;
  final DateTime effective;

  bool get isShifted => effective != original;

  /// Label indikator UI, mis. `(Auto-Geser)`.
  String? get label => isShifted ? '(Auto-Geser)' : null;
}

/// Geser jatuh tempo ke hari kerja berikutnya bila jatuh di akhir pekan /
/// tanggal merah.
ShiftedDueDate shiftDueDateToWorkingDay(
  DateTime due, {
  bool includeCutiBersama = true,
}) {
  final original = DateHelpers.dateOnly(due);
  var d = original;
  while (IndonesianHolidays.isNonWorkingDay(
    d,
    includeCutiBersama: includeCutiBersama,
  )) {
    d = DateTime(d.year, d.month, d.day + 1);
  }
  return ShiftedDueDate(original: original, effective: d);
}
