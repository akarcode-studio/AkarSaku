import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/transaction.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/services/receipt_attachment_store.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/transaction_tile.dart';
import '../../shared/widgets/ui_states.dart';
import '../capture/import/category_guesser.dart';
import '../../shared/i18n/app_text.dart';

/// Layar Riwayat Mutasi lengkap dengan pencarian, filter, lazy loading (25/batch),
/// Auto-Kategori Ulang 1-tap, Edit Massal (Bulk Edit), Lampiran Struk, dan Undo Hapus.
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

  bool _bulkMode = false;
  final Set<String> _selectedIds = {};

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

  void _toggleSelect(String id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  Future<void> _autoRecategorize() async {
    HapticFeedback.lightImpact();
    final updated = await ref
        .read(financeProvider.notifier)
        .recategorizeUncategorizedTransactions();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated == 0
              ? 'Semua mutasi sudah punya kategori spesifik.'
              : '$updated mutasi berhasil dikategorikan otomatis!',
        ),
      ),
    );
  }

  Future<void> _bulkPickCategory() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in allCategories)
                ActionChip(
                  avatar: Icon(categoryIcon(c.id), size: 16),
                  label: Text(c.name),
                  onPressed: () => Navigator.pop(context, c.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    HapticFeedback.mediumImpact();
    final ids = {..._selectedIds};
    await ref
        .read(financeProvider.notifier)
        .bulkUpdateTransactions(ids: ids, categoryId: chosen);
    setState(() {
      _selectedIds.clear();
      _bulkMode = false;
    });
  }

  Future<void> _bulkMarkTransfer() async {
    HapticFeedback.mediumImpact();
    final ids = {..._selectedIds};
    await ref
        .read(financeProvider.notifier)
        .bulkUpdateTransactions(
          ids: ids,
          categoryId: 'transfer',
          type: TxType.transfer,
        );
    setState(() {
      _selectedIds.clear();
      _bulkMode = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${ids.length} mutasi ditandai Transfer Sendiri.'),
        ),
      );
    }
  }

  Future<void> _bulkDeleteWithUndo() async {
    HapticFeedback.mediumImpact();
    final ids = {..._selectedIds};
    setState(() {
      _selectedIds.clear();
      _bulkMode = false;
    });
    final notifier = ref.read(financeProvider.notifier);
    final deleted = await notifier.bulkDeleteTransactions(ids);
    if (!mounted || deleted.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${deleted.length} mutasi dihapus.'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => notifier.restoreDeletedTransactions(deleted),
        ),
      ),
    );
  }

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
      appBar: AppBar(
        title: Text(
          _bulkMode ? '${_selectedIds.length} dipilih' : 'Riwayat Mutasi',
        ),
        actions: [
          if (!_bulkMode)
            IconButton(
              tooltip: context.str('Auto-Kategori Ulang'),
              icon: const Icon(Icons.auto_fix_high_rounded),
              onPressed: _autoRecategorize,
            ),
          TextButton(
            onPressed: () => setState(() {
              _bulkMode = !_bulkMode;
              _selectedIds.clear();
            }),
            child: Text(_bulkMode ? 'Batal' : 'Pilih'),
          ),
        ],
      ),
      bottomNavigationBar: _bulkMode && _selectedIds.isNotEmpty
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: BentoCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    TextButton.icon(
                      onPressed: _bulkPickCategory,
                      icon: const Icon(Icons.sell_outlined, size: 18),
                      label: const Text('Kategori'),
                    ),
                    TextButton.icon(
                      onPressed: _bulkMarkTransfer,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Transfer'),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppTokens.semanticRose,
                      ),
                      onPressed: _bulkDeleteWithUndo,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus'),
                    ),
                  ],
                ),
              ),
            )
          : null,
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
                      hintText: context.str(
                        'Cari mutasi, kategori, atau catatan...',
                      ),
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
                      Row(
                        children: [
                          if (_bulkMode)
                            Checkbox(
                              value: _selectedIds.contains(tx.id),
                              onChanged: (_) => _toggleSelect(tx.id),
                            ),
                          Expanded(
                            child: TransactionTile(
                              tx: tx,
                              accountName: accName,
                              onTap: () => _bulkMode
                                  ? _toggleSelect(tx.id)
                                  : _showDetail(context, ref, tx, accName),
                            ),
                          ),
                        ],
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
        onDeletedWithUndo: (deleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Mutasi dihapus.'),
              action: SnackBarAction(
                label: 'Urungkan',
                onPressed: () => ref
                    .read(financeProvider.notifier)
                    .restoreDeletedTransactions([deleted]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MutationDetailSheet extends ConsumerStatefulWidget {
  const _MutationDetailSheet({
    required this.tx,
    required this.accountName,
    required this.dateLabel,
    required this.onDeletedWithUndo,
  });

  final TransactionRecord tx;
  final String? accountName;
  final String dateLabel;
  final ValueChanged<TransactionRecord> onDeletedWithUndo;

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
    ref.read(receiptAttachmentProvider.notifier).resolve(widget.tx.id);
    _categoryId = widget.tx.categoryId;
  }

  Future<void> _selectCategory(String newCatId) async {
    HapticFeedback.lightImpact();
    setState(() {
      _categoryId = newCatId;
      _editingCategory = false;
    });
    final isTransfer = newCatId == 'transfer';
    await ref
        .read(financeProvider.notifier)
        .updateTransaction(
          widget.tx.copyWith(
            categoryId: newCatId,
            type: isTransfer ? TxType.transfer : widget.tx.type,
          ),
        );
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

  Future<void> _attachReceipt() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    final path = files.isEmpty ? null : files.first.path;
    if (path == null) return;
    HapticFeedback.lightImpact();
    await ref
        .read(receiptAttachmentProvider.notifier)
        .attach(widget.tx.id, path);
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    final t = context.tokens;
    final cat = categoryById(_categoryId);
    final hh = tx.date.hour.toString().padLeft(2, '0');
    final mm = tx.date.minute.toString().padLeft(2, '0');
    final availableCats = [
      ...(tx.type == TxType.income ? incomeCategoryIds : expenseCategoryIds),
      'transfer',
    ];
    final receiptPath = ref.watch(receiptAttachmentProvider)[tx.id];
    final receiptFile = receiptPath != null && File(receiptPath).existsSync()
        ? File(receiptPath)
        : null;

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
            const SizedBox(height: 12),

            // ── Lampiran Foto Struk ──
            if (receiptFile != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
                child: SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: Image.file(receiptFile, fit: BoxFit.cover),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => ref
                      .read(receiptAttachmentProvider.notifier)
                      .remove(tx.id),
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Hapus Foto Struk'),
                ),
              ),
            ] else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _attachReceipt,
                  icon: const Icon(Icons.receipt_rounded, size: 18),
                  label: const Text('Lampirkan Foto Struk'),
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTokens.semanticRose,
                  side: const BorderSide(color: AppTokens.semanticRose),
                ),
                onPressed: () async {
                  HapticFeedback.mediumImpact();
                  final deleted = await ref
                      .read(financeProvider.notifier)
                      .bulkDeleteTransactions({tx.id});
                  if (context.mounted) {
                    Navigator.of(context).pop();
                    if (deleted.isNotEmpty) {
                      widget.onDeletedWithUndo(deleted.first);
                    }
                  }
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
