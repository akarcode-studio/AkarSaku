import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../data/default_categories.dart';
import '../models/transaction.dart';
import 'privacy_amount_text.dart';
import '../i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.tx,
    this.accountName,
    this.onTap,
  });

  final TransactionRecord tx;
  final String? accountName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cat = categoryById(tx.categoryId);
    final color = switch (tx.type) {
      TxType.income => AppTokens.brandEmerald,
      TxType.expense || TxType.savingTransfer => t.textPrimary,
      TxType.transfer => t.textMuted,
    };
    final hh = tx.date.hour.toString().padLeft(2, '0');
    final mm = tx.date.minute.toString().padLeft(2, '0');

    final row = Padding(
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
                Text(
                  tx.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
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
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 104),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                PrivacyAmountText(
                  (tx.type == TxType.expense ||
                          tx.type == TxType.savingTransfer)
                      ? -tx.amount
                      : tx.amount,
                  signed: tx.type == TxType.income,
                  color: color,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (tx.isVerifiedByPdf) ...[
                  const SizedBox(height: 2),
                  const Tooltip(
                    message: 'Terverifikasi PDF',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AkarIcons.verified,
                          size: 12,
                          color: AppTokens.brandEmerald,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'PDF',
                          style: TextStyle(
                            fontSize: 10,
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
          ),
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
      child: row,
    );
  }
}
