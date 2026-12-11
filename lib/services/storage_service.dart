import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/song_model.dart';
import '../models/playlist_model.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;
  final ValueNotifier<int> historyVersion = ValueNotifier<int>(0);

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
    historyVersion.value++;
  }

  Future<void> removeFromHistory(String songId) async {
    final history = getHistory();
    history.removeWhere((s) => s.id == songId);
    final rawList = history.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs?.setStringList(AppConstants.keyHistorySongs, rawList);
    historyVersion.value++;
  }

  Future<void> trimHistory({int keepCount = 10}) async {
    final history = getHistory();
    if (history.length <= keepCount) return;
    final trimmed = history.take(keepCount).toList();
    final rawList = trimmed.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs?.setStringList(AppConstants.keyHistorySongs, rawList);
    historyVersion.value++;
  }

  Future<void> clearHistory() async {
    await _prefs?.remove(AppConstants.keyHistorySongs);
    historyVersion.value++;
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

  // --- DOWNLOADED SONGS (OFFLINE) ---

  List<SongModel> getDownloadedSongs() {
    final list = _prefs?.getStringList(AppConstants.keyDownloadedSongs) ?? [];
    return list.map((item) => SongModel.fromJson(jsonDecode(item))).toList();
  }

  Future<void> saveDownloadedSong(SongModel song) async {
    final list = getDownloadedSongs();
    final index = list.indexWhere((s) => s.id == song.id);
    if (index >= 0) {
      list[index] = song;
    } else {
      list.insert(0, song);
    }
    final rawList = list.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs?.setStringList(AppConstants.keyDownloadedSongs, rawList);
  }

  Future<void> removeDownloadedSong(String songId) async {
    final list = getDownloadedSongs();
    list.removeWhere((s) => s.id == songId);
    final rawList = list.map((s) => jsonEncode(s.toJson())).toList();
    await _prefs?.setStringList(AppConstants.keyDownloadedSongs, rawList);
  }

  bool isSongDownloaded(String songId) {
    final list = getDownloadedSongs();
    return list.any((s) => s.id == songId);
  }
}
