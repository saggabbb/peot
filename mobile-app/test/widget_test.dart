import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tumbuhkan/main.dart';
import 'package:tumbuhkan/models/actuator_status.dart';
import 'package:tumbuhkan/models/disease_log.dart';
import 'package:tumbuhkan/models/growth_log.dart';
import 'package:tumbuhkan/models/sensor_data.dart';
import 'package:tumbuhkan/services/actuator_service.dart';
import 'package:tumbuhkan/services/api_config.dart';
import 'package:tumbuhkan/services/disease_service.dart';
import 'package:tumbuhkan/services/growth_service.dart';
import 'package:tumbuhkan/services/sensor_service.dart';

void main() {
  setUp(() {
    ApiConfig.useDummyData = true;
    ApiConfig.dummyDelay = Duration.zero;
  });

  group('Model serialization (fromJson / toJson)', () {
    test('SensorData handles full and nullable fields', () {
      final parsed = SensorData.fromJson(<String, dynamic>{
        'id': 42,
        'timestamp': '2026-12-22T10:30:00.000Z',
        'ph': 6.35,
        'ph_voltage': 2.61,
        'tds': 840.5,
        'tds_voltage': 1.58,
        'temp_air': 24.8,
        'temp_udara': 29.4,
        'humidity': 71.2,
        'ldr': 2450,
        'distance': 11.4,
        'flow': 2.65,
      });

      expect(parsed.id, 42);
      expect(parsed.timestamp, isNotNull);
      expect(parsed.ph, 6.35);
      expect(parsed.ldr, 2450);
      expect(parsed.toJson()['temp_air'], 24.8);

      final nullableParsed = SensorData.fromJson(<String, dynamic>{
        'ph': null,
        'ldr': null,
      });
      expect(nullableParsed.ph, isNull);
      expect(nullableParsed.ldr, isNull);
      expect(nullableParsed.timestamp, isNull);
    });

    test('ActuatorStatus & ActuatorControlRequest match backend schema', () {
      final status = ActuatorStatus.fromJson(<String, dynamic>{
        'id': 10,
        'timestamp': '2026-12-22T10:30:00.000Z',
        'led': 'ON',
        'fan': 'OFF',
        'ph_up': false,
        'ab_mix': true,
        'ph_down': false,
        'pump': false,
      });

      expect(status.isLedOn, isTrue);
      expect(status.isFanOn, isFalse);
      expect(status.abMix, isTrue);

      const controlReq = ActuatorControlRequest(
        ledState: 'ON',
        fanState: 'OFF',
        pumpDurationMs: 10000,
      );
      expect(controlReq.toJson(), <String, dynamic>{
        'LED': <String, dynamic>{'state': 'ON'},
        'FAN': <String, dynamic>{'state': 'OFF'},
        'PUMP': <String, dynamic>{'duration': 10000},
      });
    });

    test('GrowthLog and DiseaseLog parse nested objects and timestamps', () {
      final growth = GrowthLog.fromJson(<String, dynamic>{
        'id': 1,
        'timestamp': '2026-12-22T09:00:00.000Z',
        'growth_stage': <String, dynamic>{
          'growth_class': 'Stage 03: Head Formation',
          'confidence': 0.91,
        },
        'image_url': 'https://example.com/raw.jpg',
        'annotated_image_url': 'https://example.com/ann.jpg',
      });
      expect(growth.growthStage.growthClass, 'Stage 03: Head Formation');
      expect(growth.growthStage.stageNumber, 3);

      final disease = DiseaseLog.fromJson(<String, dynamic>{
        'id': 2,
        'timestamp': '2026-12-22T09:00:00.000Z',
        'disease_result': <String, dynamic>{
          'disease_class': 'Downy_mildew_on_lettuce',
          'confidence': 0.88,
          'is_healthy': false,
        },
        'image_url': 'https://example.com/raw2.jpg',
        'annotated_image_url': 'https://example.com/ann2.jpg',
      });
      expect(disease.diseaseResult.isHealthy, isFalse);
      expect(disease.diseaseResult.diseaseClass, 'Downy_mildew_on_lettuce');
    });
  });

  group('Dummy Services', () {
    test('SensorService returns realistic history and summaries', () async {
      final service = SensorService();
      final history = await service.getHistory();
      final daySummary = await service.getSummary(period: SummaryPeriod.day);
      final weekSummary = await service.getSummary(period: SummaryPeriod.week);
      final monthSummary =
          await service.getSummary(period: SummaryPeriod.month);

      expect(history.length, greaterThanOrEqualTo(20));
      expect(daySummary.length, 24);
      expect(weekSummary.length, 7);
      expect(monthSummary.length, 30);
    });

    test('ActuatorService toggles LED/FAN and triggers pumps', () async {
      final service = ActuatorService();
      final afterLed = await service.toggleLed(false);
      expect(afterLed.isLedOn, isFalse);

      final afterFan = await service.toggleFan(true);
      expect(afterFan.isFanOn, isTrue);

      final afterPump =
          await service.triggerPump(ActuatorPumpType.abMix, 5000);
      expect(afterPump.abMix, isTrue);
    });

    test('GrowthService & DiseaseService cover all classes and filtering',
        () async {
      final growthService = GrowthService();
      final growthLogs = await growthService.getHistory();
      expect(growthLogs.length, greaterThanOrEqualTo(5));
      expect(
        growthLogs.map((e) => e.growthStage.growthClass).toSet(),
        containsAll(GrowthStage.allClasses),
      );

      final diseaseService = DiseaseService();
      final diseaseLogs = await diseaseService.getHistory();
      expect(diseaseLogs.length, greaterThanOrEqualTo(7));
      expect(
        diseaseLogs.map((e) => e.diseaseResult.diseaseClass).toSet(),
        containsAll(DiseaseResult.allClasses),
      );

      final onlyHealthy = await diseaseService.getByClass('healthy');
      expect(onlyHealthy, isNotEmpty);
      expect(onlyHealthy.every((e) => e.diseaseResult.isHealthy), isTrue);
    });
  });

  group('UI Navigation & 4 Module Screens', () {
    testWidgets('Renders dark Kalo-styled 4 tabs cleanly without auth screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(const TumbuhkanApp());
      await tester.pumpAndSettle();

      // Verifikasi tema dark obsidian aktif
      final materialApp =
          tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);

      // Tab 1: Dashboard Sensor (header, period capsule, chart, KPI cards)
      expect(find.text('Sensor Hidroponik'), findsOneWidget);
      expect(find.text('Minggu'), findsOneWidget);
      expect(find.textContaining('Grafik Tren Sensor'), findsOneWidget);

      // Ganti periode ke Minggu & toggle ke Line chart
      await tester.tap(find.text('Minggu'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.show_chart_rounded));
      await tester.pumpAndSettle();

      // Scroll ke kartu pH & TDS serta Parameter Lainnya
      final dashboardScrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Parameter Lainnya'),
        250,
        scrollable: dashboardScrollable,
      );
      expect(find.text('pH Larutan'), findsWidgets);
      expect(find.text('TDS Nutrisi'), findsWidgets);
      expect(find.text('Suhu Air'), findsWidgets);

      // Tab 2: Kontrol Aktuator
      await tester.tap(find.text('Kontrol'));
      await tester.pumpAndSettle();
      expect(find.text('Kontrol Aktuator'), findsOneWidget);
      expect(find.text('LED Grow Light'), findsOneWidget);
      expect(find.text('Exhaust Fan'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Pompa pH Up'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Pompa pH Up'), findsOneWidget);

      // Tab 3: Log Pertumbuhan (read-only)
      await tester.tap(find.text('Pertumbuhan'));
      await tester.pumpAndSettle();
      expect(find.text('Log Pertumbuhan'), findsOneWidget);
      expect(find.text('Riwayat Deteksi Pertumbuhan'), findsOneWidget);
      expect(find.text('Stage 04: Harvest Stage'), findsWidgets);

      // Tap log item pertama untuk membuka detail modal (Annotated & Raw Image)
      await tester.scrollUntilVisible(
        find.text('Log ID #108'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Log ID #108'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Growth Log #108'), findsOneWidget);
      expect(find.text('Annotated Image'), findsOneWidget);
      expect(find.text('Raw Image'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Tab 4: Log Penyakit (read-only + filter dropdown by disease_class)
      await tester.tap(find.text('Penyakit'));
      await tester.pumpAndSettle();
      expect(find.text('Log Penyakit'), findsOneWidget);
      expect(find.text('Semua Kelas Penyakit'), findsOneWidget);
      expect(find.text('SEHAT'), findsWidgets);
      expect(find.text('PENYAKIT TERDETEKSI'), findsWidgets);

      // Uji filter dropdown -> pilih Healthy (Sehat)
      await tester.tap(find.text('Semua Kelas Penyakit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Healthy (Sehat)').last);
      await tester.pumpAndSettle();
      expect(find.text('SEHAT'), findsWidgets);
      expect(find.text('PENYAKIT TERDETEKSI'), findsNothing);
    });
  });
}
