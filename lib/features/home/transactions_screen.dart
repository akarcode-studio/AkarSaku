import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/widgets/formatters.dart';
import '../../shared/i18n/app_text.dart';
import 'transaction_detail_sheet.dart';
import '../../core/theme/akar_icons.dart';

/// Halaman penuh khusus untuk melihat seluruh riwayat mutasi, mencari,
/// dan memfilter berdasarkan tipe, rekening/bank, maupun kategori.
class TransactionsScreen extends StatefulWidget {
  final AkarSakuUiState state;

  const TransactionsScreen({super.key, required this.state});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _typeFilter = 'Semua'; // 'Semua', 'Keluar', 'Masuk', 'Terverifikasi'
  String? _accountFilter; // null = semua rekening
  String? _categoryFilter; // null = semua kategori

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final p = state.palette;
        final masked = state.privacyMode;
        final all = state.allTransactions;

        // Daftar rekening & kategori unik dari mutasi nyata
        final accountNames = <String>{
          for (final t in all) t.accountName,
        }.toList()..sort();
        final categoryNames = <String>{for (final t in all) t.category}.toList()
          ..sort();

        final filtered = all.where((tx) {
          if (_typeFilter == 'Keluar' && tx.amount >= 0) return false;
          if (_typeFilter == 'Masuk' && tx.amount <= 0) return false;
          if (_typeFilter == 'Terverifikasi' && !tx.verified) return false;
          if (_accountFilter != null && tx.accountName != _accountFilter) {
            return false;
          }
          if (_categoryFilter != null && tx.category != _categoryFilter) {
            return false;
          }
          if (_query.isNotEmpty) {
            final q = _query.toLowerCase();
            final hit =
                tx.title.toLowerCase().contains(q) ||
                tx.category.toLowerCase().contains(q) ||
                tx.accountName.toLowerCase().contains(q);
            if (!hit) return false;
          }
          return true;
        }).toList();

        final totalIn = filtered
            .where((t) => t.amount > 0)
            .fold<int>(0, (s, t) => s + t.amount);
        final totalOut = filtered
            .where((t) => t.amount < 0)
            .fold<int>(0, (s, t) => s + t.amount.abs());

        final hasActiveFilter =
            _query.isNotEmpty ||
            _typeFilter != 'Semua' ||
            _accountFilter != null ||
            _categoryFilter != null;

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            backgroundColor: p.canvas,
            elevation: 0,
            iconTheme: IconThemeData(color: p.textPrimary),
            title: Text(
              'Riwayat Mutasi',
              style: TextStyle(
                color: p.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            actions: [
              if (hasActiveFilter)
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _searchCtrl.clear();
                      _query = '';
                      _typeFilter = 'Semua';
                      _accountFilter = null;
                      _categoryFilter = null;
                    });
                  },
                  child: const Text('Reset Filter'),
                ),
            ],
          ),
          body: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v.trim()),
                  style: TextStyle(color: p.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      AkarIcons.search,
                      color: p.textSecondary,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: Icon(
                              AkarIcons.close,
                              size: 18,
                              color: p.textSecondary,
                            ),
                          )
                        : null,
                    hintText: context.str(
                      'Cari transaksi, kategori, atau bank...',
                    ),
                    hintStyle: TextStyle(color: p.textMuted),
                    filled: true,
                    fillColor: p.card,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: p.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: p.border),
                    ),
                  ),
                ),
              ),

              // Filter Tipe (Semua / Keluar / Masuk / Terverifikasi)
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final f in [
                      'Semua',
                      'Keluar',
                      'Masuk',
                      'Terverifikasi',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f),
                          selected: _typeFilter == f,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _typeFilter = f);
                          },
                        ),
                      ),
                  ],
                ),
              ),

              // Filter Rekening / Bank (jika ada > 1)
              if (accountNames.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: const Text('Semua Bank'),
                          selected: _accountFilter == null,
                          onSelected: (_) =>
                              setState(() => _accountFilter = null),
                        ),
                      ),
                      for (final acc in accountNames)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(acc),
                            selected: _accountFilter == acc,
                            onSelected: (sel) => setState(
                              () => _accountFilter = sel ? acc : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              // Filter Kategori
              if (categoryNames.length > 1) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: const Text('Semua Kategori'),
                          selected: _categoryFilter == null,
                          onSelected: (_) =>
                              setState(() => _categoryFilter = null),
                        ),
                      ),
                      for (final cat in categoryNames)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(cat),
                            selected: _categoryFilter == cat,
                            onSelected: (sel) => setState(
                              () => _categoryFilter = sel ? cat : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 10),

              // Ringkasan Hasil Filter
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: BentoCard(
                  palette: p,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${filtered.length} mutasi',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.textSecondary,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            '+${AkarFormat.rupiah(totalIn, masked: masked)}',
                            style: AkarFormat.tabularStyle.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AkarSemanticColors.safe,
                            ),
                          ),
                          Text(' · ', style: TextStyle(color: p.textMuted)),
                          Text(
                            '-${AkarFormat.rupiah(totalOut, masked: masked)}',
                            style: AkarFormat.tabularStyle.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AkarSemanticColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Daftar Mutasi (Lazy ListView.builder)
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'Tidak ada mutasi yang cocok dengan filter.',
                          style: TextStyle(
                            fontSize: 13,
                            color: p.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final tx = filtered[i];
                          return BentoCard(
                            palette: p,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            onTap: () => TransactionDetailSheet.show(
                              context,
                              state: state,
                              tx: tx,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: p.cardElevated,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    tx.icon,
                                    size: 18,
                                    color: p.accent,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              tx.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: p.textPrimary,
                                              ),
                                            ),
                                          ),
                                          if (tx.verified) ...[
                                            const SizedBox(width: 5),
                                            Icon(
                                              AkarIcons.verified,
                                              size: 14,
                                              color: p.accent,
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${tx.category} · ${tx.accountName} · ${tx.dateLabel}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${tx.amount > 0 ? '+' : ''}${AkarFormat.rupiah(tx.amount, masked: masked)}',
                                  style: AkarFormat.tabularStyle.copyWith(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: tx.amount > 0
                                        ? AkarSemanticColors.safe
                                        : p.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
