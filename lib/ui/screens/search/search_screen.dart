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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchSubmitted(String query) {
    if (query.trim().isNotEmpty) {
      context.read<SearchProvider>().search(query);
    }
  }

  void _onGenreSelected(String query, String title) {
    _searchController.text = title;
    context.read<SearchProvider>().search(query);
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
                  // Search Input Field
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border, width: 1),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                      textInputAction: TextInputAction.search,
                      onSubmitted: _onSearchSubmitted,
                      decoration: InputDecoration(
                        hintText: 'Bài hát, nghệ sĩ hoặc thể loại...',
                        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.brightCyan),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                                onPressed: () {
                                  _searchController.clear();
                                  search.clearSearch();
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content: Results or Browse Categories
            Expanded(
              child: search.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.brightCyan,
                        strokeWidth: 2.5,
                      ),
                    )
                  : search.currentQuery.isNotEmpty
                      ? _buildSearchResults(search, player)
                      : _buildBrowseCategories(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(SearchProvider search, AudioPlayerProvider player) {
    if (search.results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off_rounded, size: 64, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(
              'Không tìm thấy bài hát cho "${search.currentQuery}"',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 100),
      itemCount: search.results.length,
      itemBuilder: (context, index) {
        final song = search.results[index];
        return SongTile(
          song: song,
          index: index,
          onTap: () => player.playSong(song, queue: search.results, index: index),
        );
      },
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
                final gradient = _getGradientByName(genre['gradient']!);
                final icon = _getIconByName(genre['icon']!);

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
                      onTap: () => _onGenreSelected(genre['query']!, genre['title']!),
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 14,
                            left: 14,
                            right: 40,
                            child: Text(
                              genre['title']!,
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
