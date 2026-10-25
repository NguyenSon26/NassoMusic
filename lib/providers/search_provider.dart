import 'package:flutter/foundation.dart';
import '../models/song_model.dart';
import '../services/youtube_music_service.dart';

class SearchProvider extends ChangeNotifier {
  final YoutubeMusicService _ytService = YoutubeMusicService();

  List<SongModel> _results = [];
  bool _isLoading = false;
  String _currentQuery = '';
  String? _errorMessage;

  List<SongModel> get results => _results;
  bool get isLoading => _isLoading;
  String get currentQuery => _currentQuery;
  String? get errorMessage => _errorMessage;

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _results = [];
      _currentQuery = '';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _currentQuery = trimmed;
    _errorMessage = null;
    notifyListeners();

    try {
      _results = await _ytService.searchSongs(trimmed, limit: 30);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Lỗi tìm kiếm: $e';
      notifyListeners();
    }
  }

  void clearSearch() {
    _results = [];
    _currentQuery = '';
    _errorMessage = null;
    notifyListeners();
  }
}
