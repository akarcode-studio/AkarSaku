import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/account.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/ui_states.dart';
import 'import/category_guesser.dart';
import 'import/staging.dart';
import 'import/statement_fingerprint.dart';
import '../../shared/i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

/// Staging Review: semua impor WAJIB lewat layar ini sebelum disimpan.
class StagingReviewScreen extends ConsumerStatefulWidget {
  const StagingReviewScreen({
    super.key,
    required this.session,
    this.newAccount,
  });
  final StagingSession session;

  /// Rekening baru yang dibuat dari e-statement saat disimpan (opsional).
  final Account? newAccount;

  @override
  ConsumerState<StagingReviewScreen> createState() =>
      _StagingReviewScreenState();
}

class _StagingReviewScreenState extends ConsumerState<StagingReviewScreen> {
  late StagingSession _s = widget.session;
  BalanceApplyMode? _balanceMode;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final check = _s.balanceCheck;
    final finance = ref.watch(financeProvider);
    final existingAccount = finance.accountById(_s.accountId);
    final account = existingAccount ?? widget.newAccount;
    final isNew = widget.newAccount != null && existingAccount == null;

    final effectiveMode =
        _balanceMode ??
        _s.defaultBalanceMode(
          existingAccount: existingAccount,
          isNewAccount: isNew,
        );
    final currentBal = account?.balance ?? 0;
    final targetBal = _s.computeResultingBalance(
      currentBalance: currentBal,
      existingTransactions: finance.transactions,
      mode: effectiveMode,
    );

    final included = _s.items.where((i) => i.included).length;
    final alreadyCount = _s.count(StagingStatus.alreadyImported);

