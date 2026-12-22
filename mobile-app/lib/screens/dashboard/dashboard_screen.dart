import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/sensor_data.dart';
import '../../services/sensor_service.dart';
import '../../widgets/sensor_card.dart';
import '../../widgets/sensor_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.sensorService});

  final SensorService? sensorService;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final SensorService _sensorService;

  SensorData? _currentSensor;
  List<SensorData> _summaryData = const <SensorData>[];
  SummaryPeriod _selectedPeriod = SummaryPeriod.day;

  bool _isLoading = true;
  bool _isChartLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _sensorService = widget.sensorService ?? SensorService();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _fetchCurrentSensor(),
        _sensorService.getSummary(period: _selectedPeriod),
      ]);

      if (!mounted) return;
      setState(() {
        _currentSensor = results[0] as SensorData;
        _summaryData = results[1] as List<SensorData>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<SensorData> _fetchCurrentSensor() async {
    try {
      return await _sensorService.getLive();
    } catch (_) {
      return _sensorService.getLatest();
    }
  }

  Future<void> _onPeriodChanged(SummaryPeriod period) async {
    if (period == _selectedPeriod) return;
    setState(() {
      _selectedPeriod = period;
      _isChartLoading = true;
    });

    try {
      final summary = await _sensorService.getSummary(period: period);
      if (!mounted) return;
      setState(() {
        _summaryData = summary;
        _isChartLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isChartLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat chart: $e')),
      );
    }
  }

  String _formatNum(double? value, {int decimals = 1}) {
    if (value == null) return '--';
    return value.toStringAsFixed(decimals);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: cs.primary));
    }

    if (_errorMessage != null && _currentSensor == null) {
      return _buildErrorState(cs);
    }

    final sensor = _currentSensor ?? const SensorData();
    final updatedAt = sensor.timestamp != null
        ? DateFormat('dd MMM yyyy, HH:mm').format(sensor.timestamp!)
        : 'Baru saja';

    final phMeta = _phStatus(sensor.ph, cs);
    final tdsMeta = _tdsStatus(sensor.tds, cs);

    return RefreshIndicator(
      color: cs.primary,
      backgroundColor: cs.surfaceContainer,
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: <Widget>[
          // Heading seperti "Your progress / Small steps, big changes."
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Sensor Hidroponik',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Update terakhir • $updatedAt',
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _loadAll,
                tooltip: 'Muat ulang',
                icon: Icon(
                  Icons.refresh_rounded,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Capsule Period Switcher (Hari | Minggu | Bulan) gaya "Week | Month | ..."
          PeriodCapsuleSwitcher(
            selectedPeriod: _selectedPeriod,
            onChanged: _onPeriodChanged,
          ),
          const SizedBox(height: 16),

          // Hero Chart (Bar gradien lime+amber / Line lime dots + sumbu Y kanan)
          SensorChart(
            data: _summaryData,
            selectedPeriod: _selectedPeriod,
            onPeriodChanged: _onPeriodChanged,
            isLoading: _isChartLoading,
          ),
          const SizedBox(height: 14),

          // 2 Kartu KPI Unggulan (gaya "Streak" ring + "Daily goal" bar)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: SensorRingCard(
                    title: 'pH Larutan',
                    value: _formatNum(sensor.ph, decimals: 2),
                    unit: 'pH',
                    caption: sensor.phVoltage != null
                        ? '${phMeta.$1 ?? 'Status'} • ${sensor.phVoltage!.toStringAsFixed(2)} V'
                        : (phMeta.$1 ?? 'Ideal 5.5–6.8'),
                    progress: ((sensor.ph ?? 0) / 14.0).clamp(0.0, 1.0),
                    ringColor: phMeta.$2 ?? cs.secondary,
                    icon: Icons.science_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SensorGoalCard(
                    title: 'TDS Nutrisi',
                    value: _formatNum(sensor.tds, decimals: 0),
                    unit: 'ppm',
                    caption: sensor.tdsVoltage != null
                        ? '${tdsMeta.$1 ?? 'Nutrisi'} • ${sensor.tdsVoltage!.toStringAsFixed(2)} V'
                        : (tdsMeta.$1 ?? 'Target 600–1000'),
                    progress: ((sensor.tds ?? 0) / 1200.0).clamp(0.0, 1.0),
                    accentColor: tdsMeta.$2 ?? cs.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Section "Insights" / Parameter Sensor Lainnya
          Text(
            'Parameter Lainnya',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          _buildSecondarySensorGrid(sensor, cs),
        ],
      ),
    );
  }

  Widget _buildSecondarySensorGrid(SensorData sensor, ColorScheme cs) {
    final waterStatus = _waterTempStatus(sensor.tempAir, cs);
    final airStatus = _airTempStatus(sensor.tempUdara, cs);
    final humStatus = _humidityStatus(sensor.humidity, cs);

    final cards = <Widget>[
      SensorCard(
        title: 'Suhu Air',
        value: _formatNum(sensor.tempAir, decimals: 1),
        unit: '°C',
        icon: Icons.thermostat_rounded,
        accentColor: cs.primary,
        subtitle: 'Ideal 20–26°C',
        statusLabel: waterStatus.$1,
        statusColor: waterStatus.$2,
        progress: sensor.tempAir != null
            ? ((sensor.tempAir! - 15) / 25).clamp(0.0, 1.0)
            : null,
      ),
      SensorCard(
        title: 'Suhu Udara',
        value: _formatNum(sensor.tempUdara, decimals: 1),
        unit: '°C',
        icon: Icons.device_thermostat_rounded,
        accentColor: cs.secondary,
        subtitle: 'Greenhouse',
        statusLabel: airStatus.$1,
        statusColor: airStatus.$2,
        progress: sensor.tempUdara != null
            ? ((sensor.tempUdara! - 15) / 30).clamp(0.0, 1.0)
            : null,
      ),
      SensorCard(
        title: 'Kelembapan',
        value: _formatNum(sensor.humidity, decimals: 1),
        unit: '%',
        icon: Icons.water_drop_outlined,
        accentColor: cs.primary,
        subtitle: 'RH Udara',
        statusLabel: humStatus.$1,
        statusColor: humStatus.$2,
        progress: sensor.humidity != null
            ? (sensor.humidity! / 100.0).clamp(0.0, 1.0)
            : null,
      ),
      SensorCard(
        title: 'Cahaya (LDR)',
        value: sensor.ldr?.toString() ?? '--',
        unit: 'ADC',
        icon: Icons.wb_sunny_outlined,
        accentColor: cs.secondary,
        subtitle: 'Intensitas',
        statusLabel: sensor.ldr == null
            ? null
            : (sensor.ldr! >= 1000 ? 'Terang' : 'Redup'),
        statusColor: sensor.ldr == null
            ? null
            : (sensor.ldr! >= 1000 ? cs.primary : cs.onSurfaceVariant),
        progress: sensor.ldr != null
            ? (sensor.ldr! / 4095.0).clamp(0.0, 1.0)
            : null,
      ),
      SensorCard(
        title: 'Jarak Air',
        value: _formatNum(sensor.distance, decimals: 1),
        unit: 'cm',
        icon: Icons.straighten_rounded,
        accentColor: cs.primary,
        subtitle: 'Ultrasonik',
        statusLabel: sensor.distance == null
            ? null
            : (sensor.distance! <= 20 ? 'Cukup' : 'Rendah'),
        statusColor: sensor.distance == null
            ? null
            : (sensor.distance! <= 20 ? cs.primary : cs.error),
        progress: sensor.distance != null
            ? (1.0 - (sensor.distance! / 30.0)).clamp(0.0, 1.0)
            : null,
      ),
      SensorCard(
        title: 'Aliran Air',
        value: _formatNum(sensor.flow, decimals: 2),
        unit: 'L/m',
        icon: Icons.waves_rounded,
        accentColor: cs.primary,
        subtitle: 'Sirkulasi',
        statusLabel: sensor.flow == null
            ? null
            : (sensor.flow! > 0.5 ? 'Mengalir' : 'Terhenti'),
        statusColor: sensor.flow == null
            ? null
            : (sensor.flow! > 0.5 ? cs.primary : cs.error),
        progress: sensor.flow != null
            ? (sensor.flow! / 5.0).clamp(0.0, 1.0)
            : null,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 700 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: crossAxisCount == 3 ? 1.35 : 1.25,
          ),
          itemBuilder: (_, index) => cards[index],
        );
      },
    );
  }

  Widget _buildErrorState(ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.cloud_off_rounded, size: 52, color: cs.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              'Gagal Memuat Data Sensor',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _errorMessage ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadAll,
              style: FilledButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  (String?, Color?) _phStatus(double? ph, ColorScheme cs) {
    if (ph == null) return (null, null);
    if (ph < 5.5) return ('Asam', cs.secondary);
    if (ph > 6.8) return ('Basa', cs.error);
    return ('Optimal', cs.primary);
  }

  (String?, Color?) _tdsStatus(double? tds, ColorScheme cs) {
    if (tds == null) return (null, null);
    if (tds < 600) return ('Rendah', cs.secondary);
    if (tds > 1100) return ('Tinggi', cs.error);
    return ('Optimal', cs.primary);
  }

  (String?, Color?) _waterTempStatus(double? temp, ColorScheme cs) {
    if (temp == null) return (null, null);
    if (temp > 28) return ('Hangat', cs.secondary);
    if (temp < 18) return ('Dingin', cs.secondary);
    return ('Optimal', cs.primary);
  }

  (String?, Color?) _airTempStatus(double? temp, ColorScheme cs) {
    if (temp == null) return (null, null);
    if (temp > 32) return ('Panas', cs.error);
    if (temp < 20) return ('Sejuk', cs.secondary);
    return ('Ideal', cs.primary);
  }

  (String?, Color?) _humidityStatus(double? rh, ColorScheme cs) {
    if (rh == null) return (null, null);
    if (rh < 50) return ('Kering', cs.secondary);
    if (rh > 85) return ('Lembap', cs.secondary);
    return ('Optimal', cs.primary);
  }
}
