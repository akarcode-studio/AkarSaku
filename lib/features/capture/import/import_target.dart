import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/account.dart';
import 'statement_models.dart';

/// Kode bank yang disimpan di `Account.bankCode` (mis. `BCA`, `JAGO`).
String bankCodeOf(BankCode b) => b.name.toUpperCase();

/// Rekening tujuan impor: rekening yang sudah ada, atau rekening baru yang
/// dibuat dari e-statement saat user menyimpan di Staging Review.
class ImportTarget {
  const ImportTarget.existing(Account this.account) : newAccount = null;
  const ImportTarget.create(Account this.newAccount) : account = null;

  final Account? account;
  final Account? newAccount;

  Account get resolved => account ?? newAccount!;
  bool get isNew => newAccount != null;
}

abstract final class ImportTargetResolver {
  static String? _last4(String? masked) {
    if (masked == null) return null;
    final d = masked.replaceAll(RegExp(r'\D'), '');
    return d.length >= 4 ? d.substring(d.length - 4) : null;
  }

  /// Cari rekening yang cocok dengan bank dan nomor rekening (4 digit terakhir).
  /// - Cocokkan `bankCode` ATAU nama bank (agar rekening manual tanpa `bankCode` tetap cocok).
  /// - Cek `accountNumber` dulu, lalu `maskedNumber`.
  /// - Bila rekening bank tsb belum punya nomor rekening sama sekali dan hanya 1, pakai itu.
  /// - Bila semua rekening bank tsb punya nomor rekening BERBEDA → return null (buat baru otomatis).
  static AccountType _accountType(BankCode b) =>
      b.isCreditCard ? AccountType.creditCard : AccountType.bank;

  static Account? match(List<Account> accounts, ParsedStatement s) {
    final code = bankCodeOf(s.bank);
    bool isBank(Account a) =>
        (a.bankCode?.toUpperCase() ?? Account.inferBankCode(a.name)) == code;
    var sameBank = [
      for (final a in accounts)
        if (a.type == _accountType(s.bank) && isBank(a)) a,
    ];
    // Kartu kredit yang dulu tercatat sebagai "Bank" tetap dipakai;
    // tipenya diperbaiki oleh [withStatementInfo] saat impor disimpan.
    if (sameBank.isEmpty && s.bank.isCreditCard) {
      sameBank = [
        for (final a in accounts)
          if (a.type == AccountType.bank && isBank(a)) a,
      ];
    }
    if (sameBank.isEmpty) return null;
    final last4 = _last4(s.accountNumberMasked);
    if (last4 != null) {
      // 1. Cek kecocokan nomor rekening (`accountNumber`) terlebih dulu.
      for (final a in sameBank) {
        if (_last4(a.accountNumber) == last4) return a;
      }
      // 2. Fallback: cek 4 digit terakhir kartu (`maskedNumber`).
      for (final a in sameBank) {
        if (_last4(a.maskedNumber) == last4) return a;
      }
      // 3. Jika ada rekening bank yang sama tapi belum diisi nomor rekeningnya
      //    dan cuma satu → pakai rekening tersebut daripada membuat duplikat.
      final unnumbered = sameBank.where(
        (a) =>
            _last4(a.accountNumber) == null && _last4(a.maskedNumber) == null,
      );
      return unnumbered.length == 1 ? unnumbered.single : null;
    }
    return sameBank.length == 1 ? sameBank.single : null;
  }

  /// Rekening baru dari e-statement: saldo awal = saldo awal periode,
  /// sehingga setelah mutasi disimpan saldo = saldo akhir e-statement.
  static Account newAccountFor(ParsedStatement s, {required String id}) {
    final last4 = _last4(s.accountNumberMasked);
    final c = s.openingBalanceCents;
    final rupiah = c >= 0 ? (c + 50) ~/ 100 : -((-c + 50) ~/ 100);
    return withStatementInfo(
      Account(
        id: id,
        name: s.bank.label,
        type: _accountType(s.bank),
        balance: rupiah,
        bankCode: bankCodeOf(s.bank),
        accountNumber: last4,
        maskedNumber: last4 == null ? null : '•••• $last4',
      ),
      s,
    );
  }

  /// Tagihan kartu kredit: jadikan rekening bertipe Kartu Kredit dan simpan
  /// limit, tanggal cetak & jatuh tempo dari tagihan. Rekening bank tidak
  /// berubah.
  static Account withStatementInfo(Account a, ParsedStatement s) {
    if (!s.bank.isCreditCard) return a;
    final limit = s.creditLimitCents;
    final base =
        a.ccMeta ??
        const CreditCardMeta(billingDate: 20, dueDate: 5); // = Tambah Akun
    return a.copyWith(
      type: AccountType.creditCard,
      ccMeta: base.copyWith(
        creditLimit: limit == null ? null : (limit + 50) ~/ 100,
        billingDate: s.periodEnd?.day,
        dueDate: s.dueDate?.day,
      ),
    );
  }

  static ImportTarget resolve(
    List<Account> accounts,
    ParsedStatement s, {
    String? selectedAccountId,
    required String Function() idGen,
  }) {
    if (selectedAccountId != null) {
      for (final a in accounts) {
        if (a.id == selectedAccountId) return ImportTarget.existing(a);
      }
    }
    final m = match(accounts, s);
    return m != null
        ? ImportTarget.existing(m)
        : ImportTarget.create(newAccountFor(s, id: idGen()));
  }
}

/// File e-statement yang dipilih user.
class PickedStatementFile {
  const PickedStatementFile(this.bytes, this.extension);
  final Uint8List bytes;
  final String extension;
}

/// Pemilih file (bisa di-override di test).
final statementFilePickerProvider =
    Provider<Future<PickedStatementFile?> Function()>(
      (_) => () async {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['pdf', 'csv'],
        );
        if (files.isEmpty) return null;
        final f = files.first;
        return PickedStatementFile(await f.readAsBytes(), f.extension ?? 'pdf');
      },
    );
