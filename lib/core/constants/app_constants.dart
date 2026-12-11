class AppConstants {
  static const String appName = 'NassoMusic';
  static const String appTagline = 'Âm nhạc đỉnh cao, không giới hạn, không quảng cáo';
  static const String logoAsset = 'assets/images/logo.png';
  static const String githubOwner = 'NguyenSon26';
  static const String githubRepo = 'NassoMusic';

  // Storage Keys
  static const String keyLikedSongs = 'nasso_liked_songs';
  static const String keyHistorySongs = 'nasso_history_songs';
  static const String keyCustomPlaylists = 'nasso_custom_playlists';
  static const String keyDownloadedSongs = 'nasso_downloaded_songs';
  static const String keyLastPlayedSong = 'nasso_last_played_song';
  static const String keyDarkTheme = 'nasso_dark_theme';
  static const String keyVideoModeEnabled = 'nasso_video_mode_enabled';

  // Featured Trending Genres & Queries with Diversified Search Pools (Requirement 1)
  static const List<Map<String, dynamic>> genres = [
    {
      'title': 'V-Pop Thịnh Hành',
      'query': 'vpop official music video',
      'queries': [
        'vpop official music video',
        'nhạc trẻ mới nhất official mv',
        'vpop hits official audio',
        'vpop ballad official music video',
        'vpop acoustic cover official',
      ],
      'icon': 'music_note',
      'gradient': 'bluePurple',
    },
    {
      'title': 'Lo-Fi Chill & Relax',
      'query': 'lofi việt nam official mv',
      'queries': [
        'lofi việt nam official mv',
        'nhạc trẻ lofi official audio',
        'lofi chill việt nam official',
        'lofi version official audio',
        'nhạc lofi chill nhẹ nhàng official',
        'lofi chill ballad việt nam',
      ],
      'icon': 'nightlight_round',
      'gradient': 'cyanBlue',
    },
    {
      'title': 'Pop US-UK Hits',
      'query': 'us uk pop hits official mv',
      'queries': [
        'us uk pop hits official mv',
        'billboard hot 100 official music video',
        'today top hits official video',
        'pop hits official video',
        'pop acoustic english official',
      ],
      'icon': 'trending_up',
      'gradient': 'violetPink',
    },
    {
      'title': 'Anime & J-Pop',
      'query': 'anime ost official audio',
      'queries': [
        'anime ost official audio',
        'jpop hits official mv',
        'anime theme song official',
        'yoasobi official music video',
        'kenshi yonezu official mv',
        'ado official music video',
      ],
      'icon': 'auto_awesome',
      'gradient': 'primary',
    },
    {
      'title': 'EDM & Bass Boosted',
      'query': 'edm festival official music video',
      'queries': [
        'edm festival official music video',
        'dance pop hits official video',
        'ncs official audio release',
        'slap house bass boosted official',
        'electronic dance hits official',
      ],
      'icon': 'flash_on',
      'gradient': 'bluePurple',
    },
    {
      'title': 'Acoustic & Coffee',
      'query': 'acoustic cover việt nam official',
      'queries': [
        'acoustic cover việt nam official',
        'guitar acoustic cover official mv',
        'acoustic ballad official audio',
        'nhạc acoustic nhẹ nhàng official',
        'chill acoustic guitar official',
      ],
      'icon': 'coffee',
      'gradient': 'cyanBlue',
    },
    {
      'title': 'Rap Việt Tuyển Chọn',
      'query': 'rap việt official music video',
      'queries': [
        'rap việt official music video',
        'hip hop việt official audio',
        'rap chill việt official mv',
        'đen vâu official music video',
        'hieuthuhai official music video',
        'low g official music video',
      ],
      'icon': 'mic',
      'gradient': 'violetPink',
    },
    {
      'title': 'Piano & Không Lời',
      'query': 'piano cover official audio',
      'queries': [
        'piano cover official audio',
        'nhạc piano không lời official',
        'piano cover việt nam official',
        'relaxing piano instrumental official',
        'ghibli piano solo cover',
        'piano ballad official audio',
      ],
      'icon': 'piano',
      'gradient': 'primary',
    },
  ];
}
