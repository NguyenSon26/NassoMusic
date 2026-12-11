import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/audio_player_provider.dart';
import '../../services/app_update_service.dart';
import '../widgets/app_update_dialog.dart';
import 'home/home_screen.dart';
import 'search/search_screen.dart';
import 'library/library_screen.dart';
import 'player/mini_player_widget.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;
  String? _lastErrorShown;

  final List<Widget> _screens = const [
    HomeScreen(),
    SearchScreen(),
    LibraryScreen(),
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), _checkAppUpdateQuietly);
  }

  Future<void> _checkAppUpdateQuietly() async {
    if (!mounted) return;
    final res = await AppUpdateService().checkForUpdate(isStartupAutoCheck: true);
    if (!mounted) return;
    if (res.status == UpdateCheckStatus.updateAvailable && res.latestRelease != null) {
      await AppUpdateDialog.show(
        context,
        currentVersion: res.currentVersion,
        release: res.latestRelease!,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final shellState = context.select<AudioPlayerProvider, ({bool hasSong, String? error})>(
      (p) => (hasSong: p.hasCurrentSong, error: p.errorMessage),
    );

    if (shellState.error != null && shellState.error != _lastErrorShown) {
      _lastErrorShown = shellState.error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && shellState.error != null) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppColors.brightCyan, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      shellState.error!,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
              backgroundColor: AppColors.surfaceElevated,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              duration: const Duration(seconds: 3),
            ),
          );
          context.read<AudioPlayerProvider>().clearError();
        }
      });
    } else if (shellState.error == null) {
      _lastErrorShown = null;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Screen contents preserved across tab switches
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),

          // Floating Frosted Mini Player layered cleanly above BottomNav
          if (shellState.hasSong)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: MiniPlayerWidget(),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.90),
              border: const Border(
                top: BorderSide(color: AppColors.divider, width: 0.7),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      index: 0,
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Trang chủ',
                    ),
                    _buildNavItem(
                      index: 1,
                      icon: Icons.search_rounded,
                      activeIcon: Icons.manage_search_rounded,
                      label: 'Tìm kiếm',
                    ),
                    _buildNavItem(
                      index: 2,
                      icon: Icons.library_music_outlined,
                      activeIcon: Icons.library_music_rounded,
                      label: 'Thư viện',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_currentIndex != index) {
            setState(() => _currentIndex = index);
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.brightCyan.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? AppColors.brightCyan : AppColors.textMuted,
                size: 23,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.brightCyan : AppColors.textMuted,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
