import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/sensor_data.dart';

enum SensorChartMetric {
  ph('pH', '', Color(0xFF00897B), 2),
  tds('TDS', 'ppm', Color(0xFF1976D2), 0),
  tempAir('Suhu Air', '°C', Color(0xFF0288D1), 1),
  tempUdara('Suhu Udara', '°C', Color(0xFFEF6C00), 1),
  humidity('Kelembapan', '%', Color(0xFF5E35B1), 1),
  flow('Aliran', 'L/m', Color(0xFF00ACC1), 2),
  distance('Jarak Air', 'cm', Color(0xFF3949AB), 1),
  ldr('Cahaya', 'ADC', Color(0xFFF9A825), 0);

  const SensorChartMetric(this.label, this.unit, this.color, this.decimals);

  final String label;
  final String unit;
  final Color color;
  final int decimals;

  double? extract(SensorData data) {
    switch (this) {
      case SensorChartMetric.ph:
        return data.ph;
      case SensorChartMetric.tds:
        return data.tds;
      case SensorChartMetric.tempAir:
        return data.tempAir;
      case SensorChartMetric.tempUdara:
        return data.tempUdara;
      case SensorChartMetric.humidity:
        return data.humidity;
      case SensorChartMetric.flow:
        return data.flow;
      case SensorChartMetric.distance:
        return data.distance;
      case SensorChartMetric.ldr:
        return data.ldr?.toDouble();
    }
  }
}

class SensorChart extends StatefulWidget {
  const SensorChart({
    super.key,
    required this.data,
    required this.selectedPeriod,
    required this.onPeriodChanged,
    this.isLoading = false,
  });

  final List<SensorData> data;
  final SummaryPeriod selectedPeriod;
  final ValueChanged<SummaryPeriod> onPeriodChanged;
  final bool isLoading;

  @override
  State<SensorChart> createState() => _SensorChartState();
}

class _SensorChartState extends State<SensorChart> {
  SensorChartMetric _selectedMetric = SensorChartMetric.ph;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    final validPoints = <SensorData>[];

    for (var i = 0; i < widget.data.length; i++) {
      final point = widget.data[i];
      final value = _selectedMetric.extract(point);
      if (value != null) {
        spots.add(FlSpot(validPoints.length.toDouble(), value));
        validPoints.add(point);
      }
    }

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.show_chart_rounded,
                  color: _selectedMetric.color,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Grafik Tren Sensor',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A2421),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Switcher periode: day | week | month
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<SummaryPeriod>(
                segments: SummaryPeriod.values
                    .map(
                      (period) => ButtonSegment<SummaryPeriod>(
                        value: period,
                        label: Text(period.label),
                      ),
                    )
                    .toList(),
                selected: <SummaryPeriod>{widget.selectedPeriod},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    widget.onPeriodChanged(selection.first);
                  }
                },
              ),
            ),
            const SizedBox(height: 12),

            // Pemilih parameter sensor yang ditampilkan di chart
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: SensorChartMetric.values.map((metric) {
                  final isSelected = metric == _selectedMetric;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(metric.label),
                      selected: isSelected,
                      selectedColor: metric.color.withValues(alpha: 0.18),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color:
                            isSelected ? metric.color : Colors.grey.shade700,
                      ),
                      side: BorderSide(
                        color: isSelected
                            ? metric.color
                            : Colors.grey.shade300,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedMetric = metric;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Area Chart
            SizedBox(
              height: 220,
              child: widget.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : spots.isEmpty
                      ? Center(
                          child: Text(
                            'Belum ada data ${_selectedMetric.label} untuk periode ini.',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      : _buildLineChart(spots, validPoints),
            ),

            // Ringkasan Min / Avg / Max
            if (!widget.isLoading && spots.isNotEmpty) ...<Widget>[
              const SizedBox(height: 14),
              _buildStatsRow(spots),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLineChart(List<FlSpot> spots, List<SensorData> points) {
    final values = spots.map((e) => e.y).toList();
    final minVal = values.reduce(min);
    final maxVal = values.reduce(max);
    final spread = maxVal - minVal;
    final padding = spread == 0
        ? (maxVal.abs() * 0.1).clamp(0.5, 10.0)
        : spread * 0.18;
    final minY = minVal - padding;
    final maxY = maxVal + padding;
    final horizontalInterval = ((maxY - minY) / 4).clamp(0.1, double.infinity);
    final labelStep = max(1, (points.length / 4).ceil());
    final color = _selectedMetric.color;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: max(1, spots.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: horizontalInterval,
          getDrawingHorizontalLine: (_) => FlLine(
            color: Colors.grey.shade200,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: horizontalInterval,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    value.toStringAsFixed(_selectedMetric.decimals == 0 ? 0 : 1),
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade600,
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final idx = value.round();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                final isLast = idx == points.length - 1;
                if (idx % labelStep != 0 && !isLast) {
                  return const SizedBox.shrink();
                }
                final ts = points[idx].timestamp;
                final label = ts == null
                    ? '#${idx + 1}'
                    : widget.selectedPeriod == SummaryPeriod.day
                        ? DateFormat('HH:mm').format(ts)
                        : DateFormat('dd/MM').format(ts);
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.grey.shade600,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => const Color(0xFF1A2421),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.round().clamp(0, points.length - 1);
                final ts = points[idx].timestamp;
                final timeStr = ts == null
                    ? ''
                    : widget.selectedPeriod == SummaryPeriod.day
                        ? DateFormat('dd MMM, HH:mm').format(ts)
                        : DateFormat('dd MMM yyyy').format(ts);
                final unitSuffix =
                    _selectedMetric.unit.isEmpty ? '' : ' ${_selectedMetric.unit}';
                final valStr = spot.y.toStringAsFixed(_selectedMetric.decimals);
                return LineTooltipItem(
                  '$valStr$unitSuffix\n$timeStr',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: <LineChartBarData>[
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.25,
            color: color,
            barWidth: 2.8,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: spots.length <= 10,
              getDotPainter: (spot, percent, barData, index) =>
                  FlDotCirclePainter(
                radius: 3.5,
                color: Colors.white,
                strokeWidth: 2.2,
                strokeColor: color,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  color.withValues(alpha: 0.24),
                  color.withValues(alpha: 0.02),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(List<FlSpot> spots) {
    final values = spots.map((e) => e.y).toList();
    final minVal = values.reduce(min);
    final maxVal = values.reduce(max);
    final avgVal = values.reduce((a, b) => a + b) / values.length;
    final unitSuffix =
        _selectedMetric.unit.isEmpty ? '' : ' ${_selectedMetric.unit}';

    String format(double v) =>
        '${v.toStringAsFixed(_selectedMetric.decimals)}$unitSuffix';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _selectedMetric.color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          _StatChip(label: 'Min', value: format(minVal)),
          _StatChip(label: 'Rata-rata', value: format(avgVal)),
          _StatChip(label: 'Max', value: format(maxVal)),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A2421),
          ),
        ),
      ],
    );
  }
}
