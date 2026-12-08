import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../../../shared/data/finance_state.dart';
import '../../../shared/models/account.dart';
import '../../../shared/models/budget.dart';
import '../../../shared/models/commitment.dart';
import '../../../shared/models/goal.dart';
import '../../../shared/models/transaction.dart';
import '../../../shared/models/user_profile.dart';

/// Backup & Restore lokal terenkripsi `AES-256-GCM` dengan derivasi kunci
/// `PBKDF2-HMAC-SHA256` dari passphrase user (SPEC.md §4, TASK 5.3).
abstract final class EncryptedBackupService {
  static const _version = 1;
  static const _defaultIterations = 100000;

  static final _cipher = AesGcm.with256bits();

  static List<int> _randomBytes(int length) {
    final rng = Random.secure();
    return List<int>.generate(length, (_) => rng.nextInt(256));
  }

  static Future<SecretKey> _deriveKey({
    required String passphrase,
    required List<int> salt,
    required int iterations,
  }) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    return pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: salt,
    );
  }

  /// Enkripsi seluruh [FinanceState] menjadi string JSON envelope AES-256-GCM.
  static Future<String> encrypt({
    required FinanceState state,
    required String passphrase,
    int iterations = _defaultIterations,
  }) async {
    if (passphrase.trim().length < 6) {
      throw const FormatException('Passphrase minimal 6 karakter.');
    }
    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final key = await _deriveKey(
      passphrase: passphrase,
      salt: salt,
      iterations: iterations,
    );
    final plainJson = jsonEncode(_serializeState(state));
    final secretBox = await _cipher.encrypt(
      utf8.encode(plainJson),
      secretKey: key,
      nonce: nonce,
    );
    return jsonEncode({
      'version': _version,
      'kdf': 'PBKDF2-HMAC-SHA256',
      'cipher': 'AES-256-GCM',
      'iterations': iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(secretBox.nonce),
      'ciphertext': base64Encode(secretBox.cipherText),
      'mac': base64Encode(secretBox.mac.bytes),
    });
  }

  /// Dekripsi envelope AES-256-GCM kembali menjadi [FinanceState].
  /// Akan melempar [SecretBoxAuthenticationError] jika passphrase salah atau file rusak.
  static Future<FinanceState> decrypt({
    required String encodedEnvelope,
    required String passphrase,
  }) async {
    final decoded = jsonDecode(encodedEnvelope);
    if (decoded is! Map<String, dynamic> ||
        decoded['cipher'] != 'AES-256-GCM') {
      throw const FormatException('Format file backup tidak dikenali.');
    }
    final iterations = (decoded['iterations'] as num).round();
    final salt = base64Decode(decoded['salt'] as String);
    final nonce = base64Decode(decoded['nonce'] as String);
    final cipherText = base64Decode(decoded['ciphertext'] as String);
    final macBytes = base64Decode(decoded['mac'] as String);

    final key = await _deriveKey(
      passphrase: passphrase,
      salt: salt,
      iterations: iterations,
    );
    final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
    final clearBytes = await _cipher.decrypt(box, secretKey: key);
    final payload = jsonDecode(utf8.decode(clearBytes)) as Map<String, dynamic>;
    return _deserializeState(payload);
  }

  static Map<String, Object?> _serializeState(FinanceState s) => {
    'profile': _encodeDates(s.profile.toMap()),
    'accounts': [
      for (final a in s.accounts) {'id': a.id, ..._encodeDates(a.toMap())},
    ],
    'transactions': [
      for (final t in s.transactions) {'id': t.id, ..._encodeDates(t.toMap())},
    ],
    'commitments': [
      for (final c in s.commitments) {'id': c.id, ..._encodeDates(c.toMap())},
    ],
    'budgets': [
      for (final b in s.budgets) {'id': b.id, ..._encodeDates(b.toMap())},
    ],
    'goals': [
      for (final g in s.goals) {'id': g.id, ..._encodeDates(g.toMap())},
    ],
  };

  static FinanceState _deserializeState(Map<String, dynamic> m) {
    List<Map<String, Object?>> listOf(String key) => [
      for (final item in (m[key] as List?) ?? const [])
        _decodeDates(Map<String, Object?>.from(item as Map)),
    ];

    return FinanceState(
      profile: UserProfile.fromMap(
        _decodeDates(Map<String, Object?>.from(m['profile'] as Map)),
      ),
      accounts: [
        for (final row in listOf('accounts'))
          Account.fromMap(row['id'] as String, row),
      ],
      transactions: [
        for (final row in listOf('transactions'))
          TransactionRecord.fromMap(row['id'] as String, row),
      ],
      commitments: [
        for (final row in listOf('commitments'))
          Commitment.fromMap(row['id'] as String, row),
      ],
      budgets: [
        for (final row in listOf('budgets'))
          Budget.fromMap(row['id'] as String, row),
      ],
      goals: [
        for (final row in listOf('goals'))
          Goal.fromMap(row['id'] as String, row),
      ],
    );
  }

  static Map<String, Object?> _encodeDates(Map<String, Object?> m) => {
    for (final e in m.entries)
      e.key: e.value is DateTime
          ? {'__dt': (e.value as DateTime).toIso8601String()}
          : e.value is Map<String, Object?>
          ? _encodeDates(e.value as Map<String, Object?>)
          : e.value,
  };

  static Map<String, Object?> _decodeDates(Map<String, Object?> m) => {
    for (final e in m.entries)
      e.key: e.value is Map && (e.value as Map).containsKey('__dt')
          ? DateTime.parse((e.value as Map)['__dt'] as String)
          : e.value is Map
          ? _decodeDates(Map<String, Object?>.from(e.value as Map))
          : e.value,
  };
}
