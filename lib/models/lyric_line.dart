class LyricLine {
  final Duration time;
  final String text;

  LyricLine({
    required this.time,
    required this.text,
  });

  @override
  String toString() => '[${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}] $text';
}

class LyricsData {
  final List<LyricLine> lines;
  final String? plainLyrics;
  final String? source;
  final int? trackDurationSec;
  final bool autoAligned;

  const LyricsData({
    this.lines = const [],
    this.plainLyrics,
    this.source,
    this.trackDurationSec,
    this.autoAligned = false,
  });

  bool get hasSynced => lines.isNotEmpty;
  bool get isEmpty => lines.isEmpty && (plainLyrics == null || plainLyrics!.isEmpty);
  bool get isNotEmpty => !isEmpty;
  bool get hasLyrics => !isEmpty;
}

class LyricsSearchResult {
  final String title;
  final String artist;
  final Duration? duration;
  final String source;
  final LyricsData data;

  const LyricsSearchResult({
    required this.title,
    required this.artist,
    this.duration,
    required this.source,
    required this.data,
  });
}
