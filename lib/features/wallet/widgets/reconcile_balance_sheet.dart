import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/theme/app_tokens.dart';
import '../../../shared/models/account.dart';
import '../../../shared/providers/finance_providers.dart';
import '../../../shared/widgets/privacy_amount_text.dart';
import '../domain/reconciliation_service.dart';
import '../../../shared/i18n/app_text.dart';
import '../../../core/theme/akar_icons.dart';

/// Modal Bottom Sheet untuk alur "Cocokkan Saldo" (rekonsiliasi rekening).
class ReconcileBalanceSheet extends ConsumerStatefulWidget {
  const ReconcileBalanceSheet({super.key, this.initialAccountId});

  final String? initialAccountId;

  static Future<void> show(BuildContext context, {String? accountId}) =>
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ReconcileBalanceSheet(initialAccountId: accountId),
      );

  @override
  ConsumerState<ReconcileBalanceSheet> createState() =>
      _ReconcileBalanceSheetState();
}

class _ReconcileBalanceSheetState extends ConsumerState<ReconcileBalanceSheet> {
  late String _accountId;
  late final TextEditingController _balanceCtrl;
  late final TextEditingController _noteCtrl;
  bool _createAdjustmentTx = true;

  @override
  void initState() {
    super.initState();
    final accounts = ref.read(financeProvider).sortedAccounts;
    final initial = widget.initialAccountId != null
        ? accounts.firstWhere(
            (a) => a.id == widget.initialAccountId,
            orElse: () => accounts.first,
          )
        : accounts.first;
    _accountId = initial.id;
    _balanceCtrl = TextEditingController(text: '${initial.balance}');
    _noteCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _balanceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  int _parseBalance(int fallback) {
    final raw = _balanceCtrl.text.trim();
    if (raw.isEmpty) return fallback;
    final negative = raw.startsWith('-');
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return fallback;
    final val = int.tryParse(digits) ?? fallback.abs();
    return negative ? -val : val;
  }

  void _selectAccount(Account a) {
    setState(() {
      _accountId = a.id;
      _balanceCtrl.text = '${a.balance}';
    });
  }

  void _submit(Account account, int actualBalance) {
    HapticFeedback.lightImpact();
    ref
        .read(financeProvider.notifier)
        .reconcileAccount(
          accountId: account.id,
          actualBalance: actualBalance,
          createAdjustmentTx: _createAdjustmentTx,
          note: _noteCtrl.text,
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(financeProvider).sortedAccounts;
    final account = accounts.firstWhere(
      (a) => a.id == _accountId,
      orElse: () => accounts.first,
    );
    final actual = _parseBalance(account.balance);
    final plan = ReconciliationService.compute(
      account: account,
      actualBalance: actual,
    );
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
              'Cocokkan Saldo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Bandingkan saldo tercatat dengan saldo nyata di aplikasi bank.',
              style: TextStyle(color: t.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: account.id,
              decoration: InputDecoration(
                labelText: context.str('Pilih Rekening'),
                isDense: true,
              ),
              items: [
                for (final a in accounts)
                  DropdownMenuItem(value: a.id, child: Text(a.name)),
              ],
              onChanged: (id) {
                if (id == null) return;
                final next = accounts.firstWhere((a) => a.id == id);
                _selectAccount(next);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Saldo Tercatat',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                ),
                const Spacer(),
                PrivacyAmountText(
                  account.balance,
                  currency: account.currency,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _balanceCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(
                labelText: context.str('Saldo Aktual (${account.currency})'),
                helperText: account.type == AccountType.creditCard
                    ? 'Gunakan tanda minus (-) untuk tagihan kartu kredit.'
                    : null,
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    (plan.isMatched
                            ? AppTokens.brandEmerald
                            : AppTokens.semanticAmber)
                        .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
              ),
              child: Row(
                children: [
                  Icon(
                    plan.isMatched
                        ? AkarIcons.check
                        : AkarIcons.warning,
                    size: 18,
                    color: plan.isMatched
                        ? AppTokens.brandEmerald
                        : AppTokens.semanticAmber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      plan.isMatched ? 'Saldo cocok sempurna' : 'Selisih saldo',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (!plan.isMatched)
                    PrivacyAmountText(
                      plan.difference,
                      currency: account.currency,
                      signed: true,
                      color: AppTokens.semanticAmber,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                ],
              ),
            ),
            if (!plan.isMatched) ...[
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Catat transaksi penyesuaian',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Agar riwayat mutasi tetap konsisten dengan saldo akhir.',
                  style: TextStyle(color: t.textMuted, fontSize: 11),
                ),
                value: _createAdjustmentTx,
                onChanged: (v) => setState(() => _createAdjustmentTx = v),
              ),
              TextField(
                controller: _noteCtrl,
                decoration: InputDecoration(
                  labelText: context.str('Catatan (opsional)'),
                  isDense: true,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('save-reconcile'),
                onPressed: () => _submit(account, actual),
                child: const Text('Simpan Rekonsiliasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
