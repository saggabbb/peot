import 'package:http/http.dart' as http;

import '../data/dummy_data.dart';
import '../models/sensor_data.dart';
import 'api_config.dart';

class SensorService {
  SensorService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// `GET /sensors/live` — data real-time dari MQTT via backend.
  Future<SensorData> getLive() async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.liveSensor;
    }

    final uri = ApiConfig.buildUri('/sensors/live');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil data sensor live.',
        statusCode: response.statusCode,
      );
    }

    return SensorData.fromJson(ApiConfig.decodeMap(response.body));
  }

  /// `GET /sensors/latest` — data sensor terakhir dari PostgreSQL.
  Future<SensorData> getLatest() async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.latestSensor;
    }

    final uri = ApiConfig.buildUri('/sensors/latest');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil data sensor terbaru.',
        statusCode: response.statusCode,
      );
    }

    return SensorData.fromJson(ApiConfig.decodeMap(response.body));
  }

  /// `GET /sensors/history?start_date&end_date&limit&offset`
  Future<List<SensorData>> getHistory({
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
    int offset = 0,
  }) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      var items = DummyData.sensorHistory;
      if (startDate != null) {
        items = items
            .where((e) => e.timestamp != null && !e.timestamp!.isBefore(startDate))
            .toList();
      }
      if (endDate != null) {
        items = items
            .where((e) => e.timestamp != null && !e.timestamp!.isAfter(endDate))
            .toList();
      }
      return items.skip(offset).take(limit).toList();
    }

    final uri = ApiConfig.buildUri('/sensors/history', <String, dynamic>{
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
        'Gagal mengambil riwayat sensor.',
        statusCode: response.statusCode,
      );
    }

    return ApiConfig.decodeList(response.body)
        .map(SensorData.fromJson)
        .toList();
  }

  /// `GET /sensors/summary?period=day|week|month` — untuk grafik tren sensor.
  Future<List<SensorData>> getSummary({
    SummaryPeriod period = SummaryPeriod.day,
  }) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.sensorSummary(period);
    }

    final uri = ApiConfig.buildUri('/sensors/summary', <String, dynamic>{
      'period': period.apiValue,
    });

    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil ringkasan chart sensor.',
        statusCode: response.statusCode,
      );
    }

    return ApiConfig.decodeList(response.body)
        .map(SensorData.fromJson)
        .toList();
  }
}
