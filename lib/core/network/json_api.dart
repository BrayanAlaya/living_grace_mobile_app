import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../data/session/in_memory_token_store.dart';
import '../config/api_config.dart';

class ApiCallException implements Exception {
  const ApiCallException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Cliente JSON autenticado para los módulos nuevos.
class JsonApi {
  JsonApi({required this.tokenStore, http.Client? client})
    : _client = client ?? http.Client();

  final InMemoryTokenStore tokenStore;
  final http.Client _client;

  Future<dynamic> request(
    String method,
    String path, {
    required Set<int> ok,
    Map<String, dynamic>? body,
  }) async {
    final token = await tokenStore.readAccessToken();
    if (token == null || token.isEmpty) {
      throw const ApiCallException(
        401,
        'Tu sesión expiró. Vuelve a iniciar sesión.',
      );
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = {
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };
    final encoded = body == null ? null : jsonEncode(body);

    late http.Response response;
    try {
      response = await switch (method) {
        'POST' => _client.post(uri, headers: headers, body: encoded),
        'PATCH' => _client.patch(uri, headers: headers, body: encoded),
        'PUT' => _client.put(uri, headers: headers, body: encoded),
        'DELETE' => _client.delete(uri, headers: headers),
        _ => _client.get(uri, headers: headers),
      }.timeout(ApiConfig.timeout);
    } catch (error) {
      if (error is ApiCallException) rethrow;
      throw const ApiCallException(
        0,
        'No pudimos conectar. Intenta de nuevo.',
      );
    }

    if (!ok.contains(response.statusCode)) {
      throw ApiCallException(response.statusCode, _errorMessage(response));
    }
    if (response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const ApiCallException(
        200,
        'La respuesta del servidor no se pudo leer.',
      );
    }
  }
}

String _errorMessage(http.Response response) {
  try {
    final decoded = jsonDecode(response.body);
    if (decoded is Map) {
      final detail = decoded['detail'];
      if (detail is String && detail.trim().isNotEmpty) return detail.trim();
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] is String) {
          return (first['msg'] as String).trim();
        }
      }
    }
  } on Object {
    // El cuerpo no es JSON.
  }
  return 'No se pudo completar la solicitud (${response.statusCode}).';
}

String withQuery(String path, Map<String, String> query) {
  if (query.isEmpty) return path;
  return '$path?${Uri(queryParameters: query).query}';
}