    return Scaffold(
      appBar: AppBar(title: const Text('Tinjau Impor')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          BentoCard(
            title:
                '${_s.statement.bank.label} → ${account?.name ?? '-'}'
                '${isNew ? ' (rekening baru)' : ''}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BalanceRow(
                  label: 'Saldo Awal',
                  amount: check.openingRupiah,
                  ok: check.isBalanced,
                ),
                _BalanceRow(
                  label: 'Saldo Akhir',
                  amount: check.closingRupiah,
                  ok: check.isBalanced,
                ),
                const Divider(height: 16),
                _BalanceRow(
                  label: 'Saldo Setelah Impor',
                  amount: targetBal,
                  ok: true,
                ),
                if (!isNew) ...[
                  const SizedBox(height: 6),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      _s.isHistoricalFor(existingAccount)
                          ? 'Mutasi bulan lampau (biarkan saldo saat ini)'
                          : 'Jangkar ke Saldo Akhir PDF (anti-selisih)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: effectiveMode != BalanceApplyMode.deltaOnly,
                    onChanged: (v) => setState(() {
                      if (!v) {
                        _balanceMode = BalanceApplyMode.deltaOnly;
                      } else {
                        _balanceMode = _s.isHistoricalFor(existingAccount)
                            ? BalanceApplyMode.historicalNoChange
                            : BalanceApplyMode.anchorToClosing;
                      }
                    }),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final st in StagingStatus.values)
                      if (_s.count(st) > 0 || st != StagingStatus.skip)
                        _StatusBadge(status: st, count: _s.count(st)),
                  ],
                ),
              ],
            ),
          ),
          if (alreadyCount > 0) ...[
            const SizedBox(height: 12),
            WarningBanner(
              message:
                  '$alreadyCount baris sudah pernah diimpor sebelumnya dan otomatis dilewati agar tidak dobel.',
            ),
          ],
          if (!check.isBalanced) ...[
            const SizedBox(height: 12),
            WarningBanner(
              key: const Key('balance-warning'),
              message:
                  'Saldo belum cocok. Periksa baris yang mungkin terlewat.',
              action: PrivacyAmountText(
                check.differenceRupiah,
                signed: true,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
          const SizedBox(height: 12),
          ..._buildReviewByException(t),
          if (_s.items.isEmpty)
            Text(
              'Tidak ada baris mutasi.',
              style: TextStyle(color: t.textMuted),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton(
          key: const Key('commit-staging'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: included == 0 || _saving
              ? null
              : () async {
                  HapticFeedback.mediumImpact();
                  final messenger = ScaffoldMessenger.of(context);
                  final nav = Navigator.of(context);
                  setState(() => _saving = true);
                  try {
                    final n = ref.read(financeProvider.notifier);
                    // State lokal langsung terbarui; ack server bisa lama saat
                    // offline, jadi tunggu singkat saja agar tombol tidak "diam".
                    await (() async {
                      if (isNew) await n.addAccount(widget.newAccount!);
                      await n.commitStaging(
                        _s,
                        overrideFinalBalance: isNew ? null : targetBal,
                        statementEndDate: _s.effectiveEndDate,
                      );
                    })().timeout(const Duration(seconds: 4), onTimeout: () {});
                    await StatementFingerprint.recordImported(
                      prefs: ref.read(sharedPreferencesProvider),
                      statement: _s.statement,
                      now: ref.read(clockProvider)(),
                    );
                    messenger.showSnackBar(
                      SnackBar(content: Text('$included transaksi tersimpan.')),
                    );
                    nav.pop(true);
                  } catch (_) {
                    if (mounted) setState(() => _saving = false);
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Gagal menyimpan. Coba lagi.'),
                      ),
                    );
                  }
                },
          child: Text('Simpan $included transaksi'),
        ),
      ),
    );
  }

  Widget _tileFor(StagingItem item) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: _StagingTile(
      item: item,
      onToggle: (v) => setState(
        () => _s = _s.updateItem(item.index, (i) => i.copyWith(included: v)),
      ),
      onCategory: (c) {
        CategoryGuesser.learnRule(
          prefs: ref.read(sharedPreferencesProvider),
          description: item.row.description,
          categoryId: c,
        );
        setState(
          () =>
              _s = _s.updateItem(item.index, (i) => i.copyWith(categoryId: c)),
        );
      },
    ),
  );

  /// Review by Exception (SPEC.md §2.3): tampilkan baris yang butuh perhatian
  /// di atas, dan lipat baris bersih siap simpan dalam akordeon di bawah.
  List<Widget> _buildReviewByException(AkarColors t) {
    if (_s.items.isEmpty) return const [];
    final needsReview = <StagingItem>[];
    final readyItems = <StagingItem>[];
    for (final item in _s.items) {
      final uncategorized =
          item.categoryId == 'other' || item.categoryId == 'other_income';
      final hasException = item.status != StagingStatus.baru || uncategorized;
      if (hasException) {
        needsReview.add(item);
      } else {
        readyItems.add(item);
      }
    }
    return [
      if (needsReview.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              const Icon(
                Icons.pending_actions_rounded,
                size: 16,
                color: AppTokens.semanticAmber,
              ),
              const SizedBox(width: 6),
              Text(
                'Perlu Tinjauan (${needsReview.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        for (final item in needsReview) _tileFor(item),
      ],
      if (readyItems.isNotEmpty) ...[
        if (needsReview.isNotEmpty) const SizedBox(height: 6),
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: readyItems.length <= 8,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            leading: const Icon(
              AkarIcons.verified,
              size: 18,
              color: AppTokens.brandEmerald,
            ),
            title: Text(
              'Siap Simpan / Terverifikasi (${readyItems.length})',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            subtitle: Text(
              'Sudah berkategori & bebas duplikat',
              style: TextStyle(color: t.textMuted, fontSize: 11.5),
            ),
            children: [for (final item in readyItems) _tileFor(item)],
          ),
        ),
      ],
    ];
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.label,
    required this.amount,
    required this.ok,
  });
  final String label;
  final int amount;
  final bool ok;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        const SizedBox(width: 6),
        Icon(
          ok ? AkarIcons.check : Icons.error_rounded,
          size: 16,
          color: ok ? AppTokens.brandEmerald : AppTokens.semanticAmber,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: PrivacyAmountText(
            amount,
            fit: true,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status, required this.count});
  final StagingStatus status;
  final int count;

  static Color colorFor(StagingStatus s) => switch (s) {
    StagingStatus.baru => AppTokens.brandEmerald,
    StagingStatus.merge => const Color(0xFF0EA5E9),
    StagingStatus.pair => const Color(0xFF8B5CF6),
    StagingStatus.alreadyImported => AppTokens.semanticAmber,
    StagingStatus.skip => const Color(0xFF94A3B8),
  };

  @override
  Widget build(BuildContext context) {
    final c = colorFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      ),
      child: Text(
        '${status.label} · $count',
        style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

class _StagingTile extends StatelessWidget {
  const _StagingTile({
    required this.item,
    required this.onToggle,
    required this.onCategory,
  });
  final StagingItem item;
  final ValueChanged<bool> onToggle;
  final ValueChanged<String> onCategory;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final r = item.row;
    final cat = categoryById(item.categoryId);
    final dd =
        '${r.date.day.toString().padLeft(2, '0')}/${r.date.month.toString().padLeft(2, '0')}';
    return BentoCard(
      radius: AppTokens.radiusSmall,
      padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
      child: Row(
        children: [
          Checkbox(
            value: item.included,
            onChanged: item.status == StagingStatus.skip
                ? null
                : (v) => onToggle(v ?? false),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PrivacyAmountText(
                      r.signed,
                      signed: true,
                      color: r.isCredit ? AppTokens.brandEmerald : null,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _StatusBadge(
                      status: item.status,
                      count: 1,
                    ).buildLabelOnly(),
                    const SizedBox(width: 6),
                    if (item.status == StagingStatus.skip)
                      Flexible(
                        child: Text(
                          item.row.isInternal
                              ? 'Antar kantong'
                              : 'Di bawah Rp 1',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.textMuted, fontSize: 12),
                        ),
                      )
                    else if (item.status == StagingStatus.alreadyImported)
                      Flexible(
                        child: Text(
                          'Dilewati (sudah diimpor)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.textMuted, fontSize: 12),
                        ),
                      )
                    else if (item.status != StagingStatus.merge)
                      Flexible(
                        child: InkWell(
                          onTap: () async {
                            final c = await showModalBottomSheet<String>(
                              context: context,
                              isScrollControlled: true,
                              builder: (_) => SafeArea(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(16),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final c in defaultCategories)
                                        ActionChip(
                                          avatar: Icon(
                                            categoryIcon(c.id),
                                            size: 16,
                                          ),
                                          label: Text(c.name),
                                          onPressed: () =>
                                              Navigator.pop(context, c.id),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                            if (c != null) onCategory(c);
                          },
                          child: Text(
                            '${cat.name} ▾',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: t.textMuted, fontSize: 12),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: Text(
                          'Terverifikasi PDF',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.textMuted, fontSize: 12),
                        ),
                      ),
                    const SizedBox(width: 6),
                    Text(
                      dd,
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

extension on _StatusBadge {
  Widget buildLabelOnly() {
    final c = _StatusBadge.colorFor(status);
    return Text(
      status.label,
      style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12),
    );
  }
}
