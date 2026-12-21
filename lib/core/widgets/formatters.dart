import 'package:material_ui/material_ui.dart';

class AkarFormat {
  static String rupiah(
    int amount, {
    bool masked = false,
    bool showSign = false,
  }) {
    if (masked) return 'Rp ••••••';
    final isNeg = amount < 0;
    final absVal = amount.abs();
    final str = absVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    final prefix = isNeg ? '-Rp ' : (showSign && amount > 0 ? '+Rp ' : 'Rp ');
    return '$prefix${buffer.toString()}';
  }

  static String compactRupiah(
    int amount, {
    bool masked = false,
    bool showSign = false,
    bool isEnglish = false,
  }) {
    if (masked) return 'Rp ••••';
    final isNeg = amount < 0;
    final absVal = amount.abs();
    final sign = isNeg ? '-' : (showSign && amount > 0 ? '+' : '');
    if (absVal >= 1000000000) {
      final num = (absVal / 1000000000).toStringAsFixed(2);
      return isEnglish
          ? '${sign}Rp ${num}B'
          : '${sign}Rp ${num.replaceAll('.', ',')} M';
    }
    if (absVal >= 1000000) {
      final num = (absVal / 1000000).toStringAsFixed(1);
      return isEnglish
          ? '${sign}Rp ${num}M'
          : '${sign}Rp ${num.replaceAll('.', ',')} jt';
    }
    if (absVal >= 1000) {
      final num = (absVal / 1000).toStringAsFixed(0);
      return isEnglish ? '${sign}Rp ${num}K' : '${sign}Rp $num rb';
    }
    return rupiah(amount, showSign: showSign);
  }

  static String usd(int idrAmount, {double rate = 16200, bool masked = false}) {
    if (masked) return '\$ ••••';
    final val = idrAmount / rate;
    return '\$${val.toStringAsFixed(2)}';
  }

  static const TextStyle tabularStyle = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
