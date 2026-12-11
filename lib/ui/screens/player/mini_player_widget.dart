import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:nasso_music/core/theme/app_colors.dart';
import 'package:nasso_music/core/theme/app_gradients.dart';
import 'package:nasso_music/providers/audio_player_provider.dart';
import 'package:nasso_music/providers/library_provider.dart';
import 'package:nasso_music/ui/screens/player/full_player_screen.dart';
import 'package:nasso_music/ui/widgets/song_artwork_widget.dart';

class MiniPlayerWidget extends StatelessWidget {
  const MiniPlayerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerProvider>();
    final song = player.currentSong;

    if (song == null) return const SizedBox.shrink();

    final isLiked = context.select<LibraryProvider, bool>((l) => l.isLiked(song.id));

    return Dismissible(
      key: const ValueKey('nasso_mini_player_bar'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          player.next();
        } else if (direction == DismissDirection.startToEnd) {
          player.previous();
        }
        return false; // Keep widget mounted safely; never crash widget tree
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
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
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: AppColors.primaryBlue.withValues(alpha: 0.14),
                blurRadius: 20,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated.withValues(alpha: 0.84),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.brightCyan.withValues(alpha: 0.16),
                    width: 0.9,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Live Progress Line (Isolated rebuilds via ValueListenableBuilder)
                    ValueListenableBuilder<Duration>(
                      valueListenable: player.positionNotifier,
                      builder: (_, pos, __) {
                        final durMs = player.duration.inMilliseconds;
                        final progress = durMs > 0
                            ? (pos.inMilliseconds / durMs).clamp(0.0, 1.0)
                            : 0.0;
                        return SizedBox(
                          height: 2.5,
                          width: double.infinity,
                          child: Stack(
                            children: [
                              Container(color: Colors.white.withValues(alpha: 0.08)),
                              FractionallySizedBox(
                                widthFactor: progress,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    gradient: AppGradients.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                      child: Row(
                        children: [
                          // Artwork (Offline + cached supported)
                          SongArtworkWidget(
                            songId: song.id,
                            thumbnailUrl: song.thumbnailUrl,
                            width: 44,
                            height: 44,
                            borderRadius: 10,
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
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.1,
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
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: 21,
                              color: isLiked ? AppColors.favorite : AppColors.textMuted,
                            ),
                            onPressed: () => context.read<LibraryProvider>().toggleLike(song),
                          ),
                          // Play/Pause button
                          if ((player.isLoadingSong || player.isBuffering) && !player.isPlaying)
                            const SizedBox(
                              width: 40,
                              height: 40,
                              child: Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.brightCyan),
                                ),
                              ),
                            )
                          else
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                player.isPlaying
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                                size: 34,
                                color: AppColors.brightCyan,
                              ),
                              onPressed: player.togglePlayPause,
                            ),
                          // Next Button
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              size: 25,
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
          ),
        ),
      ),
    );
  }
}
