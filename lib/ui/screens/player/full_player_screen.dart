import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:nasso_music/core/theme/app_colors.dart';
import 'package:nasso_music/core/theme/app_gradients.dart';
import 'package:nasso_music/core/utils/duration_formatter.dart';
import 'package:nasso_music/providers/audio_player_provider.dart';
import 'package:nasso_music/providers/download_provider.dart';
import 'package:nasso_music/providers/library_provider.dart';
import 'package:nasso_music/providers/settings_provider.dart';
import 'package:nasso_music/ui/screens/player/queue_bottom_sheet.dart';
import 'package:nasso_music/ui/screens/player/lyrics_view.dart';
import 'package:nasso_music/ui/widgets/add_to_playlist_sheet.dart';
import 'package:nasso_music/ui/widgets/related_songs_sheet.dart';
import 'package:nasso_music/ui/widgets/song_artwork_widget.dart';
import 'package:nasso_music/ui/widgets/synced_video_player_view.dart';

class FullPlayerScreen extends StatefulWidget {
  const FullPlayerScreen({super.key});

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> {
  final ScrollController _scrollController = ScrollController();
  double? _dragValue;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToLyrics() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _showFullScreenLyrics(BuildContext context, song) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: LyricsView(
              song: song,
              isExpanded: true,
              onClose: () => Navigator.pop(ctx),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerProvider>();
    final song = player.currentSong;

    if (song == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: Text('Không có bài hát nào đang phát')),
      );
    }

