import 'package:material_ui/material_ui.dart';

import '../../features/today/domain/daily_allowance_service.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/data/finance_state.dart';
import '../../shared/models/account.dart';
import '../../shared/models/category.dart';
import '../../shared/models/goal.dart';
import '../../shared/models/transaction.dart';
import '../../shared/models/user_profile.dart';
import '../theme/akarsaku_theme.dart';
import '../utils/card_number.dart';
import '../utils/date_helpers.dart';
import '../../core/theme/akar_icons.dart';

class WalletCardModel {
  final String id;
  final String name;
  final String subtitle;
  final String type; // 'cc', 'bank', 'pocket_group', 'ewallet', 'cash'
  final String maskedNumber;
  final String expiry;
  final int balance;
  final int completeness; // 0-100%
  final List<Color> gradient;
  final String cardTheme;
  final String cardBackground; // 'plain', 'waves', 'grid', 'topo'
  final String? cardImagePath;
  final String accountNumber;
  final String? bankCode;
  final String rawLast4;
  final String rawExpiry;
  final bool isCreditCard;
  final int? rewardCapUsed;
  final int? rewardCapMax;
  final int? dueDaysLeft;
  final List<WalletCardModel>? pocketCards;

  /// Limit kartu kredit (Rupiah); null bila bukan kartu kredit / belum diisi.
  final int? creditLimit;

  /// Kartu kredit: tagihan berjalan (saldo disimpan negatif = utang).
  int get outstanding => balance < 0 ? -balance : 0;

  /// Kartu kredit: sisa limit yang masih bisa dipakai.
  int? get availableLimit =>
      creditLimit == null ? null : creditLimit! + balance;

  const WalletCardModel({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.type,
    required this.maskedNumber,
    required this.expiry,
    required this.balance,
    required this.completeness,
    required this.gradient,
    this.cardTheme = 'emerald',
    this.cardBackground = 'plain',
    this.cardImagePath,
    this.accountNumber = '',
    this.bankCode,
    this.rawLast4 = '',
    this.rawExpiry = '',
    this.isCreditCard = false,
    this.rewardCapUsed,
    this.rewardCapMax,
    this.dueDaysLeft,
    this.pocketCards,
    this.creditLimit,
  });
}

class BudgetModel {
  final String id;
  final String categoryId;
  final String title;
  final int used;
  final int limit;

  const BudgetModel({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.used,
    required this.limit,
  });

  int get usedPercent => limit > 0 ? (used * 100 ~/ limit) : 0;
}

class GoalModel {
  final String id;
  final String title;
  final int targetAmount;
  final int currentAmount;
  final int monthlyContribution;
  final bool isEmergencyFund;
  final String? instrumentLabel;

  const GoalModel({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    required this.monthlyContribution,
    this.isEmergencyFund = false,
    this.instrumentLabel,
  });
}

class TransactionModel {
  final String id;
  final String title;
  final String categoryId;
  final String category;
  final SpendingGroup spendingGroup;
  final String accountName;
  final int amount; // negative for expense, positive for income
  final DateTime date;
  final String dateLabel;
  final bool verified;
  final bool isTransferPair;
  final IconData icon;

  TransactionModel({
    required this.id,
    required this.title,
    this.categoryId = 'other',
    required this.category,
    this.spendingGroup = SpendingGroup.needs,
    required this.accountName,
    required this.amount,
    DateTime? date,
    required this.dateLabel,
    required this.verified,
    this.isTransferPair = false,
    required this.icon,
  }) : date = date ?? DateTime.now();
}

class BillModel {
  final String id;
  final String title;
  final String dueLabel;
  final int amount;
  bool isPaid;
  final DateTime? nextDueDate;

  BillModel({
    required this.id,
    required this.title,
    required this.dueLabel,
    required this.amount,
    this.isPaid = false,
    this.nextDueDate,
  });

  int? get daysUntil {
    if (nextDueDate == null) return null;
    final today = DateTime.now();
    final d = DateTime(nextDueDate!.year, nextDueDate!.month, nextDueDate!.day);
    final t = DateTime(today.year, today.month, today.day);
    return d.difference(t).inDays;
  }
}

