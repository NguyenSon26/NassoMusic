import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../models/lyric_line.dart';
import '../../../models/song_model.dart';
import '../../../providers/audio_player_provider.dart';
import '../../../services/lyrics_service.dart';

class LyricsView extends StatefulWidget {
  final SongModel song;
  final VoidCallback? onClose;
  final VoidCallback? onExpand;
  final bool isExpanded;

  const LyricsView({
    super.key,
    required this.song,
    this.onClose,
    this.onExpand,
    this.isExpanded = false,
  });

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final LyricsService _lyricsService = LyricsService();
  final ScrollController _scrollController = ScrollController();
  AudioPlayerProvider? _player;

  LyricsData? _lyricsData;
  List<GlobalKey> _lineKeys = const [];
  bool _isLoading = true;
  int _currentActiveIndex = -1;

  // Scroll tracking & auto re-pin state
  bool _isUserScrolling = false;
  bool _isProgrammaticScroll = false;
  int _scrollAnimToken = 0;
  Timer? _autoRePinTimer;

  @override
  void initState() {
    super.initState();
    _player = context.read<AudioPlayerProvider>();
    _player!.positionNotifier.addListener(_onPositionChanged);
    _fetchLyrics();
  }

  @override
  void didUpdateWidget(covariant LyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id) {
      _resetScrollState();
      _fetchLyrics();
    }
  }

  @override
  void dispose() {
    _player?.positionNotifier.removeListener(_onPositionChanged);
    _autoRePinTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onPositionChanged() {
    if (!mounted || _lyricsData == null || !_lyricsData!.hasSynced) return;
    final currentPos = _player?.position ?? Duration.zero;
    final lines = _lyricsData!.lines;
    final effectivePos = currentPos + const Duration(milliseconds: 150);

    int active = -1;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].time <= effectivePos) {
        active = i;
      } else {
        break;
      }
    }

    if (active != _currentActiveIndex) {
      setState(() {
        _currentActiveIndex = active;
      });
      if (!_isUserScrolling && _currentActiveIndex >= 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToActiveLine(_currentActiveIndex);
        });
      }
    }
  }

  void _resetScrollState() {
    _autoRePinTimer?.cancel();
    _currentActiveIndex = -1;
    _isUserScrolling = false;
    _isProgrammaticScroll = false;
    _scrollAnimToken++;
  }

  void _applyLyricsData(LyricsData data) {
    _lyricsData = data;
    _lineKeys = List<GlobalKey>.generate(data.lines.length, (_) => GlobalKey());
    _isLoading = false;
  }

  Future<void> _fetchLyrics({bool forceRefresh = false}) async {
    _resetScrollState();
    setState(() {
      _isLoading = true;
      _lyricsData = null;
      _lineKeys = const [];
    });

    final data = await _lyricsService.getLyrics(
      widget.song,
      forceRefresh: forceRefresh,
    );

    if (forceRefresh && data.isNotEmpty) {
      await _lyricsService.saveCustomLyrics(widget.song, data);
    }

    if (mounted) {
      setState(() {
        _applyLyricsData(data);
      });
      _onPositionChanged();
      // Pin to current active line as soon as widgets render
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _currentActiveIndex >= 0) {
          _scrollToActiveLine(_currentActiveIndex, force: true);
        }
      });
    }
  }

  Future<void> _openManualSearchSheet() async {
    final initialQuery = _lyricsService.getSuggestedSearchQuery(widget.song);
    final targetDur = _player?.duration ?? widget.song.duration;
    final selected = await showModalBottomSheet<LyricsData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ManualLyricsSearchSheet(
        initialQuery: initialQuery,
        targetDuration: targetDur,
      ),
    );

    if (selected != null && mounted) {
      await _lyricsService.saveCustomLyrics(widget.song, selected);
      _resetScrollState();
      setState(() {
        _applyLyricsData(selected);
      });
      _onPositionChanged();
    }
  }

  void _onUserScrollActivity() {
    _scrollAnimToken++;
    _isProgrammaticScroll = false;

    if (!_isUserScrolling) {
      setState(() {
        _isUserScrolling = true;
      });
    }
    _scheduleAutoRePin();
  }

  void _scheduleAutoRePin() {
    _autoRePinTimer?.cancel();
    _autoRePinTimer = Timer(const Duration(seconds: 3), _rePinToActiveLine);
  }

  void _rePinToActiveLine() {
    _autoRePinTimer?.cancel();
    if (!mounted) return;
    if (_isUserScrolling) {
      setState(() {
        _isUserScrolling = false;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final targetIdx = _currentActiveIndex >= 0 ? _currentActiveIndex : 0;
      _scrollToActiveLine(targetIdx, force: true);
    });
  }

  void _scrollToActiveLine(int index, {bool force = false}) {
    if (!mounted || !_scrollController.hasClients) return;
    if (!force && _isUserScrolling) return;
    if (index < 0 || index >= _lineKeys.length) return;

    final ctx = _lineKeys[index].currentContext;
    if (ctx == null) return;

    final renderObject = ctx.findRenderObject();
    if (renderObject == null || !renderObject.attached) return;

    try {
      final viewport = RenderAbstractViewport.of(renderObject);
      final revealed = viewport.getOffsetToReveal(renderObject, 0.36);
      final maxExtent = _scrollController.position.maxScrollExtent;
      final targetOffset = revealed.offset.clamp(0.0, maxExtent);

      if ((_scrollController.offset - targetOffset).abs() < 2.0) return;

      final animToken = ++_scrollAnimToken;
      _isProgrammaticScroll = true;
      _scrollController
          .animateTo(
            targetOffset,
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
        if (animToken == _scrollAnimToken) {
          _isProgrammaticScroll = false;
        }
      });
    } catch (_) {
      _isProgrammaticScroll = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.read<AudioPlayerProvider>();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.mic_external_on_rounded, color: AppColors.brightCyan, size: 20),
                    const SizedBox(width: 8),
                    ShaderMask(
                      shaderCallback: (bounds) => AppGradients.primary.createShader(bounds),
                      child: const Text(
                        'Lời bài hát',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.manage_search_rounded,
                        color: AppColors.textSecondary,
                        size: 22,
                      ),
                      tooltip: 'Tìm / đổi bản lời khác',
                      onPressed: _openManualSearchSheet,
                    ),
                    if (widget.onExpand != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          widget.isExpanded ? Icons.close_fullscreen_rounded : Icons.open_in_full_rounded,
                          color: AppColors.brightCyan,
                          size: 20,
                        ),
                        tooltip: widget.isExpanded ? 'Thu nhỏ' : 'Mở rộng toàn màn hình',
                        onPressed: widget.onExpand,
                      ),
                    if (widget.onClose != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                        onPressed: widget.onClose,
                      ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),

          // Main Lyrics Body
          Expanded(
            child: _buildBody(player),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(AudioPlayerProvider player) {
    if (_isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  color: AppColors.brightCyan,
                  strokeWidth: 2.5,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Đang tìm & căn khớp lời cho "${widget.song.title}"...',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    if (_lyricsData == null || _lyricsData!.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.music_off_rounded, size: 52, color: AppColors.textMuted),
              const SizedBox(height: 14),
              const Text(
                'Chưa tìm thấy lời khớp tự động',
                style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              const Text(
                'Bạn có thể nhập tên gốc của bài hát để tìm lời chuẩn xác',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.search_rounded, size: 17),
                    label: const Text('Tìm lời thủ công', style: TextStyle(fontSize: 13)),
                    onPressed: _openManualSearchSheet,
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.brightCyan),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.refresh_rounded, color: AppColors.brightCyan, size: 16),
                    label: const Text('Thử tải lại', style: TextStyle(color: AppColors.brightCyan, fontSize: 13)),
                    onPressed: () => _fetchLyrics(forceRefresh: true),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // Has Synchronized Lyrics
    if (_lyricsData!.hasSynced) {
      final lines = _lyricsData!.lines;

      return Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              final isUserDrag =
                  (notification is ScrollStartNotification && notification.dragDetails != null) ||
                      (notification is ScrollUpdateNotification && notification.dragDetails != null) ||
                      (!_isProgrammaticScroll &&
                          notification is UserScrollNotification &&
                          notification.direction != ScrollDirection.idle);

              if (isUserDrag) {
                _onUserScrollActivity();
              } else if (!_isProgrammaticScroll &&
                  notification is ScrollEndNotification &&
                  _isUserScrolling) {
                _scheduleAutoRePin();
              }
              return false;
            },
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int index = 0; index < lines.length; index++)
                    GestureDetector(
                      key: _lineKeys[index],
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        player.seek(lines[index].time);
                        _autoRePinTimer?.cancel();
                        setState(() {
                          _isUserScrolling = false;
                          _currentActiveIndex = index;
                        });
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _scrollToActiveLine(index, force: true);
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          lines[index].text,
                          style: TextStyle(
                            color: index == _currentActiveIndex
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.35),
                            fontSize: index == _currentActiveIndex ? 20 : 16,
                            fontWeight:
                                index == _currentActiveIndex ? FontWeight.bold : FontWeight.w500,
                            height: 1.4,
                            shadows: index == _currentActiveIndex
                                ? [
                                    BoxShadow(
                                      color: AppColors.brightCyan.withValues(alpha: 0.6),
                                      blurRadius: 16,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ),
                    ),
                  // Bottom breathing space so final lines can scroll cleanly into focus
                  const SizedBox(height: 160),
                ],
              ),
            ),
          ),

          // Instant re-pin floating button when user scrolled away
          if (_isUserScrolling)
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: Center(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _rePinToActiveLine,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: AppGradients.primary,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlue.withValues(alpha: 0.45),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.my_location_rounded, size: 15, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            'Về đoạn đang phát',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    // Plain Lyrics (Fallback)
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Text(
        _lyricsData!.plainLyrics!,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 16,
          height: 1.7,
        ),
      ),
    );
  }
}

