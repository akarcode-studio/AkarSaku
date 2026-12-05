import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../data/default_categories.dart';
import '../models/transaction.dart';
import 'privacy_amount_text.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.tx, this.accountName});
  final TransactionRecord tx;
  final String? accountName;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cat = categoryById(tx.categoryId);
    final color = switch (tx.type) {
      TxType.income => AppTokens.brandEmerald,
      TxType.expense => t.textPrimary,
      TxType.transfer => t.textMuted,
    };
    final hh = tx.date.hour.toString().padLeft(2, '0');
    final mm = tx.date.minute.toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTokens.brandEmerald.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              categoryIcon(cat.id),
              size: 20,
              color: AppTokens.brandEmerald,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        tx.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (tx.isVerifiedByPdf) ...[
                      const SizedBox(width: 4),
                      const Tooltip(
                        message: 'Terverifikasi PDF',
                        child: Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: AppTokens.brandEmerald,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  [cat.name, ?accountName, '$hh:$mm'].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: t.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PrivacyAmountText(
            tx.type == TxType.expense ? -tx.amount : tx.amount,
            signed: tx.type == TxType.income,
            color: color,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
