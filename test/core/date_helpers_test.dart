import 'package:akarsaku/core/utils/date_helpers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nextPayday: sebelum, tepat, sesudah tanggal gajian', () {
    expect(
      DateHelpers.nextPayday(DateTime(2026, 12, 5), 25),
      DateTime(2026, 12, 25),
    );
    expect(
      DateHelpers.nextPayday(DateTime(2026, 12, 25), 25),
      DateTime(2027, 1, 25),
    );
    expect(
      DateHelpers.nextPayday(DateTime(2026, 12, 28), 25),
      DateTime(2027, 1, 25),
    );
  });

  test('nextPayday dijepit ke akhir bulan', () {
    expect(
      DateHelpers.nextPayday(DateTime(2027, 2, 10), 31),
      DateTime(2027, 2, 28),
    );
    expect(
      DateHelpers.nextPayday(DateTime(2028, 2, 10), 30),
      DateTime(2028, 2, 29),
    );
  });

  test('daysUntilPayday minimal 1 dan aman lintas DST/jam', () {
    expect(DateHelpers.daysUntilPayday(DateTime(2026, 12, 5, 23, 59), 25), 20);
    expect(DateHelpers.daysUntilPayday(DateTime(2026, 12, 24), 25), 1);
  });

  test('daysBetween mengabaikan jam', () {
    expect(
      DateHelpers.daysBetween(
        DateTime(2026, 1, 1, 23),
        DateTime(2026, 1, 2, 1),
      ),
      1,
    );
    expect(
      DateHelpers.absDayDistance(DateTime(2026, 1, 3), DateTime(2026, 1, 1)),
      2,
    );
  });
}
