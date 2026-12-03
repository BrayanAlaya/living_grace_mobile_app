import '../core/json/json_read.dart';
import '../core/network/json_api.dart';
import '../data/session/in_memory_token_store.dart';
import 'song.dart';

class SongApi {
  SongApi({required this.tokenStore, JsonApi? client})
    : _client = client ?? JsonApi(tokenStore: tokenStore);

  final InMemoryTokenStore tokenStore;
  final JsonApi _client;

  Future<({List<Song> items, int total})> fetchPage({
    int limit = 20,
    int offset = 0,
    String? search,
  }) async {
    final query = withQuery('/songs', {
      'limit': '$limit',
      'offset': '$offset',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    });
    final json = await _client.request('GET', query, ok: const {200});
    final page = _page(json);
    return (
      items: [for (final item in page.items) Song.fromJson(item)],
      total: page.total,
    );
  }

  Future<Song> fetchDetail(int songId) async {
    final json = await _client.request('GET', '/songs/$songId', ok: const {200});
    final map = readMap(json);
    if (map == null) {
      throw const ApiCallException(200, 'La canción no se pudo leer.');
    }
    return Song.fromJson(map);
  }

  Future<Song> create({
    required String title,
    String? artist,
    String? musicalKey,
    String? lyrics,
    String? referenceUrl,
  }) async {
    final json = await _client.request(
      'POST',
      '/songs',
      ok: const {201},
      body: {
        'title': title,
        'artist': artist,
        'musical_key': musicalKey,
        'lyrics': lyrics,
        'reference_url': referenceUrl,
      },
    );
    final map = readMap(json);
    if (map == null) {
      throw const ApiCallException(201, 'La canción no se pudo leer.');
    }
    return Song.fromJson(map);
  }

  Future<Song> update(int songId, Map<String, dynamic> body) async {
    final json = await _client.request(
      'PATCH',
      '/songs/$songId',
      ok: const {200},
      body: body,
    );
    final map = readMap(json);
    if (map == null) {
      throw const ApiCallException(200, 'La canción no se pudo leer.');
    }
    return Song.fromJson(map);
  }

  Future<void> delete(int songId) async {
    await _client.request('DELETE', '/songs/$songId', ok: const {204});
  }

  Future<List<AssignedSong>> fetchRehearsalSongs(int rehearsalId) async {
    final json = await _client.request(
      'GET',
      '/rehearsals/$rehearsalId/songs',
      ok: const {200},
    );
    return _assigned(json);
  }

  Future<List<AssignedSong>> assignSongs(
    int rehearsalId,
    List<({int songId, int position})> songs,
  ) async {
    final json = await _client.request(
      'POST',
      '/rehearsals/$rehearsalId/songs',
      ok: const {201},
      body: {
        'songs': [
          for (final song in songs)
            {'song_id': song.songId, 'position': song.position},
        ],
      },
    );
    return _assigned(json);
  }

  Future<List<AssignedSong>> reorderSongs(
    int rehearsalId,
    List<int> songIds,
  ) async {
    final json = await _client.request(
      'PUT',
      '/rehearsals/$rehearsalId/songs/order',
      ok: const {200},
      body: {'song_ids': songIds},
    );
    return _assigned(json);
  }

  Future<void> removeFromRehearsal(int rehearsalId, int songId) async {
    await _client.request(
      'DELETE',
      '/rehearsals/$rehearsalId/songs/$songId',
      ok: const {204},
    );
  }
}

({List<Map<String, dynamic>> items, int total}) _page(dynamic json) {
  final map = readMap(json);
  if (map == null) {
    throw const ApiCallException(200, 'La respuesta del servidor no se pudo leer.');
  }
  final raw = map['items'];
  final items = raw is List ? raw : const [];
  return (
    items: [
      for (final item in items)
        if (item is Map) Map<String, dynamic>.from(item),
    ],
    total: readInt(map['total'], fallback: items.length),
  );
}

List<AssignedSong> _assigned(dynamic json) {
  if (json is! List) {
    throw const ApiCallException(200, 'La respuesta del servidor no se pudo leer.');
  }
  return [
    for (final item in json)
      if (item is Map) AssignedSong.fromJson(Map<String, dynamic>.from(item)),
  ];
}
