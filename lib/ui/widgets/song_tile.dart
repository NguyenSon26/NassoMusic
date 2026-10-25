import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/duration_formatter.dart';
import '../../models/song_model.dart';
import '../../providers/audio_player_provider.dart';
import '../../providers/library_provider.dart';
import 'song_options_bottom_sheet.dart';

class SongTile extends StatelessWidget {
  final SongModel song;
  final VoidCallback? onTap;
  final int? index;
  final bool showTrailingOptions;

  const SongTile({
    super.key,
    required this.song,
    this.onTap,
    this.index,
    this.showTrailingOptions = true,
  });

  @override
  Widget build(BuildContext context) {
    final playerProvider = context.watch<AudioPlayerProvider>();
    final libraryProvider = context.watch<LibraryProvider>();
    final isCurrent = playerProvider.currentSong?.id == song.id;
    final isPlaying = isCurrent && playerProvider.isPlaying;
    final isLiked = libraryProvider.isLiked(song.id);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? () => playerProvider.playSong(song),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              if (index != null) ...[
                SizedBox(
                  width: 24,
                  child: Text(
                    '${index! + 1}',
                    style: TextStyle(
                      color: isCurrent ? AppColors.brightCyan : AppColors.textMuted,
                      fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // Thumbnail
              Stack(
                alignment: Alignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      song.thumbnailUrl,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 52,
                        height: 52,
                        color: AppColors.surfaceLight,
                        child: const Icon(Icons.music_note, color: Colors.white38),
                      ),
                    ),
                  ),
                  if (isPlaying)
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.volume_up_rounded,
                        color: AppColors.brightCyan,
                        size: 26,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              // Title & Artist
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isCurrent ? AppColors.brightCyan : AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        if (song.duration.inSeconds > 0) ...[
                          const SizedBox(width: 6),
                          const Text('•', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                          const SizedBox(width: 6),
                          Text(
                            DurationFormatter.format(song.duration),
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // Favorite & Menu
              IconButton(
                icon: Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border,
                  size: 20,
                  color: isLiked ? AppColors.favorite : AppColors.textMuted,
                ),
                onPressed: () => libraryProvider.toggleLike(song),
              ),
              if (showTrailingOptions)
                IconButton(
                  icon: const Icon(Icons.more_vert, size: 20, color: AppColors.textMuted),
                  onPressed: () => SongOptionsBottomSheet.show(context, song),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