/// Bridge state UI AkarSaku v1.6.0 yang terhubung 100% ke data nyata
/// Cloud Firestore (`akarsaku`) melalui Riverpod `FinanceNotifier`.
class AkarSakuUiState extends ChangeNotifier {
  // Visual & Personalization
  bool isDark = true;
  AkarAccent accent = AkarAccent.emerald;
  AkarAmbient ambient = AkarAmbient.aurora;
  AkarDensity density = AkarDensity.comfortable;
  String language = 'ID';
  bool privacyMode = false;
  bool biometricLock = false;
  bool autoFxRate = true;
  bool showUsd = false;
  bool isSynced = true;

  // Edge-case / modal states
  bool deficitMode = false;
  bool showNudge = true;
  bool isSheetOpen = false;

  // Profile & Income settings (disinkronkan dari Firestore UserProfile)
  String userName = 'Kamu';
  String userEmail = '';
  String? avatarPath;
  int avatarIndex = 0;
  int paydayDate = 25;
  String incomeType = 'Tetap';
  int daysToPayday = 1;

  // Core Financials (disinkronkan dari Firestore; mulai bersih dari 0)
  int spentToday = 0;
  int totalBalance = 0;
  int goalReserved = 0;
  int ccDebt = 0;
  int upcomingBills = 0;
  int monthlyExpenseTotal = 0;
  int monthlyIncomeTotal = 0;
  int budgetUsedPct = 0;
  int unreconciledCount = 0;

  int get monthlyCashflow => monthlyIncomeTotal - monthlyExpenseTotal;

  /// Bulan yang sedang ditampilkan di Home (default = bulan ini).
  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  bool get canGoNextMonth {
    final now = DateTime.now();
    return selectedMonth.year < now.year ||
        (selectedMonth.year == now.year && selectedMonth.month < now.month);
  }

  void goToPreviousMonth() {
    selectedMonth = DateTime(selectedMonth.year, selectedMonth.month - 1);
    notifyListeners();
  }

  void goToNextMonth() {
    if (!canGoNextMonth) return;
    selectedMonth = DateTime(selectedMonth.year, selectedMonth.month + 1);
    notifyListeners();
  }

  bool dailyReminderEnabled = false;

  // Simulator & Insights
  int cuttingPercent = 30;
  int installmentPrice = 6000000;
  int installmentTenor = 6;

  // Data nyata dari Firestore (mulai kosong / 0)
  final List<WalletCardModel> wallets = [];
  final List<TransactionModel> transactions = [];
  final List<TransactionModel> allTransactions = [];
  final List<BillModel> bills = [];
  final List<BudgetModel> budgets = [];
  final List<GoalModel> goals = [];

  // Callbacks ke Riverpod / Firestore
  void Function({
    required String title,
    required String category,
    required String accountName,
    required int amount,
    required bool isExpense,
  })?
  onAddQuickTransaction;
  void Function(String billId)? onMarkBillPaid;
  void Function({
    required String title,
    required int amount,
    required DateTime dueDate,
  })?
  onAddBill;
  void Function(String billId)? onDeleteBill;
  void Function(BuildContext context, String billId)? onEditBill;
  void Function({String? id, required String categoryId, required int limit})?
  onUpsertBudget;
  void Function(String budgetId)? onDeleteBudget;
  void Function({
    required String title,
    required int targetAmount,
    required int monthlyContribution,
    bool isEmergencyFund,
    GoalInstrument? instrument,
  })?
  onAddGoal;
  void Function({
    required String goalId,
    required int amount,
    String? fromAccountId,
  })?
  onContributeGoal;
  void Function(String goalId)? onDeleteGoal;
  void Function({
    required String name,
    required String type,
    required int balance,
    required String accountNumber,
    required String last4,
    required String expiry,
    required String cardTheme,
    required String cardBackground,
    String? cardImagePath,
    int? creditLimit,
  })?
  onAddWallet;
  void Function({
    required String id,
    required String name,
    required String type,
    required int balance,
    required String accountNumber,
    required String last4,
    required String expiry,
    required String cardTheme,
    required String cardBackground,
    String? cardImagePath,
    bool clearImage,
    int? creditLimit,
  })?
  onUpdateWallet;
  void Function(String walletId)? onDeleteWallet;
  void Function({required String walletId, required int actualBalance})?
  onReconcileWallet;
  void Function(TransactionModel tx)? onRestoreTransaction;
  VoidCallback? onSettingsChanged;
  void Function({String? name, int? payday, String? income})? onUpdateProfile;
  void Function(String? path)? onUpdateAvatarPath;
  void Function(String txId)? onDeleteTransaction;
  void Function({
    required String id,
    required String title,
    required int amount,
    required bool isExpense,
    required String categoryId,
  })?
  onUpdateTransaction;
  VoidCallback? onSignOut;
  Future<void> Function()? onResetAllData;
  Future<void> Function(bool enabled)? onSetDailyReminder;
  VoidCallback? onTestNotification;
  Future<int> Function()? onAutoCategorizeAll;
  Future<void> Function({
    required String name,
    required String iconKey,
    required SpendingGroup group,
  })?
  onAddCustomCategory;

