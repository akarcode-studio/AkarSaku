import 'package:akarsaku/features/capture/notification/bank_notification_parser.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

// Teks contoh fiktif (belum dari notifikasi bank asli).
ParsedBankNotification? _p(String text, [String pkg = 'com.bca']) =>
    BankNotificationParser.parse(
      package: pkg,
      text: text,
      at: DateTime(2026, 12, 10, 9),
    );

void main() {
  test('pengeluaran: nominal titik ribuan + tujuan', () {
    final r = _p('Pembayaran Rp 1.250.000,00 berhasil ke Tokopedia.')!;
    expect(r.type, TxType.expense);
    expect(r.amount, 1250000);
    expect(r.bankCode, 'BCA');
    expect(r.title, 'Tokopedia');
  });

  test('pemasukan menang atas kata transfer', () {
    final r = _p('Transfer dari BUDI Rp50.000 masuk', 'id.co.bri.brimo')!;
    expect(r.type, TxType.income);
    expect(r.amount, 50000);
    expect(r.bankCode, 'BRI');
  });

  test('OTP, promo, info saldo, dan app lain diabaikan', () {
    expect(_p('Kode OTP 123456 untuk transaksi Rp 10.000'), isNull);
    expect(_p('Promo cashback Rp 20.000 untukmu'), isNull);
    expect(_p('Saldo Anda Rp 1.000.000'), isNull);
    expect(_p('Pembayaran Rp 10.000', 'com.whatsapp'), isNull);
    expect(_p('Pembayaran berhasil'), isNull);
  });

  test('json round-trip', () {
    final r = _p('Pembayaran Rp 5.000 di Warung')!;
    final back = ParsedBankNotification.fromJson(r.toJson());
    expect(back.id, r.id);
    expect(back.type, r.type);
    expect(back.at, r.at);
  });

  test('teks tempel: bank terdeteksi dari kata kunci', () {
    expect(BankNotificationParser.detectBank('BRImo: Pembayaran'), 'BRI');
    expect(BankNotificationParser.detectBank('m-BCA transfer'), 'BCA');
    expect(BankNotificationParser.detectBank('Bank Jago debit'), 'JAGO');
    expect(BankNotificationParser.detectBank('Pembayaran Rp 1.000'), '');
    final r = BankNotificationParser.parseText(
      bank: '',
      text: 'Pembayaran Rp 9.000 ke Kopi Tuku',
      at: DateTime(2026, 12, 10),
    )!;
    expect(r.title, 'Kopi Tuku');
    expect(r.amount, 9000);
  });
}
