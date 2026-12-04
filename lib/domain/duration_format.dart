/// Formats seconds as m:ss ("1:30", "0:45", "10:00").
String formatMinSec(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
