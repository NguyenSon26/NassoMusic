import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../models/song_model.dart';
import '../../providers/audio_player_provider.dart';
import '../../services/youtube_music_service.dart';
import 'song_tile.dart';

class RelatedSongsSheet extends StatefulWidget {
  final SongModel song;

  const RelatedSongsSheet({super.key, required this.song});

  static Future<void> show(BuildContext context, SongModel song) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RelatedSongsSheet(song: song),
    );
  }

  @override
  State<RelatedSongsSheet> createState() => _RelatedSongsSheetState();
}

class _RelatedSongsSheetState extends State<RelatedSongsSheet> {
  final YoutubeMusicService _ytService = YoutubeMusicService();
  late Future<List<SongModel>> _relatedFuture;

  @override
  void initState() {
    super.initState();
    _loadRelated();
  }

  void _loadRelated() {
    _relatedFuture = _ytService.getRelatedSongs(widget.song.id, limit: 20);
  }

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerProvider>();
    final sheetHeight = MediaQuery.of(context).size.height * 0.72;

    return Container(
      height: sheetHeight,
      decoration: const BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: AppGradients.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bài hát liên quan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Gợi ý từ "${widget.song.title}"',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),

          // Related Songs List
          Expanded(
            child: FutureBuilder<List<SongModel>>(
              future: _relatedFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            color: AppColors.brightCyan,
                            strokeWidth: 2.5,
                          ),
                        ),
                        SizedBox(height: 14),
                        Text(
                          'Đang tìm các bài hát liên quan...',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  );
                }

                if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.queue_music_rounded, size: 52, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        const Text(
                          'Chưa tìm thấy bài hát liên quan',
                          style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.brightCyan),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.refresh_rounded, color: AppColors.brightCyan, size: 16),
                          label: const Text('Thử lại', style: TextStyle(color: AppColors.brightCyan, fontSize: 13)),
                          onPressed: () {
                            setState(() {
                              _loadRelated();
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }

                final relatedSongs = snapshot.data!;

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: relatedSongs.length,
                  itemBuilder: (context, index) {
                    final song = relatedSongs[index];
                    return SongTile(
                      song: song,
                      index: index,
                      onTap: () {
                        player.playSong(song, queue: relatedSongs, index: index);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Đang phát: ${song.title}'),
                            backgroundColor: AppColors.surfaceElevated,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
