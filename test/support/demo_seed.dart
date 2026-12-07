import 'package:akarsaku/shared/models/account.dart';
import 'package:akarsaku/shared/models/budget.dart';
import 'package:akarsaku/shared/models/commitment.dart';
import 'package:akarsaku/shared/models/goal.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:akarsaku/shared/models/user_profile.dart';
import 'package:akarsaku/shared/data/finance_state.dart';

/// Data contoh untuk test widget (tidak dipakai di app).
/// Semua angka fiktif.
FinanceState demoSeed(DateTime now) {
  DateTime d(int daysAgo, [int hour = 12]) =>
      DateTime(now.year, now.month, now.day - daysAgo, hour);

  final accounts = [
    const Account(
      id: 'bca',
      name: 'BCA Tahapan',
      type: AccountType.bank,
      balance: 8450000,
      order: 0,
      maskedNumber: '•••• 4821',
      cardTheme: 'ocean',
      bankCode: 'BCA',
      completenessPct: 92,
    ),
    const Account(
      id: 'jago',
      name: 'Bank Jago',
      type: AccountType.bank,
      balance: 3200000,
      order: 1,
      maskedNumber: '•••• 1180',
      cardTheme: 'sunset',
      bankCode: 'JAGO',
      completenessPct: 78,
    ),
    const Account(
      id: 'gopay',
      name: 'GoPay',
      type: AccountType.ewallet,
      balance: 245000,
      order: 2,
      cardTheme: 'emerald',
      completenessPct: 60,
    ),
    const Account(
      id: 'cash',
      name: 'Tunai',
      type: AccountType.cash,
      balance: 350000,
      order: 3,
      cardTheme: 'slate',
      completenessPct: 50,
    ),
    const Account(
      id: 'cc-bca',
      name: 'BCA Everyday',
      type: AccountType.creditCard,
      balance: -1850000,
      order: 4,
      maskedNumber: '•••• 7712',
      expiry: '08/29',
      cardTheme: 'midnight',
      completenessPct: 85,
      ccMeta: CreditCardMeta(
        billingDate: 17,
        dueDate: 2,
        creditLimit: 15000000,
        rewardCapMonthly: 150000,
        rewardEarnedThisMonth: 40000,
        rewardRatesBps: {'food': 500, 'transport': 300},
        defaultRewardBps: 50,
        consecutiveFullPaidCycles: 3,
        isLooseDebtMode: true,
      ),
    ),
    const Account(
      id: 'cc-mandiri',
      name: 'Mandiri Signature',
      type: AccountType.creditCard,
      balance: -620000,
      order: 5,
      maskedNumber: '•••• 3309',
      expiry: '11/28',
      cardTheme: 'gold',
      completenessPct: 70,
      ccMeta: CreditCardMeta(
        billingDate: 28,
        dueDate: 13,
        creditLimit: 25000000,
        rewardCapMonthly: 100000,
        rewardEarnedThisMonth: 100000,
        rewardRatesBps: {'shopping': 1000},
        defaultRewardBps: 100,
        consecutiveFullPaidCycles: 1,
      ),
    ),
  ];

  final txs = <TransactionRecord>[
    TransactionRecord(
      id: 't1',
      accountId: 'gopay',
      type: TxType.expense,
      amount: 38000,
      categoryId: 'coffee',
      title: 'Kopi Kenangan',
      date: d(0, 9),
    ),
    TransactionRecord(
      id: 't2',
      accountId: 'cc-bca',
      type: TxType.expense,
      amount: 72000,
      categoryId: 'food',
      title: 'GoFood — Nasi Padang',
      date: d(0, 13),
    ),
    TransactionRecord(
      id: 't3',
      accountId: 'bca',
      type: TxType.expense,
      amount: 425000,
      categoryId: 'bills',
      title: 'IndiHome',
      date: d(1),
    ),
    TransactionRecord(
      id: 't4',
      accountId: 'jago',
      type: TxType.expense,
      amount: 54000,
      categoryId: 'transport',
      title: 'Gojek',
      date: d(1, 18),
    ),
    TransactionRecord(
      id: 't5',
      accountId: 'cc-mandiri',
      type: TxType.expense,
      amount: 289000,
      categoryId: 'shopping',
      title: 'Tokopedia',
      date: d(2, 21),
    ),
    TransactionRecord(
      id: 't6',
      accountId: 'gopay',
      type: TxType.expense,
      amount: 29000,
      categoryId: 'coffee',
      title: 'Janji Jiwa',
      date: d(3, 23),
    ),
    TransactionRecord(
      id: 't7',
      accountId: 'bca',
      type: TxType.expense,
      amount: 186000,
      categoryId: 'subscription',
      title: 'Netflix',
      date: d(4),
    ),
    TransactionRecord(
      id: 't8',
      accountId: 'bca',
      type: TxType.income,
      amount: 12500000,
      categoryId: 'salary',
      title: 'Gaji',
      date: d(10, 8),
    ),
  ];

  final commitments = [
    Commitment(
      id: 'c1',
      title: 'Internet Rumah',
      type: CommitmentType.bill,
      amount: 425000,
      frequency: Frequency.monthly,
      nextDueDate: d(-3),
    ),
    Commitment(
      id: 'c2',
      title: 'Cicilan HP',
      type: CommitmentType.installment,
      amount: 1150000,
      frequency: Frequency.monthly,
      nextDueDate: d(-9),
      remainingTenor: 7,
    ),
    Commitment(
      id: 'c3',
      title: 'Spotify',
      type: CommitmentType.subscription,
      amount: 64990,
      frequency: Frequency.monthly,
      nextDueDate: d(-12),
    ),
  ];

  const goals = [
    Goal(
      id: 'g1',
      title: 'Dana Darurat',
      targetAmount: 45000000,
      currentAmount: 18000000,
      monthlyContribution: 1500000,
      isEmergencyFund: true,
    ),
    Goal(
      id: 'g2',
      title: 'Liburan Jepang',
      targetAmount: 20000000,
      currentAmount: 6500000,
      monthlyContribution: 1000000,
    ),
  ];

  const budgets = [
    Budget(id: 'b1', categoryId: 'food', limitAmount: 2000000),
    Budget(id: 'b2', categoryId: 'coffee', limitAmount: 400000),
    Budget(id: 'b3', categoryId: 'shopping', limitAmount: 1000000),
  ];

  return FinanceState(
    profile: const UserProfile(
      displayName: 'Kamu',
      incomeType: IncomeType.fixed,
      paydayDate: 25,
    ),
    accounts: accounts,
    transactions: txs,
    commitments: commitments,
    goals: goals,
    budgets: budgets,
  );
}
