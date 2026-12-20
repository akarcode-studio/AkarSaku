import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/utils/currency_input_formatter.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/widgets/formatters.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/i18n/app_text.dart';
import '../../shared/models/category.dart';
import '../../shared/models/goal.dart';
import '../../shared/widgets/add_category_dialog.dart';
import '../../core/theme/akar_icons.dart';

class CommitmentsScreen extends StatefulWidget {
  final AkarSakuUiState state;

  const CommitmentsScreen({super.key, required this.state});

  @override
  State<CommitmentsScreen> createState() => _CommitmentsScreenState();
}

class _CommitmentsScreenState extends State<CommitmentsScreen> {
  int _segment = 0; // 0: Tagihan & Cicilan, 1: Budget, 2: Tabungan

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final p = state.palette;

    final monthlyInstallment = (state.installmentPrice / state.installmentTenor)
        .round();
    final dailyImpact = (monthlyInstallment / 30).round();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 14,
        16,
        116,
      ),
      children: [
        Text(
          'Komitmen & Perencana',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 14),

        // Segmented Control
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: ['Tagihan', 'Budget', 'Tabungan'].asMap().entries.map((
              e,
            ) {
              final active = _segment == e.key;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _segment = e.key);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: active ? p.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: active ? p.onAccent : p.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        if (_segment == 0) ...[
          _SectionActionHeader(
            title: 'TAGIHAN RUTIN',
            actionLabel: 'Tambah Tagihan',
            palette: p,
            onAction: () => _showAddBillSheet(context, state, p),
          ),
          const SizedBox(height: 10),

          if (state.bills.isEmpty)
            _EmptyPlanCard(
              icon: Icons.receipt_long_outlined,
              title: 'Belum ada tagihan rutin',
              subtitle: 'Catat tagihan bulanan (listrik, internet, cicilan) agar otomatis diperhitungkan ke Jatah Harianmu.',
              palette: p,
            )
          else
            ...state.bills.map(
              (bill) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BentoCard(
                  palette: p,
                  onTap: () => state.markBillPaid(bill.id),
                  child: Row(
                    children: [
                      Icon(
                        bill.isPaid
                            ? AkarIcons.check
                            : Icons.radio_button_unchecked_rounded,
                        color: bill.isPaid
                            ? AkarSemanticColors.safe
                            : p.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bill.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            Text(
                              bill.dueLabel,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        AkarFormat.rupiah(
                          bill.amount,
                          masked: state.privacyMode,
                        ),
                        style: AkarFormat.tabularStyle.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () =>
                            state.onEditBill?.call(context, bill.id),
                        icon: Icon(
                          AkarIcons.edit,
                          size: 18,
                          color: p.textMuted,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => state.onDeleteBill?.call(bill.id),
                        icon: Icon(
                          AkarIcons.delete,
                          size: 18,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),

          // Simulator Cicilan Baru
          BentoCard(
            palette: p,
            borderColor: p.accent.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SIMULATOR CICILAN BARU',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Harga Barang',
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                    Text(
                      AkarFormat.rupiah(
                        state.installmentPrice,
                        masked: state.privacyMode,
                      ),
                      style: AkarFormat.tabularStyle.copyWith(
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: state.installmentPrice.toDouble(),
                  min: 1000000,
                  max: 24000000,
                  divisions: 23,
                  activeColor: p.accent,
                  onChanged: (v) =>
                      state.updateInstallmentSim(price: v.round()),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tenor',
                      style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                    ),
                    Wrap(
                      spacing: 6,
                      children: [3, 6, 12].map((t) {
                        final sel = state.installmentTenor == t;
                        return ChoiceChip(
                          label: Text('${t}x'),
                          selected: sel,
                          onSelected: (_) =>
                              state.updateInstallmentSim(tenor: t),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AkarSemanticColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Dampak: Jatah harianmu akan turun ${AkarFormat.rupiah(dailyImpact, masked: state.privacyMode)}/hari (${AkarFormat.rupiah(monthlyInstallment, masked: state.privacyMode)}/bln).',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AkarSemanticColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else if (_segment == 1) ...[
          // BUDGET BULANAN (100% buatan user, tanpa hardcode)
          _SectionActionHeader(
            title: 'ANGGARAN BULANAN',
            actionLabel: 'Buat Budget',
            palette: p,
            onAction: () => _showBudgetSheet(context, state, p),
          ),
          const SizedBox(height: 10),

          if (state.budgets.isEmpty)
            _EmptyPlanCard(
              icon: Icons.pie_chart_outline_rounded,
              title: 'Belum ada anggaran',
              subtitle: 'Buat sendiri batas pengeluaran bulanan per kategori (misal Makan, Transport, Kopi) dan pantau real-time.',
              palette: p,
              ctaLabel: 'Buat Budget Pertama',
              onCta: () => _showBudgetSheet(context, state, p),
            )
          else
            ...state.budgets.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BudgetBarCard(
                  budget: b,
                  masked: state.privacyMode,
                  palette: p,
                  onTap: () => _showBudgetSheet(context, state, p, existing: b),
                ),
              ),
            ),
        ] else ...[
          // TABUNGAN & DANA DARURAT (100% data nyata dari Firestore)
          _buildEmergencyRunwayCard(state, p),
          const SizedBox(height: 16),

          _SectionActionHeader(
            title: 'TARGET TABUNGAN',
            actionLabel: 'Buat Target',
            palette: p,
            onAction: () => _showAddGoalSheet(context, state, p),
          ),
          const SizedBox(height: 10),

          if (state.goals.isEmpty)
            _EmptyPlanCard(
              icon: Icons.savings_outlined,
              title: 'Belum ada target tabungan',
              subtitle: 'Gunakan tab Tabungan untuk menyisihkan Dana Darurat, Liburan, Gadget, atau DP Rumah dan pantau progres setorannya.',
              palette: p,
              ctaLabel: 'Buat Target Pertama',
              onCta: () => _showAddGoalSheet(context, state, p),
            )
          else
            ...state.goals.map(
              (g) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _GoalCard(
                  goal: g,
                  masked: state.privacyMode,
                  palette: p,
                  onContribute: () =>
                      _showContributeSheet(context, state, p, g),
                  onDelete: () => state.onDeleteGoal?.call(g.id),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildEmergencyRunwayCard(AkarSakuUiState state, AkarPalette p) {
    final hasExpense = state.monthlyExpenseTotal > 0;
    final months = hasExpense
        ? (state.totalBalance / state.monthlyExpenseTotal)
        : 0.0;
    final runwayLabel = hasExpense
        ? '${months.toStringAsFixed(1)} Bulan'
        : '0 Bulan';
    final statusColor = months >= 3.0
        ? AkarSemanticColors.safe
        : (months >= 1.0 ? AkarSemanticColors.warning : p.textSecondary);

    return BentoCard(
      palette: p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RUNWAY DANA DARURAT',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            runwayLabel,
            style: AkarFormat.tabularStyle.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: statusColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasExpense
                ? 'Dihitung otomatis dari saldo likuid dibagi pengeluaran bulan ini.'
                : 'Catat saldo rekening & pengeluaran bulan ini untuk menghitung ketahanan dana daruratmu.',
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddBillSheet(
    BuildContext context,
    AkarSakuUiState state,
    AkarPalette p,
  ) async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final dayCtrl = TextEditingController(text: '${DateTime.now().day}');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ModalContainer(
        palette: p,
        title: 'Tambah Tagihan Rutin',
        child: Column(
          children: [
            TextField(
              controller: titleCtrl,
              style: TextStyle(color: p.textPrimary),
              decoration: InputDecoration(
                labelText: ctx.str('Nama Tagihan'),
                hintText: ctx.str('Contoh: Listrik PLN, WiFi, Cicilan'),
                filled: true,
                fillColor: p.cardElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [RupiahInputFormatter()],
              style: AkarFormat.tabularStyle.copyWith(color: p.textPrimary),
              decoration: InputDecoration(
                labelText: ctx.str('Nominal (Rp)'),
                prefixText: 'Rp ',
                filled: true,
                fillColor: p.cardElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: dayCtrl,
              keyboardType: TextInputType.number,
              style: AkarFormat.tabularStyle.copyWith(color: p.textPrimary),
              decoration: InputDecoration(
                labelText: ctx.str('Tanggal Jatuh Tempo (1-31)'),
                filled: true,
                fillColor: p.cardElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  final amount =
                      int.tryParse(
                        amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                      ) ??
                      0;
                  if (title.isEmpty || amount <= 0) return;
                  final day = (int.tryParse(dayCtrl.text) ?? 1).clamp(1, 28);
                  final now = DateTime.now();
                  state.onAddBill?.call(
                    title: title,
                    amount: amount,
                    dueDate: DateTime(now.year, now.month, day),
                  );
                  Navigator.pop(ctx);
                },
                child: const Text(
                  'Simpan Tagihan',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showBudgetSheet(
    BuildContext context,
    AkarSakuUiState state,
    AkarPalette p, {
    BudgetModel? existing,
  }) async {
    final expenseCats = allCategories
        .where(
          (c) =>
              c.group != SpendingGroup.income &&
              c.group != SpendingGroup.transfer,
        )
        .toList();
    String selectedCatId = existing?.categoryId ?? expenseCats.first.id;
    final limitCtrl = TextEditingController(
      text: existing != null ? formatRupiahInput(existing.limit) : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final currentCats = allCategories
              .where(
                (c) =>
                    c.group != SpendingGroup.income &&
                    c.group != SpendingGroup.transfer,
              )
              .toList();
          return _ModalContainer(
            palette: p,
            title: existing == null ? 'Buat Budget Kategori' : 'Edit Budget',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Kategori',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ...currentCats.map((cat) {
                      final sel = selectedCatId == cat.id;
                      return ChoiceChip(
                        label: Text(cat.name),
                        selected: sel,
                        onSelected: existing != null
                            ? null
                            : (_) =>
                                  setModalState(() => selectedCatId = cat.id),
                      );
                    }),
                    if (existing == null)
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
                            ctx,
                            state: state,
                          );
                          if (created != null) {
                            final match = allCategories.where(
                              (c) => c.name == created,
                            );
                            if (match.isNotEmpty) {
                              setModalState(
                                () => selectedCatId = match.first.id,
                              );
                            }
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: limitCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [RupiahInputFormatter()],
                  style: AkarFormat.tabularStyle.copyWith(color: p.textPrimary),
                  decoration: InputDecoration(
                    labelText: ctx.str('Batas Bulanan (Rp)'),
                    prefixText: 'Rp ',
                    hintText: '1.500.000',
                    filled: true,
                    fillColor: p.cardElevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (existing != null) ...[
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AkarSemanticColors.danger,
                            side: const BorderSide(
                              color: AkarSemanticColors.danger,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            state.onDeleteBudget?.call(existing.id);
                            Navigator.pop(ctx);
                          },
                          child: const Text(
                            'Hapus',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: p.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          final limit =
                              int.tryParse(
                                limitCtrl.text.replaceAll(
                                  RegExp(r'[^0-9]'),
                                  '',
                                ),
                              ) ??
                              0;
                          if (limit <= 0) return;
                          state.onUpsertBudget?.call(
                            id: existing?.id,
                            categoryId: selectedCatId,
                            limit: limit,
                          );
                          Navigator.pop(ctx);
                        },
                        child: const Text(
                          'Simpan Budget',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAddGoalSheet(
    BuildContext context,
    AkarSakuUiState state,
    AkarPalette p,
  ) async {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final monthlyCtrl = TextEditingController();
    bool isEmergency = false;
    GoalInstrument? instrument;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => _ModalContainer(
          palette: p,
          title: 'Buat Target Tabungan',
          child: Column(
            children: [
              TextField(
                controller: titleCtrl,
                style: TextStyle(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: ctx.str('Nama Target'),
                  hintText: ctx.str('Contoh: Dana Darurat, Laptop, Liburan'),
                  filled: true,
                  fillColor: p.cardElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                style: AkarFormat.tabularStyle.copyWith(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: ctx.str('Target Nominal (Rp)'),
                  prefixText: 'Rp ',
                  filled: true,
                  fillColor: p.cardElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: monthlyCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                style: AkarFormat.tabularStyle.copyWith(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: ctx.str('Alokasi Bulanan (Rp)'),
                  prefixText: 'Rp ',
                  filled: true,
                  fillColor: p.cardElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final ins in GoalInstrument.values)
                    ChoiceChip(
                      label: Text(
                        ins.label,
                        style: TextStyle(color: p.textPrimary, fontSize: 12),
                      ),
                      selected: instrument == ins,
                      onSelected: (_) => setModalState(
                        () => instrument = instrument == ins ? null : ins,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Tandai sebagai Dana Darurat',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                value: isEmergency,
                activeThumbColor: p.accent,
                onChanged: (v) => setModalState(() => isEmergency = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    final title = titleCtrl.text.trim();
                    final target =
                        int.tryParse(
                          targetCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    final monthly =
                        int.tryParse(
                          monthlyCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    if (title.isEmpty || target <= 0) return;
                    state.onAddGoal?.call(
                      title: title,
                      targetAmount: target,
                      monthlyContribution: monthly,
                      isEmergencyFund: isEmergency,
                      instrument: instrument,
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text(
                    'Simpan Target',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showContributeSheet(
    BuildContext context,
    AkarSakuUiState state,
    AkarPalette p,
    GoalModel goal,
  ) async {
    final amountCtrl = TextEditingController();
    String? selectedWalletId = state.wallets.isNotEmpty
        ? state.wallets.first.id
        : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => _ModalContainer(
          palette: p,
          title: 'Setor ke ${goal.title}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [RupiahInputFormatter()],
                style: AkarFormat.tabularStyle.copyWith(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: ctx.str('Nominal Setoran (Rp)'),
                  prefixText: 'Rp ',
                  filled: true,
                  fillColor: p.cardElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (state.wallets.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Sumber Rekening (opsional)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: state.wallets.map((w) {
                    return ChoiceChip(
                      label: Text(w.name),
                      selected: selectedWalletId == w.id,
                      onSelected: (_) =>
                          setModalState(() => selectedWalletId = w.id),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    final amount =
                        int.tryParse(
                          amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    if (amount <= 0) return;
                    state.onContributeGoal?.call(
                      goalId: goal.id,
                      amount: amount,
                      fromAccountId: selectedWalletId,
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text(
                    'Setor Sekarang',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionActionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final AkarPalette palette;
  final VoidCallback onAction;

  const _SectionActionHeader({
    required this.title,
    required this.actionLabel,
    required this.palette,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
            color: palette.textSecondary,
          ),
        ),
        GestureDetector(
          onTap: onAction,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AkarIcons.add, size: 14, color: palette.accent),
                const SizedBox(width: 4),
                Text(
                  actionLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: palette.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyPlanCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final AkarPalette palette;
  final String? ctaLabel;
  final VoidCallback? onCta;

  const _EmptyPlanCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.palette,
    this.ctaLabel,
    this.onCta,
  });

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      palette: palette,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(icon, size: 34, color: palette.accent),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: palette.textSecondary),
          ),
          if (ctaLabel != null && onCta != null) ...[
            const SizedBox(height: 14),
            FilledButton.tonal(
              onPressed: onCta,
              child: Text(
                ctaLabel!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BudgetBarCard extends StatelessWidget {
  final BudgetModel budget;
  final bool masked;
  final AkarPalette palette;
  final VoidCallback onTap;

  const _BudgetBarCard({
    required this.budget,
    required this.masked,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = budget.limit > 0 ? budget.used / budget.limit : 0.0;
    final color = pct >= 1.0
        ? AkarSemanticColors.danger
        : (pct >= 0.8 ? AkarSemanticColors.warning : AkarSemanticColors.safe);

    return BentoCard(
      palette: palette,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                budget.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              Text(
                '${(pct * 100).round()}%',
                style: AkarFormat.tabularStyle.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: palette.cardElevated,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${AkarFormat.rupiah(budget.used, masked: masked)} / ${AkarFormat.rupiah(budget.limit, masked: masked)}',
                style: AkarFormat.tabularStyle.copyWith(
                  fontSize: 11.5,
                  color: palette.textSecondary,
                ),
              ),
              Text(
                'Ketuk untuk edit',
                style: TextStyle(fontSize: 10.5, color: palette.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final GoalModel goal;
  final bool masked;
  final AkarPalette palette;
  final VoidCallback onContribute;
  final VoidCallback onDelete;

  const _GoalCard({
    required this.goal,
    required this.masked,
    required this.palette,
    required this.onContribute,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final pct = goal.targetAmount > 0
        ? (goal.currentAmount / goal.targetAmount)
        : 0.0;
    return BentoCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    if (goal.isEmergencyFund)
                      const Text(
                        'Dana Darurat',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AkarSemanticColors.safe,
                        ),
                      ),
                  ],
                ),
              ),
              FilledButton.tonal(
                onPressed: onContribute,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
                child: const Text('Setor', style: TextStyle(fontSize: 12)),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: Icon(
                  AkarIcons.delete,
                  size: 18,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: palette.cardElevated,
              valueColor: AlwaysStoppedAnimation(palette.accent),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${AkarFormat.rupiah(goal.currentAmount, masked: masked)} / ${AkarFormat.rupiah(goal.targetAmount, masked: masked)}',
                style: AkarFormat.tabularStyle.copyWith(
                  fontSize: 11.5,
                  color: palette.textSecondary,
                ),
              ),
              Text(
                '${(pct * 100).round()}%',
                style: AkarFormat.tabularStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: palette.accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModalContainer extends StatelessWidget {
  final AkarPalette palette;
  final String title;
  final Widget child;

  const _ModalContainer({
    required this.palette,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: palette.border),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}