    final libraryProvider = context.watch<LibraryProvider>();
    final settingsProvider = context.watch<SettingsProvider>();
    final isLiked = libraryProvider.isLiked(song.id);
    final isSavedSomewhere = libraryProvider.isSongSavedSomewhere(song.id);
    final duration = player.duration;
    final double maxDurationMs = duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Ambient blurred background (Offline supported)
          Positioned.fill(
            child: SongArtworkWidget(
              songId: song.id,
              thumbnailUrl: song.thumbnailUrl,
              borderRadius: 0,
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.background.withValues(alpha: 0.65),
                      AppColors.background.withValues(alpha: 0.85),
                      AppColors.background,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),

          // Content - Vertically Scrollable (Spotify-style)
          SafeArea(
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  // App Bar (Top Title tap -> Related Songs Sheet)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 36, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => RelatedSongsSheet.show(context, song),
                          behavior: HitTestBehavior.opaque,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'ĐANG PHÁT',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 10,
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(Icons.expand_more_rounded, size: 14, color: AppColors.brightCyan),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.mic_external_on_rounded,
                              color: AppColors.brightCyan,
                              size: 24,
                            ),
                            tooltip: 'Xem lời bài hát',
                            onPressed: _scrollToLyrics,
                          ),
                          IconButton(
                            icon: const Icon(Icons.queue_music_rounded, color: Colors.white),
                            onPressed: () => QueueBottomSheet.show(context),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Large Album Artwork OR Live MV Video Player
                  Center(
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.76,
                      height: MediaQuery.of(context).size.width * 0.76,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlue.withValues(alpha: 0.35),
                            blurRadius: 32,
                            offset: const Offset(0, 14),
                          ),
                          BoxShadow(
                            color: AppColors.accentPurple.withValues(alpha: 0.2),
                            blurRadius: 40,
                            offset: const Offset(0, 20),
                          ),
                        ],
                      ),
                      child: settingsProvider.videoModeEnabled
                          ? SyncedVideoPlayerView(
                              song: song,
                              borderRadius: 24,
                            )
                          : SongArtworkWidget(
                              songId: song.id,
                              thumbnailUrl: song.thumbnailUrl,
                              borderRadius: 24,
                              fit: BoxFit.cover,
                              iconSize: 80,
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Song Title & Artist & Action Buttons (Add to playlist & Download)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.3,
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
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.verified_rounded,
                                  color: AppColors.brightCyan,
                                  size: 15,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Offline Download Button
                      Consumer<DownloadProvider>(
                        builder: (context, downloadProvider, _) {
                          final isDownloaded = downloadProvider.isDownloaded(song.id);
                          final isDownloading = downloadProvider.isDownloading(song.id);
                          final progress = downloadProvider.getProgress(song.id) ?? 0.0;

                          if (isDownloading) {
                            return SizedBox(
                              width: 36,
                              height: 36,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: progress > 0 ? progress : null,
                                    color: AppColors.brightCyan,
                                    strokeWidth: 2.5,
                                  ),
                                  Text(
                                    '${(progress * 100).toInt()}%',
                                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            );
                          }

                          return IconButton(
                            icon: Icon(
                              isDownloaded ? Icons.download_done_rounded : Icons.download_rounded,
                              size: 26,
                              color: isDownloaded ? AppColors.brightCyan : Colors.white70,
                            ),
                            tooltip: isDownloaded ? 'Đã tải xuống ngoại tuyến' : 'Tải bài hát về máy',
                            onPressed: () async {
                              if (isDownloaded) {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    backgroundColor: AppColors.surfaceElevated,
                                    title: const Text('Xóa bài hát đã tải?', style: TextStyle(color: Colors.white)),
                                    content: Text('Xóa file tải ngoại tuyến của "${song.title}" khỏi thiết bị?', style: const TextStyle(color: AppColors.textSecondary)),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy', style: TextStyle(color: AppColors.textMuted))),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: const Text('Xóa', style: TextStyle(color: Colors.white)),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  await downloadProvider.deleteDownload(song.id);
                                }
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Đang tải "${song.title}" về máy...'),
                                    backgroundColor: AppColors.surfaceElevated,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                                try {
                                  await downloadProvider.downloadSong(song);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Đã tải thành công "${song.title}"!'),
                                        backgroundColor: AppColors.surfaceElevated,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Lỗi khi tải: $e'),
                                        backgroundColor: Colors.redAccent,
                                      ),
                                    );
                                  }
                                }
                              }
                            },
                          );
                        },
                      ),

                      // Add to Playlists & Favorites
                      IconButton(
                        icon: Icon(
                          (isLiked || isSavedSomewhere)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 28,
                          color: isLiked
                              ? AppColors.favorite
                              : (isSavedSomewhere ? AppColors.brightCyan : Colors.white70),
                        ),
                        tooltip: 'Thêm vào yêu thích hoặc playlist',
                        onPressed: () => AddToPlaylistSheet.show(context, song),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Interactive Progress Slider with Buffered Track (Isolated rebuilds)
                  ValueListenableBuilder<Duration>(
                    valueListenable: player.positionNotifier,
                    builder: (_, position, __) {
                      return ValueListenableBuilder<Duration>(
                        valueListenable: player.bufferedPositionNotifier,
                        builder: (_, buffered, __) {
                          final double currentPositionMs =
                              (_dragValue ?? position.inMilliseconds.toDouble()).clamp(0.0, maxDurationMs);
                          final double bufferedMs =
                              buffered.inMilliseconds.toDouble().clamp(0.0, maxDurationMs);
                          final Duration displayPosition = _dragValue != null
                              ? Duration(milliseconds: _dragValue!.toInt())
                              : position;

                          return Column(
                            children: [
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 4,
                                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
                                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
                                  activeTrackColor: AppColors.brightCyan,
                                  secondaryActiveTrackColor: Colors.white24,
                                  inactiveTrackColor: Colors.white12,
                                  thumbColor: Colors.white,
                                ),
                                child: Slider(
                                  value: currentPositionMs,
                                  secondaryTrackValue: bufferedMs,
                                  min: 0.0,
                                  max: maxDurationMs,
                                  onChanged: (val) {
                                    setState(() {
                                      _dragValue = val;
                                    });
                                  },
                                  onChangeEnd: (val) {
                                    player.seek(Duration(milliseconds: val.toInt()));
                                    setState(() {
                                      _dragValue = null;
                                    });
                                  },
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      DurationFormatter.format(displayPosition),
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                    Text(
                                      DurationFormatter.format(duration),
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  // Playback Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Shuffle Button
                      IconButton(
                        icon: Icon(
                          Icons.shuffle_rounded,
                          color: player.isShuffle ? AppColors.brightCyan : Colors.white54,
                          size: 26,
                        ),
                        onPressed: player.toggleShuffle,
                      ),

                      // Previous
                      IconButton(
                        icon: const Icon(
                          Icons.skip_previous_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                        onPressed: player.previous,
                      ),

                      // Play / Pause FAB
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppGradients.primary,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryBlue.withValues(alpha: 0.5),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: player.togglePlayPause,
                            customBorder: const CircleBorder(),
                            child: Center(
                              child: (player.isLoadingSong || player.isBuffering) && !player.isPlaying
                                  ? const SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : Icon(
                                      player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 40,
                                    ),
                            ),
                          ),
                        ),
                      ),

                      // Next
                      IconButton(
                        icon: const Icon(
                          Icons.skip_next_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                        onPressed: player.next,
                      ),

                      // Repeat Button
                      IconButton(
                        icon: Icon(
                          player.repeatMode == PlayerRepeatMode.one
                              ? Icons.repeat_one_rounded
                              : Icons.repeat_rounded,
                          color: player.repeatMode != PlayerRepeatMode.off
                              ? AppColors.brightCyan
                              : Colors.white54,
                          size: 26,
                        ),
                        onPressed: player.toggleRepeatMode,
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Capsule cue to lyrics
                  GestureDetector(
                    onTap: _scrollToLyrics,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.brightCyan),
                          SizedBox(width: 6),
                          Text(
                            'Cuộn xuống để xem lời bài hát',
                            style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // SPOTIFY-STYLE LYRICS SECTION (Requirement 2)
                  Container(
                    height: 520,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.brightCyan.withValues(alpha: 0.15)),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.brightCyan.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: LyricsView(
                        song: song,
                        onExpand: () => _showFullScreenLyrics(context, song),
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

