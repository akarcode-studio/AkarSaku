import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/models/account.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/i18n/app_text.dart';

/// Bank yang punya parser e-statement (kode disimpan di `Account.bankCode`).
const importableBanks = {
  'BCA': 'BCA',
  'BRI': 'BRI',
  'JAGO': 'Bank Jago',
  'MANDIRI': 'Mandiri',
  'BNI': 'BNI',
  'SEABANK': 'SeaBank',
  'SUPERBANK': 'Superbank',
  'JENIUS': 'Jenius',
};

Future<void> showAddAccountSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      builder: (_) => const AddAccountSheet(),
    );

class AddAccountSheet extends ConsumerStatefulWidget {
  const AddAccountSheet({super.key});

  @override
  ConsumerState<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends ConsumerState<AddAccountSheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _balance = TextEditingController();
  final _limit = TextEditingController();
  var _type = AccountType.bank;
  String? _bank;
  var _billing = 20;
  var _due = 5;
  var _excludeFromAllowance = false;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    _limit.dispose();
    super.dispose();
  }

  int _digits(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final n = ref.read(financeProvider.notifier);
    final amount = _digits(_balance.text);
    final isLiability =
        _type == AccountType.creditCard || _type == AccountType.debt;
    final account = Account(
      id: n.newId(),
      name: _name.text.trim(),
      type: _type,
      // Tagihan/utang disimpan negatif.
      balance: isLiability ? -amount : amount,
      bankCode: _type == AccountType.bank ? _bank : null,
      ccMeta: _type == AccountType.creditCard
          ? CreditCardMeta(
              billingDate: _billing,
              dueDate: _due,
              creditLimit: _digits(_limit.text),
            )
          : null,
      excludeFromDailyAllowance: _excludeFromAllowance,
    );
    Navigator.of(context).pop();
    await n.addAccount(account);
  }

  @override
  Widget build(BuildContext context) {
    final isLiability =
        _type == AccountType.creditCard || _type == AccountType.debt;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tambah Akun',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in AccountType.values)
                    ChoiceChip(
                      label: Text(t.label),
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('acc-name'),
                controller: _name,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.str('Nama akun'),
                  hintText: context.str('mis. BCA Utama, GoPay, Dompet'),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              if (_type == AccountType.bank) ...[
                DropdownButtonFormField<String?>(
                  initialValue: _bank,
                  decoration: InputDecoration(
                    labelText: context.str('Bank (untuk impor e-statement)'),
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Lainnya')),
                    for (final e in importableBanks.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setState(() => _bank = v),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                key: const Key('acc-balance'),
                controller: _balance,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: isLiability
                      ? 'Tagihan / utang saat ini'
                      : 'Saldo saat ini',
                  prefixText: 'Rp ',
                ),
              ),
              if (_type == AccountType.investment) ...[
                const SizedBox(height: 4),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Kecualikan dari Jatah Harian'),
                  subtitle: const Text(
                    'Saldo akun ini tidak dihitung dalam uang jajan harian',
                    style: TextStyle(fontSize: 11),
                  ),
                  value: _excludeFromAllowance,
                  onChanged: (v) => setState(() => _excludeFromAllowance = v),
                ),
              ],
              if (_type == AccountType.creditCard) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _limit,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: context.str('Limit kartu'),
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _DayPicker(
                        label: 'Tgl cetak',
                        value: _billing,
                        onChanged: (v) => setState(() => _billing = v),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DayPicker(
                        label: 'Jatuh tempo',
                        value: _due,
                        onChanged: (v) => setState(() => _due = v),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('acc-save'),
                onPressed: _save,
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: [
      for (var d = 1; d <= 31; d++)
        DropdownMenuItem(value: d, child: Text('$d')),
    ],
    onChanged: (v) => onChanged(v ?? value),
  );
}
