import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../core/theme/app_colors.dart';
import '../../models/song_model.dart';
import '../../providers/audio_player_provider.dart';
import '../../services/local_audio_proxy.dart';
import '../../services/network_service.dart';
import 'song_artwork_widget.dart';

class SyncedVideoPlayerView extends StatefulWidget {
  final SongModel song;
  final double borderRadius;

  const SyncedVideoPlayerView({
    super.key,
    required this.song,
    this.borderRadius = 24,
  });

  @override
  State<SyncedVideoPlayerView> createState() => _SyncedVideoPlayerViewState();
}

class _SyncedVideoPlayerViewState extends State<SyncedVideoPlayerView> {
  AudioPlayerProvider? _player;
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;
  DateTime _lastSeekSync = DateTime.fromMillisecondsSinceEpoch(0);
  int _initToken = 0;

  @override
  void initState() {
    super.initState();
    _player = context.read<AudioPlayerProvider>();
    _player!.positionNotifier.addListener(_onAudioPositionTick);
    _initVideoController();
  }

  @override
  void didUpdateWidget(covariant SyncedVideoPlayerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id) {
      _disposeController();
      _initVideoController();
    }
  }

  @override
  void dispose() {
    _initToken++;
    _player?.positionNotifier.removeListener(_onAudioPositionTick);
    _disposeController();
    super.dispose();
  }

  void _disposeController() {
    final old = _controller;
    _controller = null;
    _initialized = false;
    _hasError = false;
    old?.dispose();
  }

  Future<void> _initVideoController() async {
    final token = ++_initToken;
    final player = _player ?? context.read<AudioPlayerProvider>();

    try {
      await LocalAudioProxy().ensureRunning();
    } catch (_) {
      return;
    }

    final online = await NetworkService().hasInternetConnection();
    if (!online || token != _initToken || !mounted) return;

    try {
      final streamUrl = LocalAudioProxy().getVideoStreamUrl(widget.song.id);
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(streamUrl),
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _controller = controller;

      await controller.initialize();
      if (token != _initToken || !mounted) {
        await controller.dispose();
        return;
      }

      // Mute video track so AudioPlayerHandler stays single crisp audio output
      await controller.setVolume(0.0);

      if (player.position > Duration.zero) {
        await controller.seekTo(player.position);
      }
      if (player.isPlaying) {
        await controller.play();
      }

      if (mounted && token == _initToken) {
        setState(() {
          _initialized = true;
          _hasError = false;
        });
      }
    } catch (e) {
      print('SyncedVideoPlayer init fallback for ${widget.song.id}: $e');
      if (mounted && token == _initToken) {
        setState(() {
          _hasError = true;
          _initialized = false;
        });
      }
    }
  }

  void _onAudioPositionTick() {
    final player = _player;
    final controller = _controller;
    if (player == null || controller == null || !_initialized || !controller.value.isInitialized) {
      return;
    }

    final now = DateTime.now();
    if (now.difference(_lastSeekSync).inMilliseconds > 1200) {
      final videoPos = controller.value.position;
      final audioPos = player.position;
      final driftMs = (audioPos.inMilliseconds - videoPos.inMilliseconds).abs();
      if (driftMs > 750 && audioPos <= controller.value.duration) {
        _lastSeekSync = now;
        controller.seekTo(audioPos);
      }
    }
  }

  void _syncPlayPause(bool isPlaying) {
    final controller = _controller;
    if (controller == null || !_initialized || !controller.value.isInitialized) {
      return;
    }
    if (isPlaying && !controller.value.isPlaying) {
      controller.play();
    } else if (!isPlaying && controller.value.isPlaying) {
      controller.pause();
    }
  }

  void _openFullscreenVideo(BuildContext context) {
    final controller = _controller;
    if (controller == null || !_initialized) return;

    showDialog(
      context: context,
      barrierColor: Colors.black,
      builder: (ctx) => _FullscreenVideoModal(
        controller: controller,
        songTitle: widget.song.title,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = context.select<AudioPlayerProvider, bool>((p) => p.isPlaying);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncPlayPause(isPlaying);
    });

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Underlying Album Artwork (shown while buffering or offline)
          SongArtworkWidget(
            songId: widget.song.id,
            thumbnailUrl: widget.song.thumbnailUrl,
            borderRadius: widget.borderRadius,
            fit: BoxFit.cover,
            iconSize: 80,
          ),

          // Video Surface when initialized cleanly
          if (_initialized && !_hasError && _controller != null)
            Container(
              color: Colors.black,
              child: Center(
                child: AspectRatio(
                  aspectRatio: _controller!.value.aspectRatio > 0
                      ? _controller!.value.aspectRatio
                      : 16 / 9,
                  child: VideoPlayer(_controller!),
                ),
              ),
            ),

          // Small MV badge top-left & fullscreen button bottom-right
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.brightCyan.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.ondemand_video_rounded,
                    size: 12,
                    color: _initialized ? AppColors.brightCyan : Colors.white70,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _initialized ? 'MV' : (_hasError ? 'Ảnh bìa' : 'Đang tải MV...'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_initialized && !_hasError)
            Positioned(
              right: 10,
              bottom: 10,
              child: Material(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: () => _openFullscreenVideo(context),
                  borderRadius: BorderRadius.circular(10),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      Icons.fullscreen_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FullscreenVideoModal extends StatelessWidget {
  final VideoPlayerController controller;
  final String songTitle;

  const _FullscreenVideoModal({
    required this.controller,
    required this.songTitle,
  });

  @override
  Widget build(BuildContext context) {
    final isPlaying = context.select<AudioPlayerProvider, bool>((p) => p.isPlaying);
    final player = context.read<AudioPlayerProvider>();

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio > 0
                    ? controller.value.aspectRatio
                    : 16 / 9,
                child: VideoPlayer(controller),
              ),
            ),
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_fullscreen_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      songTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 36),
                    onPressed: player.previous,
                  ),
                  const SizedBox(width: 24),
                  IconButton(
                    icon: Icon(
                      isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                      color: AppColors.brightCyan,
                      size: 56,
                    ),
                    onPressed: player.togglePlayPause,
                  ),
                  const SizedBox(width: 24),
                  IconButton(
                    icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 36),
                    onPressed: player.next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
