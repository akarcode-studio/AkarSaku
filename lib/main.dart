import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/firebase_env.dart';
import 'core/state/akarsaku_ui_state.dart';
import 'core/theme/akarsaku_theme.dart';
import 'core/theme/ambient_backdrop.dart';
import 'core/theme/app_tokens.dart';
import 'features/auth/sign_in_screen.dart';
import 'features/commitments/widgets/commitment_sheets.dart';
import 'features/capture/import/category_guesser.dart';
import 'features/shell/akarsaku_shell.dart';
import 'shared/i18n/app_text.dart' show AppLocaleScope;
import 'shared/models/account.dart';
import 'shared/models/budget.dart';
import 'shared/models/category.dart';
import 'shared/models/commitment.dart';
import 'shared/models/goal.dart';
import 'shared/models/transaction.dart';
import 'shared/models/user_profile.dart';
import 'shared/providers/auth_providers.dart';
import 'shared/providers/customization_provider.dart';
import 'shared/providers/finance_providers.dart';
import 'shared/providers/preferences_provider.dart';
import 'shared/services/app_data_sync_service.dart';
import 'shared/services/home_widget_sync_service.dart';
import 'shared/services/notification_service.dart';
import 'shared/services/settings_sync_service.dart';
import 'shared/widgets/app_splash_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  final prefs = await SharedPreferences.getInstance();
  CategoryGuesser.loadLearnedRules(prefs);

  // AkarSaku 100% berbasis cloud database & login (tidak ada mode lokal).
  var firebaseEnabled = false;
  try {
    final options = FirebaseEnv.currentPlatform;
    await (options != null
        ? Firebase.initializeApp(options: options)
        : Firebase.initializeApp());
    firebaseEnabled = true;
  } on Object catch (e) {
    debugPrint('Firebase gagal diinisialisasi (${e.runtimeType}).');
  }

  if (!firebaseEnabled) {
    runApp(const _CloudRequiredApp());
    return;
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseEnabledProvider.overrideWithValue(true),
      ],
      child: const AkarSakuApp(),
    ),
  );
}

class AkarSakuApp extends ConsumerStatefulWidget {
  const AkarSakuApp({super.key});

  @override
  ConsumerState<AkarSakuApp> createState() => _AkarSakuAppState();
}

