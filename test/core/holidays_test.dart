import 'package:akarsaku/core/constants/holidays.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('jumlah libur nasional sesuai SKB (17 di 2026, 18 di 2027)', () {
    int count(int y) => IndonesianHolidays.nationalHolidays.keys
        .where((d) => d.year == y)
        .length;
    expect(count(2026), 17);
    expect(count(2027), 18);
    expect(IndonesianHolidays.cutiBersama.length, 16);
  });

  test('hari kerja biasa tidak digeser', () {
    final r = shiftDueDateToWorkingDay(DateTime(2026, 12, 3)); // Kamis
    expect(r.isShifted, isFalse);
    expect(r.label, isNull);
  });

  test('akhir pekan digeser ke Senin', () {
    final r = shiftDueDateToWorkingDay(DateTime(2026, 12, 5)); // Sabtu
    expect(r.effective, DateTime(2026, 12, 7));
    expect(r.label, '(Auto-Geser)');
  });

  test('libur Idulfitri 2026 + cuti bersama berurutan', () {
    // 20 Mar (cuti) Jum, 21–22 (libur, Sab–Min), 23–24 (cuti) → 25 Mar Rabu.
    expect(
      shiftDueDateToWorkingDay(DateTime(2026, 3, 20)).effective,
      DateTime(2026, 3, 25),
    );
    // Tanpa cuti bersama → 23 Mar (Senin).
    expect(
      shiftDueDateToWorkingDay(
        DateTime(2026, 3, 21),
        includeCutiBersama: false,
      ).effective,
      DateTime(2026, 3, 23),
    );
  });

  test('Natal 2026 (Jumat) → Senin 28 Des', () {
    expect(
      shiftDueDateToWorkingDay(DateTime(2026, 12, 25)).effective,
      DateTime(2026, 12, 28),
    );
  });
}
