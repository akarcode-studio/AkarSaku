import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/currency_formatter.dart';
import '../domain/exchange_rate_service.dart';
import '../../../shared/i18n/app_text.dart';
import '../../../core/theme/akar_icons.dart';

/// Modal Bottom Sheet untuk melihat, menyegarkan (Frankfurter API),
/// dan mengatur kurs manual per mata uang.
class ExchangeRateSheet extends ConsumerWidget {
  const ExchangeRateSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const ExchangeRateSheet(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fx = ref.watch(exchangeRateProvider);
    final t = context.tokens;
    final updated = fx.lastUpdatedAt;
    final updatedLabel = updated == null
        ? 'Memakai kurs bawaan (offline)'
        : 'Diperbarui ${updated.day}/${updated.month}/${updated.year} '
              '${updated.hour.toString().padLeft(2, '0')}:${updated.minute.toString().padLeft(2, '0')}';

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
                const Expanded(
                  child: Text(
                    'Kurs Mata Uang',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton.icon(
                  onPressed: fx.isRefreshing
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          ref
                              .read(exchangeRateProvider.notifier)
                              .refreshIfNeeded(force: true);
                        },
                  icon: fx.isRefreshing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(AkarIcons.refresh, size: 18),
                  label: const Text('Segarkan'),
                ),
              ],
            ),
            Text(
              'Sumber: Frankfurter API (cache 24 jam) · $updatedLabel',
              style: TextStyle(color: t.textMuted, fontSize: 12),
            ),
            if (fx.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                fx.errorMessage!,
                style: const TextStyle(
                  color: AppTokens.semanticAmber,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 12),
            for (final code in ExchangeRateState.supportedCurrencies)
              _RateRow(
                currency: code,
                rate: fx.rateToIdr(code),
                isManual: fx.isManual(code),
                onEdit: () =>
                    _editManualRate(context, ref, code, fx.rateToIdr(code)),
                onReset: fx.isManual(code)
                    ? () => ref
                          .read(exchangeRateProvider.notifier)
                          .clearManualRate(code)
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _editManualRate(
    BuildContext context,
    WidgetRef ref,
    String currency,
    int currentRate,
  ) async {
    final controller = TextEditingController(text: '$currentRate');
    final saved = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kurs Manual 1 $currency'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.str('Nominal dalam Rupiah (Rp)'),
            prefixText: 'Rp ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(
                controller.text.replaceAll(RegExp(r'\D'), ''),
              );
              Navigator.of(ctx).pop(v);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved != null && saved > 0) {
      HapticFeedback.lightImpact();
      await ref
          .read(exchangeRateProvider.notifier)
          .setManualRate(currency, saved);
    }
  }
}

class _RateRow extends StatelessWidget {
  const _RateRow({
    required this.currency,
    required this.rate,
    required this.isManual,
    required this.onEdit,
    required this.onReset,
  });

  final String currency;
  final int rate;
  final bool isManual;
  final VoidCallback onEdit;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Row(
        children: [
          Text(
            '1 $currency',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (isManual) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppTokens.semanticAmber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
              ),
              child: const Text(
                'Manual',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppTokens.semanticAmber,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        CurrencyFormatter.format(rate),
        style: TextStyle(
          color: t.textMuted,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onReset != null)
            IconButton(
              tooltip: context.str('Kembali ke otomatis'),
              icon: const Icon(Icons.restore_rounded, size: 18),
              onPressed: onReset,
            ),
          IconButton(
            tooltip: context.str('Ubah kurs manual'),
            icon: const Icon(AkarIcons.edit, size: 18),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}
