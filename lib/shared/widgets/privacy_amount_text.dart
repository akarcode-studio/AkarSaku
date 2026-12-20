import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../providers/privacy_mode_provider.dart';
import '../i18n/app_text.dart';
import 'akar_money_text.dart';

/// SATU-SATUNYA komponen penampil nominal uang (SPEC.md §4).
///
/// - Selalu `tabularFigures` + letterSpacing -0.02em.
/// - Mematuhi [privacyModeProvider] → `Rp ••••••`.
/// - [fit] = true membungkus dengan `FittedBox(scaleDown)` agar nominal
///   miliaran tidak overflow di layar 360px.
class PrivacyAmountText extends ConsumerWidget {
  const PrivacyAmountText(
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

  /// Teks yang akan ditampilkan (dipisah agar mudah di-test).
  static String render(
    int amount, {
    required bool privacy,
    String currency = 'IDR',
    bool signed = false,
    bool compact = false,
  }) {
    if (privacy) return CurrencyFormatter.masked;
    if (compact && currency == 'IDR') return CurrencyFormatter.compact(amount);
    return CurrencyFormatter.format(amount, currency: currency, signed: signed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacy = ref.watch(privacyModeProvider);
    final base = style ?? DefaultTextStyle.of(context).style;
    final moneyStyle = AppTheme.money(
      color == null ? base : base.copyWith(color: color),
    );

    Widget buildText(int value) {
      final text = Text(
        render(
          value,
          privacy: privacy,
          currency: currency,
          signed: signed,
          compact: compact,
        ),
        style: moneyStyle,
        maxLines: 1,
        softWrap: false,
        textAlign: textAlign,
        overflow: fit ? TextOverflow.visible : TextOverflow.ellipsis,
      );
      if (!fit) return text;
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: switch (textAlign) {
          TextAlign.right || TextAlign.end => Alignment.centerRight,
          TextAlign.center => Alignment.center,
          _ => Alignment.centerLeft,
        },
        child: text,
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
