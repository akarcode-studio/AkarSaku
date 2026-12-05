/// Simulator Cicilan Baru (SPEC.md §1.2).
class InstallmentSimulation {
  const InstallmentSimulation({
    required this.price,
    required this.tenorMonths,
    required this.monthly,
    required this.dailyImpact,
  });

  final int price;
  final int tenorMonths;

  /// ⌈P / n⌉
  final int monthly;

  /// ⌈Cicilan Bulanan / 30⌉ — pengurang Jatah Harian.
  final int dailyImpact;
}

abstract final class InstallmentSimulator {
  static const tenors = [3, 6, 12, 24];

  static int ceilDiv(int a, int b) => (a + b - 1) ~/ b;

  static InstallmentSimulation simulate(int price, int tenorMonths) {
    if (price <= 0) throw ArgumentError.value(price, 'price', 'harus > 0');
    if (!tenors.contains(tenorMonths)) {
      throw ArgumentError.value(
        tenorMonths,
        'tenorMonths',
        'harus salah satu dari $tenors',
      );
    }
    final monthly = ceilDiv(price, tenorMonths);
    return InstallmentSimulation(
      price: price,
      tenorMonths: tenorMonths,
      monthly: monthly,
      dailyImpact: ceilDiv(monthly, 30),
    );
  }
}