  /// Sinkronkan seluruh snapshot nyata dari Firestore `FinanceState` ke UI.
  void syncFromFinance(
    FinanceState fs,
    DailyAllowance allowance, {
    String? email,
    String? googleName,
    bool synced = true,
  }) {
    isSynced = synced;
    final rawName = fs.profile.displayName.trim();
    final fallbackGoogle = googleName?.trim() ?? '';
    userName =
        (rawName.isEmpty || rawName == 'Kamu') && fallbackGoogle.isNotEmpty
        ? fallbackGoogle
        : (rawName.isEmpty ? 'Kamu' : rawName);
    if (email != null) userEmail = email;
    paydayDate = fs.profile.paydayDate;
    dailyReminderEnabled = fs.profile.dailyReminderEnabled;
    incomeType = switch (fs.profile.incomeType) {
      IncomeType.fixed => 'Tetap',
      IncomeType.mixed => 'Campuran',
      IncomeType.irregular => 'Tidak Tentu',
    };
    daysToPayday = allowance.daysUntilPayday;
    totalBalance = allowance.liquidBalance;
    goalReserved = allowance.goalAllocation;
    ccDebt = allowance.creditCardDue;
    upcomingBills = allowance.commitmentsDue;
    deficitMode = fs.accounts.isNotEmpty && allowance.isDeficit;

    final today = DateHelpers.dateOnly(DateTime.now());
    spentToday = fs.transactions
        .where(
          (t) =>
              t.type == TxType.expense && DateHelpers.dateOnly(t.date) == today,
        )
        .fold<int>(0, (s, t) => s + t.amount);

    final filterYear = selectedMonth.year;
    final filterMonth = selectedMonth.month;
    final monthExpenses = fs.transactions.where(
      (t) =>
          t.type == TxType.expense &&
          t.date.year == filterYear &&
          t.date.month == filterMonth,
    );
    monthlyExpenseTotal = monthExpenses.fold<int>(0, (s, t) => s + t.amount);
    monthlyIncomeTotal = fs.transactions
        .where(
          (t) =>
              t.type == TxType.income &&
              t.date.year == filterYear &&
              t.date.month == filterMonth,
        )
        .fold<int>(0, (s, t) => s + t.amount);
    unreconciledCount = fs.accounts
        .where((a) => a.completenessPct < 100)
        .length;

    // Map rekening → WalletCardModel (dengan Grouped Multi-Pocket)
    wallets
      ..clear()
      ..addAll(_mapWallets(fs.sortedAccounts));

    // Map mutasi → TransactionModel (semua mutasi untuk Bedah Pengeluaran & 60 terbaru untuk Beranda)
    final mappedTxs = [
      for (final tx in fs.recentTransactions)
        () {
          final cat = categoryById(tx.categoryId);
          return TransactionModel(
            id: tx.id,
            title: tx.title,
            categoryId: tx.categoryId,
            category: cat.name,
            spendingGroup: cat.group,
            accountName: fs.accountById(tx.accountId)?.name ?? 'Rekening',
            amount: tx.signedAmount(),
            date: tx.date,
            dateLabel: _formatTxDate(tx.date, today),
            verified: tx.isVerifiedByPdf,
            isTransferPair: tx.pairedTransferId != null,
            icon: categoryIcon(tx.categoryId),
          );
        }(),
    ];
    allTransactions
      ..clear()
      ..addAll(mappedTxs);
    transactions
      ..clear()
      ..addAll(mappedTxs.take(60));

    // Map tagihan → BillModel
    bills
      ..clear()
      ..addAll([
        for (final c in fs.commitments)
          BillModel(
            id: c.id,
            title: c.title,
            dueLabel:
                '${c.nextDueDate.day}/${c.nextDueDate.month}/${c.nextDueDate.year}',
            amount: c.amount,
            isPaid: c.isPaidThisCycle,
            nextDueDate: c.nextDueDate,
          ),
      ]);

    // Map budget nyata dari Firestore + pengeluaran aktual bulan ini per kategori
    final spentByCategory = <String, int>{};
    for (final t in monthExpenses) {
      spentByCategory[t.categoryId] =
          (spentByCategory[t.categoryId] ?? 0) + t.amount;
    }
    budgets
      ..clear()
      ..addAll([
        for (final b in fs.budgets)
          BudgetModel(
            id: b.id,
            categoryId: b.categoryId,
            title: categoryById(b.categoryId).name,
            used: spentByCategory[b.categoryId] ?? 0,
            limit: b.limitAmount,
          ),
      ]);
    final totalBudgetLimit = budgets.fold<int>(0, (s, b) => s + b.limit);
    final totalBudgetUsed = budgets.fold<int>(0, (s, b) => s + b.used);
    budgetUsedPct = totalBudgetLimit > 0
        ? ((totalBudgetUsed * 100) / totalBudgetLimit).round()
        : 0;

    // Map target tabungan (goals) nyata dari Firestore
    goals
      ..clear()
      ..addAll([
        for (final g in fs.goals)
          GoalModel(
            id: g.id,
            title: g.title,
            targetAmount: g.targetAmount,
            currentAmount: g.currentAmount,
            monthlyContribution: g.monthlyContribution,
            isEmergencyFund: g.isEmergencyFund,
            instrumentLabel: g.instrument?.label,
          ),
      ]);

    notifyListeners();
  }

