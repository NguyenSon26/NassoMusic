import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/duration_formatter.dart';
import '../../models/song_model.dart';
import '../../providers/audio_player_provider.dart';
import '../../providers/library_provider.dart';
import 'song_artwork_widget.dart';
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
    final playState = context.select<AudioPlayerProvider, ({bool isCurrent, bool isPlaying})>(
      (p) => (
        isCurrent: p.currentSong?.id == song.id,
        isPlaying: p.currentSong?.id == song.id && p.isPlaying,
      ),
    );
    final isLiked = context.select<LibraryProvider, bool>((l) => l.isLiked(song.id));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: playState.isCurrent
            ? AppColors.brightCyan.withValues(alpha: 0.09)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap ?? () => context.read<AudioPlayerProvider>().playSong(song),
          onLongPress: () => SongOptionsBottomSheet.show(context, song),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: playState.isCurrent
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.brightCyan.withValues(alpha: 0.22),
                      width: 0.8,
                    ),
                  )
                : null,
            child: Row(
              children: [
                if (index != null) ...[
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${index! + 1}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: playState.isCurrent ? AppColors.brightCyan : AppColors.textMuted,
                        fontWeight: playState.isCurrent ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                // Thumbnail (Supports both local and cached network offline)
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SongArtworkWidget(
                      songId: song.id,
                      thumbnailUrl: song.thumbnailUrl,
                      width: 52,
                      height: 52,
                      borderRadius: 10,
                    ),
                    if (playState.isCurrent)
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          playState.isPlaying ? Icons.graphic_eq_rounded : Icons.pause_rounded,
                          color: AppColors.brightCyan,
                          size: 24,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 13),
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
                          color: playState.isCurrent ? AppColors.brightCyan : AppColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: playState.isCurrent ? FontWeight.bold : FontWeight.w500,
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
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          if (song.duration.inSeconds > 0) ...[
                            const SizedBox(width: 6),
                            const Text('•', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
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
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 20,
                    color: isLiked ? AppColors.favorite : AppColors.textMuted,
                  ),
                  onPressed: () => context.read<LibraryProvider>().toggleLike(song),
                ),
                if (showTrailingOptions)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.textMuted),
                    onPressed: () => SongOptionsBottomSheet.show(context, song),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
