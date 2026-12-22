enum ActuatorPumpType {
  phUp('PH_UP', 'Pompa pH Up', 'Menaikkan kadar pH larutan nutrisi'),
  abMix('AB_MIX', 'Pompa AB Mix', 'Menambahkan nutrisi hidroponik AB Mix'),
  phDown('PH_DOWN', 'Pompa pH Down', 'Menurunkan kadar pH larutan nutrisi'),
  pump('PUMP', 'Pompa Sirkulasi', 'Menjalankan pompa air utama NFT/DFT');

  const ActuatorPumpType(this.apiName, this.label, this.description);

  final String apiName;
  final String label;
  final String description;
}

class ActuatorStatus {
  const ActuatorStatus({
    this.id,
    this.timestamp,
    this.led,
    this.fan,
    this.phUp,
    this.abMix,
    this.phDown,
    this.pump,
  });

  final int? id;
  final DateTime? timestamp;
  final String? led;
  final String? fan;
  final bool? phUp;
  final bool? abMix;
  final bool? phDown;
  final bool? pump;

  bool get isLedOn => led?.toUpperCase() == 'ON';
  bool get isFanOn => fan?.toUpperCase() == 'ON';

  bool isPumpActive(ActuatorPumpType pumpType) {
    switch (pumpType) {
      case ActuatorPumpType.phUp:
        return phUp ?? false;
      case ActuatorPumpType.abMix:
        return abMix ?? false;
      case ActuatorPumpType.phDown:
        return phDown ?? false;
      case ActuatorPumpType.pump:
        return pump ?? false;
    }
  }

  factory ActuatorStatus.fromJson(Map<String, dynamic> json) {
    return ActuatorStatus(
      id: _parseInt(json['id']),
      timestamp: _parseDateTime(json['timestamp']),
      led: _parseRelayState(json['led'] ?? json['LED']),
      fan: _parseRelayState(json['fan'] ?? json['FAN']),
      phUp: _parseBool(json['ph_up'] ?? json['PH_UP']),
      abMix: _parseBool(json['ab_mix'] ?? json['AB_MIX']),
      phDown: _parseBool(json['ph_down'] ?? json['PH_DOWN']),
      pump: _parseBool(json['pump'] ?? json['PUMP']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp!.toIso8601String(),
      'led': led,
      'fan': fan,
      'ph_up': phUp,
      'ab_mix': abMix,
      'ph_down': phDown,
      'pump': pump,
    };
  }

  ActuatorStatus copyWith({
    int? id,
    DateTime? timestamp,
    String? led,
    String? fan,
    bool? phUp,
    bool? abMix,
    bool? phDown,
    bool? pump,
  }) {
    return ActuatorStatus(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      led: led ?? this.led,
      fan: fan ?? this.fan,
      phUp: phUp ?? this.phUp,
      abMix: abMix ?? this.abMix,
      phDown: phDown ?? this.phDown,
      pump: pump ?? this.pump,
    );
  }

  static String? _parseRelayState(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value ? 'ON' : 'OFF';
    if (value is String) return value.toUpperCase();
    return value.toString().toUpperCase();
  }

  static bool? _parseBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toUpperCase();
      if (normalized == 'TRUE' || normalized == 'ON' || normalized == '1') {
        return true;
      }
      if (normalized == 'FALSE' || normalized == 'OFF' || normalized == '0') {
        return false;
      }
    }
    return null;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toLocal();
    }
    return null;
  }
}

/// Payload untuk endpoint `POST /actuators/control`.
/// Contoh body:
/// `{"LED": {"state": "ON"}, "FAN": {"state": "OFF"}, "PUMP": {"duration": 10000}}`
class ActuatorControlRequest {
  const ActuatorControlRequest({
    this.ledState,
    this.fanState,
    this.phUpDurationMs,
    this.abMixDurationMs,
    this.phDownDurationMs,
    this.pumpDurationMs,
  });

  final String? ledState;
  final String? fanState;
  final int? phUpDurationMs;
  final int? abMixDurationMs;
  final int? phDownDurationMs;
  final int? pumpDurationMs;

  Map<String, dynamic> toJson() {
    final payload = <String, dynamic>{};
    if (ledState != null) {
      payload['LED'] = <String, dynamic>{'state': ledState!.toUpperCase()};
    }
    if (fanState != null) {
      payload['FAN'] = <String, dynamic>{'state': fanState!.toUpperCase()};
    }
    if (phUpDurationMs != null) {
      payload['PH_UP'] = <String, dynamic>{'duration': phUpDurationMs};
    }
    if (abMixDurationMs != null) {
      payload['AB_MIX'] = <String, dynamic>{'duration': abMixDurationMs};
    }
    if (phDownDurationMs != null) {
      payload['PH_DOWN'] = <String, dynamic>{'duration': phDownDurationMs};
    }
    if (pumpDurationMs != null) {
      payload['PUMP'] = <String, dynamic>{'duration': pumpDurationMs};
    }
    return payload;
  }
}