  static List<WalletCardModel> _mapWallets(List<Account> accounts) {
    const multiPocketBanks = {'JAGO'};
    final grouped = <String, List<Account>>{};
    final order = <String>[];
    for (final a in accounts) {
      final code = a.bankCode?.toUpperCase() ?? Account.inferBankCode(a.name);
      final key =
          (a.type == AccountType.bank &&
              code != null &&
              multiPocketBanks.contains(code))
          ? 'group:$code'
          : 'single:${a.id}';
      if (!grouped.containsKey(key)) {
        order.add(key);
        grouped[key] = [];
      }
      grouped[key]!.add(a);
    }

    return [for (final k in order) _toCardModel(grouped[k]!)];
  }

  static WalletCardModel _toSingleModel(Account a) {
    final isCc = a.type == AccountType.creditCard;
    final wp = a.cardWallpaper;
    final imgPath = (wp != null && wp.startsWith('file:'))
        ? wp.substring(5)
        : null;
    final bgPattern = (wp == null || wp.startsWith('file:')) ? 'plain' : wp;
    final inferredCode =
        a.bankCode?.toUpperCase() ?? Account.inferBankCode(a.name);
    return WalletCardModel(
      id: a.id,
      name: a.name,
      subtitle: a.type.label,
      type: isCc
          ? 'cc'
          : (a.type == AccountType.ewallet
                ? 'ewallet'
                : (a.type == AccountType.cash ? 'cash' : 'bank')),
      maskedNumber: maskCardNumber(a.maskedNumber).isEmpty
          ? (a.accountNumber != null && a.accountNumber!.length >= 4
                ? '•••• ${a.accountNumber!.substring(a.accountNumber!.length - 4)}'
                : '•••• ••••')
          : maskCardNumber(a.maskedNumber),
      expiry: formatExpiry(a.expiry).isEmpty
          ? 'ACTIVE'
          : formatExpiry(a.expiry),
      balance: a.balance,
      completeness: a.completenessPct,
      gradient: _gradientForTheme(a.cardTheme),
      cardTheme: a.cardTheme,
      cardBackground: bgPattern,
      cardImagePath: imgPath,
      accountNumber: a.accountNumber ?? '',
      bankCode: inferredCode,
      rawLast4: a.maskedNumber ?? '',
      rawExpiry: a.expiry ?? '',
      isCreditCard: isCc,
      rewardCapUsed: a.ccMeta?.rewardEarnedThisMonth,
      rewardCapMax: a.ccMeta?.rewardCapMonthly,
      dueDaysLeft: a.ccMeta?.dueDate,
      creditLimit: isCc && (a.ccMeta?.creditLimit ?? 0) > 0
          ? a.ccMeta!.creditLimit
          : null,
    );
  }

