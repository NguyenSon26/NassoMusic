import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:audio_service/audio_service.dart';
import 'package:path_provider/path_provider.dart';
import '../models/song_model.dart';
import '../services/audio_player_handler.dart';
import '../services/youtube_music_service.dart';
import '../services/storage_service.dart';
import '../services/local_audio_proxy.dart';
import '../services/network_service.dart';

enum PlayerRepeatMode { off, all, one }

class AudioPlayerProvider extends ChangeNotifier {
  final AudioPlayerHandler _handler;
  final YoutubeMusicService _ytService = YoutubeMusicService();
  final StorageService _storageService = StorageService();
  final Random _random = Random();

  SongModel? _currentSong;
  List<SongModel> _queue = [];
  int _currentIndex = 0;

  bool _isLoadingSong = false;
  String? _errorMessage;
  int _playToken = 0;

  // High-frequency playback progress isolated in ValueNotifiers so sliders/lyrics
  // update smoothly at 60fps without rebuilding the entire widget tree 5 times/sec.
  final ValueNotifier<Duration> positionNotifier = ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<Duration> bufferedPositionNotifier = ValueNotifier<Duration>(Duration.zero);
  Duration _duration = Duration.zero;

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

  Duration get position => positionNotifier.value;
  Duration get duration => _duration > Duration.zero ? _duration : (_currentSong?.duration ?? Duration.zero);
  Duration get bufferedPosition => bufferedPositionNotifier.value;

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
      final playing = state.playing;
      final buffering = state.processingState == AudioProcessingState.buffering;
      if (playing != _isPlaying || buffering != _isBuffering) {
        _isPlaying = playing;
        _isBuffering = buffering;
        notifyListeners();
      }
    });

    _positionSub = _handler.player.positionStream.listen((pos) {
      if (pos != positionNotifier.value) {
        positionNotifier.value = pos;
      }
    });

    _durationSub = _handler.player.durationStream.listen((dur) {
      if (dur != null && dur != _duration) {
        _duration = dur;
        notifyListeners();
      }
    });

    _bufferedPositionSub = _handler.player.bufferedPositionStream.listen((buf) {
      if (buf != bufferedPositionNotifier.value) {
        bufferedPositionNotifier.value = buf;
      }
    });
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Start playing a song, optionally with a queue and start index
  Future<void> playSong(SongModel song, {List<SongModel>? queue, int? index}) async {
    final token = ++_playToken;

    _errorMessage = null;
    _isLoadingSong = true;
    _currentSong = song;
    _duration = song.duration;
    positionNotifier.value = Duration.zero;
    bufferedPositionNotifier.value = Duration.zero;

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
      // 1. Check if song has localFilePath or is in downloaded songs
      String? playUrl;
      if (song.localFilePath != null && File(song.localFilePath!).existsSync()) {
        playUrl = song.localFilePath!;
        _currentSong = song;
      } else {
        await _storageService.init();
        if (token != _playToken) return;
        final downloaded = _storageService.getDownloadedSongs().where((s) => s.id == song.id).firstOrNull;
        if (downloaded != null && downloaded.localFilePath != null && File(downloaded.localFilePath!).existsSync()) {
          playUrl = downloaded.localFilePath!;
          _currentSong = downloaded;
        } else {
          try {
            final docDir = await getApplicationDocumentsDirectory();
            final localFile = File('${docDir.path}/downloads/${song.id}.m4a');
            if (await localFile.exists()) {
              playUrl = localFile.path;
              _currentSong = song.copyWith(localFilePath: localFile.path);
            }
          } catch (_) {}
        }
      }

      if (token != _playToken) return;

      // If not local, verify network connection & ensure proxy is active
      if (playUrl == null) {
        final isOnline = await NetworkService().hasInternetConnection();
        if (token != _playToken) return;
        if (!isOnline) {
          _isLoadingSong = false;
          _errorMessage = 'Bài hát "${song.title}" chưa được tải về máy. Vui lòng kết nối Internet để nghe!';
          notifyListeners();
          return;
        }

        await LocalAudioProxy().ensureRunning();
        if (token != _playToken) return;

        // Resolve stream via LocalAudioProxy (handles YouTube bot detection, headers & 403 retries)
        playUrl = LocalAudioProxy().getStreamUrl(song.id);
        _currentSong = song.copyWith(audioUrl: playUrl);
      }

      // 2. Play with AudioPlayerHandler (supports both local files and network streams)
      await _handler.setSongSource(
        playUrl,
        _currentSong!.toMediaItem(),
      );
      if (token != _playToken) return;

      await _handler.play();
      if (token != _playToken) return;

      // 3. Save to history (triggers automatic live refresh in LibraryProvider)
      await _storageService.addToHistory(_currentSong!);
      if (token != _playToken) return;

      _isLoadingSong = false;
      notifyListeners();

      // Auto-fetch related songs for smart queue if queue is small and we are online
      if (_queue.length <= 2 && await NetworkService().hasInternetConnection()) {
        if (token == _playToken) {
          _fetchAndAppendRecommendations(song.id);
        }
      }
    } catch (e) {
      if (token != _playToken) return; // Ignore aborted playback caused by rapid track switch
      print('Error playing song: $e');
      _isLoadingSong = false;
      _errorMessage = 'Không thể phát bài hát này. Vui lòng thử lại hoặc chọn bài khác.';
      notifyListeners();
    }
  }

  Future<void> _fetchAndAppendRecommendations(String videoId) async {
    try {
      final related = await _ytService.getRelatedSongs(videoId, limit: 10);
      if (related.isNotEmpty) {
        final existingIds = _queue.map((s) => s.id).toSet();
        final newSongs = related.where((s) => !existingIds.contains(s.id)).toList();
        if (newSongs.isNotEmpty) {
          _queue.addAll(newSongs);
          notifyListeners();
        }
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
    positionNotifier.value = pos;
    await _handler.seek(pos);
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;

    if (_repeatMode == PlayerRepeatMode.one) {
      await seek(Duration.zero);
      await _handler.play();
      return;
    }

    if (_isShuffle && _queue.length > 1) {
      int nextIdx;
      do {
        nextIdx = _random.nextInt(_queue.length);
      } while (nextIdx == _currentIndex);
      _currentIndex = nextIdx;
      await playSong(_queue[_currentIndex]);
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
      if (_currentSong != null && await NetworkService().hasInternetConnection()) {
        final related = await _ytService.getRelatedSongs(_currentSong!.id, limit: 5);
        if (related.isNotEmpty) {
          final existingIds = _queue.map((s) => s.id).toSet();
          final fresh = related.where((s) => !existingIds.contains(s.id)).toList();
          if (fresh.isNotEmpty) {
            _queue.addAll(fresh);
            _currentIndex++;
            await playSong(_queue[_currentIndex]);
            return;
          }
        }
      }
      await _handler.stop();
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    if (position.inSeconds > 4) {
      // If played for more than 4 seconds, restart current track
      await seek(Duration.zero);
      return;
    }

    if (_currentIndex > 0) {
      _currentIndex--;
      await playSong(_queue[_currentIndex]);
    } else if (_repeatMode == PlayerRepeatMode.all && _queue.length > 1) {
      _currentIndex = _queue.length - 1;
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
    positionNotifier.dispose();
    bufferedPositionNotifier.dispose();
    super.dispose();
  }
}
