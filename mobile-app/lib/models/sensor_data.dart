enum SummaryPeriod {
  day('day', 'Hari'),
  week('week', 'Minggu'),
  month('month', 'Bulan');

  const SummaryPeriod(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class SensorData {
  const SensorData({
    this.id,
    this.timestamp,
    this.ph,
    this.phVoltage,
    this.tds,
    this.tdsVoltage,
    this.tempAir,
    this.tempUdara,
    this.humidity,
    this.ldr,
    this.distance,
    this.flow,
  });

  final int? id;
  final DateTime? timestamp;
  final double? ph;
  final double? phVoltage;
  final double? tds;
  final double? tdsVoltage;
  final double? tempAir;
  final double? tempUdara;
  final double? humidity;
  final int? ldr;
  final double? distance;
  final double? flow;

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      id: _parseInt(json['id']),
      timestamp: _parseDateTime(
        json['timestamp'] ??
            json['bucket'] ??
            json['period_start'] ??
            json['date'],
      ),
      ph: _parseDouble(json['ph'] ?? json['avg_ph']),
      phVoltage: _parseDouble(json['ph_voltage'] ?? json['avg_ph_voltage']),
      tds: _parseDouble(json['tds'] ?? json['avg_tds']),
      tdsVoltage: _parseDouble(json['tds_voltage'] ?? json['avg_tds_voltage']),
      tempAir: _parseDouble(json['temp_air'] ?? json['avg_temp_air']),
      tempUdara: _parseDouble(json['temp_udara'] ?? json['avg_temp_udara']),
      humidity: _parseDouble(json['humidity'] ?? json['avg_humidity']),
      ldr: _parseInt(json['ldr'] ?? json['avg_ldr']),
      distance: _parseDouble(json['distance'] ?? json['avg_distance']),
      flow: _parseDouble(json['flow'] ?? json['avg_flow']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      if (timestamp != null) 'timestamp': timestamp!.toIso8601String(),
      'ph': ph,
      'ph_voltage': phVoltage,
      'tds': tds,
      'tds_voltage': tdsVoltage,
      'temp_air': tempAir,
      'temp_udara': tempUdara,
      'humidity': humidity,
      'ldr': ldr,
      'distance': distance,
      'flow': flow,
    };
  }

  SensorData copyWith({
    int? id,
    DateTime? timestamp,
    double? ph,
    double? phVoltage,
    double? tds,
    double? tdsVoltage,
    double? tempAir,
    double? tempUdara,
    double? humidity,
    int? ldr,
    double? distance,
    double? flow,
  }) {
    return SensorData(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      ph: ph ?? this.ph,
      phVoltage: phVoltage ?? this.phVoltage,
      tds: tds ?? this.tds,
      tdsVoltage: tdsVoltage ?? this.tdsVoltage,
      tempAir: tempAir ?? this.tempAir,
      tempUdara: tempUdara ?? this.tempUdara,
      humidity: humidity ?? this.humidity,
      ldr: ldr ?? this.ldr,
      distance: distance ?? this.distance,
      flow: flow ?? this.flow,
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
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
