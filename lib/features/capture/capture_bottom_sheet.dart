import 'dart:ui' show ImageFilter;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/account.dart';
import '../../shared/models/transaction.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/privacy_mode_provider.dart';
import '../../shared/widgets/ui_states.dart';
import 'domain/keypad_expression.dart';
import 'import/parser_registry_provider.dart';
import 'import/pdf_text_extractor.dart';
import 'import/staging.dart';
import 'import/statement_models.dart';
import 'staging_review_screen.dart';

/// Modal bottom sheet (frosted) 2 tab: Catat Cepat & Impor PDF.
class CaptureBottomSheet extends StatelessWidget {
  const CaptureBottomSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    sheetAnimationStyle: const AnimationStyle(
      curve: AppTokens.motionCurve,
      duration: AppTokens.motionFast,
    ),
    builder: (_) => const CaptureBottomSheet(),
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
    n.addTransaction(
      TransactionRecord(
        id: n.newId(),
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
                            ? const ['salary', 'other_income']
                            : top))
                      ChoiceChip(
                        avatar: Icon(categoryIcon(c), size: 16),
                        label: Text(categoryById(c).name),
                        selected: _categoryId == c,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _categoryId = c);
                        },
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
  String? _accountId;
  String? _error;
  bool _busy = false;

  Future<void> _openStaging(ParsedStatement statement) async {
    final s = ref.read(financeProvider);
    final session = StagingBuilder.build(
      statement: statement,
      accountId: _accountId!,
      existing: s.transactions,
    );
    final nav = Navigator.of(context);
    nav.pop();
    await nav.push(
      MaterialPageRoute<bool>(
        builder: (_) => StagingReviewScreen(session: session),
      ),
    );
  }

  Future<void> _pick() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'csv'],
      );
      if (files.isEmpty) return;
      final f = files.first;
      final bytes = await f.readAsBytes();
      final text = StatementTextExtractor.fromBytes(
        bytes,
        extension: f.extension ?? 'pdf',
      );
      final statement = ref.read(parserRegistryProvider).parse(text);
      if (!mounted) return;
      await _openStaging(statement);
    } on StatementParseException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      // Jangan log isi file (SECURITY.md §4).
      setState(
        () => _error =
            'File tidak bisa dibaca. Pastikan PDF tidak terkunci password.',
      );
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
    _accountId ??= accounts.firstOrNull?.id;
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
          'BCA · BRI · Mandiri · BNI · SeaBank · Superbank · Jenius · Bank Jago (multi-pocket). '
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
            for (final a in accounts)
              ChoiceChip(
                label: Text(a.name),
                selected: a.id == _accountId,
                onSelected: (_) => setState(() => _accountId = a.id),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_error != null) ...[
          ErrorBanner(message: _error!, onRetry: _pick),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy || _accountId == null ? null : _pick,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.upload_file_rounded),
          label: const Text('Pilih File Mutasi'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('try-sample-statement'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: _accountId == null
              ? null
              : () => _openStaging(
                  sampleJagoStatement(ref.read(clockProvider)()),
                ),
          child: const Text('Coba dengan contoh mutasi'),
        ),
      ],
    );
  }
}
