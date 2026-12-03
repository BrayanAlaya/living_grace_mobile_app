import '../core/network/json_api.dart';
import '../data/session/in_memory_token_store.dart';
import 'calendar_rehearsal.dart';

class CalendarApi {
  CalendarApi({required this.tokenStore, JsonApi? client})
    : _client = client ?? JsonApi(tokenStore: tokenStore);

  final InMemoryTokenStore tokenStore;
  final JsonApi _client;

  /// `start` es inclusivo y `end` es exclusivo, en formato YYYY-MM-DD.
  Future<List<CalendarRehearsal>> fetch({String? start, String? end}) async {
    final json = await _client.request(
      'GET',
      withQuery('/calendar/rehearsals', {
        'start': ?start,
        'end': ?end,
      }),
      ok: const {200},
    );
    if (json is! List) {
      throw const ApiCallException(
        200,
        'La respuesta del servidor no se pudo leer.',
      );
    }
    return [
      for (final item in json)
        if (item is Map)
          CalendarRehearsal.fromJson(Map<String, dynamic>.from(item)),
    ];
  }
}
