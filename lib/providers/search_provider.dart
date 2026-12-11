import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/song_model.dart';
import '../services/download_service.dart';
import '../services/network_service.dart';
import '../services/youtube_music_service.dart';

class SearchProvider extends ChangeNotifier {
  final YoutubeMusicService _ytService = YoutubeMusicService();

  List<SongModel> _results = [];
  List<String> _suggestions = [];
  bool _isLoading = false;
  String _currentQuery = '';
  String _activeSearchQuery = '';
  String? _errorMessage;
  Timer? _debounceTimer;
  int _searchToken = 0;

  List<SongModel> get results => _results;
  List<String> get suggestions => _suggestions;
  bool get isLoading => _isLoading;
  String get currentQuery => _currentQuery;
  String get activeSearchQuery => _activeSearchQuery;
  String? get errorMessage => _errorMessage;

  /// Called on every keystroke in search box to dynamically update results & suggestions
  void onQueryChanged(String query) {
    final trimmed = query.replaceAll('%20', ' ').trim();
    if (trimmed.isEmpty) {
      clearSearch();
      return;
    }

    final token = ++_searchToken;
    _currentQuery = trimmed;
    _activeSearchQuery = trimmed;
    _errorMessage = null;
    _isLoading = true; // Prevent premature "Not found" flash during debounce window
    notifyListeners();

    // Fetch instant matching search suggestions from YouTube
    _ytService.getQuerySuggestions(trimmed).then((sug) {
      if (token == _searchToken && _currentQuery == trimmed) {
        _suggestions = sug;
        notifyListeners();
      }
    });

    // Debounce search execution (350ms) to ensure smooth typing without spamming network
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      _executeSearch(trimmed, token: token, displayQuery: trimmed);
    });
  }

  Future<void> search(String query, {String? displayQuery}) async {
    _debounceTimer?.cancel();
    final trimmed = query.replaceAll('%20', ' ').trim();
    if (trimmed.isEmpty) {
      clearSearch();
      return;
    }

    final token = ++_searchToken;
    _activeSearchQuery = trimmed;
    _currentQuery = (displayQuery != null && displayQuery.trim().isNotEmpty)
        ? displayQuery.trim()
        : trimmed;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await _executeSearch(trimmed, token: token, displayQuery: _currentQuery);
  }

  Future<void> retryLastSearch() async {
    if (_activeSearchQuery.isNotEmpty) {
      await search(_activeSearchQuery, displayQuery: _currentQuery);
    } else if (_currentQuery.isNotEmpty) {
      await search(_currentQuery);
    }
  }

  Future<void> _executeSearch(
    String trimmed, {
    required int token,
    required String displayQuery,
  }) async {
    if (token != _searchToken) return;

    try {
      final isOnline = await NetworkService().hasInternetConnection();
      if (token != _searchToken) return;

      if (!isOnline) {
        final downloaded = await DownloadService().getDownloadedSongs();
        if (token != _searchToken) return;
        final lower = trimmed.toLowerCase();
        _results = downloaded
            .where((s) =>
                s.title.toLowerCase().contains(lower) ||
                s.artist.toLowerCase().contains(lower))
            .toList();
        _errorMessage = 'Thiết bị đang ngoại tuyến. Hãy kiểm tra kết nối mạng.';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final found = await _ytService.searchSongs(trimmed, limit: 30);
      if (token != _searchToken) return;

      _results = found;
      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      if (token != _searchToken) return;
      try {
        final downloaded = await DownloadService().getDownloadedSongs();
        final lower = trimmed.toLowerCase();
        _results = downloaded
            .where((s) =>
                s.title.toLowerCase().contains(lower) ||
                s.artist.toLowerCase().contains(lower))
            .toList();
      } catch (_) {}
      if (token != _searchToken) return;
      _isLoading = false;
      if (_results.isEmpty) {
        _errorMessage = 'Lỗi kết nối tìm kiếm, vui lòng thử lại.';
      }
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchToken++;
    _debounceTimer?.cancel();
    _results = [];
    _suggestions = [];
    _currentQuery = '';
    _activeSearchQuery = '';
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
