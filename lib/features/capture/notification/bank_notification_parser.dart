import '../../../shared/models/transaction.dart';

class ParsedBankNotification {
  const ParsedBankNotification({
    required this.id,
    required this.bankCode,
    required this.type,
    required this.amount,
    required this.text,
    required this.at,
  });

  factory ParsedBankNotification.fromJson(Map<String, Object?> m) =>
      ParsedBankNotification(
        id: m['id']! as String,
        bankCode: m['bankCode']! as String,
        type: TxType.fromWire(m['type']! as String),
        amount: m['amount']! as int,
        text: m['text']! as String,
        at: DateTime.fromMillisecondsSinceEpoch(m['at']! as int),
      );

  final String id;
  final String bankCode;
  final TxType type;
  final int amount;
  final String text;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'id': id,
    'bankCode': bankCode,
    'type': type.wire,
    'amount': amount,
    'text': text,
    'at': at.millisecondsSinceEpoch,
  };

  /// Judul transaksi: tujuan/merchant bila terbaca, selain itu nama bank.
  String get title {
    final m = RegExp(
      r'\b(?:ke|di|dari)\s+(.+?)(?=[.,;]|\s+Rp|\s+pada|\s+tgl|$)',
      caseSensitive: false,
    ).firstMatch(text);
    final who = m?.group(1)?.trim() ?? '';
    if (who.isNotEmpty && who.length <= 60) return who;
    return bankCode.isEmpty ? 'Notifikasi bank' : 'Notifikasi $bankCode';
  }
}

/// Parser notifikasi push m-banking (Android). Hanya notifikasi bertipe
/// debit/kredit dengan nominal Rupiah yang diterima; OTP, promo, dan info
/// saldo diabaikan.
abstract final class BankNotificationParser {
  /// Package app m-banking → `Account.bankCode`.
  static const packages = {
    'com.bca': 'BCA',
    'id.co.bri.brimo': 'BRI',
    'com.jago.digitalBanking': 'JAGO',
  };

  static final _amount = RegExp(
    r'Rp\.?\s?(\d{1,3}(?:\.\d{3})+|\d+)(?:,\d{1,2})?',
  );
  static final _skip = RegExp(r'\b(otp|kode|promo|diskon|cashback)\b');
  static final _income = RegExp(
    r'\b(masuk|diterima|menerima|kredit)\b|transfer dari|dana dari',
  );
  static final _expense = RegExp(
    r'\b(keluar|debit|dibayar|bayar|pembayaran|pembelian|belanja|transfer|tarik tunai)\b',
  );

  static ParsedBankNotification? parse({
    required String package,
    required String text,
    required DateTime at,
  }) {
    final bank = packages[package];
    return bank == null ? null : parseText(bank: bank, text: text, at: at);
  }

  /// Tebak bank dari teks yang ditempel user; kosong bila tidak terbaca.
  static String detectBank(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('jago')) return 'JAGO';
    if (lower.contains('brimo') || RegExp(r'\bbri\b').hasMatch(lower)) {
      return 'BRI';
    }
    if (RegExp(r'\bbca\b').hasMatch(lower)) return 'BCA';
    return '';
  }

  static ParsedBankNotification? parseText({
    required String bank,
    required String text,
    required DateTime at,
  }) {
    final lower = text.toLowerCase();
    if (_skip.hasMatch(lower)) return null;
    final raw = _amount.firstMatch(text)?.group(1);
    final amount = raw == null ? null : int.tryParse(raw.replaceAll('.', ''));
    if (amount == null || amount <= 0) return null;
    final TxType type;
    if (_income.hasMatch(lower)) {
      type = TxType.income;
    } else if (_expense.hasMatch(lower)) {
      type = TxType.expense;
    } else {
      return null;
    }
    return ParsedBankNotification(
      id: '$bank|$amount|${at.millisecondsSinceEpoch ~/ 60000}|${text.hashCode}',
      bankCode: bank,
      type: type,
      amount: amount,
      text: text,
      at: at,
    );
  }
}