class _AkarSakuAppState extends ConsumerState<AkarSakuApp> {
  final AkarSakuUiState _uiState = AkarSakuUiState();

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _uiState.avatarPath = prefs.getString('profile_avatar_path');
    _uiState.isDark = prefs.getBool('ui_is_dark') ?? true;
    _uiState.language = prefs.getString('ui_language') ?? 'ID';
    _uiState.privacyMode = prefs.getBool('ui_privacy_mode') ?? false;
    final accIdx = prefs.getInt('ui_accent_idx');
    if (accIdx != null && accIdx >= 0 && accIdx < AkarAccent.values.length) {
      _uiState.accent = AkarAccent.values[accIdx];
    }
    final ambIdx = prefs.getInt('ui_ambient_idx');
    if (ambIdx != null && ambIdx >= 0 && ambIdx < AkarAmbient.values.length) {
      _uiState.ambient = AkarAmbient.values[ambIdx];
    }
    final denIdx = prefs.getInt('ui_density_idx');
    if (denIdx != null && denIdx >= 0 && denIdx < AkarDensity.values.length) {
      _uiState.density = AkarDensity.values[denIdx];
    }
    _wireCallbacks();
  }

  void _wireCallbacks() {
    _uiState.onAddQuickTransaction =
        ({
          required String title,
          required String category,
          required String accountName,
          required int amount,
          required bool isExpense,
        }) async {
          final n = ref.read(financeProvider.notifier);
          final fs = ref.read(financeProvider);
          String accountId;
          if (fs.accounts.isEmpty) {
            final newAccId = n.newId();
            await n.addAccount(
              Account(
                id: newAccId,
                name: accountName.isEmpty ? 'Dompet Utama' : accountName,
                type: AccountType.bank,
                balance: 0,
              ),
            );
            accountId = newAccId;
          } else {
            final matched = fs.accounts.where(
              (a) => a.name.toLowerCase() == accountName.toLowerCase(),
            );
            accountId = matched.isNotEmpty
                ? matched.first.id
                : fs.sortedAccounts.first.id;
          }
          await n.addTransaction(
            TransactionRecord(
              id: n.newId(),
              accountId: accountId,
              type: isExpense ? TxType.expense : TxType.income,
              amount: amount,
              categoryId: CategoryGuesser.guess(title, isCredit: !isExpense),
              title: title,
              date: DateTime.now(),
            ),
          );
        };

    _uiState.onMarkBillPaid = (billId) {
      ref.read(financeProvider.notifier).markCommitmentPaid(billId);
    };

    _uiState.onAddBill =
        ({
          required String title,
          required int amount,
          required DateTime dueDate,
        }) {
          final n = ref.read(financeProvider.notifier);
          n.addCommitment(
            Commitment(
              id: n.newId(),
              title: title,
              type: CommitmentType.bill,
              amount: amount,
              frequency: Frequency.monthly,
              nextDueDate: dueDate,
            ),
          );
        };

    _uiState.onDeleteBill = (billId) {
      ref.read(financeProvider.notifier).deleteCommitment(billId);
    };

    _uiState.onEditBill = (context, billId) {
      final c = ref
          .read(financeProvider)
          .commitments
          .where((c) => c.id == billId)
          .firstOrNull;
      if (c == null) return;
      AddCommitmentSheet.show(context, existing: c);
    };

    _uiState.onUpsertBudget =
        ({String? id, required String categoryId, required int limit}) {
          final n = ref.read(financeProvider.notifier);
          n.upsertBudget(
            Budget(
              id: id ?? n.newId(),
              categoryId: categoryId,
              limitAmount: limit,
            ),
          );
        };

    _uiState.onDeleteBudget = (budgetId) {
      ref.read(financeProvider.notifier).deleteBudget(budgetId);
    };

    _uiState.onAddGoal =
        ({
          required String title,
          required int targetAmount,
          required int monthlyContribution,
          bool isEmergencyFund = false,
          GoalInstrument? instrument,
        }) {
          final n = ref.read(financeProvider.notifier);
          n.addGoal(
            Goal(
              id: n.newId(),
              title: title,
              targetAmount: targetAmount,
              currentAmount: 0,
              monthlyContribution: monthlyContribution,
              isEmergencyFund: isEmergencyFund,
              instrument: instrument,
            ),
          );
        };

    _uiState.onContributeGoal =
        ({required String goalId, required int amount, String? fromAccountId}) {
          ref
              .read(financeProvider.notifier)
              .contributeGoal(
                goalId: goalId,
                amount: amount,
                fromAccountId: fromAccountId,
              );
        };

    _uiState.onDeleteGoal = (goalId) {
      ref.read(financeProvider.notifier).deleteGoal(goalId);
    };

    AccountType parseAccType(String t) => switch (t) {
      'cc' => AccountType.creditCard,
      'ewallet' => AccountType.ewallet,
      'cash' => AccountType.cash,
      _ => AccountType.bank,
    };

    _uiState.onAddWallet =
        ({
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
        }) {
          final n = ref.read(financeProvider.notifier);
          final wp = (cardImagePath != null && cardImagePath.isNotEmpty)
              ? 'file:$cardImagePath'
              : (cardBackground == 'plain' ? null : cardBackground);
          final cleanAccNo = accountNumber.replaceAll(RegExp(r'\D'), '');
          n.addAccount(
            Account(
              id: n.newId(),
              name: name,
              type: parseAccType(type),
              balance: balance,
              accountNumber: cleanAccNo.isEmpty ? null : cleanAccNo,
              maskedNumber: last4.isEmpty ? null : last4,
              expiry: expiry.isEmpty ? null : expiry,
              cardTheme: cardTheme,
              cardWallpaper: wp,
              bankCode: Account.inferBankCode(name),
              ccMeta: type == 'cc'
                  ? CreditCardMeta(
                      billingDate: 20,
                      dueDate: 5,
                      creditLimit: creditLimit ?? 0,
                    )
                  : null,
            ),
          );
        };

    _uiState.onUpdateWallet =
        ({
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
          bool clearImage = false,
          int? creditLimit,
        }) {
          final fs = ref.read(financeProvider);
          final found = fs.accounts.where((a) => a.id == id);
          if (found.isEmpty) return;
          final old = found.first;
          final wp = clearImage
              ? (cardBackground == 'plain' ? null : cardBackground)
              : ((cardImagePath != null && cardImagePath.isNotEmpty)
                    ? 'file:$cardImagePath'
                    : (cardBackground == 'plain' ? null : cardBackground));
          final cleanAccNo = accountNumber.replaceAll(RegExp(r'\D'), '');
          ref
              .read(financeProvider.notifier)
              .updateAccount(
                Account(
                  id: old.id,
                  name: name,
                  type: parseAccType(type),
                  currency: old.currency,
                  balance: balance,
                  order: old.order,
                  accountNumber: cleanAccNo.isEmpty ? null : cleanAccNo,
                  maskedNumber: last4.isEmpty ? null : last4,
                  expiry: expiry.isEmpty ? null : expiry,
                  cardTheme: cardTheme,
                  cardWallpaper: wp,
                  completenessPct: old.completenessPct,
                  lastReconciledAt: old.lastReconciledAt,
                  lastStatementEndDate: old.lastStatementEndDate,
                  ccMeta: type != 'cc'
                      ? old.ccMeta
                      : (old.ccMeta ??
                                const CreditCardMeta(
                                  billingDate: 20,
                                  dueDate: 5,
                                ))
                            .copyWith(creditLimit: creditLimit),
                  bankCode: Account.inferBankCode(name) ?? old.bankCode,
                ),
              );
        };

    _uiState.onDeleteWallet = (walletId) {
      ref.read(financeProvider.notifier).deleteAccount(walletId);
    };

    _uiState.onReconcileWallet =
        ({required String walletId, required int actualBalance}) {
          ref
              .read(financeProvider.notifier)
              .reconcileAccount(
                accountId: walletId,
                actualBalance: actualBalance,
              );
        };

    _uiState.onRestoreTransaction = (tx) {
      final fs = ref.read(financeProvider);
      if (fs.accounts.isEmpty) return;
      final matched = fs.accounts.where(
        (a) => a.name.toLowerCase() == tx.accountName.toLowerCase(),
      );
      final accountId = matched.isNotEmpty
          ? matched.first.id
          : fs.sortedAccounts.first.id;
      ref
          .read(financeProvider.notifier)
          .addTransaction(
            TransactionRecord(
              id: tx.id,
              accountId: accountId,
              type: tx.amount < 0 ? TxType.expense : TxType.income,
              amount: tx.amount.abs(),
              categoryId: tx.categoryId,
              title: tx.title,
              date: tx.date,
              isVerifiedByPdf: tx.verified,
            ),
          );
    };

    _uiState.onSettingsChanged = () {
      final prefs = ref.read(sharedPreferencesProvider);
      prefs
        ..setBool('ui_is_dark', _uiState.isDark)
        ..setString('ui_language', _uiState.language)
        ..setBool('ui_privacy_mode', _uiState.privacyMode)
        ..setInt('ui_accent_idx', _uiState.accent.index)
        ..setInt('ui_ambient_idx', _uiState.ambient.index)
        ..setInt('ui_density_idx', _uiState.density.index);
      // Dorong juga ke provider sinkronisasi cloud (`users/{uid}/settings/app`).
      ref
          .read(themeModeProvider.notifier)
          .set(_uiState.isDark ? ThemeMode.dark : ThemeMode.light);
      final preset = switch (_uiState.ambient) {
        AkarAmbient.minimal => AmbientPreset.minimal,
        AkarAmbient.aurora => AmbientPreset.aurora,
        AkarAmbient.midnight => AmbientPreset.midnight,
        AkarAmbient.sunset => AmbientPreset.forest,
      };
      ref.read(ambientPresetProvider.notifier).set(preset);
    };

    _uiState.onDeleteTransaction = (txId) {
      ref.read(financeProvider.notifier).deleteTransaction(txId);
    };

    _uiState.onUpdateTransaction =
        ({
          required String id,
          required String title,
          required int amount,
          required bool isExpense,
          required String categoryId,
        }) {
          final fs = ref.read(financeProvider);
          final matches = fs.transactions.where((t) => t.id == id);
          if (matches.isEmpty) return;
          final old = matches.first;
          ref
              .read(financeProvider.notifier)
              .updateTransaction(
                TransactionRecord(
                  id: old.id,
                  accountId: old.accountId,
                  type: isExpense ? TxType.expense : TxType.income,
                  amount: amount,
                  currency: old.currency,
                  categoryId: categoryId,
                  title: title,
                  note: old.note,
                  date: old.date,
                  isVerifiedByPdf: old.isVerifiedByPdf,
                  pairedTransferId: old.pairedTransferId,
                  mood: old.mood,
                ),
              );
          // Pelajari koreksi kategori user agar impor & auto-kategori berikutnya makin akurat.
          CategoryGuesser.learnRule(
            prefs: ref.read(sharedPreferencesProvider),
            description: title,
            categoryId: categoryId,
          );
        };

    _uiState.onAutoCategorizeAll = () async {
      final fs = ref.read(financeProvider);
      final notifier = ref.read(financeProvider.notifier);
      var updatedCount = 0;
      for (final tx in fs.transactions) {
        if (tx.categoryId != 'other' && tx.categoryId != 'other_in') continue;
        final guessed = CategoryGuesser.guess(
          tx.title,
          isCredit: tx.type == TxType.income,
        );
        if (guessed != tx.categoryId) {
          await notifier.updateTransaction(
            TransactionRecord(
              id: tx.id,
              accountId: tx.accountId,
              type: tx.type,
              amount: tx.amount,
              currency: tx.currency,
              categoryId: guessed,
              title: tx.title,
              note: tx.note,
              date: tx.date,
              isVerifiedByPdf: tx.isVerifiedByPdf,
              pairedTransferId: tx.pairedTransferId,
              mood: tx.mood,
            ),
          );
          updatedCount++;
        }
      }
      return updatedCount;
    };

    _uiState.onUpdateProfile = ({String? name, int? payday, String? income}) {
      final cur = ref.read(financeProvider).profile;
      final nextIncome = switch (income) {
        'Tetap' => IncomeType.fixed,
        'Campuran' => IncomeType.mixed,
        'Tidak Tentu' => IncomeType.irregular,
        _ => cur.incomeType,
      };
      ref
          .read(financeProvider.notifier)
          .updateProfile(
            cur.copyWith(
              displayName: name ?? cur.displayName,
              paydayDate: payday ?? cur.paydayDate,
              incomeType: nextIncome,
            ),
          );
    };

    _uiState.onUpdateAvatarPath = (path) {
      final prefs = ref.read(sharedPreferencesProvider);
      if (path == null || path.isEmpty) {
        prefs.remove('profile_avatar_path');
      } else {
        prefs.setString('profile_avatar_path', path);
      }
    };

    _uiState.onSignOut = () => signOutAll(ref.read(firebaseAuthProvider));
    _uiState.onResetAllData = () =>
        ref.read(financeProvider.notifier).resetAllData();
    _uiState.onSetDailyReminder = (enabled) async {
      await ref
          .read(financeProvider.notifier)
          .updateProfile(
            ref
                .read(financeProvider)
                .profile
                .copyWith(dailyReminderEnabled: enabled),
          );
      await ref
          .read(notificationServiceProvider)
          .scheduleDailyReminder(enabled);
    };
    _uiState.onTestNotification = () {
      ref
          .read(notificationServiceProvider)
          .testNotification()
          .catchError((Object _) {});
    };
    _uiState.onAddCustomCategory =
        ({
          required String name,
          required String iconKey,
          required SpendingGroup group,
        }) => ref
            .read(customizationProvider.notifier)
            .addCustomCategory(name: name, iconKey: iconKey, group: group);
  }

  @override
  void dispose() {
    _uiState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(homeWidgetAutoSyncProvider);
    ref.watch(settingsSyncProvider);
    ref.watch(appDataSyncProvider);
    ref.watch(customizationProvider);

    final authAsync = ref.watch(authUserProvider);
    final finance = ref.watch(financeProvider);
    final allowance = ref.watch(dailyAllowanceProvider);
    final syncErr = ref.read(financeProvider.notifier).lastSyncError;

    // Sinkronkan data nyata Firestore ke AkarSakuUiState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authUser = authAsync.value;
      final gName = authUser?.displayName?.trim() ?? '';
      // Jika user login Google & nama di profil masih default "Kamu", simpan nama Google ke profil cloud.
      if (finance.isLoaded &&
          gName.isNotEmpty &&
          (finance.profile.displayName.trim().isEmpty ||
              finance.profile.displayName.trim() == 'Kamu')) {
        ref
            .read(financeProvider.notifier)
            .updateProfile(finance.profile.copyWith(displayName: gName));
      }
      _uiState.syncFromFinance(
        finance,
        allowance,
        email: authUser?.email,
        googleName: gName,
        synced: finance.isLoaded && syncErr == null,
      );
    });

    return ListenableBuilder(
      listenable: _uiState,
      builder: (context, _) {
        final Widget home = authAsync.when(
          loading: () => const Scaffold(
            backgroundColor: AppTokens.darkCanvas,
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => const SignInScreen(),
          data: (user) => user == null
              ? const SignInScreen()
              : AkarSakuShell(state: _uiState),
        );

        return MaterialApp(
          title: 'AkarSaku',
          debugShowCheckedModeBanner: false,
          theme: AkarSakuTheme.build(
            isDark: _uiState.isDark,
            accent: _uiState.accent,
          ),
          builder: (_, child) => AppLocaleScope(
            locale: _uiState.language == 'EN' ? AppLocale.en : AppLocale.id,
            child: AppSplashOverlay(child: child ?? const SizedBox()),
          ),
          home: home,
        );
      },
    );
  }
}

class _CloudRequiredApp extends StatelessWidget {
  const _CloudRequiredApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: const Scaffold(
      backgroundColor: AppTokens.darkCanvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 56,
                  color: AppTokens.brandEmerald,
                ),
                SizedBox(height: 16),
                Text(
                  'Koneksi Database Diperlukan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.darkTextPrimary,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'AkarSaku memerlukan akun & koneksi cloud database agar data selalu tersinkron antar perangkat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTokens.darkTextMuted, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
