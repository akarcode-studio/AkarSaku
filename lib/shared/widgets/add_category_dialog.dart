import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../data/default_categories.dart';
import '../i18n/app_text.dart';
import '../models/category.dart';

/// Dialog cepat untuk membuat kategori baru buatan user sendiri
/// (otomatis tersimpan & tersinkron ke Firestore via `CustomizationNotifier`).
Future<String?> showAddCustomCategoryDialog(
  BuildContext context, {
  required AkarSakuUiState state,
  bool isIncome = false,
}) async {
  final p = state.palette;
  final nameCtrl = TextEditingController();
  String selectedIconKey = customCategoryIconChoices.keys.first;
  SpendingGroup selectedGroup = isIncome
      ? SpendingGroup.income
      : SpendingGroup.needs;

  final createdName = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        backgroundColor: p.card,
        title: Text(
          'Tambah Kategori Baru',
          style: TextStyle(
            color: p.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                style: TextStyle(color: p.textPrimary),
                decoration: InputDecoration(
                  labelText: ctx.str('Nama Kategori'),
                  hintText: ctx.str('Contoh: Hobi, Kucing, Cicilan'),
                  filled: true,
                  fillColor: p.cardElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (!isIncome) ...[
                const SizedBox(height: 12),
                Text(
                  'Kelompok',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Kebutuhan'),
                      selected: selectedGroup == SpendingGroup.needs,
                      onSelected: (_) => setDialogState(
                        () => selectedGroup = SpendingGroup.needs,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Keinginan'),
                      selected: selectedGroup == SpendingGroup.wants,
                      onSelected: (_) => setDialogState(
                        () => selectedGroup = SpendingGroup.wants,
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Tabungan'),
                      selected: selectedGroup == SpendingGroup.savings,
                      onSelected: (_) => setDialogState(
                        () => selectedGroup = SpendingGroup.savings,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Pilih Ikon',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: customCategoryIconChoices.entries.map((entry) {
                  final sel = selectedIconKey == entry.key;
                  return GestureDetector(
                    onTap: () =>
                        setDialogState(() => selectedIconKey = entry.key),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: sel
                            ? p.accent.withValues(alpha: 0.2)
                            : p.cardElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: sel ? p.accent : p.border,
                          width: sel ? 1.5 : 1,
                        ),
                      ),
                      child: Icon(
                        entry.value,
                        size: 18,
                        color: sel ? p.accent : p.textSecondary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
            ),
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              await state.onAddCustomCategory?.call(
                name: name,
                iconKey: selectedIconKey,
                group: selectedGroup,
              );
              if (ctx.mounted) Navigator.pop(ctx, name);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
  nameCtrl.dispose();
  return createdName;
}
