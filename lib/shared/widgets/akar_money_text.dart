import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../providers/privacy_mode_provider.dart';

/// Widget nominal uang dengan desimal kecil (`,00` pada 0.65× ukuran).
///
/// Untuk IDR (tidak ada minor unit), tampilkan ",00" sebagai suffix kecil
/// sehingga kolom nominal terlihat rapi & konsisten.
/// Privacy mode → `Rp ••••••` tanpa desimal.
class AkarMoneyText extends ConsumerWidget {
  const AkarMoneyText(
    this.amount, {
    super.key,
    this.currency = 'IDR',
    this.style,
    this.signed = false,
    this.compact = false,
    this.fit = false,
    this.animated = false,
    this.color,
    this.textAlign,
  });

  final int amount;
  final String currency;
  final TextStyle? style;
  final bool signed;
  final bool compact;
  final bool fit;
  final bool animated;
  final Color? color;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacy = ref.watch(privacyModeProvider);
    final base = style ?? DefaultTextStyle.of(context).style;
    final moneyStyle = AppTheme.money(
      color == null ? base : base.copyWith(color: color),
    );

    Widget buildText(int value) {
      if (privacy) {
        return Text(
          CurrencyFormatter.masked,
          style: moneyStyle,
          maxLines: 1,
          overflow: fit ? TextOverflow.visible : TextOverflow.ellipsis,
          textAlign: textAlign,
        );
      }

      final showDecimal =
          currency == 'IDR' &&
          !compact &&
          CurrencyFormatter.minorDigits(currency) == 0;
      final main = compact
          ? CurrencyFormatter.compact(value)
          : CurrencyFormatter.format(value, currency: currency, signed: signed);

      if (!showDecimal) {
        return Text(
          main,
          style: moneyStyle,
          maxLines: 1,
          overflow: fit ? TextOverflow.visible : TextOverflow.ellipsis,
          textAlign: textAlign,
        );
      }

      final decimalStyle = moneyStyle.copyWith(
        fontSize: (moneyStyle.fontSize ?? 14) * 0.65,
      );

      final rich = Text.rich(
        TextSpan(
          text: main,
          style: moneyStyle,
          children: [TextSpan(text: ',00', style: decimalStyle)],
        ),
        maxLines: 1,
        overflow: fit ? TextOverflow.visible : TextOverflow.ellipsis,
        textAlign: textAlign,
      );

      if (!fit) return rich;
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: switch (textAlign) {
          TextAlign.right || TextAlign.end => Alignment.centerRight,
          TextAlign.center => Alignment.center,
          _ => Alignment.centerLeft,
        },
        child: rich,
      );
    }

    if (!animated || privacy) return buildText(amount);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: amount.toDouble()),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (_, val, _) => buildText(val.round()),
    );
  }
}
