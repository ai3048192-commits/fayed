/// Client-side input validation. These checks give fast feedback only; the
/// same constraints are enforced server-side in `firestore.rules`.
abstract final class Validators {
  static const int passwordMinLength = 12;

  /// A small deny-list of very common passwords. Firebase Auth's password
  /// policy (configure it in the console) adds server-side enforcement.
  static const _common = {
    '123456789012', '111111111111', '000000000000', 'password1234', 'qwertyuiopas',
    'qwerty123456', '1q2w3e4r5t6y', 'passwordpassword', 'abcdefghijkl', 'iloveyou1234',
    'fayedfayed12', 'egypt1234567', 'admin1234567', '012345678910', 'aaaaaaaaaaaa',
  };

  static bool isEmail(String v) =>
      RegExp(r'^[^\s@]{1,64}@[^\s@]{1,190}\.[^\s@]{2,24}$').hasMatch(v.trim());

  static bool passwordTooShort(String v) => v.length < passwordMinLength;

  static bool passwordCommon(String v) {
    final lower = v.toLowerCase();
    if (_common.contains(lower)) return true;
    // all one repeated character
    return lower.isNotEmpty && lower.split('').toSet().length <= 2;
  }

  /// Normalises an Egyptian mobile number to E.164 (+20…). Returns null if invalid.
  static String? egyptianMobileE164(String input) {
    var d = input.replaceAll(RegExp(r'[\s\-()]'), '');
    d = _toAsciiDigits(d);
    if (d.startsWith('+20')) d = d.substring(3);
    if (d.startsWith('0020')) d = d.substring(4);
    if (d.startsWith('20') && d.length == 12) d = d.substring(2);
    if (d.startsWith('0')) d = d.substring(1);
    if (!RegExp(r'^1[0125][0-9]{8}$').hasMatch(d)) return null;
    return '+20$d';
  }

  static String _toAsciiDigits(String s) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = arabic.indexOf(ch);
      final j = persian.indexOf(ch);
      b.write(i >= 0 ? '$i' : (j >= 0 ? '$j' : ch));
    }
    return b.toString();
  }

  /// Expiry must be at least 2 whole months after the current month (mirrors
  /// the server rule `expiryOk`).
  static bool expiryAcceptable(int year, int month, {DateTime? now}) {
    final n = (now ?? DateTime.now()).toUtc();
    return year * 12 + month >= n.year * 12 + n.month + 2;
  }

  /// Trims and collapses whitespace; strips control characters.
  static String clean(String v) =>
      v.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Lower-cased search key used for prefix search in the catalog.
  static String searchKey(String v) => clean(v).toLowerCase();

  static bool lengthBetween(String v, int min, int max) {
    final c = clean(v);
    return c.length >= min && c.length <= max;
  }
}

/// Egypt's 27 governorates.
const egyptGovernorates = <String>[
  'القاهرة', 'الجيزة', 'الإسكندرية', 'القليوبية', 'الشرقية', 'الدقهلية', 'البحيرة',
  'الغربية', 'المنوفية', 'دمياط', 'كفر الشيخ', 'الفيوم', 'بني سويف', 'المنيا', 'أسيوط',
  'سوهاج', 'قنا', 'الأقصر', 'أسوان', 'البحر الأحمر', 'الوادي الجديد', 'مطروح', 'شمال سيناء',
  'جنوب سيناء', 'السويس', 'الإسماعيلية', 'بورسعيد',
];

/// Medicine categories (carried over from the existing website).
const medicineCategories = <String>[
  'أدوية الضغط والقلب والأوعية الدموية',
  'أدوية السكري والأنسولين',
  'مسكنات ومضادات التهابات وخافض حرارة',
  'مضادات حيوية ومطهرات',
  'أدوية الجهاز الهضمي والقولون',
  'أدوية الجهاز التنفسي والحساسية والربو',
  'أدوية العظام والمفاصل والمخ والأعصاب',
  'فيتامينات ومكملات غذائية ومعادن',
  'أدوية أطفال وحديثي الولادة',
  'قطرات ومستحضرات العيون والأذن',
  'كريمات ومستحضرات جلدية وخارجية',
  'أخرى',
];
