import '../core/json/json_read.dart';
import '../core/network/json_api.dart';
import '../data/session/in_memory_token_store.dart';
import 'equipment.dart';

class EquipmentApi {
  EquipmentApi({required this.tokenStore, JsonApi? client})
    : _client = client ?? JsonApi(tokenStore: tokenStore);

  final InMemoryTokenStore tokenStore;
  final JsonApi _client;

  Future<({List<EquipmentItem> items, int total})> fetchPage({
    int limit = 20,
    int offset = 0,
    int? ministryId,
    EquipmentStatus? status,
    String? search,
  }) async {
    final json = await _client.request(
      'GET',
      withQuery('/equipment', {
        'limit': '$limit',
        'offset': '$offset',
        if (ministryId != null) 'ministry_id': '$ministryId',
        if (status != null) 'status': status.apiValue,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      }),
      ok: const {200},
    );
    final page = _page(json);
    return (
      items: [for (final item in page.items) EquipmentItem.fromJson(item)],
      total: page.total,
    );
  }

  Future<EquipmentItem> fetchDetail(int equipmentId) async {
    final json = await _client.request(
      'GET',
      '/equipment/$equipmentId',
      ok: const {200},
    );
    return _item(json);
  }

  Future<EquipmentItem> create({
    required int ministryId,
    required String name,
    required String category,
    required EquipmentCondition condition,
    String? description,
    String? brand,
    String? model,
    String? serialNumber,
  }) async {
    final json = await _client.request(
      'POST',
      '/equipment',
      ok: const {201},
      body: {
        'ministry_id': ministryId,
        'name': name,
        'category': category,
        'condition': condition.apiValue,
        'description': description,
        'brand': brand,
        'model': model,
        'serial_number': serialNumber,
      },
    );
    return _item(json);
  }

  Future<EquipmentItem> update(int equipmentId, Map<String, dynamic> body) async {
    final json = await _client.request(
      'PATCH',
      '/equipment/$equipmentId',
      ok: const {200},
      body: body,
    );
    return _item(json);
  }

  Future<void> delete(int equipmentId) async {
    await _client.request(
      'DELETE',
      '/equipment/$equipmentId',
      ok: const {204},
    );
  }

  Future<EquipmentLoan> lend({
    required int equipmentId,
    required int ministryMemberId,
    DateTime? expectedReturnAt,
    String? notes,
  }) async {
    final json = await _client.request(
      'POST',
      '/equipment/$equipmentId/loans',
      ok: const {201},
      body: {
        'ministry_member_id': ministryMemberId,
        if (expectedReturnAt != null)
          'expected_return_at': expectedReturnAt.toUtc().toIso8601String(),
        'notes': notes,
      },
    );
    return _loan(json);
  }

  Future<EquipmentLoan> returnLoan({
    required int loanId,
    required EquipmentCondition condition,
    String? notes,
  }) async {
    final json = await _client.request(
      'PATCH',
      '/equipment/loans/$loanId/return',
      ok: const {200},
      body: {
        'condition_at_return': condition.apiValue,
        'return_notes': notes,
      },
    );
    return _loan(json);
  }

  Future<({List<EquipmentLoan> items, int total})> fetchLoans({
    int limit = 20,
    int offset = 0,
    int? ministryId,
    bool? active,
    bool? overdue,
  }) async {
    final json = await _client.request(
      'GET',
      withQuery('/equipment/loans', {
        'limit': '$limit',
        'offset': '$offset',
        if (ministryId != null) 'ministry_id': '$ministryId',
        if (active != null) 'active': '$active',
        if (overdue != null) 'overdue': '$overdue',
      }),
      ok: const {200},
    );
    final page = _page(json);
    return (
      items: [for (final item in page.items) EquipmentLoan.fromJson(item)],
      total: page.total,
    );
  }

  Future<List<EquipmentLoan>> fetchItemLoans(int equipmentId) async {
    final json = await _client.request(
      'GET',
      '/equipment/$equipmentId/loans',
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
        if (item is Map) EquipmentLoan.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  Future<List<PersonalLoan>> fetchMyLoans({bool? active}) async {
    final json = await _client.request(
      'GET',
      withQuery('/equipment/loans/me', {
        if (active != null) 'active': '$active',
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
        if (item is Map) PersonalLoan.fromJson(Map<String, dynamic>.from(item)),
    ];
  }
}

EquipmentItem _item(dynamic json) {
  final map = readMap(json);
  if (map == null) {
    throw const ApiCallException(200, 'El equipo no se pudo leer.');
  }
  return EquipmentItem.fromJson(map);
}

EquipmentLoan _loan(dynamic json) {
  final map = readMap(json);
  if (map == null) {
    throw const ApiCallException(200, 'El préstamo no se pudo leer.');
  }
  return EquipmentLoan.fromJson(map);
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
