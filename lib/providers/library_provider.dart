import 'package:flutter/foundation.dart';
import '../models/song_model.dart';
import '../models/playlist_model.dart';
import '../services/storage_service.dart';

class LibraryProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();

  List<SongModel> _likedSongs = [];
  List<SongModel> _historySongs = [];
  List<PlaylistModel> _playlists = [];

  List<SongModel> get likedSongs => _likedSongs;
  List<SongModel> get historySongs => _historySongs;
  List<PlaylistModel> get playlists => _playlists;

  LibraryProvider() {
    loadData();
  }

  Future<void> loadData() async {
    await _storageService.init();
    _likedSongs = _storageService.getLikedSongs();
    _historySongs = _storageService.getHistory();
    _playlists = _storageService.getPlaylists();
    notifyListeners();
  }

  bool isLiked(String songId) {
    return _likedSongs.any((s) => s.id == songId);
  }

  Future<void> toggleLike(SongModel song) async {
    await _storageService.toggleLikedSong(song);
    _likedSongs = _storageService.getLikedSongs();
    notifyListeners();
  }

  Future<void> refreshHistory() async {
    _historySongs = _storageService.getHistory();
    notifyListeners();
  }

  Future<void> createPlaylist(String name, {String description = ''}) async {
    await _storageService.createPlaylist(name, description: description);
    _playlists = _storageService.getPlaylists();
    notifyListeners();
  }

  Future<void> addSongToPlaylist(String playlistId, SongModel song) async {
    await _storageService.addSongToPlaylist(playlistId, song);
    _playlists = _storageService.getPlaylists();
    notifyListeners();
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    await _storageService.removeSongFromPlaylist(playlistId, songId);
    _playlists = _storageService.getPlaylists();
    notifyListeners();
  }

  Future<void> deletePlaylist(String playlistId) async {
    await _storageService.deletePlaylist(playlistId);
    _playlists = _storageService.getPlaylists();
    notifyListeners();
  }
}
