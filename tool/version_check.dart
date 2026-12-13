import '../lib/core/utils/app_version.dart';
import '../lib/core/utils/maintenance_time.dart';

void main() {
  final cases = [
    ('2.0.0 WINTER', '2.0.0', 0),
    ('2.0.0 WINTER', '2.0.1', -1),
    ('2.0.0 WINTER', '1.9.9', 1),
    ('2.0.0+9', '2.0.0', 0),
    ('2.10.0', '2.9.9', 1),
    ('2.0.0 WINTER', '2.2.0', -1),
    ('2.0.0.26 WINTER', '2.0.0', 1),
    ('2.0.0.26 WINTER', '2.0.0.26', 0),
    ('2.0.0.26 WINTER', '2.0.0.27', -1),
    ('2.0.0.26 WINTER', '2.0.1', -1),
  ];
  for (final (current, minimum, expected) in cases) {
    if (compareAppVersions(current, minimum).sign != expected) {
      throw StateError('Version comparison failed for $current / $minimum');
    }
  }
  for (final invalid in ['', 'winter', '2.x.0', '2.0']) {
    var rejected = false;
    try {
      compareAppVersions('2.0.0 WINTER', invalid);
    } on FormatException {
      rejected = true;
    }
    if (!rejected) throw StateError('Accepted invalid version $invalid');
  }
  final countdownCases = [
    (const Duration(milliseconds: 3723004), '01:02:03:004'),
    (const Duration(milliseconds: 1), '00:00:00:001'),
    (const Duration(milliseconds: -10), '00:00:00:000'),
    (const Duration(days: 1), '24:00:00:000'),
  ];
  for (final (duration, expected) in countdownCases) {
    if (maintenanceCountdown(duration) != expected)
      throw StateError('Countdown formatting failed');
  }
  if (compareAppVersions('2.3.0.26 WINTER', '2.2.0') <= 0 ||
      compareAppVersions('2.3.0.26 WINTER', '2.3.0.26') != 0) {
    throw StateError('Release version comparison failed');
  }
  print('Release version and countdown checks passed');
}
