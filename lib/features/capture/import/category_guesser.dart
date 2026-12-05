/// Tebak kategori dari deskripsi mutasi (keyword sederhana, on-device).
abstract final class CategoryGuesser {
  static const Map<String, List<String>> _rules = {
    'food': [
      'gofood',
      'grabfood',
      'shopeefood',
      'resto',
      'kopi',
      'coffee',
      'cafe',
      'bakery',
      'mcd',
      'kfc',
      'warung',
      'makan',
    ],
    'transport': [
      'gojek',
      'goride',
      'grab',
      'maxim',
      'krl',
      'mrt',
      'transjakarta',
      'pertamina',
      'shell',
      'bbm',
      'tol',
      'parkir',
    ],
    'shopping': [
      'tokopedia',
      'shopee',
      'lazada',
      'blibli',
      'tiktok shop',
      'indomaret',
      'alfamart',
      'superindo',
    ],
    'bills': [
      'pln',
      'pdam',
      'telkom',
      'indihome',
      'biznet',
      'pulsa',
      'paket data',
      'bpjs',
      'listrik',
    ],
    'subscription': [
      'netflix',
      'spotify',
      'youtube',
      'disney',
      'icloud',
      'google one',
      'chatgpt',
      'apple.com',
    ],
    'salary': ['gaji', 'payroll', 'salary'],
  };

  static String guess(String description, {required bool isCredit}) {
    final d = description.toLowerCase();
    if (isCredit) {
      for (final k in _rules['salary']!) {
        if (d.contains(k)) return 'salary';
      }
      return 'other_income';
    }
    for (final e in _rules.entries) {
      if (e.key == 'salary') continue;
      for (final k in e.value) {
        if (d.contains(k)) return e.key;
      }
    }
    return 'other';
  }
}
