class AppConstants {
  static const String appName = 'NassoMusic';
  static const String appTagline = 'Âm nhạc đỉnh cao, không giới hạn, không quảng cáo';
  static const String logoAsset = 'assets/images/logo.png';

  // Storage Keys
  static const String keyLikedSongs = 'nasso_liked_songs';
  static const String keyHistorySongs = 'nasso_history_songs';
  static const String keyCustomPlaylists = 'nasso_custom_playlists';
  static const String keyLastPlayedSong = 'nasso_last_played_song';
  static const String keyDarkTheme = 'nasso_dark_theme';

  // Featured Trending Genres & Queries
  static const List<Map<String, String>> genres = [
    {
      'title': 'V-Pop Thịnh Hành',
      'query': 'Vpop nhac tre moi nhat',
      'icon': 'music_note',
      'gradient': 'bluePurple',
    },
    {
      'title': 'Lo-Fi Chill & Relax',
      'query': 'Lofi chill beat study relax',
      'icon': 'nightlight_round',
      'gradient': 'cyanBlue',
    },
    {
      'title': 'Pop US-UK Hits',
      'query': 'Billboard Hot 100 pop hits',
      'icon': 'trending_up',
      'gradient': 'violetPink',
    },
    {
      'title': 'Anime & J-Pop',
      'query': 'Anime opening soundtrack best',
      'icon': 'auto_awesome',
      'gradient': 'primary',
    },
    {
      'title': 'EDM & Bass Boosted',
      'query': 'EDM festival remix hits',
      'icon': 'flash_on',
      'gradient': 'bluePurple',
    },
    {
      'title': 'Acoustic & Coffee',
      'query': 'Acoustic guitar cover vietnamese',
      'icon': 'coffee',
      'gradient': 'cyanBlue',
    },
    {
      'title': 'Rap Việt Tuyển Chọn',
      'query': 'Rap Viet hay nhat',
      'icon': 'mic',
      'gradient': 'violetPink',
    },
    {
      'title': 'Piano & Không Lời',
      'query': 'Peaceful piano instrumental relaxing',
      'icon': 'piano',
      'gradient': 'primary',
    },
  ];
}
