import 'package:akarsaku/features/commitments/domain/installment_simulator.dart';
import 'package:akarsaku/shared/models/commitment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cicilan = ⌈P/n⌉, dampak harian = ⌈cicilan/30⌉', () {
    final s = InstallmentSimulator.simulate(6000000, 12);
    expect(s.monthly, 500000);
    expect(s.dailyImpact, 16667);
  });

  test('pembulatan ke atas', () {
    final s = InstallmentSimulator.simulate(1000000, 3);
    expect(s.monthly, 333334);
    expect(s.dailyImpact, 11112);
  });

  test('validasi input', () {
    expect(() => InstallmentSimulator.simulate(0, 3), throwsArgumentError);
    expect(() => InstallmentSimulator.simulate(1000, 5), throwsArgumentError);
  });

  group('Commitment.occurrencesBetween', () {
    final from = DateTime(2026, 12, 1);
    final until = DateTime(2027, 6, 1);

    test('bulanan selama 6 bulan', () {
      final c = Commitment(
        id: 'c',
        title: 'x',
        type: CommitmentType.bill,
        amount: 1,
        frequency: Frequency.monthly,
        nextDueDate: DateTime(2026, 12, 10),
      );
      expect(c.occurrencesBetween(from, until), hasLength(6));
    });

    test('tenor tersisa membatasi jadwal', () {
      final c = Commitment(
        id: 'c',
        title: 'x',
        type: CommitmentType.installment,
        amount: 1,
        frequency: Frequency.monthly,
        nextDueDate: DateTime(2026, 12, 10),
        remainingTenor: 2,
      );
      expect(c.occurrencesBetween(from, until).toList(), [
        DateTime(2026, 12, 10),
        DateTime(2027, 1, 10),
      ]);
    });

    test('once hanya sekali; sudah dibayar dilewati', () {
      final once = Commitment(
        id: 'c',
        title: 'x',
        type: CommitmentType.bill,
        amount: 1,
        frequency: Frequency.once,
        nextDueDate: DateTime(2026, 12, 10),
      );
      expect(once.occurrencesBetween(from, until), hasLength(1));
      final paid = Commitment(
        id: 'c',
        title: 'x',
        type: CommitmentType.bill,
        amount: 1,
        frequency: Frequency.monthly,
        nextDueDate: DateTime(2026, 12, 10),
        isPaidThisCycle: true,
      );
      expect(paid.occurrencesBetween(from, until).first, DateTime(2027, 1, 10));
    });
  });
}
