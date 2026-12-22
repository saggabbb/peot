import 'package:http/http.dart' as http;

import '../data/dummy_data.dart';
import '../models/disease_log.dart';
import 'api_config.dart';

/// Read-only service untuk riwayat deteksi penyakit tanaman.
/// Endpoint `/prediction/*` sengaja tidak diimplementasikan.
class DiseaseService {
  DiseaseService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// `GET /disease/latest`
  Future<DiseaseLog> getLatest() async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.diseaseLogs.first;
    }

    final uri = ApiConfig.buildUri('/disease/latest');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil data deteksi penyakit terbaru.',
        statusCode: response.statusCode,
      );
    }

    return DiseaseLog.fromJson(ApiConfig.decodeMap(response.body));
  }

  /// `GET /disease/history?start_date&end_date&limit&offset`
  Future<List<DiseaseLog>> getHistory({
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
    int offset = 0,
  }) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      var items = DummyData.diseaseLogs;
      if (startDate != null) {
        items = items.where((e) => !e.timestamp.isBefore(startDate)).toList();
      }
      if (endDate != null) {
        items = items.where((e) => !e.timestamp.isAfter(endDate)).toList();
      }
      return items.skip(offset).take(limit).toList();
    }

    final uri = ApiConfig.buildUri('/disease/history', <String, dynamic>{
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
        'Gagal mengambil riwayat deteksi penyakit.',
        statusCode: response.statusCode,
      );
    }

    return ApiConfig.decodeList(response.body)
        .map(DiseaseLog.fromJson)
        .toList();
  }

  /// `GET /disease/by-class/{disease_class}`
  Future<List<DiseaseLog>> getByClass(String diseaseClass) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.diseaseLogs
          .where((e) => e.diseaseResult.diseaseClass == diseaseClass)
          .toList();
    }

    final encodedClass = Uri.encodeComponent(diseaseClass);
    final uri = ApiConfig.buildUri('/disease/by-class/$encodedClass');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal memfilter log penyakit untuk kelas $diseaseClass.',
        statusCode: response.statusCode,
      );
    }

    return ApiConfig.decodeList(response.body)
        .map(DiseaseLog.fromJson)
        .toList();
  }

  /// `GET /disease/{disease_id}`
  Future<DiseaseLog> getById(int diseaseId) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      final match = DummyData.diseaseLogs.where((e) => e.id == diseaseId);
      if (match.isEmpty) {
        throw ApiException('Data disease log #$diseaseId tidak ditemukan.');
      }
      return match.first;
    }

    final uri = ApiConfig.buildUri('/disease/$diseaseId');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil detail disease log #$diseaseId.',
        statusCode: response.statusCode,
      );
    }

    return DiseaseLog.fromJson(ApiConfig.decodeMap(response.body));
  }
}
