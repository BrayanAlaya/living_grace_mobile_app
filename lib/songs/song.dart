import '../core/json/json_read.dart';

class Song {
  const Song({
    required this.id,
    required this.title,
    this.artist,
    this.musicalKey,
    this.lyrics,
    this.referenceUrl,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String? artist;
  final String? musicalKey;
  final String? lyrics;
  final String? referenceUrl;
  final int createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get subtitle {
    final parts = <String>[
      ?artist,
      ?musicalKey,
    ];
    return parts.join(' · ');
  }

  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      id: readInt(json['id']),
      title: readString(json['title']) ?? 'Sin título',
      artist: readString(json['artist']),
      musicalKey: readString(json['musical_key']),
      lyrics: readString(json['lyrics']),
      referenceUrl: readString(json['reference_url']),
      createdBy: readInt(json['created_by']),
      createdAt: readDateRequired(json['created_at']),
      updatedAt: readDateRequired(json['updated_at']),
    );
  }
}

class AssignedSong {
  const AssignedSong({
    required this.songId,
    required this.position,
    required this.title,
    this.artist,
    this.musicalKey,
    this.lyrics,
    this.referenceUrl,
  });

  final int songId;
  final int position;
  final String title;
  final String? artist;
  final String? musicalKey;
  final String? lyrics;
  final String? referenceUrl;

  factory AssignedSong.fromJson(Map<String, dynamic> json) {
    return AssignedSong(
      songId: readInt(json['song_id']),
      position: readInt(json['position']),
      title: readString(json['title']) ?? 'Sin título',
      artist: readString(json['artist']),
      musicalKey: readString(json['musical_key']),
      lyrics: readString(json['lyrics']),
      referenceUrl: readString(json['reference_url']),
    );
  }
}

bool isHttpUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null) return false;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https') return false;
  return uri.host.isNotEmpty;
}