  static WalletCardModel _toCardModel(List<Account> list) {
    if (list.length == 1) return _toSingleModel(list.first);
    final a = list.first;
    final total = list.fold<int>(0, (s, x) => s + x.balance);
    final single = _toSingleModel(a);
    final code = single.bankCode ?? a.name;
    return WalletCardModel(
      id: a.id,
      name: '$code · ${list.length} Kantong',
      subtitle: 'Grup Multi-Pocket Aktif',
      type: 'pocket_group',
      maskedNumber: single.maskedNumber,
      expiry: single.expiry,
      balance: total,
      completeness: a.completenessPct,
      gradient: single.gradient,
      cardTheme: single.cardTheme,
      cardBackground: single.cardBackground,
      cardImagePath: single.cardImagePath,
      accountNumber: single.accountNumber,
      bankCode: single.bankCode,
      rawLast4: single.rawLast4,
      rawExpiry: single.rawExpiry,
      pocketCards: [for (final item in list) _toSingleModel(item)],
    );
  }

  static List<Color> _gradientForTheme(String theme) => switch (theme) {
    'ocean' => const [Color(0xFF0F2942), Color(0xFF1D4ED8)],
    'sunset' => const [Color(0xFF431407), Color(0xFFEA580C)],
    'midnight' => const [Color(0xFF1E1B4B), Color(0xFF4F46E5)],
    'gold' => const [Color(0xFF3B1F0B), Color(0xFFD97706)],
    'slate' => const [Color(0xFF1E293B), Color(0xFF475569)],
    _ => const [Color(0xFF0B3C2D), Color(0xFF0F766E)],
  };

  static String _formatTxDate(DateTime dt, DateTime today) {
    final d = DateHelpers.dateOnly(dt);
    final hhmm =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    if (d == today) return 'Hari ini · $hhmm';
    if (d == today.subtract(const Duration(days: 1))) return 'Kemarin · $hhmm';
    return '${dt.day}/${dt.month} · $hhmm';
  }

  double get reserveRate {
    if (incomeType == 'Tetap') return 0.10;
    if (incomeType == 'Tidak Tentu') return 0.20;
    return 0.15;
  }

  /// Rumus Jatah Harian dengan proteksi Mode Defisit (tidak pernah tampil angka minus).
  int get dailyAllowance {
    if (deficitMode) return 0;
    final unpaidBills = bills
        .where((b) => !b.isPaid)
        .fold<int>(0, (s, b) => s + b.amount);
    final rawPool = totalBalance - goalReserved - ccDebt - unpaidBills;
    if (rawPool <= 0) return 0;
    final afterReserve = (rawPool * (1 - reserveRate)).round();
    final perDay = (afterReserve / (daysToPayday < 1 ? 1 : daysToPayday))
        .round();
    return (perDay - spentToday).clamp(0, 999999999);
  }

  int get dailyAllowanceCap {
    if (deficitMode) return 0;
    final unpaidBills = bills
        .where((b) => !b.isPaid)
        .fold<int>(0, (s, b) => s + b.amount);
    final rawPool = totalBalance - goalReserved - ccDebt - unpaidBills;
    if (rawPool <= 0) return 0;
    return ((rawPool * (1 - reserveRate)) /
            (daysToPayday < 1 ? 1 : daysToPayday))
        .round();
  }

  AkarPalette get palette =>
      AkarPalette(isDark: isDark, accentOption: accent, density: density);

  void toggleTheme() {
    isDark = !isDark;
    onSettingsChanged?.call();
    notifyListeners();
  }

  void setAccent(AkarAccent value) {
    accent = value;
    onSettingsChanged?.call();
    notifyListeners();
  }

  void setAmbient(AkarAmbient value) {
    ambient = value;
    onSettingsChanged?.call();
    notifyListeners();
  }

  void setDensity(AkarDensity value) {
    density = value;
    onSettingsChanged?.call();
    notifyListeners();
  }

  void setLanguage(String value) {
    language = value;
    onSettingsChanged?.call();
    notifyListeners();
  }

