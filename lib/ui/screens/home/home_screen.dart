import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../models/song_model.dart';
import '../../../providers/audio_player_provider.dart';
import '../../../providers/library_provider.dart';
import '../../../services/youtube_music_service.dart';
import '../../widgets/song_card.dart';
import '../../widgets/song_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final YoutubeMusicService _ytService = YoutubeMusicService();

  List<SongModel> _trendingSongs = [];
  List<SongModel> _lofiSongs = [];
  List<SongModel> _vpopSongs = [];
  List<SongModel> _animeSongs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHomeContent();
  }

  Future<void> _loadHomeContent() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _ytService.getTrendingSongs(),
        _ytService.getSongsByGenre('Lofi chill study beats relax', limit: 10),
        _ytService.getSongsByGenre('Vpop thinh hanh moi nhat', limit: 10),
        _ytService.getSongsByGenre('Anime OST hits best', limit: 10),
      ]);

      if (mounted) {
        setState(() {
          _trendingSongs = results[0];
          _lofiSongs = results[1];
          _vpopSongs = results[2];
          _animeSongs = results[3];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerProvider>();
    final history = context.watch<LibraryProvider>().historySongs;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
                          // App Icon (User's logo)
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.brightCyan.withValues(alpha: 0.5), width: 1.5),
                              image: const DecorationImage(
                                image: AssetImage(AppConstants.logoAsset),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getGreeting(),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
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
                      // Brand Tag
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: AppGradients.bluePurple,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'No Ads',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Quick Picks (Spotify-like 2-column recent grid)
              if (history.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
                    child: Text(
                      'Nghe gần đây',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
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
                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLight.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border, width: 0.8),
                          ),
                          child: InkWell(
                            onTap: () => player.playSong(song, queue: history, index: index),
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                                  child: Image.network(
                                    song.thumbnailUrl,
                                    width: 50,
                                    height: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 50,
                                      color: AppColors.surface,
                                      child: const Icon(Icons.music_note, color: Colors.white38),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    song.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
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

              // Trending Carousel
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Thịnh hành hôm nay 🔥',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: SizedBox(
                  height: 205,
                  child: _isLoading && _trendingSongs.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.brightCyan,
                            strokeWidth: 2.5,
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          scrollDirection: Axis.horizontal,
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
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Text(
                    'Giai điệu Lo-Fi & Thư giãn ☕',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: SizedBox(
                  height: 205,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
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

              // V-Pop Top Hits
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Text(
                    'V-Pop Tuyển Chọn 🇻🇳',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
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

              // Anime & J-Pop Section (matching avatar theme)
              if (_animeSongs.isNotEmpty) ...[
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
                    child: Text(
                      'Anime & J-Pop Melodies 🎧',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 205,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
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

              // Padding at the bottom for floating mini player
              const SliverToBoxAdapter(
                child: SizedBox(height: 100),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
