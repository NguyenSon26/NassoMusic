import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:nasso_music/core/theme/app_colors.dart';
import 'package:nasso_music/providers/audio_player_provider.dart';
import 'package:nasso_music/providers/library_provider.dart';
import 'package:nasso_music/ui/screens/player/full_player_screen.dart';

class MiniPlayerWidget extends StatelessWidget {
  const MiniPlayerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerProvider>();
    final song = player.currentSong;

    if (song == null) return const SizedBox.shrink();

    final libraryProvider = context.watch<LibraryProvider>();
    final isLiked = libraryProvider.isLiked(song.id);

    // Calculate progress ratio
    double progress = 0.0;
    if (player.duration.inMilliseconds > 0) {
      progress = (player.position.inMilliseconds / player.duration.inMilliseconds).clamp(0.0, 1.0);
    }

    return Dismissible(
      key: ValueKey(song.id),
      direction: DismissDirection.down,
      onDismissed: (_) => player.next(),
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            PageRouteBuilder(
              pageBuilder: (_, anim, __) => const FullPlayerScreen(),
              transitionsBuilder: (_, anim, __, child) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                  child: child,
                );
              },
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Progress Line
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                child: SizedBox(
                  height: 2.5,
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white10,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.brightCyan),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    // Artwork
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        song.thumbnailUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 44,
                          height: 44,
                          color: AppColors.surfaceLight,
                          child: const Icon(Icons.music_note, color: Colors.white38),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Title & Artist
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Favorite button
                    IconButton(
                      icon: Icon(
                        isLiked ? Icons.favorite : Icons.favorite_border,
                        size: 22,
                        color: isLiked ? AppColors.favorite : AppColors.textMuted,
                      ),
                      onPressed: () => libraryProvider.toggleLike(song),
                    ),
                    // Play/Pause button
                    if ((player.isLoadingSong || player.isBuffering) && !player.isPlaying)
                      const SizedBox(
                        width: 40,
                        height: 40,
                        child: Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.brightCyan),
                          ),
                        ),
                      )
                    else
                      IconButton(
                        icon: Icon(
                          player.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                          size: 34,
                          color: AppColors.brightCyan,
                        ),
                        onPressed: player.togglePlayPause,
                      ),
                    // Next Button
                    IconButton(
                      icon: const Icon(
                        Icons.skip_next_rounded,
                        size: 26,
                        color: Colors.white70,
                      ),
                      onPressed: player.next,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
