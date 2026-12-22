import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/dummy_data.dart';
import '../models/actuator_status.dart';
import 'api_config.dart';

class ActuatorService {
  ActuatorService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// `GET /actuators/status/live` — status real-time relay dari MQTT via backend.
  Future<ActuatorStatus> getLiveStatus() async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.actuatorStatus;
    }

    final uri = ApiConfig.buildUri('/actuators/status/live');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil status aktuator live.',
        statusCode: response.statusCode,
      );
    }

    return ActuatorStatus.fromJson(ApiConfig.decodeMap(response.body));
  }

  /// `GET /actuators/latest` — status terakhir dari database.
  Future<ActuatorStatus> getLatest() async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.actuatorStatus;
    }

    final uri = ApiConfig.buildUri('/actuators/latest');
    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil status aktuator terbaru.',
        statusCode: response.statusCode,
      );
    }

    return ActuatorStatus.fromJson(ApiConfig.decodeMap(response.body));
  }

  /// `GET /actuators/history?limit&offset`
  Future<List<ActuatorStatus>> getHistory({
    int limit = 20,
    int offset = 0,
  }) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.actuatorHistory.skip(offset).take(limit).toList();
    }

    final uri = ApiConfig.buildUri('/actuators/history', <String, dynamic>{
      'limit': limit,
      'offset': offset,
    });

    final response = await _client
        .get(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengambil riwayat aktuator.',
        statusCode: response.statusCode,
      );
    }

    return ApiConfig.decodeList(response.body)
        .map(ActuatorStatus.fromJson)
        .toList();
  }

  /// `POST /actuators/control` — kontrol gabungan relay & pompa.
  Future<ActuatorStatus> control(ActuatorControlRequest request) async {
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.updateActuator(
        led: request.ledState?.toUpperCase(),
        fan: request.fanState?.toUpperCase(),
        phUp: request.phUpDurationMs != null ? request.phUpDurationMs! > 0 : null,
        abMix:
            request.abMixDurationMs != null ? request.abMixDurationMs! > 0 : null,
        phDown: request.phDownDurationMs != null
            ? request.phDownDurationMs! > 0
            : null,
        pump: request.pumpDurationMs != null ? request.pumpDurationMs! > 0 : null,
      );
    }

    final uri = ApiConfig.buildUri('/actuators/control');
    final response = await _client
        .post(
          uri,
          headers: ApiConfig.defaultHeaders,
          body: jsonEncode(request.toJson()),
        )
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengirim perintah kontrol aktuator.',
        statusCode: response.statusCode,
      );
    }

    return _parseControlResponseOrFallback(response.body);
  }

  /// `POST /actuators/led/{ON|OFF}` — quick toggle LED.
  Future<ActuatorStatus> toggleLed(bool turnOn) async {
    final state = turnOn ? 'ON' : 'OFF';
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.updateActuator(led: state);
    }

    final uri = ApiConfig.buildUri('/actuators/led/$state');
    final response = await _client
        .post(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengubah status LED ke $state.',
        statusCode: response.statusCode,
      );
    }

    return _parseControlResponseOrFallback(response.body, ledFallback: state);
  }

  /// `POST /actuators/fan/{ON|OFF}` — quick toggle FAN.
  Future<ActuatorStatus> toggleFan(bool turnOn) async {
    final state = turnOn ? 'ON' : 'OFF';
    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.updateActuator(fan: state);
    }

    final uri = ApiConfig.buildUri('/actuators/fan/$state');
    final response = await _client
        .post(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal mengubah status FAN ke $state.',
        statusCode: response.statusCode,
      );
    }

    return _parseControlResponseOrFallback(response.body, fanFallback: state);
  }

  /// `POST /actuators/pump/{pump_name}/{duration}`
  /// [pumpType]: PH_UP, AB_MIX, PH_DOWN, PUMP
  /// [durationMs]: durasi dalam milidetik (ms)
  Future<ActuatorStatus> triggerPump(
    ActuatorPumpType pumpType,
    int durationMs,
  ) async {
    if (durationMs <= 0) {
      throw const ApiException('Durasi pompa harus lebih dari 0 ms.');
    }

    if (ApiConfig.useDummyData) {
      await ApiConfig.simulateNetworkDelay();
      return DummyData.updateActuator(
        phUp: pumpType == ActuatorPumpType.phUp ? true : null,
        abMix: pumpType == ActuatorPumpType.abMix ? true : null,
        phDown: pumpType == ActuatorPumpType.phDown ? true : null,
        pump: pumpType == ActuatorPumpType.pump ? true : null,
      );
    }

    final uri =
        ApiConfig.buildUri('/actuators/pump/${pumpType.apiName}/$durationMs');
    final response = await _client
        .post(uri, headers: ApiConfig.defaultHeaders)
        .timeout(ApiConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        'Gagal menjalankan ${pumpType.label}.',
        statusCode: response.statusCode,
      );
    }

    return _parseControlResponseOrFallback(response.body);
  }

  /// Menandai pompa selesai berjalan pada state dummy setelah countdown berakhir.
  ActuatorStatus markDummyPumpIdle(ActuatorPumpType pumpType) {
    return DummyData.updateActuator(
      phUp: pumpType == ActuatorPumpType.phUp ? false : null,
      abMix: pumpType == ActuatorPumpType.abMix ? false : null,
      phDown: pumpType == ActuatorPumpType.phDown ? false : null,
      pump: pumpType == ActuatorPumpType.pump ? false : null,
      recordHistory: false,
    );
  }

  Future<ActuatorStatus> _parseControlResponseOrFallback(
    String body, {
    String? ledFallback,
    String? fanFallback,
  }) async {
    try {
      final map = ApiConfig.decodeMap(body);
      final hasStatusFields = map.containsKey('led') ||
          map.containsKey('fan') ||
          map.containsKey('pump') ||
          map.containsKey('ph_up') ||
          map.containsKey('ab_mix') ||
          map.containsKey('ph_down');
      if (hasStatusFields) {
        return ActuatorStatus.fromJson(map);
      }
    } catch (_) {
      // Beberapa endpoint POST FastAPI hanya mengembalikan pesan ack {"status": "ok"}.
    }

    try {
      return await getLiveStatus();
    } catch (_) {
      return DummyData.actuatorStatus.copyWith(
        led: ledFallback,
        fan: fanFallback,
        timestamp: DateTime.now(),
      );
    }
  }
}
