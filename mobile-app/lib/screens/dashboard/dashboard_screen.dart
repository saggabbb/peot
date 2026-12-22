import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/sensor_data.dart';
import '../../services/api_config.dart';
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
      setState(() {
        _isChartLoading = false;
      });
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _currentSensor == null) {
      return _buildErrorState();
    }

    final sensor = _currentSensor ?? const SensorData();
    final updatedAt = sensor.timestamp != null
        ? DateFormat('dd MMM yyyy, HH:mm:ss').format(sensor.timestamp!)
        : 'Baru saja';

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          _buildStatusHeader(updatedAt),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Pembacaan Sensor Terkini',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A2421),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _loadAll,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Muat Ulang'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildSensorGrid(sensor),
          const SizedBox(height: 18),
          SensorChart(
            data: _summaryData,
            selectedPeriod: _selectedPeriod,
            onPeriodChanged: _onPeriodChanged,
            isLoading: _isChartLoading,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusHeader(String updatedAt) {
    final isDummy = ApiConfig.useDummyData;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF1B5E20), Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.sensors_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isDummy
                      ? 'Monitoring Hidroponik (Mode Dummy)'
                      : 'Monitoring Hidroponik (Live API)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Update terakhir: $updatedAt',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorGrid(SensorData sensor) {
    final cards = <Widget>[
      SensorCard(
        title: 'pH Larutan',
        value: _formatNum(sensor.ph, decimals: 2),
        unit: 'pH',
        icon: Icons.science_rounded,
        accentColor: const Color(0xFF00897B),
        subtitle: sensor.phVoltage != null
            ? 'Tegangan: ${sensor.phVoltage!.toStringAsFixed(2)} V'
            : 'Ideal 5.5 – 6.8',
        statusLabel: _phStatus(sensor.ph).$1,
        statusColor: _phStatus(sensor.ph).$2,
      ),
      SensorCard(
        title: 'TDS Nutrisi',
        value: _formatNum(sensor.tds, decimals: 0),
        unit: 'ppm',
        icon: Icons.water_drop_rounded,
        accentColor: const Color(0xFF1976D2),
        subtitle: sensor.tdsVoltage != null
            ? 'Tegangan: ${sensor.tdsVoltage!.toStringAsFixed(2)} V'
            : 'Ideal 600 – 1000 ppm',
        statusLabel: _tdsStatus(sensor.tds).$1,
        statusColor: _tdsStatus(sensor.tds).$2,
      ),
      SensorCard(
        title: 'Suhu Air',
        value: _formatNum(sensor.tempAir, decimals: 1),
        unit: '°C',
        icon: Icons.thermostat_rounded,
        accentColor: const Color(0xFF0288D1),
        subtitle: 'Ideal 20 – 26 °C',
        statusLabel: _waterTempStatus(sensor.tempAir).$1,
        statusColor: _waterTempStatus(sensor.tempAir).$2,
      ),
      SensorCard(
        title: 'Suhu Udara',
        value: _formatNum(sensor.tempUdara, decimals: 1),
        unit: '°C',
        icon: Icons.device_thermostat_rounded,
        accentColor: const Color(0xFFEF6C00),
        subtitle: 'Lingkungan greenhouse',
        statusLabel: _airTempStatus(sensor.tempUdara).$1,
        statusColor: _airTempStatus(sensor.tempUdara).$2,
      ),
      SensorCard(
        title: 'Kelembapan',
        value: _formatNum(sensor.humidity, decimals: 1),
        unit: '%',
        icon: Icons.water_rounded,
        accentColor: const Color(0xFF5E35B1),
        subtitle: 'Kelembapan udara (RH)',
        statusLabel: _humidityStatus(sensor.humidity).$1,
        statusColor: _humidityStatus(sensor.humidity).$2,
      ),
      SensorCard(
        title: 'Cahaya (LDR)',
        value: sensor.ldr?.toString() ?? '--',
        unit: 'ADC',
        icon: Icons.wb_sunny_rounded,
        accentColor: const Color(0xFFF9A825),
        subtitle: 'Intensitas cahaya',
        statusLabel: sensor.ldr == null
            ? null
            : (sensor.ldr! >= 1000 ? 'Terang' : 'Redup'),
        statusColor: sensor.ldr == null
            ? null
            : (sensor.ldr! >= 1000
                ? const Color(0xFF2E7D32)
                : const Color(0xFF607D8B)),
      ),
      SensorCard(
        title: 'Jarak Air',
        value: _formatNum(sensor.distance, decimals: 1),
        unit: 'cm',
        icon: Icons.straighten_rounded,
        accentColor: const Color(0xFF3949AB),
        subtitle: 'Sensor ultrasonik tangki',
        statusLabel: sensor.distance == null
            ? null
            : (sensor.distance! <= 20 ? 'Cukup' : 'Rendah'),
        statusColor: sensor.distance == null
            ? null
            : (sensor.distance! <= 20
                ? const Color(0xFF2E7D32)
                : const Color(0xFFD32F2F)),
      ),
      SensorCard(
        title: 'Aliran Air',
        value: _formatNum(sensor.flow, decimals: 2),
        unit: 'L/m',
        icon: Icons.waves_rounded,
        accentColor: const Color(0xFF00ACC1),
        subtitle: 'Debit sirkulasi pipa',
        statusLabel: sensor.flow == null
            ? null
            : (sensor.flow! > 0.5 ? 'Mengalir' : 'Terhenti'),
        statusColor: sensor.flow == null
            ? null
            : (sensor.flow! > 0.5
                ? const Color(0xFF2E7D32)
                : const Color(0xFFD32F2F)),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 700 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: crossAxisCount == 4 ? 1.15 : 1.18,
          ),
          itemBuilder: (_, index) => cards[index],
        );
      },
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.cloud_off_rounded, size: 52, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text(
              'Gagal Memuat Data Sensor',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _errorMessage ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadAll,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  (String?, Color?) _phStatus(double? ph) {
    if (ph == null) return (null, null);
    if (ph < 5.5) return ('Asam', const Color(0xFFE65100));
    if (ph > 6.8) return ('Basa', const Color(0xFFD32F2F));
    return ('Optimal', const Color(0xFF2E7D32));
  }

  (String?, Color?) _tdsStatus(double? tds) {
    if (tds == null) return (null, null);
    if (tds < 600) return ('Rendah', const Color(0xFFE65100));
    if (tds > 1100) return ('Tinggi', const Color(0xFFD32F2F));
    return ('Optimal', const Color(0xFF2E7D32));
  }

  (String?, Color?) _waterTempStatus(double? temp) {
    if (temp == null) return (null, null);
    if (temp > 28) return ('Hangat', const Color(0xFFE65100));
    if (temp < 18) return ('Dingin', const Color(0xFF1976D2));
    return ('Optimal', const Color(0xFF2E7D32));
  }

  (String?, Color?) _airTempStatus(double? temp) {
    if (temp == null) return (null, null);
    if (temp > 32) return ('Panas', const Color(0xFFD32F2F));
    if (temp < 20) return ('Sejuk', const Color(0xFF1976D2));
    return ('Ideal', const Color(0xFF2E7D32));
  }

  (String?, Color?) _humidityStatus(double? rh) {
    if (rh == null) return (null, null);
    if (rh < 50) return ('Kering', const Color(0xFFE65100));
    if (rh > 85) return ('Lembap', const Color(0xFF1976D2));
    return ('Optimal', const Color(0xFF2E7D32));
  }
}
