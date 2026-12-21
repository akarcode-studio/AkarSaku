import 'dart:ui' show ImageFilter;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/account.dart';
import '../../shared/models/transaction.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/providers/privacy_mode_provider.dart';
import '../../shared/services/receipt_attachment_store.dart';
import '../../shared/widgets/ui_states.dart';
import 'domain/keypad_expression.dart';
import 'import/import_target.dart';
import 'import/parser_registry_provider.dart';
import 'import/pdf_text_extractor.dart';
import 'import/staging.dart';
import 'import/statement_fingerprint.dart';
import 'import/statement_models.dart';
import 'staging_review_screen.dart';
import '../../shared/i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

/// Modal bottom sheet (frosted) 2 tab: Catat Cepat & Impor PDF.
/// Permintaan membuka Catat Cepat dari luar UI (deep link); dikonsumsi `AppShell`.
final captureRequestProvider = NotifierProvider<CaptureRequest, bool>(
  CaptureRequest.new,
);

class CaptureRequest extends Notifier<bool> {
  @override
  bool build() => false;
  void request() => state = true;
  void clear() => state = false;
}

class CaptureBottomSheet extends StatelessWidget {
  const CaptureBottomSheet({super.key, this.initialTab = 0});

  /// 0 = Catat Cepat, 1 = Impor PDF.
  final int initialTab;

