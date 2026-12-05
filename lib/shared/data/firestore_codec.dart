import 'package:cloud_firestore/cloud_firestore.dart';

/// Konversi map model ⇄ dokumen Firestore.
/// - `DateTime` ⇄ `Timestamp`
/// - nilai `null` dibuang saat menulis (field opsional tidak dikirim)
abstract final class FirestoreCodec {
  static Map<String, Object?> encode(Map<String, Object?> m) => {
    for (final e in m.entries)
      if (e.value != null) e.key: _enc(e.value),
  };

  static Object? _enc(Object? v) => switch (v) {
    DateTime d => Timestamp.fromDate(d),
    Map<String, Object?> m => encode(m),
    Map m => encode(m.cast<String, Object?>()),
    List l => l.map(_enc).toList(),
    _ => v,
  };

  static Map<String, Object?> decode(Map<String, Object?> m) => {
    for (final e in m.entries) e.key: _dec(e.value),
  };

  static Object? _dec(Object? v) => switch (v) {
    Timestamp t => t.toDate(),
    Map m => decode(m.cast<String, Object?>()),
    List l => l.map(_dec).toList(),
    _ => v,
  };
}
