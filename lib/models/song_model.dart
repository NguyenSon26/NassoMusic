import 'package:audio_service/audio_service.dart';

class SongModel {
  final String id;
  final String title;
  final String artist;
  final Duration duration;
  final String thumbnailUrl;
  String? audioUrl;
  final bool isLiked;
  final int? viewCount;
  final String? uploadDate;

  SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.duration,
    required this.thumbnailUrl,
    this.audioUrl,
    this.isLiked = false,
    this.viewCount,
    this.uploadDate,
  });

  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    Duration? duration,
    String? thumbnailUrl,
    String? audioUrl,
    bool? isLiked,
    int? viewCount,
    String? uploadDate,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      duration: duration ?? this.duration,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      audioUrl: audioUrl ?? this.audioUrl,
      isLiked: isLiked ?? this.isLiked,
      viewCount: viewCount ?? this.viewCount,
      uploadDate: uploadDate ?? this.uploadDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'durationMs': duration.inMilliseconds,
      'thumbnailUrl': thumbnailUrl,
      'audioUrl': audioUrl,
      'isLiked': isLiked,
      'viewCount': viewCount,
      'uploadDate': uploadDate,
    };
  }

  factory SongModel.fromJson(Map<String, dynamic> json) {
    return SongModel(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      duration: Duration(milliseconds: json['durationMs'] as int? ?? 0),
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
      audioUrl: json['audioUrl'] as String?,
      isLiked: json['isLiked'] as bool? ?? false,
      viewCount: json['viewCount'] as int?,
      uploadDate: json['uploadDate'] as String?,
    );
  }

  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      title: title,
      artist: artist,
      album: 'NassoMusic',
      duration: duration,
      artUri: thumbnailUrl.isNotEmpty ? Uri.tryParse(thumbnailUrl) : null,
      extras: {
        'audioUrl': audioUrl,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SongModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