  static Future<void> show(BuildContext context, {int initialTab = 0}) =>
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.25),
        sheetAnimationStyle: const AnimationStyle(
          curve: AppTokens.motionCurve,
          duration: AppTokens.motionFast,
        ),
        builder: (_) => CaptureBottomSheet(initialTab: initialTab),
      );

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.vertical(
      top: Radius.circular(AppTokens.radiusHero),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppTokens.frostedBlur,
            sigmaY: AppTokens.frostedBlur,
          ),
          child: Container(
            height: MediaQuery.sizeOf(context).height * 0.92,
            decoration: BoxDecoration(
              borderRadius: radius,
              color: t.bgCard.withValues(alpha: isDark ? 0.80 : 0.86),
              border: Border(top: BorderSide(color: t.borderSubtle)),
            ),
            child: DefaultTabController(
              length: 2,
              initialIndex: initialTab,
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: t.textMuted.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const TabBar(
                      dividerColor: Colors.transparent,
                      tabs: [
                        Tab(text: 'Catat Cepat'),
                        Tab(text: 'Impor PDF'),
                      ],
                    ),
                    const Expanded(
                      child: TabBarView(
                        children: [QuickEntryTab(), ImportTab()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────── Catat Cepat ───────────────────────────────

class QuickEntryTab extends ConsumerStatefulWidget {
  const QuickEntryTab({super.key});

  @override
  ConsumerState<QuickEntryTab> createState() => _QuickEntryTabState();
}

class _QuickEntryTabState extends ConsumerState<QuickEntryTab> {
  TxType _type = TxType.expense;
  KeypadExpression _expr = const KeypadExpression();
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  bool _showAllCategories = false;
  String? _receiptPath;

  Future<void> _pickReceipt() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty || !mounted) return;
    final f = files.first;
    HapticFeedback.lightImpact();
    setState(() {
      _receiptPath = f.path;
      final hint = ReceiptAttachmentNotifier.extractAmountHint(f.name);
      if (hint != null && _expr.value == 0) {
        _expr = KeypadExpression('$hint');
      }
    });
  }

  void _press(KeypadExpression Function(KeypadExpression) f) {
    HapticFeedback.lightImpact();
    setState(() => _expr = f(_expr));
  }

  bool get _canSave {
    if (!_expr.isValidAmount || _accountId == null) return false;
    if (_type == TxType.transfer) {
      return _toAccountId != null && _toAccountId != _accountId;
    }
    return true;
  }

  void _save(List<Account> accounts) {
    final n = ref.read(financeProvider.notifier);
    final cat = _type == TxType.transfer
        ? 'transfer'
        : (_categoryId ?? (_type == TxType.income ? 'other_income' : 'other'));
    final to = accounts.where((a) => a.id == _toAccountId).firstOrNull;
    final txId = n.newId();
    n.addTransaction(
      TransactionRecord(
        id: txId,
        accountId: _accountId!,
        type: _type,
        amount: _expr.value,
        categoryId: cat,
        title: _type == TxType.transfer
            ? 'Transfer ke ${to?.name ?? ''}'
            : categoryById(cat).name,
        date: ref.read(clockProvider)(),
      ),
      toAccountId: _type == TxType.transfer ? _toAccountId : null,
    );
    if (_receiptPath != null) {
      ref.read(receiptAttachmentProvider.notifier).attach(txId, _receiptPath!);
    }
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop();
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(const SnackBar(content: Text('Transaksi tersimpan')));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(financeProvider);
    final accounts = s.sortedAccounts;
    _accountId ??=
        ref.watch(lastUsedAccountProvider) ?? accounts.firstOrNull?.id;
    final top = ref.watch(topCategoriesProvider);
    final privacy = ref.watch(privacyModeProvider);
    final t = context.tokens;

    Widget accountChips(
      String? selected,
      ValueChanged<String> onSel, {
      String? exclude,
    }) => SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final a in accounts.where((a) => a.id != exclude))
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(a.name),
                selected: a.id == selected,
                onSelected: (_) => onSel(a.id),
              ),
            ),
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            children: [
              SegmentedButton<TxType>(
                segments: [
                  for (final ty in TxType.values)
                    ButtonSegment(value: ty, label: Text(ty.label)),
                ],
                selected: {_type},
                showSelectedIcon: false,
                onSelectionChanged: (v) => setState(() => _type = v.first),
              ),
              const SizedBox(height: 12),
              Text(
                _type == TxType.transfer ? 'Dari' : 'Rekening',
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 4),
              accountChips(_accountId, (id) => setState(() => _accountId = id)),
              if (_type == TxType.transfer) ...[
                const SizedBox(height: 8),
                Text('Ke', style: TextStyle(color: t.textMuted, fontSize: 12)),
                const SizedBox(height: 4),
                accountChips(
                  _toAccountId,
                  (id) => setState(() => _toAccountId = id),
                  exclude: _accountId,
                ),
              ] else ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c
                        in (_type == TxType.income
                            ? incomeCategoryIds
                            : (_showAllCategories
                                  ? expenseCategoryIds
                                  : [
                                      ...top,
                                      if (_categoryId != null &&
                                          !top.contains(_categoryId) &&
                                          expenseCategoryIds.contains(
                                            _categoryId,
                                          ))
                                        _categoryId!,
                                    ])))
                      ChoiceChip(
                        avatar: Icon(categoryIcon(c), size: 16),
                        label: Text(categoryById(c).name),
                        selected: _categoryId == c,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _categoryId = c);
                        },
                      ),
                    if (_type == TxType.expense)
                      ActionChip(
                        avatar: Icon(
                          _showAllCategories
                              ? Icons.expand_less_rounded
                              : Icons.grid_view_rounded,
                          size: 16,
                        ),
                        label: Text(
                          _showAllCategories
                              ? 'Ringkas'
                              : 'Semua (${expenseCategoryIds.length})',
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _showAllCategories = !_showAllCategories,
                          );
                        },
                      ),
                    ActionChip(
                      avatar: Icon(
                        _receiptPath != null
                            ? AkarIcons.check
                            : Icons.camera_alt_outlined,
                        size: 16,
                        color: _receiptPath != null
                            ? AppTokens.brandEmerald
                            : null,
                      ),
                      label: Text(_receiptPath != null ? 'Struk ✓' : 'Struk'),
                      onPressed: _pickReceipt,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: t.bgCanvas,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
                  border: Border.all(color: t.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_expr.hasOperator)
                      Text(
                        privacy ? '••••••' : _expr.display,
                        style: AppTheme.money(
                          TextStyle(color: t.textMuted, fontSize: 13),
                        ),
                      ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        privacy && !_expr.isEmpty
                            ? 'Rp ••••••'
                            : 'Rp ${KeypadExpression(_expr.value > 0 ? '${_expr.value}' : '').display}',
                        key: const Key('keypad-display'),
                        style: AppTheme.money(
                          const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _Keypad(
                onDigit: (d) => _press((e) => e.pressDigit(d)),
                onOp: (o) => _press((e) => e.pressOperator(o)),
                onBackspace: () => _press((e) => e.backspace()),
                onClear: () => _press((e) => e.clear()),
              ),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('save-quick-entry'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: _canSave ? () => _save(accounts) : null,
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onOp,
    required this.onBackspace,
    required this.onClear,
  });
  final ValueChanged<String> onDigit;
  final ValueChanged<String> onOp;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget key(
      String label,
      VoidCallback onTap, {
      Color? color,
      Key? k,
      VoidCallback? onLong,
    }) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: color ?? t.bgCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: t.borderSubtle),
          ),
          child: InkWell(
            key: k,
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            onLongPress: onLong,
            child: SizedBox(
              height: 46,
              child: Center(
                child: Text(
                  label,
                  style: AppTheme.money(
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final opColor = AppTokens.brandEmerald.withValues(alpha: 0.10);
    Widget row(List<Widget> c) => Row(children: c);
    return Column(
      children: [
        row([
          key('1', () => onDigit('1'), k: const Key('key-1')),
          key('2', () => onDigit('2'), k: const Key('key-2')),
          key('3', () => onDigit('3'), k: const Key('key-3')),
          key('+', () => onOp('+'), color: opColor, k: const Key('key-plus')),
        ]),
        row([
          key('4', () => onDigit('4'), k: const Key('key-4')),
          key('5', () => onDigit('5'), k: const Key('key-5')),
          key('6', () => onDigit('6'), k: const Key('key-6')),
          key('−', () => onOp('-'), color: opColor, k: const Key('key-minus')),
        ]),
        row([
          key('7', () => onDigit('7'), k: const Key('key-7')),
          key('8', () => onDigit('8'), k: const Key('key-8')),
          key('9', () => onDigit('9'), k: const Key('key-9')),
          key(
            '⌫',
            onBackspace,
            color: opColor,
            k: const Key('key-back'),
            onLong: onClear,
          ),
        ]),
        row([
          key('000', () => onDigit('000'), k: const Key('key-000')),
          key('0', () => onDigit('0'), k: const Key('key-0')),
          key('C', onClear, color: opColor, k: const Key('key-clear')),
        ]),
      ],
    );
  }
}

// ─────────────────────────────── Impor PDF ────────────────────────────────

class ImportTab extends ConsumerStatefulWidget {
  const ImportTab({super.key});

  @override
  ConsumerState<ImportTab> createState() => _ImportTabState();
}

class _ImportTabState extends ConsumerState<ImportTab> {
  /// null = otomatis (cocokkan dengan bank di e-statement).
  String? _accountId;
  String? _error;
  bool _busy = false;

  Future<void> _openStaging(ParsedStatement statement) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final prev = StatementFingerprint.findExisting(prefs, statement);
    if (prev != null && mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('E-Statement Sudah Pernah Diimpor'),
          content: Text(
            'Dokumen ${prev.bankLabel} (${prev.periodLabel}) sudah pernah diimpor pada '
            '${prev.importedAt.day}/${prev.importedAt.month}/${prev.importedAt.year}. '
            'Membatalkan mencegah mutasi dobel.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Tinjau Ulang'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    final notifier = ref.read(financeProvider.notifier);
    final s = ref.read(financeProvider);
    final target = ImportTargetResolver.resolve(
      s.accounts,
      statement,
      selectedAccountId: _accountId,
      idGen: notifier.newId,
    );
    final session = StagingBuilder.build(
      statement: statement,
      accountId: target.resolved.id,
      existing: target.isNew ? const [] : s.transactions,
      ownerName: s.profile.displayName,
    );
    final nav = Navigator.of(context);
    nav.pop();
    await nav.push(
      MaterialPageRoute<bool>(
        builder: (_) => StagingReviewScreen(
          session: session,
          newAccount: target.newAccount,
        ),
      ),
    );
  }

  Future<String?> _askPassword({bool wrongPassword = false}) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PDF terkunci'),
        content: TextField(
          key: const Key('pdf-password'),
          controller: c,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.str('Password e-statement'),
            errorText: wrongPassword
                ? context.str('Password PDF salah. Coba lagi.')
                : null,
            helperText: context.str(
              'Biasanya tanggal lahir / kombinasi dari bank.',
            ),
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(c.text),
            child: const Text('Buka'),
          ),
        ],
      ),
    ).whenComplete(c.dispose);
  }

  static bool _isPasswordError(Object e) =>
      e.toString().toLowerCase().contains('password');

  Future<void> _pick() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final file = await ref.read(statementFilePickerProvider)();
      if (file == null) return;
      String? text;
      try {
        text = StatementTextExtractor.fromBytes(
          file.bytes,
          extension: file.extension,
        );
      } on Object catch (e) {
        if (!_isPasswordError(e) || !mounted) rethrow;
        var wrong = false;
        while (text == null && mounted) {
          final pw = await _askPassword(wrongPassword: wrong);
          if (pw == null || pw.isEmpty) return;
          try {
            text = StatementTextExtractor.fromBytes(
              file.bytes,
              extension: file.extension,
              password: pw,
            );
          } on Object catch (pwErr) {
            if (!_isPasswordError(pwErr)) rethrow;
            wrong = true;
          }
        }
        if (text == null) return;
      }
      final statement = ref.read(parserRegistryProvider).parse(text);
      if (!mounted) return;
      await _openStaging(statement);
    } on StatementParseException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Object catch (e) {
      // Jangan log isi file (SECURITY.md §4).
      if (mounted) {
        setState(
          () =>
              _error = _isPasswordError(e) ? 'Password PDF salah. Coba lagi.' : 'File tidak bisa dibaca. Pastikan file e-statement asli dari bank.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final accounts = ref
        .watch(financeProvider)
        .sortedAccounts
        .where(
          (a) => a.type == AccountType.bank || a.type == AccountType.creditCard,
        )
        .toList();
    if (_accountId != null && accounts.every((a) => a.id != _accountId)) {
      _accountId = null;
    }
    final supported = ref
        .watch(parserRegistryProvider)
        .supported
        .map((b) => b.label)
        .join(' · ');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      children: [
        Text(
          'Impor e-statement PDF/CSV',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Semua bank Indonesia (format teruji: $supported). '
          'Diproses 100% di perangkat — file tidak diunggah.',
          style: TextStyle(color: t.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        Text(
          'Masuk ke rekening',
          style: TextStyle(color: t.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              key: const Key('import-auto-account'),
              label: const Text('Otomatis sesuai bank'),
              selected: _accountId == null,
              onSelected: (_) => setState(() => _accountId = null),
            ),
            for (final a in accounts)
              ChoiceChip(
                label: Text(a.name),
                selected: a.id == _accountId,
                onSelected: (_) => setState(() => _accountId = a.id),
              ),
          ],
        ),
        if (_accountId == null) ...[
          const SizedBox(height: 6),
          Text(
            'Belum punya rekening bank ini? Rekening baru dibuat otomatis '
            'dengan saldo awal dari e-statement.',
            style: TextStyle(color: t.textMuted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 16),
        if (_error != null) ...[
          ErrorBanner(message: _error!, onRetry: _pick),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          key: const Key('pick-statement'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : _pick,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(AkarIcons.import),
          label: const Text('Pilih File Mutasi'),
        ),
      ],
    );
  }
}
