import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

class AudioPlayerHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _player = AudioPlayer();

  AudioPlayer get player => _player;

  // Optional callbacks for queue control
  Future<void> Function()? onNextRequested;
  Future<void> Function()? onPreviousRequested;

  AudioPlayerHandler() {
    _initStreams();
  }

  void _initStreams() {
    // Pipe JustAudio playback state events into AudioService playbackState
    _player.playbackEventStream.listen((PlaybackEvent event) {
      final playing = _player.playing;
      playbackState.add(
        playbackState.value.copyWith(
          controls: [
            MediaControl.skipToPrevious,
            if (playing) MediaControl.pause else MediaControl.play,
            MediaControl.skipToNext,
            MediaControl.stop,
          ],
          systemActions: const {
            MediaAction.seek,
            MediaAction.seekForward,
            MediaAction.seekBackward,
          },
          androidCompactActionIndices: const [0, 1, 2],
          processingState: const {
            ProcessingState.idle: AudioProcessingState.idle,
            ProcessingState.loading: AudioProcessingState.loading,
            ProcessingState.buffering: AudioProcessingState.buffering,
            ProcessingState.ready: AudioProcessingState.ready,
            ProcessingState.completed: AudioProcessingState.completed,
          }[_player.processingState]!,
          playing: playing,
          updatePosition: _player.position,
          bufferedPosition: _player.bufferedPosition,
          speed: _player.speed,
          queueIndex: event.currentIndex,
        ),
      );
    });

    // Listen to player state for completion to advance track
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        if (onNextRequested != null) {
          onNextRequested!();
        }
      }
    });
  }

  Future<void> setSongSource(
    String url,
    MediaItem item, {
    List<String>? alternativeUrls,
  }) async {
    try {
      mediaItem.add(item);
    } catch (e) {
      print('Error updating mediaItem: $e');
    }
    final urlsToTry = [url, if (alternativeUrls != null) ...alternativeUrls];

    // Cleanly stop any existing playback before loading new source.
    // This flushes ExoPlayer's AudioTrack and resets audio clocks,
    // completely preventing audio buffer overlaps and distortion crackling.
    try {
      if (_player.playing) {
        await _player.pause();
      }
      await _player.stop();
    } catch (_) {}

    Object? lastError;
    for (final streamUrl in urlsToTry) {
      try {
        final AudioSource source;
        if (streamUrl.startsWith('http://') || streamUrl.startsWith('https://')) {
          source = AudioSource.uri(
            Uri.parse(streamUrl),
            tag: item,
          );
        } else {
          source = AudioSource.file(
            streamUrl,
            tag: item,
          );
        }

        await _player.setAudioSource(
          source,
          preload: true,
        );
        return; // Successfully set audio source!
      } catch (e) {
        print('Error setting audio source ($streamUrl): $e');
        lastError = e;
      }
    }

    if (lastError != null) {
      throw lastError;
    }
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    await _player.stop();
    return super.stop();
  }

  @override
  Future<void> skipToNext() async {
    if (onNextRequested != null) {
      await onNextRequested!();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (onPreviousRequested != null) {
      await onPreviousRequested!();
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    // AudioPlayerHandler loads one AudioSource at a time; queue advancement is managed
    // by AudioPlayerProvider.next(). Only enable just_audio LoopMode.one for repeat-one
    // so repeat-all properly completes and advances through the entire queue.
    switch (repeatMode) {
      case AudioServiceRepeatMode.one:
        await _player.setLoopMode(LoopMode.one);
        break;
      case AudioServiceRepeatMode.none:
      case AudioServiceRepeatMode.all:
      case AudioServiceRepeatMode.group:
        await _player.setLoopMode(LoopMode.off);
        break;
    }
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enable = shuffleMode != AudioServiceShuffleMode.none;
    await _player.setShuffleModeEnabled(enable);
  }
}
