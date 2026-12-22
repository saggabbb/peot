import 'dart:convert';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      statusCode != null ? 'ApiException($statusCode): $message' : message;
}

class ApiConfig {
  /// Ganti dengan IP / domain server FastAPI backend saat sudah online.
  /// Contoh: 'http://192.168.1.10:8000/api/v1'
  static String baseUrl = 'http://192.168.1.100:8000/api/v1';

  /// Toggle mode data:
  /// - `true`  : pakai dummy data dari `lib/data/dummy_data.dart`
  /// - `false` : panggil REST API asli ke `baseUrl`
  static bool useDummyData = true;

  /// Simulasi latency jaringan saat `useDummyData == true`.
  static Duration dummyDelay = const Duration(milliseconds: 300);

  /// Timeout default untuk request HTTP asli.
  static Duration requestTimeout = const Duration(seconds: 10);

  static Map<String, String> get defaultHeaders => const <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  static Uri buildUri(String path, [Map<String, dynamic>? queryParams]) {
    final normalizedBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$normalizedBase$normalizedPath');

    if (queryParams == null || queryParams.isEmpty) {
      return uri;
    }

    final filtered = <String, String>{};
    queryParams.forEach((key, value) {
      if (value != null) {
        filtered[key] = value.toString();
      }
    });

    return filtered.isEmpty ? uri : uri.replace(queryParameters: filtered);
  }

  static Future<void> simulateNetworkDelay() async {
    if (dummyDelay > Duration.zero) {
      await Future<void>.delayed(dummyDelay);
    }
  }

  /// Mendukung response JSON object langsung `{...}` maupun wrapper `{"data": {...}}`.
  static Map<String, dynamic> decodeMap(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      if (decoded['data'] is Map<String, dynamic>) {
        return decoded['data'] as Map<String, dynamic>;
      }
      return decoded;
    }
    throw const ApiException('Format response JSON object tidak valid.');
  }

  /// Mendukung response JSON array `[...]` maupun wrapper `{"items": [...]}` / `{"data": [...]}`.
  static List<Map<String, dynamic>> decodeList(String body) {
    final decoded = jsonDecode(body);
    List<dynamic>? rawList;

    if (decoded is List<dynamic>) {
      rawList = decoded;
    } else if (decoded is Map<String, dynamic>) {
      for (final key in const <String>['items', 'data', 'results', 'summary']) {
        if (decoded[key] is List<dynamic>) {
          rawList = decoded[key] as List<dynamic>;
          break;
        }
      }
    }

    if (rawList == null) {
      throw const ApiException('Format response JSON list tidak valid.');
    }

    return rawList.whereType<Map<String, dynamic>>().toList();
  }
}
