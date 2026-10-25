import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:audio_service/audio_service.dart';
import '../models/song_model.dart';
import '../services/audio_player_handler.dart';
import '../services/youtube_music_service.dart';
import '../services/storage_service.dart';

enum PlayerRepeatMode { off, all, one }

class AudioPlayerProvider extends ChangeNotifier {
  final AudioPlayerHandler _handler;
  final YoutubeMusicService _ytService = YoutubeMusicService();
  final StorageService _storageService = StorageService();

  SongModel? _currentSong;
  List<SongModel> _queue = [];
  int _currentIndex = 0;

  bool _isLoadingSong = false;
  String? _errorMessage;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration _bufferedPosition = Duration.zero;

  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isShuffle = false;
  PlayerRepeatMode _repeatMode = PlayerRepeatMode.off;

  StreamSubscription? _playbackStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;
  StreamSubscription? _bufferedPositionSub;

  SongModel? get currentSong => _currentSong;
  List<SongModel> get queue => _queue;
  int get currentIndex => _currentIndex;
  bool get isLoadingSong => _isLoadingSong;
  String? get errorMessage => _errorMessage;

  Duration get position => _position;
  Duration get duration => _duration;
  Duration get bufferedPosition => _bufferedPosition;

  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get isShuffle => _isShuffle;
  PlayerRepeatMode get repeatMode => _repeatMode;
  bool get hasCurrentSong => _currentSong != null;

  AudioPlayerProvider(this._handler) {
    _initListeners();
    _handler.onNextRequested = next;
    _handler.onPreviousRequested = previous;
  }

  void _initListeners() {
    _playbackStateSub = _handler.playbackState.listen((state) {
      _isPlaying = state.playing;
      _isBuffering = state.processingState == AudioProcessingState.buffering;
      notifyListeners();
    });

    _positionSub = _handler.player.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    });

    _durationSub = _handler.player.durationStream.listen((dur) {
      if (dur != null) {
        _duration = dur;
        notifyListeners();
      }
    });

    _bufferedPositionSub = _handler.player.bufferedPositionStream.listen((buf) {
      _bufferedPosition = buf;
      notifyListeners();
    });
  }

  /// Start playing a song, optionally with a queue and start index
  Future<void> playSong(SongModel song, {List<SongModel>? queue, int? index}) async {
    _errorMessage = null;
    _isLoadingSong = true;
    _currentSong = song;

    if (queue != null && queue.isNotEmpty) {
      _queue = List.from(queue);
      _currentIndex = index ?? _queue.indexWhere((s) => s.id == song.id);
      if (_currentIndex < 0) _currentIndex = 0;
    } else if (_queue.isEmpty || !_queue.any((s) => s.id == song.id)) {
      _queue = [song];
      _currentIndex = 0;
    } else {
      _currentIndex = _queue.indexWhere((s) => s.id == song.id);
    }

    notifyListeners();

    try {
      // 1. Resolve direct audio stream URL (Ad-free)
      String? streamUrl = song.audioUrl;
      if (streamUrl == null || streamUrl.isEmpty) {
        streamUrl = await _ytService.getAudioStreamUrl(song.id);
      }

      if (streamUrl == null || streamUrl.isEmpty) {
        throw Exception('Không thể lấy luồng âm thanh bài hát');
      }

      _currentSong = song.copyWith(audioUrl: streamUrl);

      // 2. Play with AudioPlayerHandler
      await _handler.setSongSource(streamUrl, _currentSong!.toMediaItem());
      await _handler.play();

      // 3. Save to history
      await _storageService.addToHistory(_currentSong!);

      _isLoadingSong = false;
      notifyListeners();

      // Auto-fetch related songs for smart queue if queue is small
      if (_queue.length <= 2) {
        _fetchAndAppendRecommendations(song.id);
      }
    } catch (e) {
      print('Error playing song: $e');
      _isLoadingSong = false;
      _errorMessage = 'Không thể phát bài hát: $e';
      notifyListeners();
    }
  }

  Future<void> _fetchAndAppendRecommendations(String videoId) async {
    try {
      final related = await _ytService.getRelatedSongs(videoId, limit: 10);
      if (related.isNotEmpty) {
        final existingIds = _queue.map((s) => s.id).toSet();
        final newSongs = related.where((s) => !existingIds.contains(s.id)).toList();
        _queue.addAll(newSongs);
        notifyListeners();
      }
    } catch (e) {
      print('Auto recommendation error: $e');
    }
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await _handler.pause();
    } else {
      await _handler.play();
    }
  }

  Future<void> seek(Duration pos) async {
    await _handler.seek(pos);
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;

    if (_repeatMode == PlayerRepeatMode.one) {
      await seek(Duration.zero);
      await _handler.play();
      return;
    }

    if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
      await playSong(_queue[_currentIndex]);
    } else if (_repeatMode == PlayerRepeatMode.all) {
      _currentIndex = 0;
      await playSong(_queue[_currentIndex]);
    } else {
      // Near end of queue, try auto radio recommendation
      if (_currentSong != null) {
        final related = await _ytService.getRelatedSongs(_currentSong!.id, limit: 5);
        if (related.isNotEmpty) {
          _queue.addAll(related);
          _currentIndex++;
          await playSong(_queue[_currentIndex]);
          return;
        }
      }
      await _handler.stop();
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    if (_position.inSeconds > 4) {
      // If played for more than 4 seconds, restart current track
      await seek(Duration.zero);
      return;
    }

    if (_currentIndex > 0) {
      _currentIndex--;
      await playSong(_queue[_currentIndex]);
    } else {
      await seek(Duration.zero);
    }
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    _handler.setShuffleMode(
      _isShuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    );
    notifyListeners();
  }

  void toggleRepeatMode() {
    switch (_repeatMode) {
      case PlayerRepeatMode.off:
        _repeatMode = PlayerRepeatMode.all;
        _handler.setRepeatMode(AudioServiceRepeatMode.all);
        break;
      case PlayerRepeatMode.all:
        _repeatMode = PlayerRepeatMode.one;
        _handler.setRepeatMode(AudioServiceRepeatMode.one);
        break;
      case PlayerRepeatMode.one:
        _repeatMode = PlayerRepeatMode.off;
        _handler.setRepeatMode(AudioServiceRepeatMode.none);
        break;
    }
    notifyListeners();
  }

  void addToQueue(SongModel song) {
    _queue.add(song);
    notifyListeners();
  }

  void playNext(SongModel song) {
    if (_queue.isEmpty) {
      playSong(song);
    } else {
      _queue.insert(_currentIndex + 1, song);
      notifyListeners();
    }
  }

  void removeFromQueue(int index) {
    if (index >= 0 && index < _queue.length) {
      _queue.removeAt(index);
      if (index < _currentIndex) {
        _currentIndex--;
      }
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _playbackStateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _bufferedPositionSub?.cancel();
    super.dispose();
  }
}
