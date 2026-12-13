String maintenanceCountdown(Duration remaining) {
  final milliseconds = remaining.isNegative ? 0 : remaining.inMilliseconds;
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(milliseconds ~/ 3600000)}:${two(milliseconds ~/ 60000 % 60)}:'
      '${two(milliseconds ~/ 1000 % 60)}:${(milliseconds % 1000).toString().padLeft(3, '0')}';
}
