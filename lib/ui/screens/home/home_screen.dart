import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../models/song_model.dart';
import '../../../providers/audio_player_provider.dart';
import '../../../providers/library_provider.dart';
import '../../../services/download_service.dart';
import '../../../services/network_service.dart';
import '../../../services/youtube_music_service.dart';
import '../../widgets/history_cleanup_sheet.dart';
import '../../widgets/song_artwork_widget.dart';
import '../../widgets/song_card.dart';
import '../../widgets/song_options_bottom_sheet.dart';
import '../../widgets/song_tile.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final YoutubeMusicService _ytService = YoutubeMusicService();

  List<SongModel> _trendingSongs = [];
  List<SongModel> _recommendedSongs = [];
  String _recommendedTitle = 'Dành riêng cho bạn ✨';
  String _recommendedSubtitle = 'Gợi ý từ các ca khúc bạn đã nghe gần đây';
  List<SongModel> _lofiSongs = [];
  List<SongModel> _vpopSongs = [];
  List<SongModel> _animeSongs = [];
  List<SongModel> _downloadedSongs = [];
  bool _isOffline = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHomeContent();
  }

  Future<void> _loadHomeContent() async {
    setState(() => _isLoading = true);

    // 1. Check network connectivity with fast 2-second timeout
    final hasInternet = await NetworkService().hasInternetConnection();
    final downloaded = await DownloadService().getDownloadedSongs();

    if (!hasInternet) {
      if (mounted) {
        setState(() {
          _isOffline = true;
          _downloadedSongs = downloaded;
          _isLoading = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isOffline = false;
        _downloadedSongs = downloaded;
      });
    }

    try {
      // Diversified query pools (Đa dạng hóa các bài nhạc trong các danh mục có sẵn)
      final vpopQueries = [
        'V-Pop hits Việt Nam bài hát hay nhất',
        'Nhạc trẻ Việt Nam hot nhất thịnh hành',
        'Top Vpop mới nhất official MV',
        'Bảng xếp hạng nhạc Việt tuyển chọn',
        'Nhạc buồn ballad Việt Nam hay',
      ]..shuffle();

      final lofiQueries = [
        'Lofi chill study beats relax sleep',
        'Vietnamese lofi chill bài hát nhẹ nhàng',
        'Lofi hip hop cafe beats relaxing',
        'Chillhop essentials peaceful calm',
        'Lofi acoustic guitar relax',
      ]..shuffle();

      final animeQueries = [
        'Top anime opening ending OST songs',
        'J-Pop viral hits popular songs',
        'Yoasobi Kenshi Yonezu Ado King Gnu',
        'Ghibli relaxing piano instrumental',
        'Best anime theme songs full',
      ]..shuffle();

      // Progressive independent loading: each section appears as soon as it resolves
      // instead of blocking the entire Home screen behind the slowest YouTube call.
      final history = mounted ? context.read<LibraryProvider>().historySongs : <SongModel>[];
      if (history.isNotEmpty) {
        _analyzeAndRecommend(history);
      }

      await Future.wait([
        _ytService.getTrendingSongs().then((list) {
          if (mounted) {
            setState(() {
              _trendingSongs = list;
              _isLoading = false;
            });
          }
        }).catchError((_) {}),
        _ytService.searchSongs(lofiQueries.first, limit: 12).then((list) {
          if (mounted) setState(() => _lofiSongs = list);
        }).catchError((_) {}),
        _ytService.searchSongs(vpopQueries.first, limit: 12).then((list) {
          if (mounted) setState(() => _vpopSongs = list);
        }).catchError((_) {}),
        _ytService.searchSongs(animeQueries.first, limit: 12).then((list) {
          if (mounted) setState(() => _animeSongs = list);
        }).catchError((_) {}),
      ]);

      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Load home content error: $e');
      if (mounted) {
        setState(() {
          _isOffline = true;
          _downloadedSongs = downloaded;
          _isLoading = false;
        });
      }
    }
  }

  /// Analyze recent listening history and fetch tailored recommendations
  Future<void> _analyzeAndRecommend(List<SongModel> history) async {
    if (history.isEmpty) return;

    try {
      final recent = history.first;
      var related = await _ytService.getRelatedSongs(recent.id, limit: 12);

      if (related.length < 6 && recent.artist.isNotEmpty) {
        final artistSongs = await _ytService.searchSongs('${recent.artist} bài hát hay nhất', limit: 12);
        final existingIds = related.map((s) => s.id).toSet();
        for (final song in artistSongs) {
          if (!existingIds.contains(song.id)) {
            related.add(song);
          }
        }
      }

      if (mounted && related.isNotEmpty) {
        setState(() {
          _recommendedSongs = related;
          _recommendedTitle = 'Gợi ý cho bạn';
          _recommendedSubtitle = 'Từ "${recent.title}" • ${recent.artist}';
        });
      }
    } catch (e) {
      print('Recommendation analysis error: $e');
    }
  }

  String _getGreeting() {
    if (_isOffline) return 'Chế độ Ngoại tuyến';
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerProvider>();
    final currentSongId = context.select<AudioPlayerProvider, String?>((p) => p.currentSong?.id);
    final history = context.watch<LibraryProvider>().historySongs;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Subtle radial ambient midnight glow behind top bar
          Positioned(
            top: -120,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primaryBlue.withValues(alpha: 0.16),
                      AppColors.accentPurple.withValues(alpha: 0.06),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
          color: AppColors.brightCyan,
          backgroundColor: AppColors.surface,
          onRefresh: _loadHomeContent,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              // Top App Bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          // App Icon (User's transparent logo - no border/frame)
                          Image.asset(
                            AppConstants.logoAsset,
                            width: 44,
                            height: 44,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getGreeting(),
                                style: TextStyle(
                                  color: _isOffline ? AppColors.brightCyan : AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              ShaderMask(
                                shaderCallback: (bounds) => AppGradients.primary.createShader(bounds),
                                child: const Text(
                                  AppConstants.appName,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Brand / Status Tag & Settings Button
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              gradient: _isOffline ? null : AppGradients.bluePurple,
                              color: _isOffline ? AppColors.surfaceLight : null,
                              borderRadius: BorderRadius.circular(12),
                              border: _isOffline ? Border.all(color: Colors.white24) : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isOffline) ...[
                                  const Icon(Icons.wifi_off_rounded, size: 12, color: Colors.white70),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  _isOffline ? 'Ngoại tuyến' : 'No Ads',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(Icons.settings_rounded, color: Colors.white70, size: 22),
                            tooltip: 'Cài đặt',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const SettingsScreen()),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ==========================================
              // OFFLINE MODE VIEW
              // ==========================================
              if (_isOffline) ...[
                // Offline Status Banner
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.brightCyan.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.brightCyan.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.wifi_off_rounded, color: AppColors.brightCyan, size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Không có kết nối mạng',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Bạn có thể nghe các bài hát đã tải về máy.',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _loadHomeContent,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.brightCyan,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text('Thử lại', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Downloaded Hero Card
                if (_downloadedSongs.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: AppGradients.cyanBlue,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.brightCyan.withValues(alpha: 0.25),
                              blurRadius: 18,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.download_done_rounded, color: Colors.white, size: 34),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Nhạc đã tải về máy',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_downloadedSongs.length} bài hát sẵn sàng nghe ngoại tuyến',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => player.playSong(
                                _downloadedSongs.first,
                                queue: _downloadedSongs,
                                index: 0,
                              ),
                              icon: const Icon(Icons.play_arrow_rounded, size: 20),
                              label: const Text('Phát tất cả'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Header for offline list
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Danh sách bài hát ngoại tuyến',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${_downloadedSongs.length} bài hát',
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // SliverList of Downloaded Songs
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final song = _downloadedSongs[index];
                        return SongTile(
                          song: song,
                          index: index,
                          onTap: () => player.playSong(song, queue: _downloadedSongs, index: index),
                        );
                      },
                      childCount: _downloadedSongs.length,
                    ),
                  ),
                ] else ...[
                  // Offline Empty State
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 50),
                      child: Column(
                        children: [
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.brightCyan),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Chưa có bài hát nào được tải về',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Thiết bị đang không có kết nối Internet.\nKhi có mạng, hãy nhấn vào biểu tượng tải xuống (↓) ở bất kỳ bài hát nào để nghe ngoại tuyến mọi lúc mọi nơi!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: _loadHomeContent,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Thử kết nối lại'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],

              // ==========================================
              // ONLINE MODE VIEW
              // ==========================================
              if (!_isOffline) ...[

                // Quick Picks (Spotify-like 2-column recent grid)
                if (history.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Nghe gần đây',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => HistoryCleanupSheet.show(context),
                            icon: const Icon(Icons.cleaning_services_rounded, size: 15, color: AppColors.textSecondary),
                            label: const Text(
                              'Dọn bớt',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 3.1,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final song = history[index];
                          final isCurrent = currentSongId == song.id;
                          return Container(
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? AppColors.brightCyan.withValues(alpha: 0.12)
                                  : AppColors.surfaceLight.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isCurrent
                                    ? AppColors.brightCyan.withValues(alpha: 0.45)
                                    : AppColors.border,
                                width: 0.8,
                              ),
                            ),
                            child: InkWell(
                              onTap: () => player.playSong(song, queue: history, index: index),
                              onLongPress: () => SongOptionsBottomSheet.show(context, song),
                              borderRadius: BorderRadius.circular(10),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(9)),
                                    child: SongArtworkWidget(
                                      songId: song.id,
                                      thumbnailUrl: song.thumbnailUrl,
                                      width: 52,
                                      height: double.infinity,
                                      borderRadius: 0,
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      song.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isCurrent ? AppColors.brightCyan : Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: history.length > 6 ? 6 : history.length,
                      ),
                    ),
                  ),
                ],

                // Personalized Recommendations Section
                if (_recommendedSongs.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _buildSectionHeader(
                      title: _recommendedTitle,
                      subtitle: _recommendedSubtitle,
                      icon: Icons.auto_awesome_rounded,
                      iconColor: AppColors.brightCyan,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 208,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _recommendedSongs.length,
                        itemBuilder: (context, index) {
                          final song = _recommendedSongs[index];
                          return SongCard(
                            song: song,
                            onTap: () => player.playSong(song, queue: _recommendedSongs, index: index),
                          );
                        },
                      ),
                    ),
                  ),
                ],

                // Trending Carousel
                SliverToBoxAdapter(
                  child: _buildSectionHeader(
                    title: 'Thịnh hành hôm nay',
                    icon: Icons.local_fire_department_rounded,
                    iconColor: const Color(0xFFFF7A45),
                  ),
                ),

                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 208,
                    child: _isLoading && _trendingSongs.isEmpty
                        ? const _HomeCarouselSkeleton()
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: _trendingSongs.length,
                            itemBuilder: (context, index) {
                              final song = _trendingSongs[index];
                              return SongCard(
                                song: song,
                                onTap: () => player.playSong(song, queue: _trendingSongs, index: index),
                              );
                            },
                          ),
                  ),
                ),

                // Lo-Fi & Chill Section
                if (_lofiSongs.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _buildSectionHeader(
                      title: 'Giai điệu Lo-Fi & Thư giãn',
                      icon: Icons.nightlight_round,
                      iconColor: AppColors.brightCyan,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 208,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _lofiSongs.length,
                        itemBuilder: (context, index) {
                          final song = _lofiSongs[index];
                          return SongCard(
                            song: song,
                            onTap: () => player.playSong(song, queue: _lofiSongs, index: index),
                          );
                        },
                      ),
                    ),
                  ),
                ],

                // V-Pop Top Hits
                if (_vpopSongs.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _buildSectionHeader(
                      title: 'V-Pop Tuyển Chọn',
                      icon: Icons.graphic_eq_rounded,
                      iconColor: AppColors.accentPurple,
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final song = _vpopSongs[index];
                        return SongTile(
                          song: song,
                          index: index,
                          onTap: () => player.playSong(song, queue: _vpopSongs, index: index),
                        );
                      },
                      childCount: _vpopSongs.length > 5 ? 5 : _vpopSongs.length,
                    ),
                  ),
                ],

                // Anime & J-Pop Section
                if (_animeSongs.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: _buildSectionHeader(
                      title: 'Anime & J-Pop',
                      icon: Icons.headphones_rounded,
                      iconColor: AppColors.primaryBlue,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 208,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _animeSongs.length,
                        itemBuilder: (context, index) {
                          final song = _animeSongs[index];
                          return SongCard(
                            song: song,
                            onTap: () => player.playSong(song, queue: _animeSongs, index: index),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ],

              // Padding at the bottom for floating mini player
              const SliverToBoxAdapter(
                child: SizedBox(height: 112),
              ),
            ],
          ),
        ),
      ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    String? subtitle,
    required IconData icon,
    required Color iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 16),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null && subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HomeCarouselSkeleton extends StatefulWidget {
  const _HomeCarouselSkeleton();

  @override
  State<_HomeCarouselSkeleton> createState() => _HomeCarouselSkeletonState();
}

class _HomeCarouselSkeletonState extends State<_HomeCarouselSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final alpha = 0.35 + (_controller.value * 0.3);
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          itemBuilder: (_, __) => Container(
            width: 148,
            margin: const EdgeInsets.only(right: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 148,
                  height: 148,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: 118,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 78,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight.withValues(alpha: alpha * 0.7),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
