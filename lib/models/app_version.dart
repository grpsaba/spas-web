/// App version of a phone with its Shorebird patch (« correctif »).
///
/// The mobile app writes `patchNumber` (int, absent when no patch is
/// installed) next to `appVersion` in `mobile_events`, `error_logs`,
/// `sitePointings` and `zonePointings`. Older app versions never write it.
class AppVersionInfo {
  /// `patchNumber` read from a document: a positive integer, otherwise null
  /// (absent, null, 0, negative or not a number).
  static int? parsePatchNumber(Object? value) {
    int? number;
    if (value is int) {
      number = value;
    } else if (value is num && value.isFinite) {
      number = value.toInt();
    } else if (value is String) {
      number = int.tryParse(value.trim());
    }
    return number != null && number > 0 ? number : null;
  }

  /// « 1.8.0+18 · correctif 2 », « 1.8.0+18 » without patch, null when the
  /// version is unknown. [prefix] is put before the version only
  /// (« v1.8.0+18 · correctif 2 »).
  static String? label(String? appVersion, int? patchNumber,
      {String prefix = ''}) {
    final version = appVersion?.trim();
    if (version == null || version.isEmpty) {
      return patchNumber == null ? null : patchLabel(patchNumber);
    }
    return patchNumber == null
        ? '$prefix$version'
        : '$prefix$version · ${patchLabel(patchNumber)}';
  }

  /// « correctif 2 ».
  static String patchLabel(int patchNumber) => 'correctif $patchNumber';

  /// Orders « 1.8.0+18 » before « 1.10.0+3 » (numbers compared one by one),
  /// then the patch number (no patch < correctif 1 < correctif 2).
  static int compare(
      String? versionA, int? patchA, String? versionB, int? patchB) {
    final a = _numbers(versionA);
    final b = _numbers(versionB);
    for (var i = 0; i < a.length || i < b.length; i++) {
      final x = i < a.length ? a[i] : -1;
      final y = i < b.length ? b[i] : -1;
      if (x != y) return x.compareTo(y);
    }
    final text = (versionA ?? '').compareTo(versionB ?? '');
    if (text != 0) return text;
    return (patchA ?? 0).compareTo(patchB ?? 0);
  }

  static List<int> _numbers(String? version) => [
        for (final match in RegExp(r'\d+').allMatches(version ?? ''))
          int.tryParse(match.group(0)!) ?? 0,
      ];
}
