import 'package:http/http.dart' as http;

import '../data/dummy_data.dart';
import '../models/growth_log.dart';
import 'api_config.dart';

/// Read-only service untuk riwayat deteksi fase pertumbuhan tanaman.
/// Endpoint `/prediction/*` sengaja tidak diimplementasikan.
class GrowthService {
  GrowthService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// `GET /growth/latest`
  Future<GrowthLog> getLatest() async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.growthLogs.first;
    }

    final uri = ApiConfig.buildUri('/growth/latest');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil data pertumbuhan terbaru.',
        statusCode: response.statusCode,
      );
    }

    return GrowthLog.fromJson(ApiConfig.decodeMap(response.body));
  }

  /// `GET /growth/history?start_date&end_date&limit&offset`
  Future<List<GrowthLog>> getHistory({
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
    int offset = 0,
  }) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      var items = DummyData.growthLogs;
      if (startDate != null) {
        items = items.where((e) => !e.timestamp.isBefore(startDate)).toList();
      }
      if (endDate != null) {
        items = items.where((e) => !e.timestamp.isAfter(endDate)).toList();
      }
      return items.skip(offset).take(limit).toList();
    }

    final uri = ApiConfig.buildUri('/growth/history', <String, dynamic>{
      if (startDate != null) 'start_date': startDate.toIso8601String(),
      if (endDate != null) 'end_date': endDate.toIso8601String(),
      'limit': limit,
      'offset': offset,
    });

    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil riwayat pertumbuhan.',
        statusCode: response.statusCode,
      );
    }

    return ApiConfig.decodeList(response.body)
        .map(GrowthLog.fromJson)
        .toList();
  }

  /// `GET /growth/{growth_id}`
  Future<GrowthLog> getById(int growthId) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      final match = DummyData.growthLogs.where((e) => e.id == growthId);
      if (match.isEmpty) {
        throw ApiException('Data growth log #$growthId tidak ditemukan.');
      }
      return match.first;
    }

    final uri = ApiConfig.buildUri('/growth/$growthId');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil detail growth log #$growthId.',
        statusCode: response.statusCode,
      );
    }

    return GrowthLog.fromJson(ApiConfig.decodeMap(response.body));
  }
}