  void togglePrivacy() {
    privacyMode = !privacyMode;
    onSettingsChanged?.call();
    notifyListeners();
  }

  void toggleDeficitMode() {
    deficitMode = !deficitMode;
    notifyListeners();
  }

  void dismissNudge() {
    showNudge = false;
    notifyListeners();
  }

  void setSheetOpen(bool open) {
    if (isSheetOpen != open) {
      isSheetOpen = open;
      notifyListeners();
    }
  }

  void toggleShowUsd() {
    showUsd = !showUsd;
    notifyListeners();
  }

  void updateProfile({
    String? name,
    int? avatar,
    int? payday,
    String? income,
    String? photoPath,
    bool clearPhoto = false,
  }) {
    if (name != null && name.trim().isNotEmpty) userName = name.trim();
    if (avatar != null) avatarIndex = avatar;
    if (payday != null) paydayDate = payday.clamp(1, 31);
    if (income != null) incomeType = income;
    if (clearPhoto) {
      avatarPath = null;
      onUpdateAvatarPath?.call(null);
    } else if (photoPath != null) {
      avatarPath = photoPath;
      onUpdateAvatarPath?.call(photoPath);
    }
    onUpdateProfile?.call(name: name, payday: payday, income: income);
    notifyListeners();
  }

  void markBillPaid(String id) {
    final idx = bills.indexWhere((b) => b.id == id);
    if (idx < 0) return;
    bills[idx].isPaid = !bills[idx].isPaid;
    onMarkBillPaid?.call(id);
    notifyListeners();
  }

  void addQuickTransaction({
    required String title,
    required String category,
    required String accountName,
    required int amount,
    required bool isExpense,
    IconData icon = AkarIcons.receipt,
  }) {
    final signedAmount = isExpense ? -amount.abs() : amount.abs();
    transactions.insert(
      0,
      TransactionModel(
        id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        category: category,
        accountName: accountName,
        amount: signedAmount,
        dateLabel: 'Baru saja',
        verified: false,
        icon: icon,
      ),
    );
    if (isExpense) {
      spentToday += amount.abs();
      totalBalance -= amount.abs();
    } else {
      totalBalance += amount.abs();
    }
    onAddQuickTransaction?.call(
      title: title,
      category: category,
      accountName: accountName,
      amount: amount.abs(),
      isExpense: isExpense,
    );
    notifyListeners();
  }

  TransactionModel removeTransactionAt(int index) {
    final removed = transactions.removeAt(index);
    allTransactions.removeWhere((t) => t.id == removed.id);
    onDeleteTransaction?.call(removed.id);
    notifyListeners();
    return removed;
  }

  void removeTransactionById(String id) {
    transactions.removeWhere((t) => t.id == id);
    allTransactions.removeWhere((t) => t.id == id);
    onDeleteTransaction?.call(id);
    notifyListeners();
  }

  void updateTransaction({
    required String id,
    required String title,
    required int amount,
    required bool isExpense,
    required String categoryName,
    required String categoryId,
    required IconData icon,
  }) {
    final idx = transactions.indexWhere((t) => t.id == id);
    if (idx >= 0) {
      final old = transactions[idx];
      final nextSigned = isExpense ? -amount.abs() : amount.abs();
      totalBalance += (nextSigned - old.amount);
      transactions[idx] = TransactionModel(
        id: old.id,
        title: title,
        category: categoryName,
        accountName: old.accountName,
        amount: nextSigned,
        dateLabel: old.dateLabel,
        verified: old.verified,
        isTransferPair: old.isTransferPair,
        icon: icon,
      );
    }
    onUpdateTransaction?.call(
      id: id,
      title: title,
      amount: amount.abs(),
      isExpense: isExpense,
      categoryId: categoryId,
    );
    notifyListeners();
  }

  void insertTransactionAt(int index, TransactionModel tx) {
    final safeIdx = index.clamp(0, transactions.length);
    transactions.insert(safeIdx, tx);
    onRestoreTransaction?.call(tx);
    notifyListeners();
  }

  void updateCuttingPercent(int pct) {
    cuttingPercent = pct;
    notifyListeners();
  }

  void updateInstallmentSim({int? price, int? tenor}) {
    if (price != null) installmentPrice = price;
    if (tenor != null) installmentTenor = tenor;
    notifyListeners();
  }
}
