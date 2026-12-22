import 'dart:math';

import '../models/actuator_status.dart';
import '../models/disease_log.dart';
import '../models/growth_log.dart';
import '../models/sensor_data.dart';

/// Kumpulan dummy JSON & state in-memory untuk testing tanpa backend online.
/// Semua objek di-parse melalui `fromJson` agar formatnya konsisten dengan schema FastAPI.
class DummyData {
  DummyData._();

  static final DateTime _anchorTime = DateTime.now();

  // ===========================================================================
  // 1. SENSOR DUMMY DATA (30 titik historis realistis + summary day/week/month)
  // ===========================================================================

  static List<Map<String, dynamic>> get sensorHistoryJson {
    return List<Map<String, dynamic>>.generate(30, (index) {
      // Index 0 = paling baru, index 29 = 29 jam lalu
      final ts = _anchorTime.subtract(Duration(hours: index));
      final hour = ts.hour;
      final wave = sin(index * 0.45);
      final dayFactor = (hour >= 7 && hour <= 17)
          ? sin(((hour - 7) / 10) * pi).clamp(0.0, 1.0)
          : 0.0;

      final ph = _round2(6.2 + wave * 0.45 + (index % 5 == 0 ? 0.18 : -0.06));
      final phVoltage = _round2(2.50 + (7.0 - ph) * 0.18);
      final tds = _round1(810 + cos(index * 0.35) * 95 + (index % 4) * 14);
      final tdsVoltage = _round2(tds / 530.0);
      final tempAir = _round1(24.4 + dayFactor * 1.9 + wave * 0.4);
      final tempUdara = _round1(26.2 + dayFactor * 6.8 + cos(index * 0.5) * 0.7);
      final humidity = _round1(78.0 - dayFactor * 16.0 + wave * 3.5);
      final ldr = (180 + dayFactor * 3420 + (index % 3) * 85).round();
      final distance = _round1(11.2 + (index * 0.12) % 3.4);
      final flow = _round2(2.45 + sin(index * 0.7) * 0.45);

      return <String, dynamic>{
        'id': 1030 - index,
        'timestamp': ts.toIso8601String(),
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
    });
  }

  static SensorData get liveSensor => SensorData.fromJson(sensorHistoryJson.first);

  static SensorData get latestSensor =>
      SensorData.fromJson(sensorHistoryJson.first);

  static List<SensorData> get sensorHistory =>
      sensorHistoryJson.map(SensorData.fromJson).toList();

  static List<SensorData> sensorSummary(SummaryPeriod period) {
    switch (period) {
      case SummaryPeriod.day:
        // 24 titik per jam (urut lama -> baru untuk chart)
        return sensorHistoryJson
            .take(24)
            .map(SensorData.fromJson)
            .toList()
            .reversed
            .toList();
      case SummaryPeriod.week:
        return List<SensorData>.generate(7, (i) {
          final daysAgo = 6 - i;
          final ts = DateTime(
            _anchorTime.year,
            _anchorTime.month,
            _anchorTime.day,
            12,
          ).subtract(Duration(days: daysAgo));
          final wave = sin(i * 0.9);
          final ph = _round2(6.15 + wave * 0.32);
          final tds = _round1(790 + i * 24 + wave * 35);
          return SensorData.fromJson(<String, dynamic>{
            'id': 2000 + i,
            'timestamp': ts.toIso8601String(),
            'ph': ph,
            'ph_voltage': _round2(2.50 + (7.0 - ph) * 0.18),
            'tds': tds,
            'tds_voltage': _round2(tds / 530.0),
            'temp_air': _round1(24.6 + wave * 0.9),
            'temp_udara': _round1(29.2 + cos(i * 0.7) * 2.4),
            'humidity': _round1(69.5 - wave * 5.5),
            'ldr': (2300 + wave * 650).round(),
            'distance': _round1(10.8 + i * 0.45),
            'flow': _round2(2.55 + wave * 0.28),
          });
        });
      case SummaryPeriod.month:
        return List<SensorData>.generate(30, (i) {
          final daysAgo = 29 - i;
          final ts = DateTime(
            _anchorTime.year,
            _anchorTime.month,
            _anchorTime.day,
            12,
          ).subtract(Duration(days: daysAgo));
          final wave = sin(i * 0.35);
          final ph = _round2(6.1 + wave * 0.48 + (i % 7 == 0 ? 0.25 : 0));
          final tds = _round1(640 + i * 11.5 + cos(i * 0.4) * 45);
          return SensorData.fromJson(<String, dynamic>{
            'id': 3000 + i,
            'timestamp': ts.toIso8601String(),
            'ph': ph,
            'ph_voltage': _round2(2.50 + (7.0 - ph) * 0.18),
            'tds': tds,
            'tds_voltage': _round2(tds / 530.0),
            'temp_air': _round1(24.2 + wave * 1.3),
            'temp_udara': _round1(28.8 + cos(i * 0.3) * 3.1),
            'humidity': _round1(71.0 - wave * 8.0),
            'ldr': (2100 + sin(i * 0.5) * 900).round(),
            'distance': _round1(9.5 + (i % 7) * 0.8),
            'flow': _round2(2.4 + cos(i * 0.5) * 0.35),
          });
        });
    }
  }

  // ===========================================================================
  // 2. ACTUATOR DUMMY STATE & HISTORY
  // ===========================================================================

  static int _nextActuatorId = 507;

  static ActuatorStatus _currentActuatorStatus = ActuatorStatus.fromJson(
    <String, dynamic>{
      'id': 506,
      'timestamp': _anchorTime.subtract(const Duration(minutes: 4)).toIso8601String(),
      'led': 'ON',
      'fan': 'OFF',
      'ph_up': false,
      'ab_mix': false,
      'ph_down': false,
      'pump': false,
    },
  );

  static final List<ActuatorStatus> _actuatorHistory = <ActuatorStatus>[
    _currentActuatorStatus,
    ActuatorStatus.fromJson(<String, dynamic>{
      'id': 505,
      'timestamp': _anchorTime.subtract(const Duration(minutes: 28)).toIso8601String(),
      'led': 'ON',
      'fan': 'ON',
      'ph_up': false,
      'ab_mix': false,
      'ph_down': false,
      'pump': true,
    }),
    ActuatorStatus.fromJson(<String, dynamic>{
      'id': 504,
      'timestamp': _anchorTime.subtract(const Duration(hours: 2)).toIso8601String(),
      'led': 'ON',
      'fan': 'OFF',
      'ph_up': false,
      'ab_mix': true,
      'ph_down': false,
      'pump': false,
    }),
    ActuatorStatus.fromJson(<String, dynamic>{
      'id': 503,
      'timestamp': _anchorTime.subtract(const Duration(hours: 4)).toIso8601String(),
      'led': 'ON',
      'fan': 'OFF',
      'ph_up': false,
      'ab_mix': false,
      'ph_down': true,
      'pump': false,
    }),
    ActuatorStatus.fromJson(<String, dynamic>{
      'id': 502,
      'timestamp': _anchorTime.subtract(const Duration(hours: 6)).toIso8601String(),
      'led': 'OFF',
      'fan': 'ON',
      'ph_up': true,
      'ab_mix': false,
      'ph_down': false,
      'pump': false,
    }),
    ActuatorStatus.fromJson(<String, dynamic>{
      'id': 501,
      'timestamp': _anchorTime.subtract(const Duration(hours: 9)).toIso8601String(),
      'led': 'OFF',
      'fan': 'OFF',
      'ph_up': false,
      'ab_mix': false,
      'ph_down': false,
      'pump': true,
    }),
  ];

  static ActuatorStatus get actuatorStatus => _currentActuatorStatus;

  static List<ActuatorStatus> get actuatorHistory =>
      List<ActuatorStatus>.unmodifiable(_actuatorHistory);

  static ActuatorStatus updateActuator({
    String? led,
    String? fan,
    bool? phUp,
    bool? abMix,
    bool? phDown,
    bool? pump,
    bool recordHistory = true,
  }) {
    final updated = _currentActuatorStatus.copyWith(
      id: recordHistory ? _nextActuatorId++ : _currentActuatorStatus.id,
      timestamp: DateTime.now(),
      led: led,
      fan: fan,
      phUp: phUp,
      abMix: abMix,
      phDown: phDown,
      pump: pump,
    );
    _currentActuatorStatus = updated;
    if (recordHistory) {
      _actuatorHistory.insert(0, updated);
    }
    return updated;
  }

  // ===========================================================================
  // 3. GROWTH LOG DUMMY DATA (8 entri mencakup keempat fase pertumbuhan)
  // ===========================================================================

  static List<Map<String, dynamic>> get growthLogsJson => <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 108,
          'timestamp': _anchorTime.subtract(const Duration(hours: 3)).toIso8601String(),
          'growth_stage': <String, dynamic>{
            'growth_class': 'Stage 04: Harvest Stage',
            'confidence': 0.954,
          },
          'image_url':
              'https://placehold.co/800x600/2E7D32/FFFFFF.png?text=Raw+Image+%23108%0AStage+04%3A+Harvest+Stage',
          'annotated_image_url':
              'https://placehold.co/800x600/1B5E20/E8F5E9.png?text=Annotated+%23108%0AStage+04+Harvest+(95.4%25)',
        },
        <String, dynamic>{
          'id': 107,
          'timestamp': _anchorTime.subtract(const Duration(days: 2, hours: 5)).toIso8601String(),
          'growth_stage': <String, dynamic>{
            'growth_class': 'Stage 04: Harvest Stage',
            'confidence': 0.912,
          },
          'image_url':
              'https://placehold.co/800x600/2E7D32/FFFFFF.png?text=Raw+Image+%23107%0AStage+04%3A+Harvest+Stage',
          'annotated_image_url':
              'https://placehold.co/800x600/1B5E20/E8F5E9.png?text=Annotated+%23107%0AStage+04+Harvest+(91.2%25)',
        },
        <String, dynamic>{
          'id': 106,
          'timestamp': _anchorTime.subtract(const Duration(days: 5, hours: 2)).toIso8601String(),
          'growth_stage': <String, dynamic>{
            'growth_class': 'Stage 03: Head Formation',
            'confidence': 0.931,
          },
          'image_url':
              'https://placehold.co/800x600/00897B/FFFFFF.png?text=Raw+Image+%23106%0AStage+03%3A+Head+Formation',
          'annotated_image_url':
              'https://placehold.co/800x600/00695C/E0F2F1.png?text=Annotated+%23106%0AStage+03+Head+Formation+(93.1%25)',
        },
        <String, dynamic>{
          'id': 105,
          'timestamp': _anchorTime.subtract(const Duration(days: 8, hours: 6)).toIso8601String(),
          'growth_stage': <String, dynamic>{
            'growth_class': 'Stage 03: Head Formation',
            'confidence': 0.876,
          },
          'image_url':
              'https://placehold.co/800x600/00897B/FFFFFF.png?text=Raw+Image+%23105%0AStage+03%3A+Head+Formation',
          'annotated_image_url':
              'https://placehold.co/800x600/00695C/E0F2F1.png?text=Annotated+%23105%0AStage+03+Head+Formation+(87.6%25)',
        },
        <String, dynamic>{
          'id': 104,
          'timestamp': _anchorTime.subtract(const Duration(days: 12, hours: 3)).toIso8601String(),
          'growth_stage': <String, dynamic>{
            'growth_class': 'Stage 02: Leafy Growth',
            'confidence': 0.943,
          },
          'image_url':
              'https://placehold.co/800x600/43A047/FFFFFF.png?text=Raw+Image+%23104%0AStage+02%3A+Leafy+Growth',
          'annotated_image_url':
              'https://placehold.co/800x600/2E7D32/E8F5E9.png?text=Annotated+%23104%0AStage+02+Leafy+Growth+(94.3%25)',
        },
        <String, dynamic>{
          'id': 103,
          'timestamp': _anchorTime.subtract(const Duration(days: 15, hours: 7)).toIso8601String(),
          'growth_stage': <String, dynamic>{
            'growth_class': 'Stage 02: Leafy Growth',
            'confidence': 0.864,
          },
          'image_url':
              'https://placehold.co/800x600/43A047/FFFFFF.png?text=Raw+Image+%23103%0AStage+02%3A+Leafy+Growth',
          'annotated_image_url':
              'https://placehold.co/800x600/2E7D32/E8F5E9.png?text=Annotated+%23103%0AStage+02+Leafy+Growth+(86.4%25)',
        },
        <String, dynamic>{
          'id': 102,
          'timestamp': _anchorTime.subtract(const Duration(days: 19, hours: 4)).toIso8601String(),
          'growth_stage': <String, dynamic>{
            'growth_class': 'Stage 01: Early Growth',
            'confidence': 0.892,
          },
          'image_url':
              'https://placehold.co/800x600/7CB342/FFFFFF.png?text=Raw+Image+%23102%0AStage+01%3A+Early+Growth',
          'annotated_image_url':
              'https://placehold.co/800x600/558B2F/F1F8E9.png?text=Annotated+%23102%0AStage+01+Early+Growth+(89.2%25)',
        },
        <String, dynamic>{
          'id': 101,
          'timestamp': _anchorTime.subtract(const Duration(days: 22, hours: 9)).toIso8601String(),
          'growth_stage': <String, dynamic>{
            'growth_class': 'Stage 01: Early Growth',
            'confidence': 0.818,
          },
          'image_url':
              'https://placehold.co/800x600/7CB342/FFFFFF.png?text=Raw+Image+%23101%0AStage+01%3A+Early+Growth',
          'annotated_image_url':
              'https://placehold.co/800x600/558B2F/F1F8E9.png?text=Annotated+%23101%0AStage+01+Early+Growth+(81.8%25)',
        },
      ];

  static List<GrowthLog> get growthLogs =>
      growthLogsJson.map(GrowthLog.fromJson).toList();

  // ===========================================================================
  // 4. DISEASE LOG DUMMY DATA (9 entri mencakup healthy + semua 6 kelas penyakit)
  // ===========================================================================

  static List<Map<String, dynamic>> get diseaseLogsJson =>
      <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 209,
          'timestamp': _anchorTime.subtract(const Duration(hours: 2)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'healthy',
            'confidence': 0.968,
            'is_healthy': true,
          },
          'image_url':
              'https://placehold.co/800x600/2E7D32/FFFFFF.png?text=Raw+Image+%23209%0AHealthy+Lettuce',
          'annotated_image_url':
              'https://placehold.co/800x600/1B5E20/E8F5E9.png?text=Annotated+%23209%0AHealthy+(96.8%25)',
        },
        <String, dynamic>{
          'id': 208,
          'timestamp': _anchorTime.subtract(const Duration(hours: 14)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'Downy_mildew_on_lettuce',
            'confidence': 0.884,
            'is_healthy': false,
          },
          'image_url':
              'https://placehold.co/800x600/C62828/FFFFFF.png?text=Raw+Image+%23208%0ADowny+Mildew',
          'annotated_image_url':
              'https://placehold.co/800x600/B71C1C/FFEBEE.png?text=Annotated+%23208%0ADowny+Mildew+(88.4%25)',
        },
        <String, dynamic>{
          'id': 207,
          'timestamp': _anchorTime.subtract(const Duration(days: 1, hours: 8)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'Powdery_mildew_on_lettuce',
            'confidence': 0.913,
            'is_healthy': false,
          },
          'image_url':
              'https://placehold.co/800x600/E65100/FFFFFF.png?text=Raw+Image+%23207%0APowdery+Mildew',
          'annotated_image_url':
              'https://placehold.co/800x600/BF360C/FFF3E0.png?text=Annotated+%23207%0APowdery+Mildew+(91.3%25)',
        },
        <String, dynamic>{
          'id': 206,
          'timestamp': _anchorTime.subtract(const Duration(days: 2, hours: 11)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'healthy',
            'confidence': 0.941,
            'is_healthy': true,
          },
          'image_url':
              'https://placehold.co/800x600/2E7D32/FFFFFF.png?text=Raw+Image+%23206%0AHealthy+Lettuce',
          'annotated_image_url':
              'https://placehold.co/800x600/1B5E20/E8F5E9.png?text=Annotated+%23206%0AHealthy+(94.1%25)',
        },
        <String, dynamic>{
          'id': 205,
          'timestamp': _anchorTime.subtract(const Duration(days: 4, hours: 3)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'Bacterial',
            'confidence': 0.857,
            'is_healthy': false,
          },
          'image_url':
              'https://placehold.co/800x600/AD1457/FFFFFF.png?text=Raw+Image+%23205%0ABacterial+Spot',
          'annotated_image_url':
              'https://placehold.co/800x600/880E4F/FCE4EC.png?text=Annotated+%23205%0ABacterial+(85.7%25)',
        },
        <String, dynamic>{
          'id': 204,
          'timestamp': _anchorTime.subtract(const Duration(days: 5, hours: 15)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'Septoria_Blight_on_lettuce',
            'confidence': 0.829,
            'is_healthy': false,
          },
          'image_url':
              'https://placehold.co/800x600/6A1B9A/FFFFFF.png?text=Raw+Image+%23204%0ASeptoria+Blight',
          'annotated_image_url':
              'https://placehold.co/800x600/4A148C/F3E5F5.png?text=Annotated+%23204%0ASeptoria+Blight+(82.9%25)',
        },
        <String, dynamic>{
          'id': 203,
          'timestamp': _anchorTime.subtract(const Duration(days: 7, hours: 4)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'Viral',
            'confidence': 0.794,
            'is_healthy': false,
          },
          'image_url':
              'https://placehold.co/800x600/D84315/FFFFFF.png?text=Raw+Image+%23203%0AViral+Mosaic',
          'annotated_image_url':
              'https://placehold.co/800x600/BF360C/FBE9E7.png?text=Annotated+%23203%0AViral+(79.4%25)',
        },
        <String, dynamic>{
          'id': 202,
          'timestamp': _anchorTime.subtract(const Duration(days: 9, hours: 6)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'Wilt_and_leaf_blight_on_lettuce',
            'confidence': 0.871,
            'is_healthy': false,
          },
          'image_url':
              'https://placehold.co/800x600/5D4037/FFFFFF.png?text=Raw+Image+%23202%0AWilt+%26+Leaf+Blight',
          'annotated_image_url':
              'https://placehold.co/800x600/3E2723/EFEBE9.png?text=Annotated+%23202%0AWilt+%26+Leaf+Blight+(87.1%25)',
        },
        <String, dynamic>{
          'id': 201,
          'timestamp': _anchorTime.subtract(const Duration(days: 11, hours: 2)).toIso8601String(),
          'disease_result': <String, dynamic>{
            'disease_class': 'healthy',
            'confidence': 0.952,
            'is_healthy': true,
          },
          'image_url':
              'https://placehold.co/800x600/2E7D32/FFFFFF.png?text=Raw+Image+%23201%0AHealthy+Lettuce',
          'annotated_image_url':
              'https://placehold.co/800x600/1B5E20/E8F5E9.png?text=Annotated+%23201%0AHealthy+(95.2%25)',
        },
      ];

  static List<DiseaseLog> get diseaseLogs =>
      diseaseLogsJson.map(DiseaseLog.fromJson).toList();

  static double _round1(double v) => double.parse(v.toStringAsFixed(1));
  static double _round2(double v) => double.parse(v.toStringAsFixed(2));
}
