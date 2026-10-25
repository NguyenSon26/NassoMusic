import 'package:flutter_test/flutter_test.dart';
import 'package:nasso_music/models/song_model.dart';
import 'package:nasso_music/models/playlist_model.dart';
import 'package:nasso_music/core/utils/duration_formatter.dart';
import 'package:nasso_music/core/constants/app_constants.dart';

void main() {
  group('SongModel Tests', () {
    test('SongModel should serialize and deserialize correctly', () {
      final song = SongModel(
        id: 'test_123',
        title: 'Bầu Trời Mới',
        artist: 'Da LAB',
        duration: const Duration(minutes: 3, seconds: 45),
        thumbnailUrl: 'https://example.com/thumb.jpg',
        isLiked: true,
      );

      final json = song.toJson();
      final fromJson = SongModel.fromJson(json);

      expect(fromJson.id, 'test_123');
      expect(fromJson.title, 'Bầu Trời Mới');
      expect(fromJson.artist, 'Da LAB');
      expect(fromJson.duration.inSeconds, 225);
      expect(fromJson.thumbnailUrl, 'https://example.com/thumb.jpg');
      expect(fromJson.isLiked, true);
    });

    test('SongModel toMediaItem should create valid AudioService MediaItem', () {
      final song = SongModel(
        id: 'vid_999',
        title: 'Nàng Thơ',
        artist: 'Hoàng Dũng',
        duration: const Duration(minutes: 4, seconds: 12),
        thumbnailUrl: 'https://example.com/nangtho.jpg',
      );

      final mediaItem = song.toMediaItem();
      expect(mediaItem.id, 'vid_999');
      expect(mediaItem.title, 'Nàng Thơ');
      expect(mediaItem.artist, 'Hoàng Dũng');
      expect(mediaItem.album, 'NassoMusic');
      expect(mediaItem.duration?.inSeconds, 252);
    });
  });

  group('PlaylistModel Tests', () {
    test('PlaylistModel should store and manage songs correctly', () {
      final song = SongModel(
        id: 'song_1',
        title: 'Test Song',
        artist: 'Test Artist',
        duration: const Duration(minutes: 2),
        thumbnailUrl: '',
      );

      final playlist = PlaylistModel(
        id: 'pl_01',
        name: 'Nhạc Chill Buổi Tối',
        description: 'Tuyển tập thư giãn',
        songs: [song],
      );

      expect(playlist.songs.length, 1);
      expect(playlist.name, 'Nhạc Chill Buổi Tối');

      final json = playlist.toJson();
      final reconstructed = PlaylistModel.fromJson(json);

      expect(reconstructed.id, 'pl_01');
      expect(reconstructed.name, 'Nhạc Chill Buổi Tối');
      expect(reconstructed.songs.length, 1);
      expect(reconstructed.songs.first.title, 'Test Song');
    });
  });

  group('DurationFormatter Tests', () {
    test('Duration format should handle minutes and seconds', () {
      expect(DurationFormatter.format(const Duration(seconds: 45)), '0:45');
      expect(DurationFormatter.format(const Duration(minutes: 3, seconds: 5)), '3:05');
      expect(DurationFormatter.format(const Duration(minutes: 12, seconds: 34)), '12:34');
      expect(DurationFormatter.format(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    });
  });

  group('AppConstants Tests', () {
    test('App name should be NassoMusic and genres defined', () {
      expect(AppConstants.appName, 'NassoMusic');
      expect(AppConstants.genres.isNotEmpty, true);
    });
  });
}
