import 'package:flutter/foundation.dart';

enum AccountType {
  bank('bank', 'Bank'),
  ewallet('ewallet', 'E-Wallet'),
  cash('cash', 'Tunai'),
  creditCard('credit_card', 'Kartu Kredit'),
  debt('debt', 'Utang'),
  investment('investment', 'Investasi');

  const AccountType(this.wire, this.label);
  final String wire;
  final String label;

  static AccountType fromWire(String v) =>
      values.firstWhere((t) => t.wire == v, orElse: () => AccountType.bank);

  /// Aset likuid untuk perhitungan Jatah Harian.
  bool get isLiquid =>
      this == AccountType.bank ||
      this == AccountType.ewallet ||
      this == AccountType.cash;
}

/// Metadata khusus kartu kredit (`ccMeta`, SCHEMA.md).
@immutable
class CreditCardMeta {
  const CreditCardMeta({
    required this.billingDate,
    required this.dueDate,
    this.rewardCapMonthly = 0,
    this.rewardEarnedThisMonth = 0,
    this.rewardRatesBps = const {},
    this.defaultRewardBps = 0,
    this.consecutiveFullPaidCycles = 0,
    this.isLooseDebtMode = false,
    this.creditLimit = 0,
    this.monthlyInterestBps = 175,
  });

  /// Tanggal cetak tagihan (1–31).
  final int billingDate;

  /// Tanggal jatuh tempo (1–31).
  final int dueDate;

  /// Batas reward per bulan (Rupiah). 0 = tanpa batas.
  final int rewardCapMonthly;

  /// Reward yang sudah didapat bulan ini (Rupiah).
  final int rewardEarnedThisMonth;

  /// Reward rate per `categoryId` dalam basis point (100 bps = 1%).
  final Map<String, int> rewardRatesBps;

  /// Reward rate default untuk kategori lain (bps).
  final int defaultRewardBps;

  final int consecutiveFullPaidCycles;
  final bool isLooseDebtMode;
  final int creditLimit;

  /// Bunga per bulan (bps). Default 1,75% (batas atas BI 2024).
  final int monthlyInterestBps;

  int rewardBpsFor(String categoryId) =>
      rewardRatesBps[categoryId] ?? defaultRewardBps;

  /// Sisa cap reward bulan ini. `null` = tanpa batas.
  int? get remainingRewardCap => rewardCapMonthly <= 0
      ? null
      : (rewardCapMonthly - rewardEarnedThisMonth).clamp(0, rewardCapMonthly);

  CreditCardMeta copyWith({
    int? billingDate,
    int? dueDate,
    int? rewardCapMonthly,
    int? rewardEarnedThisMonth,
    Map<String, int>? rewardRatesBps,
    int? defaultRewardBps,
    int? consecutiveFullPaidCycles,
    bool? isLooseDebtMode,
    int? creditLimit,
    int? monthlyInterestBps,
  }) => CreditCardMeta(
    billingDate: billingDate ?? this.billingDate,
    dueDate: dueDate ?? this.dueDate,
    rewardCapMonthly: rewardCapMonthly ?? this.rewardCapMonthly,
    rewardEarnedThisMonth: rewardEarnedThisMonth ?? this.rewardEarnedThisMonth,
    rewardRatesBps: rewardRatesBps ?? this.rewardRatesBps,
    defaultRewardBps: defaultRewardBps ?? this.defaultRewardBps,
    consecutiveFullPaidCycles:
        consecutiveFullPaidCycles ?? this.consecutiveFullPaidCycles,
    isLooseDebtMode: isLooseDebtMode ?? this.isLooseDebtMode,
    creditLimit: creditLimit ?? this.creditLimit,
    monthlyInterestBps: monthlyInterestBps ?? this.monthlyInterestBps,
  );

  Map<String, Object?> toMap() => {
    'billingDate': billingDate,
    'dueDate': dueDate,
    'rewardCapMonthly': rewardCapMonthly,
    'rewardEarnedThisMonth': rewardEarnedThisMonth,
    'rewardRatesBps': rewardRatesBps,
    'defaultRewardBps': defaultRewardBps,
    'consecutiveFullPaidCycles': consecutiveFullPaidCycles,
    'isLooseDebtMode': isLooseDebtMode,
    'creditLimit': creditLimit,
    'monthlyInterestBps': monthlyInterestBps,
  };

