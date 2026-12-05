import 'package:flutter/foundation.dart';

import '../../../core/constants/holidays.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../shared/models/account.dart';

/// Hasil simulasi bunga kartu kredit: bayar penuh vs bayar minimum.
@immutable
class CreditCardInterestSimulation {
  const CreditCardInterestSimulation({
    required this.debtAmount,
    required this.minimumPaymentAmount,
    required this.firstMonthInterest,
    required this.totalMinimumInterest,
    required this.monthsToPayoff,
    required this.cappedAtMaxMonths,
  });

  final int debtAmount;
  final int minimumPaymentAmount;
  final int firstMonthInterest;
  final int totalMinimumInterest;
  final int monthsToPayoff;

  /// `true` bila simulasi mencapai batas 120 bulan (10 tahun) tanpa lunas.
  final bool cappedAtMaxMonths;
}

/// Ringkasan lengkap untuk Smart Panel Kartu Kredit.
@immutable
class CreditCardSummary {
  const CreditCardSummary({
    required this.account,
    required this.meta,
    required this.debtAmount,
    required this.utilizationPct,
    required this.dueDate,
    required this.holidayReason,
    required this.looseDebtEligible,
    required this.looseDebtActive,
    required this.simulation,
  });

  final Account account;
  final CreditCardMeta meta;

  /// Tagihan berjalan (positif dalam Rupiah).
  final int debtAmount;

  /// Persentase pemakaian limit (0–100+). 0 jika `creditLimit <= 0`.
  final int utilizationPct;

  /// Jatuh tempo berikutnya (sudah auto-geser jika libur/akhir pekan).
  final ShiftedDueDate dueDate;

  /// Nama hari libur / akhir pekan penyebab geser, bila ada.
  final String? holidayReason;

  /// Layak Mode Utang Longgar (minimal 2 siklus lunas penuh berturut-turut).
  final bool looseDebtEligible;

  /// Mode Utang Longgar sedang aktif.
  final bool looseDebtActive;

  final CreditCardInterestSimulation simulation;
}

/// Kalkulasi analitik untuk Smart Panel Kartu Kredit (integer murni).
abstract final class CreditCardAnalytics {
  /// Ambang siklus lunas penuh berturut-turut untuk Mode Utang Longgar.
  static const looseDebtMinCycles = 2;

  /// Minimum pembayaran standar bank di Indonesia: 5% dari tagihan atau Rp 50.000.
  static const defaultMinPaymentBps = 500;
  static const defaultMinPaymentFloor = 50000;
  static const maxSimulationMonths = 120;

  /// Hitung jatuh tempo berikutnya untuk kartu kredit pada tanggal [today].
  static ShiftedDueDate nextShiftedDueDate(
    CreditCardMeta meta,
    DateTime today, {
    bool includeCutiBersama = true,
  }) {
    final t = DateHelpers.dateOnly(today);
    var candidate = DateHelpers.clampedDate(t.year, t.month, meta.dueDate);
    if (candidate.isBefore(t)) {
      candidate = DateHelpers.clampedDate(t.year, t.month + 1, meta.dueDate);
    }
    return shiftDueDateToWorkingDay(
      candidate,
      includeCutiBersama: includeCutiBersama,
    );
  }

  /// Alasan singkat mengapa [original] digeser (nama libur nasional / akhir pekan).
  static String? shiftReasonFor(DateTime original) {
    final d = DateHelpers.dateOnly(original);
    final national = IndonesianHolidays.nationalHolidays[d];
    if (national != null) return national;
    final cuti = IndonesianHolidays.cutiBersama[d];
    if (cuti != null) return cuti;
    if (IndonesianHolidays.isWeekend(d)) return 'Akhir pekan';
    return null;
  }

  /// Simulasi bunga bila hanya membayar tagihan minimum setiap bulan.
  /// Seluruh kalkulasi memakai bilangan bulat (`int`) dalam Rupiah.
  static CreditCardInterestSimulation simulateMinimumPayment({
    required int debtAmount,
    required int monthlyInterestBps,
    int minPaymentBps = defaultMinPaymentBps,
    int minPaymentFloor = defaultMinPaymentFloor,
  }) {
    if (debtAmount <= 0) {
      return const CreditCardInterestSimulation(
        debtAmount: 0,
        minimumPaymentAmount: 0,
        firstMonthInterest: 0,
        totalMinimumInterest: 0,
        monthsToPayoff: 0,
        cappedAtMaxMonths: false,
      );
    }

    int calcMinPay(int balance) {
      final pctPay = (balance * minPaymentBps + 5000) ~/ 10000;
      final minPay = pctPay > minPaymentFloor ? pctPay : minPaymentFloor;
      return minPay > balance ? balance : minPay;
    }

    int calcInterest(int balance) =>
        (balance * monthlyInterestBps + 5000) ~/ 10000;

    final initialMinPay = calcMinPay(debtAmount);
    final firstInterest = calcInterest(debtAmount);

    var remaining = debtAmount;
    var totalInterest = 0;
    var months = 0;

    while (remaining > 0 && months < maxSimulationMonths) {
      final interest = calcInterest(remaining);
      totalInterest += interest;
      final balanceWithInterest = remaining + interest;
      final payment = calcMinPay(balanceWithInterest);
      if (payment <= interest) {
        // Pembayaran minimum tidak cukup menutup bunga -> tidak akan lunas.
        months = maxSimulationMonths;
        break;
      }
      remaining = balanceWithInterest - payment;
      months++;
    }

    return CreditCardInterestSimulation(
      debtAmount: debtAmount,
      minimumPaymentAmount: initialMinPay,
      firstMonthInterest: firstInterest,
      totalMinimumInterest: totalInterest,
      monthsToPayoff: months,
      cappedAtMaxMonths: remaining > 0,
    );
  }

  static CreditCardSummary summarize(
    Account account,
    DateTime today, {
    bool includeCutiBersama = true,
  }) {
    final meta =
        account.ccMeta ?? const CreditCardMeta(billingDate: 1, dueDate: 15);
    final debt = account.balance < 0 ? -account.balance : 0;
    final util = meta.creditLimit <= 0 ? 0 : (debt * 100) ~/ meta.creditLimit;
    final due = nextShiftedDueDate(
      meta,
      today,
      includeCutiBersama: includeCutiBersama,
    );
    final eligible = meta.consecutiveFullPaidCycles >= looseDebtMinCycles;
    return CreditCardSummary(
      account: account,
      meta: meta,
      debtAmount: debt,
      utilizationPct: util,
      dueDate: due,
      holidayReason: due.isShifted ? shiftReasonFor(due.original) : null,
      looseDebtEligible: eligible,
      looseDebtActive: meta.isLooseDebtMode,
      simulation: simulateMinimumPayment(
        debtAmount: debt,
        monthlyInterestBps: meta.monthlyInterestBps,
      ),
    );
  }
}
