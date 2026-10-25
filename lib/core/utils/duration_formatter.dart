class DurationFormatter {
  static String format(Duration? duration) {
    if (duration == null) return '0:00';
    final int hours = duration.inHours;
    final int minutes = duration.inMinutes.remainder(60);
    final int seconds = duration.inSeconds.remainder(60);

    final String secondsStr = seconds.toString().padLeft(2, '0');

    if (hours > 0) {
      final String minutesStr = minutes.toString().padLeft(2, '0');
      return '$hours:$minutesStr:$secondsStr';
    } else {
      return '$minutes:$secondsStr';
    }
  }

  static String formatSeconds(int totalSeconds) {
    return format(Duration(seconds: totalSeconds));
  }
}