  factory CreditCardMeta.fromMap(Map<String, Object?> m) => CreditCardMeta(
    billingDate: m['billingDate'] as int,
    dueDate: m['dueDate'] as int,
    rewardCapMonthly: (m['rewardCapMonthly'] as int?) ?? 0,
    rewardEarnedThisMonth: (m['rewardEarnedThisMonth'] as int?) ?? 0,
    rewardRatesBps: Map<String, int>.from(
      (m['rewardRatesBps'] as Map?) ?? const <String, int>{},
    ),
    defaultRewardBps: (m['defaultRewardBps'] as int?) ?? 0,
    consecutiveFullPaidCycles: (m['consecutiveFullPaidCycles'] as int?) ?? 0,
    isLooseDebtMode: (m['isLooseDebtMode'] as bool?) ?? false,
    creditLimit: (m['creditLimit'] as int?) ?? 0,
    monthlyInterestBps: (m['monthlyInterestBps'] as int?) ?? 175,
  );
}

@immutable
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    this.currency = 'IDR',
    required this.balance,
    this.order = 0,
    this.accountNumber,
    this.maskedNumber,
    this.expiry,
    this.cardTheme = 'emerald',
    this.cardWallpaper,
    this.completenessPct = 0,
    this.lastReconciledAt,
    this.lastStatementEndDate,
    this.ccMeta,
    this.bankCode,
    this.excludeFromDailyAllowance = false,
  });

  final String id;
  final String name;
  final AccountType type;
  final String currency;

  /// Saldo berjalan (satuan terkecil). Negatif untuk tagihan CC/utang.
  final int balance;
  final int order;

  /// Nomor rekening bank / Pocket ID (dipakai mencocokkan e-statement PDF).
  final String? accountNumber;
  final String? maskedNumber;
  final String? expiry;
  final String cardTheme;

  /// Preset pola (`waves`, `grid`, `topo`) atau path gambar lokal untuk latar kartu.
  final String? cardWallpaper;
  final int completenessPct;
  final DateTime? lastReconciledAt;

  /// Tanggal akhir periode e-statement terbaru yang pernah diimpor ke akun ini.
  final DateTime? lastStatementEndDate;
  final CreditCardMeta? ccMeta;

  /// Kode bank untuk impor e-statement (mis. `BCA`, `JAGO`).
  final String? bankCode;

  /// Jika true, akun ini dikecualikan dari perhitungan Jatah Harian
  /// (mis. akun investasi RDPU, Obligasi SBN).
  final bool excludeFromDailyAllowance;

  /// Deteksi kode bank dari nama rekening (mis. "BCA Utama" → `BCA`).
  static String? inferBankCode(String name) {
    final u = name.toUpperCase();
    // Nilai = `BankCode.name.toUpperCase()`; yang spesifik lebih dulu.
    const rules = [
      (r'SEA\s*BANK', 'SEABANK'),
      (r'SUPER\s*BANK', 'SUPERBANK'),
      (r'JAGO', 'JAGO'),
      (r'JENIUS', 'JENIUS'),
      (r'HONEST', 'HONEST'),
      (r'\bBLU\b|BCA\s+DIGITAL', 'BLU'),
      (r'BANK\s+RAYA', 'RAYA'),
      (r'\bNEO\b|NEOBANK', 'NEO'),
      (r'ALLO', 'ALLO'),
      (r'LINE\s*BANK|HANA', 'LINEBANK'),
      (r'\bKROM\b', 'KROM'),
      (r'\bBSI\b|SYARIAH\s+INDONESIA', 'BSI'),
      (r'MUAMALAT', 'MUAMALAT'),
      (r'\bBTN\b', 'BTN'),
      (r'\bDKI\b', 'BANKDKI'),
      (r'\bBJB\b', 'BJB'),
      (r'JATIM', 'JATIM'),
      (r'JATENG', 'JATENG'),
      (r'CIMB|OCTO', 'CIMB'),
      (r'PERMATA', 'PERMATA'),
      (r'DANAMON', 'DANAMON'),
      (r'OCBC', 'OCBC'),
      (r'MAYBANK', 'MAYBANK'),
      (r'PANIN', 'PANIN'),
      (r'BANK\s*MEGA', 'MEGA'),
      (r'SINARMAS', 'SINARMAS'),
      (r'\bUOB\b|TMRW', 'UOB'),
      (r'\bDBS\b|DIGIBANK', 'DBS'),
      (r'HSBC', 'HSBC'),
      (r'BTPN', 'BTPN'),
      (r'MANDIRI|LIVIN', 'MANDIRI'),
      (r'\bBCA\b', 'BCA'),
      (r'\bBRI\b', 'BRI'),
      (r'\bBNI\b', 'BNI'),
    ];
    for (final (pattern, code) in rules) {
      if (RegExp(pattern).hasMatch(u)) return code;
    }
    return null;
  }

  Account copyWith({
    String? name,
    AccountType? type,
    int? balance,
    int? order,
    String? accountNumber,
    String? maskedNumber,
    String? expiry,
    String? cardTheme,
    String? cardWallpaper,
    bool clearCardWallpaper = false,
    int? completenessPct,
    DateTime? lastReconciledAt,
    DateTime? lastStatementEndDate,
    CreditCardMeta? ccMeta,
    String? bankCode,
    bool? excludeFromDailyAllowance,
  }) => Account(
    id: id,
    name: name ?? this.name,
    type: type ?? this.type,
    currency: currency,
    balance: balance ?? this.balance,
    order: order ?? this.order,
    accountNumber: accountNumber ?? this.accountNumber,
    maskedNumber: maskedNumber ?? this.maskedNumber,
    expiry: expiry ?? this.expiry,
    cardTheme: cardTheme ?? this.cardTheme,
    cardWallpaper: clearCardWallpaper
        ? null
        : (cardWallpaper ?? this.cardWallpaper),
    completenessPct: completenessPct ?? this.completenessPct,
    lastReconciledAt: lastReconciledAt ?? this.lastReconciledAt,
    lastStatementEndDate: lastStatementEndDate ?? this.lastStatementEndDate,
    ccMeta: ccMeta ?? this.ccMeta,
    bankCode: bankCode ?? this.bankCode,
    excludeFromDailyAllowance:
        excludeFromDailyAllowance ?? this.excludeFromDailyAllowance,
  );

  Map<String, Object?> toMap() => {
    'name': name,
    'type': type.wire,
    'currency': currency,
    'balance': balance,
    'order': order,
    if (accountNumber != null) 'accountNumber': accountNumber,
    'maskedNumber': maskedNumber,
    'expiry': expiry,
    'cardTheme': cardTheme,
    if (cardWallpaper != null) 'cardWallpaper': cardWallpaper,
    'completenessPct': completenessPct,
    'lastReconciledAt': lastReconciledAt,
    if (lastStatementEndDate != null)
      'lastStatementEndDate': lastStatementEndDate,
    'ccMeta': ccMeta?.toMap(),
    'bankCode': bankCode,
    if (excludeFromDailyAllowance) 'excludeFromDailyAllowance': true,
  };

  factory Account.fromMap(String id, Map<String, Object?> m) => Account(
    id: id,
    name: m['name'] as String,
    type: AccountType.fromWire(m['type'] as String),
    currency: (m['currency'] as String?) ?? 'IDR',
    balance: m['balance'] as int,
    order: (m['order'] as int?) ?? 0,
    accountNumber: m['accountNumber'] as String?,
    maskedNumber: m['maskedNumber'] as String?,
    expiry: m['expiry'] as String?,
    cardTheme: (m['cardTheme'] as String?) ?? 'emerald',
    cardWallpaper: m['cardWallpaper'] as String?,
    completenessPct: (m['completenessPct'] as int?) ?? 0,
    lastReconciledAt: m['lastReconciledAt'] as DateTime?,
    lastStatementEndDate: m['lastStatementEndDate'] as DateTime?,
    ccMeta: m['ccMeta'] == null
        ? null
        : CreditCardMeta.fromMap(Map<String, Object?>.from(m['ccMeta'] as Map)),
    bankCode: m['bankCode'] as String?,
    excludeFromDailyAllowance:
        (m['excludeFromDailyAllowance'] as bool?) ?? false,
  );
}
