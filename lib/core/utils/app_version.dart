/// Three-part legacy and four-part release versions compare numerically.
int compareAppVersions(String a, String b) {
  List<int> parts(String version) {
    final match = RegExp(
      r'^([0-9]+)\.([0-9]+)\.([0-9]+)(?:\.([0-9]+))?(?:[-+\s].*)?$',
    ).firstMatch(version.trim());
    if (match == null) throw FormatException('Invalid app version', version);
    return [for (var i = 1; i <= 4; i++) int.parse(match.group(i) ?? '0')];
  }

  final current = parts(a);
  final minimum = parts(b);
  for (var i = 0; i < 4; i++) {
    final comparison = current[i].compareTo(minimum[i]);
    if (comparison != 0) return comparison;
  }
  return 0;
}