class _ManualLyricsSearchSheet extends StatefulWidget {
  final String initialQuery;
  final Duration? targetDuration;

  const _ManualLyricsSearchSheet({
    required this.initialQuery,
    this.targetDuration,
  });

  @override
  State<_ManualLyricsSearchSheet> createState() => _ManualLyricsSearchSheetState();
}

class _ManualLyricsSearchSheetState extends State<_ManualLyricsSearchSheet> {
  final LyricsService _lyricsService = LyricsService();
  late final TextEditingController _controller;
  List<LyricsSearchResult> _results = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _runSearch(widget.initialQuery);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => _loading = true);
    final res = await _lyricsService.searchLyricsCandidates(
      query,
      targetDuration: widget.targetDuration,
    );
    if (mounted) {
      setState(() {
        _results = res;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final targetSec = widget.targetDuration?.inSeconds ?? 0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tìm kiếm lời bài hát',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (targetSec > 0)
                      Text(
                        'Thời lượng bản đang phát: ${DurationFormatter.format(widget.targetDuration!)}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              textInputAction: TextInputAction.search,
              onSubmitted: _runSearch,
              decoration: InputDecoration(
                hintText: 'Nhập tên bài hát + ca sĩ...',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                filled: true,
                fillColor: AppColors.background,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search_rounded, color: AppColors.brightCyan),
                  onPressed: () => _runSearch(_controller.text),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.brightCyan),
                  )
                : _results.isEmpty
                    ? const Center(
                        child: Text(
                          'Không tìm thấy kết quả phù hợp.\nHãy thử nhập tên gốc ngắn gọn hơn.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: _results.length,
                        separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                        itemBuilder: (context, index) {
                          final item = _results[index];
                          final durMatch = targetSec > 0 &&
                              item.duration != null &&
                              (item.duration!.inSeconds - targetSec).abs() <= 5;
                          final preview = item.data.hasSynced
                              ? item.data.lines.take(2).map((l) => l.text).join(' • ')
                              : (item.data.plainLyrics ?? '').split('\n').take(2).join(' • ');
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        '${item.artist}${item.duration != null ? ' • ${DurationFormatter.format(item.duration!)}' : ''} • ${item.source}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                      ),
                                    ),
                                    if (durMatch) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: AppColors.success.withValues(alpha: 0.18),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'Khớp thời lượng',
                                          style: TextStyle(
                                            color: AppColors.success,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (preview.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    preview,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                                  ),
                                ],
                              ],
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: item.data.hasSynced
                                    ? AppColors.brightCyan.withValues(alpha: 0.15)
                                    : Colors.white10,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                item.data.hasSynced ? 'Chạy chữ' : 'Văn bản',
                                style: TextStyle(
                                  color: item.data.hasSynced ? AppColors.brightCyan : AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            onTap: () => Navigator.pop(context, item.data),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
