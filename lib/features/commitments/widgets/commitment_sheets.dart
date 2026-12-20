import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/theme/app_tokens.dart';
import '../../../shared/data/default_categories.dart';
import '../../../shared/models/budget.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/commitment.dart';
import '../../../shared/models/goal.dart';
import '../../../shared/providers/finance_providers.dart';
import '../../../shared/i18n/app_text.dart';
import '../../../core/theme/akar_icons.dart';

/// Modal tambah/edit tagihan / cicilan / langganan nyata user.
class AddCommitmentSheet extends ConsumerStatefulWidget {
  const AddCommitmentSheet({super.key, this.existing});

  final Commitment? existing;

  static Future<void> show(BuildContext context, {Commitment? existing}) =>
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AddCommitmentSheet(existing: existing),
      );

  @override
  ConsumerState<AddCommitmentSheet> createState() => _AddCommitmentSheetState();
}

class _AddCommitmentSheetState extends ConsumerState<AddCommitmentSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _tenorCtrl;
  late CommitmentType _type;
  late Frequency _frequency;
  late DateTime _dueDate;

  Commitment? get _existing => widget.existing;

  @override
  void initState() {
    super.initState();
    final ex = _existing;
    final now = ref.read(clockProvider)();
    _titleCtrl = TextEditingController(text: ex?.title ?? '');
    _amountCtrl = TextEditingController(text: ex != null ? '${ex.amount}' : '');
    _tenorCtrl = TextEditingController(
      text: ex?.remainingTenor != null ? '${ex!.remainingTenor}' : '',
    );
    _type = ex?.type ?? CommitmentType.bill;
    _frequency = ex?.frequency ?? Frequency.monthly;
    _dueDate = ex?.nextDueDate ?? DateTime(now.year, now.month, now.day + 7);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _tenorCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final amount =
        int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    if (title.isEmpty || amount <= 0) return;
    final tenor = int.tryParse(_tenorCtrl.text.replaceAll(RegExp(r'\D'), ''));
    HapticFeedback.lightImpact();
    final notifier = ref.read(financeProvider.notifier);
    final ex = _existing;
    if (ex != null) {
      notifier.updateCommitment(
        ex.copyWith(
          title: title,
          type: _type,
          amount: amount,
          frequency: _frequency,
          nextDueDate: _dueDate,
          remainingTenor: (tenor != null && tenor > 0) ? tenor : null,
        ),
      );
    } else {
      notifier.addCommitment(
        Commitment(
          id: notifier.newId(),
          title: title,
          type: _type,
          amount: amount,
          frequency: _frequency,
          nextDueDate: _dueDate,
          remainingTenor: (tenor != null && tenor > 0) ? tenor : null,
        ),
      );
    }
    Navigator.of(context).pop();
  }

  void _delete() {
    HapticFeedback.mediumImpact();
    ref.read(financeProvider.notifier).deleteCommitment(_existing!.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isEdit = _existing != null;
    return Container(
      decoration: BoxDecoration(
        color: t.bgCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusHero),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEdit
                        ? context.str('Edit Tagihan / Cicilan')
                        : context.str('Tambah Tagihan / Cicilan'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (isEdit)
                  IconButton(
                    tooltip: context.str('Hapus'),
                    icon: const Icon(
                      AkarIcons.delete,
                      color: Colors.redAccent,
                    ),
                    onPressed: _delete,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: context.str(
                  'Nama (mis. Internet Rumah, Cicilan Laptop)',
                ),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: context.str('Nominal (Rp)'),
                prefixText: 'Rp ',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final type in CommitmentType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<Frequency>(
              initialValue: _frequency,
              decoration: InputDecoration(
                labelText: context.str('Frekuensi'),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(
                  value: Frequency.monthly,
                  child: Text('Bulanan'),
                ),
                DropdownMenuItem(
                  value: Frequency.weekly,
                  child: Text('Mingguan'),
                ),
                DropdownMenuItem(
                  value: Frequency.yearly,
                  child: Text('Tahunan'),
                ),
                DropdownMenuItem(value: Frequency.daily, child: Text('Harian')),
                DropdownMenuItem(value: Frequency.once, child: Text('Sekali')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _frequency = v);
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dueDate,
                        firstDate: DateTime(2025),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null && mounted) {
                        setState(() => _dueDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      'Jatuh tempo: ${_dueDate.day}/${_dueDate.month}/${_dueDate.year}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _tenorCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: context.str(
                  'Sisa tenor (opsional, kosongkan bila rutin terus)',
                ),
                isDense: true,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: Text(
                  isEdit
                      ? context.str('Simpan Perubahan')
                      : context.str('Simpan Komitmen'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal tambah / atur budget kategori.
class AddBudgetSheet extends ConsumerStatefulWidget {
  const AddBudgetSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AddBudgetSheet(),
  );

  @override
  ConsumerState<AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends ConsumerState<AddBudgetSheet> {
  String _categoryId = 'food';
  BudgetPeriod _period = BudgetPeriod.monthly;
  final _limitCtrl = TextEditingController();

  @override
  void dispose() {
    _limitCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final limit =
        int.tryParse(_limitCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    if (limit <= 0) return;
    HapticFeedback.lightImpact();
    final notifier = ref.read(financeProvider.notifier);
    notifier.upsertBudget(
      Budget(
        id: notifier.newId(),
        categoryId: _categoryId,
        limitAmount: limit,
        period: _period,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final expenseCats = defaultCategories
        .where((c) => c.group != SpendingGroup.income)
        .toList();
    return Container(
      decoration: BoxDecoration(
        color: t.bgCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusHero),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tambah Budget Kategori',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _categoryId,
              decoration: InputDecoration(
                labelText: context.str('Kategori'),
                isDense: true,
              ),
              items: [
                for (final c in expenseCats)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _categoryId = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _limitCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: context.str('Batas Budget (Rp)'),
                prefixText: 'Rp ',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final (p, label) in [
                  (BudgetPeriod.weekly, 'Mingguan'),
                  (BudgetPeriod.monthly, 'Bulanan'),
                  (BudgetPeriod.yearly, 'Tahunan'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _period == p,
                    onSelected: (_) => setState(() => _period = p),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Simpan Budget'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal tambah Goal / Dana Darurat.
class AddGoalSheet extends ConsumerStatefulWidget {
  const AddGoalSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AddGoalSheet(),
  );

  @override
  ConsumerState<AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends ConsumerState<AddGoalSheet> {
  final _titleCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  final _currentCtrl = TextEditingController(text: '0');
  final _monthlyCtrl = TextEditingController();
  final _pyfCtrl = TextEditingController();
  bool _isEmergencyFund = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _targetCtrl.dispose();
    _currentCtrl.dispose();
    _monthlyCtrl.dispose();
    _pyfCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final target =
        int.tryParse(_targetCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    if (title.isEmpty || target <= 0) return;
    final current =
        int.tryParse(_currentCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    final monthly =
        int.tryParse(_monthlyCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    final pyf = int.tryParse(_pyfCtrl.text.replaceAll(RegExp(r'\D'), ''));
    HapticFeedback.lightImpact();
    final notifier = ref.read(financeProvider.notifier);
    notifier.addGoal(
      Goal(
        id: notifier.newId(),
        title: title,
        targetAmount: target,
        currentAmount: current,
        monthlyContribution: monthly,
        payYourselfFirstPct: (pyf != null && pyf > 0 && pyf <= 100)
            ? pyf
            : null,
        isEmergencyFund: _isEmergencyFund,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.bgCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusHero),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tambah Target Tabungan',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: context.str(
                  'Nama Target (mis. Dana Darurat, DP Rumah)',
                ),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _targetCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: context.str('Target Nominal (Rp)'),
                prefixText: 'Rp ',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _currentCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: context.str('Saldo Terkumpul Saat Ini (Rp)'),
                prefixText: 'Rp ',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _monthlyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: context.str('Setoran/bln (Rp)'),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _pyfCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: context.str('Pay Yourself First (%)'),
                      hintText: context.str('mis. 10'),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Tandai sebagai Dana Darurat',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Dihitung otomatis dalam Runway Dana Darurat.',
                style: TextStyle(color: t.textMuted, fontSize: 11),
              ),
              value: _isEmergencyFund,
              onChanged: (v) => setState(() => _isEmergencyFund = v),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Simpan Target'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
