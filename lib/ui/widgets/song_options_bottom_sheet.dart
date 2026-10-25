import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/song_model.dart';
import '../../providers/audio_player_provider.dart';
import '../../providers/library_provider.dart';

class SongOptionsBottomSheet extends StatelessWidget {
  final SongModel song;

  const SongOptionsBottomSheet({super.key, required this.song});

  static void show(BuildContext context, SongModel song) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SongOptionsBottomSheet(song: song),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playerProvider = context.read<AudioPlayerProvider>();
    final libraryProvider = context.watch<LibraryProvider>();
    final isLiked = libraryProvider.isLiked(song.id);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Song Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      song.thumbnailUrl,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 52,
                        height: 52,
                        color: AppColors.surfaceLight,
                        child: const Icon(Icons.music_note, color: Colors.white54),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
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
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10, height: 28),
            // Actions
            ListTile(
              leading: Icon(
                isLiked ? Icons.favorite : Icons.favorite_border,
                color: isLiked ? AppColors.favorite : Colors.white70,
              ),
              title: Text(
                isLiked ? 'Đã yêu thích (Bỏ thích)' : 'Thêm vào Bài hát đã thích',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              onTap: () {
                libraryProvider.toggleLike(song);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isLiked ? 'Đã bỏ khỏi danh sách yêu thích' : 'Đã thêm vào Bài hát yêu thích',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_play, color: Colors.white70),
              title: const Text('Phát bài này kế tiếp', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                playerProvider.playNext(song);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Sẽ phát kế tiếp'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.queue_music, color: Colors.white70),
              title: const Text('Thêm vào cuối danh sách chờ', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                playerProvider.addToQueue(song);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã thêm vào danh sách phát'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add, color: Colors.white70),
              title: const Text('Thêm vào Playlist của bạn', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                Navigator.pop(context);
                _showAddToPlaylistDialog(context, song);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddToPlaylistDialog(BuildContext context, SongModel song) {
    showDialog(
      context: context,
      builder: (ctx) {
        final libProvider = ctx.watch<LibraryProvider>();
        final playlists = libProvider.playlists;

        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Chọn Playlist', style: TextStyle(color: Colors.white)),
          content: playlists.isEmpty
              ? const Text(
                  'Bạn chưa có playlist nào. Hãy tạo playlist mới trong Thư viện!',
                  style: TextStyle(color: AppColors.textSecondary),
                )
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (c, idx) {
                      final pl = playlists[idx];
                      return ListTile(
                        leading: const Icon(Icons.queue_music, color: AppColors.brightCyan),
                        title: Text(pl.name, style: const TextStyle(color: Colors.white)),
                        subtitle: Text('${pl.songs.length} bài hát', style: const TextStyle(color: AppColors.textMuted)),
                        onTap: () {
                          libProvider.addSongToPlaylist(pl.id, song);
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Đã thêm vào "${pl.name}"'),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đóng', style: TextStyle(color: AppColors.brightCyan)),
            ),
          ],
        );
      },
    );
  }
}

