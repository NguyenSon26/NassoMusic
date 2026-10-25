import 'song_model.dart';

class PlaylistModel {
  final String id;
  final String name;
  final String description;
  final String? coverUrl;
  final List<SongModel> songs;
  final bool isCustom;
  final DateTime createdAt;

  PlaylistModel({
    required this.id,
    required this.name,
    this.description = '',
    this.coverUrl,
    required this.songs,
    this.isCustom = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  PlaylistModel copyWith({
    String? id,
    String? name,
    String? description,
    String? coverUrl,
    List<SongModel>? songs,
    bool? isCustom,
    DateTime? createdAt,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverUrl: coverUrl ?? this.coverUrl,
      songs: songs ?? this.songs,
      isCustom: isCustom ?? this.isCustom,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'coverUrl': coverUrl,
      'songs': songs.map((s) => s.toJson()).toList(),
      'isCustom': isCustom,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    return PlaylistModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      coverUrl: json['coverUrl'] as String?,
      songs: (json['songs'] as List<dynamic>?)
              ?.map((e) => SongModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      isCustom: json['isCustom'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
