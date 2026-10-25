import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/song_model.dart';
import '../models/playlist_model.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // --- LIKED SONGS ---

  List<SongModel> getLikedSongs() {
    final list = _prefs?.getStringList(AppConstants.keyLikedSongs) ?? [];
    return list.map((item) => SongModel.fromJson(jsonDecode(item))).toList();
  }

  Future<void> toggleLikedSong(SongModel song) async {
    final songs = getLikedSongs();
    final index = songs.indexWhere((s) => s.id == song.id);

    if (index >= 0) {
      songs.removeAt(index);
    } else {
      songs.insert(0, song.copyWith(isLiked: true));
    }

    final rawList = songs.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs?.setStringList(AppConstants.keyLikedSongs, rawList);
  }

  bool isSongLiked(String songId) {
    final songs = getLikedSongs();
    return songs.any((s) => s.id == songId);
  }

  // --- HISTORY ---

  List<SongModel> getHistory() {
    final list = _prefs?.getStringList(AppConstants.keyHistorySongs) ?? [];
    return list.map((item) => SongModel.fromJson(jsonDecode(item))).toList();
  }

  Future<void> addToHistory(SongModel song) async {
    final history = getHistory();
    history.removeWhere((s) => s.id == song.id);
    history.insert(0, song);

    // Keep max 100 history items
    if (history.length > 100) {
      history.removeRange(100, history.length);
    }

    final rawList = history.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs?.setStringList(AppConstants.keyHistorySongs, rawList);
  }

  // --- CUSTOM PLAYLISTS ---

  List<PlaylistModel> getPlaylists() {
    final list = _prefs?.getStringList(AppConstants.keyCustomPlaylists) ?? [];
    return list.map((item) => PlaylistModel.fromJson(jsonDecode(item))).toList();
  }

  Future<void> savePlaylists(List<PlaylistModel> playlists) async {
    final rawList = playlists.map((p) => jsonEncode(p.toJson())).toList();
    await _prefs?.setStringList(AppConstants.keyCustomPlaylists, rawList);
  }

  Future<void> createPlaylist(String name, {String description = ''}) async {
    final playlists = getPlaylists();
    final newPlaylist = PlaylistModel(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: description,
      songs: [],
    );
    playlists.insert(0, newPlaylist);
    await savePlaylists(playlists);
  }

  Future<void> addSongToPlaylist(String playlistId, SongModel song) async {
    final playlists = getPlaylists();
    final index = playlists.indexWhere((p) => p.id == playlistId);
    if (index >= 0) {
      final playlist = playlists[index];
      if (!playlist.songs.any((s) => s.id == song.id)) {
        final updatedSongs = List<SongModel>.from(playlist.songs)..add(song);
        playlists[index] = playlist.copyWith(
          songs: updatedSongs,
          coverUrl: playlist.coverUrl ?? song.thumbnailUrl,
        );
        await savePlaylists(playlists);
      }
    }
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    final playlists = getPlaylists();
    final index = playlists.indexWhere((p) => p.id == playlistId);
    if (index >= 0) {
      final playlist = playlists[index];
      final updatedSongs = List<SongModel>.from(playlist.songs)
        ..removeWhere((s) => s.id == songId);
      playlists[index] = playlist.copyWith(songs: updatedSongs);
      await savePlaylists(playlists);
    }
  }

  Future<void> deletePlaylist(String playlistId) async {
    final playlists = getPlaylists();
    playlists.removeWhere((p) => p.id == playlistId);
    await savePlaylists(playlists);
  }
}
