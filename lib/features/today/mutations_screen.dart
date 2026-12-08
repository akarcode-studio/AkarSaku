import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/transaction.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/transaction_tile.dart';
import '../../shared/widgets/ui_states.dart';
import '../capture/import/category_guesser.dart';

/// Layar Riwayat Mutasi lengkap dengan pencarian, filter, dan lazy loading
/// (paginasi otomatis 25 item per batch agar tetap ringan di 60/120Hz).
class MutationsScreen extends ConsumerStatefulWidget {
  const MutationsScreen({super.key, this.initialAccountId});

  final String? initialAccountId;

  @override
  ConsumerState<MutationsScreen> createState() => _MutationsScreenState();
}

class _MutationsScreenState extends ConsumerState<MutationsScreen> {
  static const _pageSize = 25;

  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();

  String _query = '';
  TxType? _typeFilter;
  bool _pdfOnly = false;
  String? _accountId;
  int _visibleCount = _pageSize;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _accountId = widget.initialAccountId;
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loadingMore) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 180) {
      setState(() => _loadingMore = true);
      Future<void>.delayed(const Duration(milliseconds: 180), () {
        if (!mounted) return;
        setState(() {
          _visibleCount += _pageSize;
          _loadingMore = false;
        });
      });
    }
  }

  void _resetPagination() => _visibleCount = _pageSize;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(financeProvider);
    final t = context.tokens;
    final accounts = s.sortedAccounts;

    final filtered = s.recentTransactions.where((tx) {
      if (_typeFilter != null && tx.type != _typeFilter) return false;
      if (_pdfOnly && !tx.isVerifiedByPdf) return false;
      if (_accountId != null && tx.accountId != _accountId) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final catName = categoryById(tx.categoryId).name.toLowerCase();
        final matchTitle = tx.title.toLowerCase().contains(q);
        final matchNote = (tx.note ?? '').toLowerCase().contains(q);
        final matchCat = catName.contains(q);
        if (!matchTitle && !matchNote && !matchCat) return false;
      }
      return true;
    }).toList();

    var totalIn = 0;
    var totalOut = 0;
    for (final tx in filtered) {
      if (tx.type == TxType.income) totalIn += tx.amount;
      if (tx.type == TxType.expense) totalOut += tx.amount;
    }

    final displayCount = filtered.length < _visibleCount
        ? filtered.length
        : _visibleCount;
    final hasMore = displayCount < filtered.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Mutasi')),
      body: CustomScrollView(
        controller: _scrollCtrl,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Cari mutasi, kategori, atau catatan...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {
                                  _query = '';
                                  _resetPagination();
                                });
                              },
                            ),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() {
                      _query = v.trim();
                      _resetPagination();
                    }),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Semua'),
                          selected: _typeFilter == null && !_pdfOnly,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _typeFilter = null;
                              _pdfOnly = false;
                              _resetPagination();
                            });
                          },
                        ),
                        const SizedBox(width: 6),
                        for (final ty in TxType.values) ...[
                          ChoiceChip(
                            label: Text(ty.label),
                            selected: _typeFilter == ty,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _typeFilter = _typeFilter == ty ? null : ty;
                                _resetPagination();
                              });
                            },
                          ),
                          const SizedBox(width: 6),
                        ],
                        FilterChip(
                          avatar: const Icon(
                            Icons.verified_rounded,
                            size: 15,
                            color: AppTokens.brandEmerald,
                          ),
                          label: const Text('PDF'),
                          selected: _pdfOnly,
                          onSelected: (v) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _pdfOnly = v;
                              _resetPagination();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  if (accounts.length > 1) ...[
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('Semua Rekening'),
                            selected: _accountId == null,
                            onSelected: (_) => setState(() {
                              _accountId = null;
                              _resetPagination();
                            }),
                          ),
                          const SizedBox(width: 6),
                          for (final a in accounts) ...[
                            ChoiceChip(
                              label: Text(a.name),
                              selected: _accountId == a.id,
                              onSelected: (_) => setState(() {
                                _accountId = _accountId == a.id ? null : a.id;
                                _resetPagination();
                              }),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  BentoCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Masuk (${filtered.length} mutasi)',
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              PrivacyAmountText(
                                totalIn,
                                fit: true,
                                color: AppTokens.brandEmerald,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Keluar',
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                              PrivacyAmountText(
                                totalOut,
                                fit: true,
                                color: AppTokens.semanticRose,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Tidak ada mutasi yang cocok dengan filter ini.',
                    style: TextStyle(color: t.textMuted),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList.builder(
                itemCount: displayCount + (hasMore ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i >= displayCount) {
                    return const AkarLoadingIndicator(
                      label: 'Memuat mutasi lainnya...',
                    );
                  }
                  final tx = filtered[i];
                  final showDateHeader =
                      i == 0 || !_sameDay(filtered[i - 1].date, tx.date);
                  final accName = s.accountById(tx.accountId)?.name;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showDateHeader)
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Text(
                            _dateLabel(tx.date),
                            style: TextStyle(
                              color: t.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      TransactionTile(
                        tx: tx,
                        accountName: accName,
                        onTap: () => _showDetail(context, ref, tx, accName),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _dateLabel(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _showDetail(
    BuildContext context,
    WidgetRef ref,
    TransactionRecord tx,
    String? accountName,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MutationDetailSheet(
        tx: tx,
        accountName: accountName,
        dateLabel: _dateLabel(tx.date),
      ),
    );
  }
}

class _MutationDetailSheet extends ConsumerStatefulWidget {
  const _MutationDetailSheet({
    required this.tx,
    required this.accountName,
    required this.dateLabel,
  });

  final TransactionRecord tx;
  final String? accountName;
  final String dateLabel;

  @override
  ConsumerState<_MutationDetailSheet> createState() =>
      _MutationDetailSheetState();
}

class _MutationDetailSheetState extends ConsumerState<_MutationDetailSheet> {
  late String _categoryId;
  bool _editingCategory = false;
  bool _rememberRule = true;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.tx.categoryId;
  }

  Future<void> _selectCategory(String newCatId) async {
    HapticFeedback.lightImpact();
    setState(() {
      _categoryId = newCatId;
      _editingCategory = false;
    });
    await ref
        .read(financeProvider.notifier)
        .updateTransaction(widget.tx.copyWith(categoryId: newCatId));
    if (_rememberRule) {
      await CategoryGuesser.learnRule(
        prefs: ref.read(sharedPreferencesProvider),
        description: widget.tx.title,
        categoryId: newCatId,
      );
    }
    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            'Kategori diubah ke ${categoryById(newCatId).name}'
            '${_rememberRule ? ' (diingat untuk impor PDF berikutnya)' : ''}.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    final t = context.tokens;
    final cat = categoryById(_categoryId);
    final hh = tx.date.hour.toString().padLeft(2, '0');
    final mm = tx.date.minute.toString().padLeft(2, '0');
    final availableCats = tx.type == TxType.income
        ? incomeCategoryIds
        : expenseCategoryIds;

    return Container(
      decoration: BoxDecoration(
        color: t.bgCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusHero),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    tx.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (tx.isVerifiedByPdf) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTokens.brandEmerald.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 13,
                          color: AppTokens.brandEmerald,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Terverifikasi PDF',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.brandEmerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            PrivacyAmountText(
              tx.type == TxType.expense ? -tx.amount : tx.amount,
              signed: tx.type == TxType.income,
              currency: tx.currency,
              color: tx.type == TxType.income
                  ? AppTokens.brandEmerald
                  : AppTokens.semanticRose,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            _DetailRow(label: 'Tipe', value: tx.type.label),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Text(
                    'Kategori',
                    style: TextStyle(color: t.textMuted, fontSize: 13),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusPill,
                        ),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _editingCategory = !_editingCategory);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTokens.brandEmerald.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppTokens.radiusPill,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                categoryIcon(cat.id),
                                size: 14,
                                color: AppTokens.brandEmerald,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                cat.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppTokens.brandEmerald,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                _editingCategory
                                    ? Icons.expand_less_rounded
                                    : Icons.edit_rounded,
                                size: 13,
                                color: AppTokens.brandEmerald,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_editingCategory) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final id in availableCats)
                    ChoiceChip(
                      avatar: Icon(categoryIcon(id), size: 15),
                      label: Text(categoryById(id).name),
                      selected: id == _categoryId,
                      onSelected: (_) => _selectCategory(id),
                    ),
                ],
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Ingat pilihan ini untuk impor PDF berikutnya',
                  style: TextStyle(fontSize: 12),
                ),
                value: _rememberRule,
                onChanged: (v) => setState(() => _rememberRule = v ?? true),
              ),
              const SizedBox(height: 6),
            ],
            _DetailRow(label: 'Rekening', value: widget.accountName ?? '-'),
            _DetailRow(label: 'Waktu', value: '${widget.dateLabel} · $hh:$mm'),
            if (tx.note != null && tx.note!.isNotEmpty)
              _DetailRow(label: 'Catatan', value: tx.note!),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTokens.semanticRose,
                  side: const BorderSide(color: AppTokens.semanticRose),
                ),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  ref.read(financeProvider.notifier).deleteTransaction(tx.id);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Hapus Mutasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Text(
          label,
          style: TextStyle(color: context.tokens.textMuted, fontSize: 13),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
