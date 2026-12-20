import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/utils/currency_input_formatter.dart';
import '../../core/widgets/formatters.dart';
import '../../core/widgets/frosted_surface.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/i18n/app_text.dart';
import '../../shared/models/category.dart';
import '../../shared/widgets/add_category_dialog.dart';
import '../../core/theme/akar_icons.dart';

/// Modal Detail & Edit Transaksi: ketuk transaksi mana saja di layar Hari Ini
/// atau Pencarian untuk melihat detail, mengedit judul/nominal/tipe/kategori,
/// atau menghapus transaksi (tersinkron otomatis ke Firestore `akarsaku`).
class TransactionDetailSheet extends StatefulWidget {
  const TransactionDetailSheet({
    super.key,
    required this.state,
    required this.tx,
  });

  final AkarSakuUiState state;
  final TransactionModel tx;

  static Future<void> show(
    BuildContext context, {
    required AkarSakuUiState state,
    required TransactionModel tx,
  }) async {
    state.setSheetOpen(true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionDetailSheet(state: state, tx: tx),
    );
    state.setSheetOpen(false);
  }

  @override
  State<TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<TransactionDetailSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late bool _isExpense;
  late String _categoryName;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.tx.title);
    _amountCtrl = TextEditingController(
      text: formatRupiahInput(widget.tx.amount.abs()),
    );
    _isExpense = widget.tx.amount <= 0;
    _categoryName = widget.tx.category;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final amount = parseRupiahInput(_amountCtrl.text);
    if (title.isEmpty || amount <= 0) return;

    HapticFeedback.lightImpact();
    final matchedCat = allCategories.where((c) => c.name == _categoryName);
    final catId = matchedCat.isNotEmpty
        ? matchedCat.first.id
        : (_isExpense ? 'other' : 'other_income');

    widget.state.updateTransaction(
      id: widget.tx.id,
      title: title,
      amount: amount,
      isExpense: _isExpense,
      categoryName: _categoryName,
      categoryId: catId,
      icon: categoryIcon(catId),
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.str('Transaksi diperbarui')),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _delete() {
    HapticFeedback.mediumImpact();
    widget.state.removeTransactionById(widget.tx.id);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.str('Transaksi dihapus')),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    final cats = allCategories
        .where(
          (c) => _isExpense
              ? (c.group != SpendingGroup.income &&
                    c.group != SpendingGroup.transfer)
              : c.group == SpendingGroup.income,
        )
        .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FrostedSurface(
        tintColor: p.card.withValues(alpha: p.isDark ? 0.90 : 0.94),
        borderColor: p.border,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.textMuted.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: p.cardElevated,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(widget.tx.icon, color: p.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Detail & Edit Transaksi',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (widget.tx.verified) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                AkarIcons.verified,
                                size: 15,
                                color: AkarSemanticColors.safe,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.tx.accountName} · ${widget.tx.dateLabel}',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Tipe transaksi
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: true,
                    label: Text(context.str('Pengeluaran')),
                    icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text(context.str('Pemasukan')),
                    icon: const Icon(Icons.arrow_downward_rounded, size: 16),
                  ),
                ],
                selected: {_isExpense},
                onSelectionChanged: (s) {
                  HapticFeedback.selectionClick();
                  setState(() => _isExpense = s.first);
                },
              ),
              const SizedBox(height: 12),

              TextField(
                key: const Key('edit-tx-title'),
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: context.str('Judul / Merchant'),
                  filled: true,
                  fillColor: p.cardElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),

              TextField(
                key: const Key('edit-tx-amount'),
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                style: AkarFormat.tabularStyle.copyWith(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: context.str('Nominal (Rp)'),
                  prefixText: 'Rp ',
                  filled: true,
                  fillColor: p.cardElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),

              Text(
                'Kategori',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in cats)
                    ChoiceChip(
                      label: Text(c.name),
                      selected: _categoryName == c.name,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _categoryName = c.name);
                      },
                    ),
                  ActionChip(
                    avatar: Icon(AkarIcons.add, size: 16, color: p.accent),
                    label: Text(
                      'Tambah Kategori',
                      style: TextStyle(
                        color: p.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () async {
                      final created = await showAddCustomCategoryDialog(
                        context,
                        state: widget.state,
                        isIncome: !_isExpense,
                      );
                      if (created != null && mounted) {
                        setState(() => _categoryName = created);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('delete-tx-btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AkarSemanticColors.danger,
                        side: BorderSide(
                          color: AkarSemanticColors.danger.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: _delete,
                      icon: const Icon(AkarIcons.delete, size: 18),
                      label: const Text('Hapus Transaksi'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('save-tx-btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: _save,
                      child: const Text('Simpan Perubahan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
