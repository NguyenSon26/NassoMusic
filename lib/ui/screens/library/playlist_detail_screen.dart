import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../models/song_model.dart';
import '../../../providers/audio_player_provider.dart';
import '../../../providers/library_provider.dart';
import '../../widgets/history_cleanup_sheet.dart';
import '../../widgets/song_tile.dart';

class PlaylistDetailScreen extends StatelessWidget {
  final String title;
  final String description;
  final List<SongModel> songs;
  final LinearGradient? headerGradient;
  final Widget? headerIcon;
  final String? playlistId;
  final bool isHistory;

  const PlaylistDetailScreen({
    super.key,
    required this.title,
    this.description = '',
    required this.songs,
    this.headerGradient,
    this.headerIcon,
    this.playlistId,
    this.isHistory = false,
  });

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerProvider>();
    final displaySongs = isHistory
        ? context.watch<LibraryProvider>().historySongs
        : songs;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // Collapsible Header
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: AppColors.surface,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (isHistory && displaySongs.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.cleaning_services_rounded, color: AppColors.brightCyan),
                  tooltip: 'Dọn dẹp lịch sử',
                  onPressed: () => HistoryCleanupSheet.show(context),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: headerGradient ?? AppGradients.bluePurple,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 36),
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: headerIcon ??
                            const Icon(
                              Icons.favorite_rounded,
                              size: 44,
                              color: Colors.white,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${displaySongs.length} bài hát',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Actions Row (Play All, Shuffle)
          if (displaySongs.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    // Play All Button
                    Expanded(
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: AppGradients.primary,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryBlue.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => player.playSong(displaySongs.first, queue: displaySongs, index: 0),
                            borderRadius: BorderRadius.circular(24),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
                                SizedBox(width: 8),
                                Text(
                                  'Phát tất cả',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Shuffle
                    IconButton(
                      icon: const Icon(Icons.shuffle_rounded, color: AppColors.brightCyan, size: 28),
                      onPressed: () {
                        final shuffled = List<SongModel>.from(displaySongs)..shuffle();
                        player.playSong(shuffled.first, queue: shuffled, index: 0);
                      },
                    ),
                  ],
                ),
              ),
            ),

          // Songs List
          if (displaySongs.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'Danh sách này chưa có bài hát nào',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final song = displaySongs[index];
                  return SongTile(
                    song: song,
                    index: index,
                    onTap: () => player.playSong(song, queue: displaySongs, index: index),
                  );
                },
                childCount: displaySongs.length,
              ),
            ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }
}
