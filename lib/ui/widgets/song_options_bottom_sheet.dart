import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/song_model.dart';
import '../../providers/audio_player_provider.dart';
import '../../providers/download_provider.dart';
import '../../providers/library_provider.dart';
import 'add_to_playlist_sheet.dart';
import 'song_artwork_widget.dart';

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
    final downloadProvider = context.watch<DownloadProvider>();
    final libraryProvider = context.watch<LibraryProvider>();
    final isDownloaded = downloadProvider.isDownloaded(song.id);
    final isDownloading = downloadProvider.isDownloading(song.id);
    final isInHistory = libraryProvider.isInHistory(song.id);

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
                  SongArtworkWidget(
                    songId: song.id,
                    thumbnailUrl: song.thumbnailUrl,
                    width: 52,
                    height: 52,
                    borderRadius: 8,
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
              leading: const Icon(Icons.playlist_add_rounded, color: AppColors.brightCyan),
              title: const Text('Thêm vào Playlist hoặc Yêu thích', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                AddToPlaylistSheet.show(context, song);
              },
            ),
            ListTile(
              leading: Icon(
                isDownloaded ? Icons.download_done_rounded : Icons.download_rounded,
                color: isDownloaded ? AppColors.brightCyan : Colors.white70,
              ),
              title: Text(
                isDownloaded
                    ? 'Đã tải xuống (Xóa khỏi máy)'
                    : (isDownloading ? 'Đang tải về máy...' : 'Tải về để nghe ngoại tuyến'),
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              onTap: () async {
                Navigator.pop(context);
                if (isDownloaded) {
                  await downloadProvider.deleteDownload(song.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã xóa bản tải ngoại tuyến')),
                    );
                  }
                } else if (!isDownloading) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Đang tải "${song.title}" về máy...')),
                  );
                  try {
                    await downloadProvider.downloadSong(song);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Lỗi tải: $e'), backgroundColor: Colors.redAccent),
                      );
                    }
                  }
                }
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
            if (isInHistory)
              ListTile(
                leading: const Icon(Icons.history_toggle_off_rounded, color: Colors.orangeAccent),
                title: const Text('Xóa khỏi lịch sử nghe', style: TextStyle(color: Colors.orangeAccent, fontSize: 14)),
                onTap: () async {
                  Navigator.pop(context);
                  await libraryProvider.removeFromHistory(song.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Đã xóa bài hát khỏi lịch sử nghe'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

