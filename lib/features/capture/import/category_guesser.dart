import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Klasifikasi kategori pintar on-device untuk e-statement bank Indonesia
/// (mencakup 28 kategori AkarSaku + aturan yang dipelajari dari koreksi user).
abstract final class CategoryGuesser {
  static const _prefKey = 'custom_category_rules_v1';

  /// Sinyal perubahan lokal agar `appDataSyncProvider` segera mendorong ke Firestore.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// Peta aturan pribadi yang dipelajari dari koreksi kategori user:
  /// `{ normalizedSignature: categoryId }`.
  static final Map<String, String> _learnedRules = {};

  /// Muat aturan kategori yang pernah dikoreksi user dari [SharedPreferences].
  static void loadLearnedRules(SharedPreferences prefs) {
    final raw = prefs.getString(_prefKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        _learnedRules
          ..clear()
          ..addAll({
            for (final e in decoded.entries)
              e.key.toString(): e.value.toString(),
          });
      }
    } catch (_) {}
  }

  /// Pelajari koreksi kategori dari user agar impor PDF berikutnya makin akurat.
  static Future<void> learnRule({
    required SharedPreferences prefs,
    required String description,
    required String categoryId,
  }) async {
    final sig = normalizeSignature(description);
    if (sig.length < 3) return;
    _learnedRules[sig] = categoryId;
    await prefs.setString(_prefKey, jsonEncode(_learnedRules));
    revision.value++;
  }

  /// Hapus seluruh aturan kategori yang dipelajari (saat reset data dari 0).
  static Future<void> clearLearnedRules(SharedPreferences prefs) async {
    _learnedRules.clear();
    await prefs.remove(_prefKey);
    revision.value++;
  }

  /// Ekspor JSON aturan kategori yang dipelajari untuk sinkronisasi Firestore.
  static String exportJson() => jsonEncode(_learnedRules);

  /// Terapkan snapshot aturan kategori dari Firestore.
  static Future<void> applyRemote(SharedPreferences prefs, String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      _learnedRules
        ..clear()
        ..addAll({
          for (final e in decoded.entries) e.key.toString(): e.value.toString(),
        });
      await prefs.setString(_prefKey, raw);
    } on Object {
      // Abaikan payload rusak.
    }
  }

  /// Normalisasi deskripsi mutasi menjadi tanda tangan merchant/pola yang stabil
  /// (hilangkan angka tanggal/referensi, kode bank generik).
  static String normalizeSignature(String description) {
    var s = description.toLowerCase();
    // Hapus tanggal & nomor panjang referensi.
    s = s.replaceAll(RegExp(r'\b\d{2,}\b'), ' ');
    s = s.replaceAll(RegExp(r'[^a-z\s]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Ambil maksimal 4 kata paling bermakna.
    final words = s.split(' ').where((w) => w.length >= 2).take(4).toList();
    return words.join(' ');
  }

  static const Map<String, List<String>> _creditRules = {
    'salary': [
      'gaji',
      'payroll',
      'salary',
      'upah',
      'penghasilan',
      'pendapatan',
    ],
    'bonus': ['bonus', 'thr', 'insentif', 'komisi', 'tunjangan'],
    'investment_return': [
      'bunga',
      'interest',
      'dividen',
      'dividend',
      'bagi hasil',
      'kupon',
      'kupon sbn',
      'rdn',
      'jasa giro',
      'imbal hasil',
      'nisbah',
      'profit sharing',
    ],
    'cashback': [
      'cashback',
      'refund',
      'reversal',
      'koreksi',
      'pengembalian',
      'pembatalan',
      'rebate',
      'poin',
    ],
    'freelance': ['freelance', 'invoice', 'proyek', 'project', 'jasa', 'fee'],
    'business': [
      'settlement',
      'qris cr',
      'merchant',
      'penjualan',
      'omzet',
      'edc',
    ],
  };

  /// Urutan aturan penting: yang lebih spesifik (kopi, bensin, langganan, biaya bank)
  /// diperiksa sebelum kategori umum (makan, transport, belanja).
  static const List<(String categoryId, List<String> keywords)> _debitRules = [
    (
      'coffee',
      [
        'kopi',
        'coffee',
        'cafe',
        'starbucks',
        'kenangan',
        'fore ',
        'janji jiwa',
        'tomoro',
        'tuku',
        'point coffee',
        'chatime',
        'mixue',
        'boba',
        'bakery',
        'roti',
        'breadtalk',
        'j.co',
        'jco',
        'dunkin',
        'krispy kreme',
        'snack',
        'jajan',
      ],
    ),
    (
      'food',
      [
        'gofood',
        'grabfood',
        'shopeefood',
        'resto',
        'restaurant',
        'warung',
        'makan',
        'padang',
        'soto',
        'bakso',
        'bakmi',
        'mie ',
        'nasi',
        'sate',
        'bebek',
        'martabak',
        'dimsum',
        'seafood',
        'ayam',
        'mcd',
        'mcdonald',
        'kfc',
        'hokben',
        'sushi',
        'ramen',
        'solaria',
        'pizza',
        'burger',
        'steak',
        'kantin',
        'kuliner',
        'dapur',
        'bistro',
        'gacoan',
        'richeese',
        'wingstop',
        'pizza hut',
        'yoshinoya',
        'sederhana',
        'bakmie',
        'geprek',
        'warteg',
      ],
    ),
    (
      'groceries',
      [
        'indomaret',
        'alfamart',
        'alfamidi',
        'superindo',
        'hypermart',
        'lotte mart',
        'lottemart',
        'carrefour',
        'transmart',
        'ranch market',
        'farmers market',
        'hero ',
        'sayurbox',
        'astro',
        'segari',
        'sembako',
        'minimarket',
        'supermarket',
        'familymart',
        'lawson',
        'yomart',
        'alfaexpress',
        'circle k',
        'grand lucky',
        'foodhall',
        'aeon',
      ],
    ),
    (
      'fuel',
      [
        'pertamina',
        'shell',
        'bp akr',
        'vivo',
        'spbu',
        'bensin',
        'bbm',
        'parkir',
        'parking',
        'secure parking',
        'tol ',
        'toll',
        'e-toll',
        'flazz',
        'e-money',
        'brizzi',
        'tapcash',
        'jasa marga',
        'astra tol',
      ],
    ),
    (
      'internet',
      [
        'telkomsel',
        'by.u',
        'xl axiata',
        'indosat',
        'im3',
        'tri ',
        'smartfren',
        'pulsa',
        'paket data',
        'kuota',
        'indihome',
        'biznet',
        'first media',
        'myrepublic',
        'cbn',
        'iconnet',
        'wifi',
      ],
    ),
    (
      'savings',
      [
        'reksa dana',
        'reksadana',
        'bibit',
        'bareksa',
        'stockbit',
        'ajaib',
        'pluang',
        'deposito',
        'obligasi',
        'sukuk',
        'sbn',
      ],
    ),
    (
      'transfer',
      [
        'top up',
        'topup',
        'top-up',
        'isi saldo',
        'gopay',
        'ovo',
        'dana id',
        'shopeepay',
        'linkaja',
        'isaku',
        'flip',
        'tarik tunai',
        'tarikan atm',
        'penarikan tunai',
        'tarik atm',
        'cash withdrawal',
        'atm withdrawal',
        'pemindahbukuan',
        'antar rekening',
        'pindah dana',
        'movement between pockets',
      ],
    ),
    (
      'transport',
      [
        'gojek',
        'goride',
        'gocar',
        'grab',
        'grabcar',
        'grabbike',
        'bluebird',
        'maxim',
        'indrive',
        'krl',
        'commuter',
        'kai ',
        'mrt',
        'lrt',
        'transjakarta',
        'jaklingko',
        'whoosh',
        'ojek',
        'taxi',
      ],
    ),
    (
      'bills',
      [
        'biaya txn',
        'biaya adm',
        'adm bulanan',
        'biaya kartu',
        'iuran kartu',
        'pembayaran kartu kredit',
        'pembayaran kk',
        'cicilan',
        'angsuran',
        'kredivo',
        'akulaku',
        'spaylater',
        'paylater',
        'home credit',
        'adira',
        'pinjaman',
        'pajak bunga',
        'pph',
        'telkom',
        'pgn',
        'gas negara',
        'kartu kredit',
        'tagihan kartu',
        'biaya admin',
        'biaya transfer',
        'bi-fast biaya',
        'biaya materai',
        'admin bank',
        'pln',
        'listrik',
        'pdam',
        'bpjs',
        'pajak',
        'pbb',
        'samsat',
        'tagihan',
        'billing',
        'asuransi',
        'prudential',
        'allianz',
        'manulife',
        'axa',
      ],
    ),
    (
      'subscription',
      [
        'netflix',
        'spotify',
        'youtube',
        'disney',
        'vidio',
        'prime video',
        'icloud',
        'apple.com',
        'google one',
        'google play',
        'chatgpt',
        'openai',
        'claude',
        'anthropic',
        'github',
        'canva',
        'figma',
        'notion',
        'adobe',
        'microsoft 365',
      ],
    ),
    (
      'health',
      [
        'apotek',
        'apotik',
        'kimia farma',
        'k24',
        'century',
        'guardian',
        'watsons',
        'halodoc',
        'alodokter',
        'rumah sakit',
        'rs ',
        'rsud',
        'siloam',
        'mitra keluarga',
        'hermina',
        'klinik',
        'dokter',
        'prodia',
        'optik',
        'obat',
      ],
    ),
    (
      'personal_care',
      [
        'sociolla',
        'sephora',
        'salon',
        'barber',
        'barbershop',
        'spa ',
        'skincare',
        'erha',
        'zap ',
        'natasha',
        'laundry',
      ],
    ),
    (
      'entertainment',
      [
        'xxi',
        'cinema 21',
        'cgv',
        'cinepolis',
        'bioskop',
        'steam',
        'playstation',
        'nintendo',
        'valorant',
        'mobile legends',
        'karaoke',
        'konser',
        'loket.com',
        'tix id',
      ],
    ),
    (
      'hobby',
      [
        'gym',
        'fitness',
        'celebrity fitness',
        'fitness first',
        'ftl ',
        'padel',
        'badminton',
        'futsal',
        'golf',
        'decathlon',
        'olahraga',
        'sport',
      ],
    ),
    (
      'travel',
      [
        'traveloka',
        'tiket.com',
        'agoda',
        'airbnb',
        'booking.com',
        'hotel',
        'garuda',
        'citilink',
        'lion air',
        'airasia',
        'batik air',
        'pelita air',
        'super air jet',
      ],
    ),
    (
      'housing',
      ['kos ', 'kost', 'kontrakan', 'sewa rumah', 'ipl', 'apartemen', 'kpr'],
    ),
    (
      'education',
      [
        'sekolah',
        'kuliah',
        'kampus',
        'universitas',
        'spp',
        'kursus',
        'udemy',
        'coursera',
        'gramedia',
        'buku',
      ],
    ),
    (
      'gift',
      [
        'zakat',
        'infaq',
        'sedekah',
        'donasi',
        'kitabisa',
        'baznas',
        'dompet dhuafa',
        'gereja',
        'persembahan',
        'kado',
        'hadiah',
        'angpao',
        'buymeacoffee',
        'trakteer',
        'saweria',
        'patreon',
      ],
    ),
    (
      'pets',
      ['petshop', 'pet shop', 'vet', 'dokter hewan', 'kucing', 'anjing'],
    ),
    (
      'savings',
      [
        'bibit',
        'bareksa',
        'stockbit',
        'ajaib',
        'pluang',
        'reksadana',
        'rdn',
        'deposito',
        'tabungan',
        'emas',
        'pegadaian',
        'investasi',
      ],
    ),
    (
      'shopping',
      [
        'tokopedia',
        'shopee',
        'lazada',
        'blibli',
        'tiktok shop',
        'zalora',
        'uniqlo',
        'h&m',
        'zara',
        'miniso',
        'ace hardware',
        'azko',
        'ikea',
        'mr diy',
        'informa',
        'erafone',
        'ibox',
        'digimap',
      ],
    ),
    // Paling umum — hanya bila tak ada yang lebih spesifik.
    ('bills', ['biaya', 'administrasi', 'materai', 'meterai', 'fee', 'charge']),
  ];

  /// `keyword` → regex kata utuh. Kata kunci ≤4 huruf atau berakhiran spasi
  /// harus utuh di kedua sisi (mis. `emas` ≠ "kemasan", `rs ` ≠ "transfers");
  /// yang lebih panjang boleh jadi awalan (mis. `mcdonald` → "mcdonalds").
  static final Map<String, RegExp> _compiled = {};

  static RegExp _wordRe(String keyword) => _compiled.putIfAbsent(keyword, () {
    final k = keyword.trim();
    final whole = keyword.endsWith(' ') || k.length <= 4;
    final body = RegExp.escape(k).replaceAll(' ', r'\s+');
    return RegExp('(?<![a-z0-9])$body${whole ? '(?![a-z0-9])' : ''}');
  });

  static bool _has(String text, String keyword) =>
      _wordRe(keyword).hasMatch(text);

  static String guess(String description, {required bool isCredit}) {
    // 1. Prioritaskan aturan yang pernah dikoreksi/dipelajari dari user.
    final sig = normalizeSignature(description);
    if (sig.isNotEmpty) {
      final learned = _learnedRules[sig];
      if (learned != null) return learned;
    }

    final d = description.toLowerCase();
    if (isCredit) {
      for (final e in _creditRules.entries) {
        for (final k in e.value) {
          if (_has(d, k)) return e.key;
        }
      }
      return 'other_income';
    }

    for (final (catId, keywords) in _debitRules) {
      for (final k in keywords) {
        if (_has(d, k)) return catId;
      }
    }
    return 'other';
  }
}
