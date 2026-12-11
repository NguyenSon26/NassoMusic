import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class SongArtworkWidget extends StatelessWidget {
  final String? songId;
  final String thumbnailUrl;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;
  final double iconSize;

  const SongArtworkWidget({
    super.key,
    this.songId,
    required this.thumbnailUrl,
    this.width,
    this.height,
    this.borderRadius = 10,
    this.fit = BoxFit.cover,
    this.iconSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    Widget placeholderBox({bool showIcon = false}) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.surface, AppColors.surfaceLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: showIcon
              ? Center(
                  child: Icon(
                    Icons.music_note_rounded,
                    color: Colors.white30,
                    size: iconSize,
                  ),
                )
              : null,
        );

    // 1. Direct local file check (Offline downloads)
    if (thumbnailUrl.isNotEmpty &&
        !thumbnailUrl.startsWith('http://') &&
        !thumbnailUrl.startsWith('https://')) {
      final file = File(thumbnailUrl);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.file(
            file,
            width: width,
            height: height,
            fit: fit,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => placeholderBox(showIcon: true),
          ),
        );
      }
    }

    if (thumbnailUrl.isEmpty) {
      return placeholderBox(showIcon: true);
    }

    final fallbackJpgUrl = (songId != null && songId!.isNotEmpty)
        ? 'https://i.ytimg.com/vi/$songId/hqdefault.jpg'
        : null;

    // Normalize YouTube AVIF URLs (?sqp=) to standard JPEG
    final effectiveUrl = (thumbnailUrl.contains('ytimg.com') &&
            thumbnailUrl.contains('?sqp=') &&
            fallbackJpgUrl != null)
        ? fallbackJpgUrl
        : thumbnailUrl;

    // Compute memory cache dimensions to keep image RAM usage low on long lists
    final int memCacheW = (width != null && width!.isFinite && width! > 0)
        ? (width! * 2.5).round().clamp(120, 720)
        : 480;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CachedNetworkImage(
        imageUrl: effectiveUrl,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: memCacheW,
        fadeInDuration: const Duration(milliseconds: 200),
        fadeOutDuration: const Duration(milliseconds: 100),
        placeholder: (_, __) => placeholderBox(showIcon: false),
        errorWidget: (_, __, ___) {
          if (fallbackJpgUrl != null && effectiveUrl != fallbackJpgUrl) {
            return CachedNetworkImage(
              imageUrl: fallbackJpgUrl,
              width: width,
              height: height,
              fit: fit,
              memCacheWidth: memCacheW,
              placeholder: (_, __) => placeholderBox(showIcon: false),
              errorWidget: (_, __, ___) => placeholderBox(showIcon: true),
            );
          }
          return placeholderBox(showIcon: true);
        },
      ),
    );
  }
}
