import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import 'domain/split_bill_provider.dart';
import '../../shared/i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

/// Layar Smart Split Bill / Patungan & Piutang Teman.
class SplitBillScreen extends ConsumerStatefulWidget {
  const SplitBillScreen({super.key});

  @override
  ConsumerState<SplitBillScreen> createState() => _SplitBillScreenState();
}

class _SplitBillScreenState extends ConsumerState<SplitBillScreen> {
  final _titleCtrl = TextEditingController();
  final _totalCtrl = TextEditingController();
  final _friendsCtrl = TextEditingController();
  String? _accountId;
  bool _recordExpense = true;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _totalCtrl.dispose();
    _friendsCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final title = _titleCtrl.text.trim();
    final total =
        int.tryParse(_totalCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    final friends = _friendsCtrl.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final accounts = ref.read(financeProvider).sortedAccounts;
    final accId = _accountId ?? accounts.firstOrNull?.id;
    if (title.isEmpty || total <= 0 || friends.isEmpty || accId == null) return;

    HapticFeedback.mediumImpact();
    await ref
        .read(splitBillProvider.notifier)
        .createEqualSplit(
          title: title,
          totalAmount: total,
          accountId: accId,
          friendNames: friends,
          recordFullExpenseNow: _recordExpense,
        );
    _titleCtrl.clear();
    _totalCtrl.clear();
    _friendsCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final bills = ref.watch(splitBillProvider);
    final accounts = ref.watch(financeProvider).sortedAccounts;
    _accountId ??= accounts.firstOrNull?.id;
    final t = context.tokens;

    final totalReceivable = bills.fold<int>(
      0,
      (s, b) => s + b.unpaidReceivable,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Patungan & Piutang')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          BentoCard(
            title: 'Total Piutang Belum Dibayar Teman',
            child: PrivacyAmountText(
              totalReceivable,
              fit: true,
              color: totalReceivable > 0
                  ? AppTokens.semanticAmber
                  : AppTokens.brandEmerald,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),
          BentoCard(
            title: 'Buat Patungan Baru (Bagi Rata)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _titleCtrl,
                  decoration: InputDecoration(
                    hintText: context.str('Acara (mis. Makan Malam Tim)'),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _totalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: context.str('Total Tagihan'),
                    prefixText: 'Rp ',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _friendsCtrl,
                  decoration: InputDecoration(
                    hintText: context.str(
                      'Nama teman, pisahkan koma (mis. Budi, Sari)',
                    ),
                    isDense: true,
                  ),
                ),
                if (accounts.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _accountId,
                    decoration: InputDecoration(
                      labelText: context.str(
                        'Rekening Talangan & Terima Bayaran',
                      ),
                      isDense: true,
                    ),
                    items: [
                      for (final a in accounts)
                        DropdownMenuItem(value: a.id, child: Text(a.name)),
                    ],
                    onChanged: (v) => setState(() => _accountId = v),
                  ),
                ],
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text(
                    'Catat pengeluaran talangan sekarang',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _recordExpense,
                  onChanged: (v) => setState(() => _recordExpense = v),
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: accounts.isEmpty ? null : _create,
                    icon: const Icon(Icons.group_add_rounded, size: 18),
                    label: const Text('Bagi Tagihan'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),
          if (bills.isEmpty)
            BentoCard(
              child: Text(
                'Belum ada catatan patungan. Saat kamu menalangi tagihan bersama, catat di sini agar piutang teman terpantau.',
                style: TextStyle(color: t.textMuted, fontSize: 13),
              ),
            )
          else
            for (final b in bills) ...[
              BentoCard(
                title: b.title,
                trailing: IconButton(
                  icon: const Icon(AkarIcons.delete, size: 18),
                  onPressed: () =>
                      ref.read(splitBillProvider.notifier).deleteBill(b.id),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Total: ',
                          style: TextStyle(color: t.textMuted, fontSize: 12),
                        ),
                        PrivacyAmountText(
                          b.totalAmount,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Bagianku: ',
                          style: TextStyle(color: t.textMuted, fontSize: 12),
                        ),
                        PrivacyAmountText(
                          b.myShare,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 14),
                    for (var i = 0; i < b.participants.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Icon(
                              b.participants[i].isPaid
                                  ? AkarIcons.check
                                  : Icons.schedule_rounded,
                              size: 16,
                              color: b.participants[i].isPaid
                                  ? AppTokens.brandEmerald
                                  : AppTokens.semanticAmber,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                b.participants[i].name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            PrivacyAmountText(
                              b.participants[i].amount,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (!b.participants[i].isPaid)
                              FilledButton.tonal(
                                style: FilledButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  ref
                                      .read(splitBillProvider.notifier)
                                      .markParticipantPaid(
                                        billId: b.id,
                                        participantIndex: i,
                                      );
                                },
                                child: const Text('Lunas'),
                              )
                            else
                              const Text(
                                'Lunas',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTokens.brandEmerald,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.bentoGap),
            ],
        ],
      ),
    );
  }
}
