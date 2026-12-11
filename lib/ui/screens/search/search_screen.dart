import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../providers/audio_player_provider.dart';
import '../../../providers/search_provider.dart';
import '../../widgets/song_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchSubmitted(String query) {
    if (query.trim().isNotEmpty) {
      context.read<SearchProvider>().search(query);
    }
  }

  void _onGenreSelected(Map<String, dynamic> genre) {
    final title = genre['title'] as String;
    _searchController.text = title;
    final queries = (genre['queries'] as List<String>?) ?? [(genre['query'] as String)];
    final selectedQuery = (List<String>.from(queries)..shuffle()).first;
    context.read<SearchProvider>().search(selectedQuery, displayQuery: title);
  }

  LinearGradient _getGradientByName(String name) {
    switch (name) {
      case 'bluePurple':
        return AppGradients.bluePurple;
      case 'cyanBlue':
        return AppGradients.cyanBlue;
      case 'violetPink':
        return AppGradients.violetPink;
      default:
        return AppGradients.primary;
    }
  }

  IconData _getIconByName(String iconName) {
    switch (iconName) {
      case 'nightlight_round':
        return Icons.nightlight_round;
      case 'trending_up':
        return Icons.trending_up;
      case 'auto_awesome':
        return Icons.auto_awesome;
      case 'flash_on':
        return Icons.flash_on;
      case 'coffee':
        return Icons.coffee_rounded;
      case 'mic':
        return Icons.mic_rounded;
      case 'piano':
        return Icons.piano_rounded;
      default:
        return Icons.music_note_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProvider>();
    final player = context.read<AudioPlayerProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header & Search Box
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tìm kiếm',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Search Input Field with animated active focus glow
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _searchFocusNode.hasFocus
                            ? AppColors.brightCyan.withValues(alpha: 0.6)
                            : AppColors.border,
                        width: _searchFocusNode.hasFocus ? 1.3 : 1,
                      ),
                      boxShadow: _searchFocusNode.hasFocus
                          ? [
                              BoxShadow(
                                color: AppColors.brightCyan.withValues(alpha: 0.12),
                                blurRadius: 14,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                      textInputAction: TextInputAction.search,
                      onSubmitted: _onSearchSubmitted,
                      onChanged: (val) {
                        setState(() {});
                        context.read<SearchProvider>().onQueryChanged(val);
                      },
                      decoration: InputDecoration(
                        hintText: 'Bài hát, nghệ sĩ hoặc thể loại...',
                        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.brightCyan),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                  search.clearSearch();
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),

                  // Matching Search Suggestions as user types
                  if (search.suggestions.isNotEmpty && search.currentQuery.isNotEmpty)
                    Container(
                      height: 38,
                      margin: const EdgeInsets.only(top: 10),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: search.suggestions.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final item = search.suggestions[index];
                          return ActionChip(
                            backgroundColor: AppColors.surfaceElevated,
                            side: const BorderSide(color: Colors.white12),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            avatar: const Icon(
                              Icons.north_west_rounded,
                              size: 14,
                              color: AppColors.brightCyan,
                            ),
                            label: Text(
                              item,
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                            onPressed: () {
                              _searchController.text = item;
                              _searchController.selection = TextSelection.fromPosition(
                                TextPosition(offset: item.length),
                              );
                              setState(() {});
                              context.read<SearchProvider>().search(item);
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),

            // Content: Results or Browse Categories
            Expanded(
              child: search.currentQuery.isNotEmpty
                  ? _buildSearchResults(search, player)
                  : _buildBrowseCategories(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(SearchProvider search, AudioPlayerProvider player) {
    if (search.isLoading && search.results.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.brightCyan,
          strokeWidth: 2.5,
        ),
      );
    }

    if (search.results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.search_off_rounded, size: 64, color: AppColors.textMuted),
              const SizedBox(height: 12),
              Text(
                search.errorMessage ?? 'Không tìm thấy bài hát cho "${search.currentQuery}"',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.brightCyan),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.refresh_rounded, color: AppColors.brightCyan, size: 18),
                label: const Text('Thử tìm lại', style: TextStyle(color: AppColors.brightCyan, fontSize: 13)),
                onPressed: () => search.retryLastSearch(),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        if (search.isLoading)
          const SizedBox(
            height: 2,
            child: LinearProgressIndicator(
              color: AppColors.brightCyan,
              backgroundColor: Colors.transparent,
            ),
          ),
        Expanded(
          child: ListView.builder(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 112),
            itemCount: search.results.length,
            itemBuilder: (context, index) {
              final song = search.results[index];
              return SongTile(
                song: song,
                index: index,
                onTap: () => player.playSong(song, queue: search.results, index: index),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBrowseCategories() {
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 14),
            child: Text(
              'Duyệt tìm tất cả',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.8,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final genre = AppConstants.genres[index];
                final gradient = _getGradientByName(genre['gradient'] as String);
                final icon = _getIconByName(genre['icon'] as String);

                return Container(
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _onGenreSelected(genre),
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 14,
                            left: 14,
                            right: 40,
                            child: Text(
                              genre['title'] as String,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Positioned(
                            right: -6,
                            bottom: -6,
                            child: Transform.rotate(
                              angle: 0.3,
                              child: Icon(
                                icon,
                                size: 54,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              childCount: AppConstants.genres.length,
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 100),
        ),
      ],
    );
  }
}
