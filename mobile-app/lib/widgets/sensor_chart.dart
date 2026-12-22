import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/sensor_data.dart';

enum SensorChartMetric {
  tds('TDS Nutrisi', 'ppm', 0),
  ph('pH Larutan', 'pH', 2),
  tempAir('Suhu Air', '°C', 1),
  tempUdara('Suhu Udara', '°C', 1),
  humidity('Kelembapan', '%', 1),
  flow('Aliran Air', 'L/m', 2),
  distance('Jarak Air', 'cm', 1),
  ldr('Cahaya', 'ADC', 0);

  const SensorChartMetric(this.label, this.unit, this.decimals);

  final String label;
  final String unit;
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

enum _ChartMode { bar, line }

/// Capsule period switcher persis seperti "Week | Month | 3 Months | Year" pada referensi.
class PeriodCapsuleSwitcher extends StatelessWidget {
  const PeriodCapsuleSwitcher({
    super.key,
    required this.selectedPeriod,
    required this.onChanged,
  });

  final SummaryPeriod selectedPeriod;
  final ValueChanged<SummaryPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF141614),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: SummaryPeriod.values.map((period) {
          final isSelected = period == selectedPeriod;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(period),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? cs.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                ),
                alignment: Alignment.center,
                child: Text(
                  period.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? cs.onPrimary : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Grafik tren sensor bergaya Kalo (Bar gradien lime+amber peak & Line lime dots, sumbu Y kanan).
class SensorChart extends StatefulWidget {
  const SensorChart({
    super.key,
    required this.data,
    required this.selectedPeriod,
    required this.onPeriodChanged,
    this.isLoading = false,
    this.showPeriodSwitcher = false,
  });

  final List<SensorData> data;
  final SummaryPeriod selectedPeriod;
  final ValueChanged<SummaryPeriod> onPeriodChanged;
  final bool isLoading;
  final bool showPeriodSwitcher;

  @override
  State<SensorChart> createState() => _SensorChartState();
}

class _SensorChartState extends State<SensorChart> {
  SensorChartMetric _selectedMetric = SensorChartMetric.tds;
  _ChartMode _chartMode = _ChartMode.bar;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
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

    final values = spots.map((e) => e.y).toList();
    final avgValue = values.isEmpty
        ? null
        : values.reduce((a, b) => a + b) / values.length;
    final deltaPct = values.length >= 2 && values.first != 0
        ? ((values.last - values.first) / values.first.abs()) * 100
        : 0.0;
    final deltaPositive = deltaPct >= 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF191B18), Color(0xFF141614)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (widget.showPeriodSwitcher) ...<Widget>[
            PeriodCapsuleSwitcher(
              selectedPeriod: widget.selectedPeriod,
              onChanged: widget.onPeriodChanged,
            ),
            const SizedBox(height: 16),
          ],

          // Header KPI gaya Kalo: label + angka rata-rata besar + badge delta kanan
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Grafik Tren Sensor • ${_selectedMetric.label}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        Text(
                          avgValue != null
                              ? avgValue.toStringAsFixed(
                                  _selectedMetric.decimals,
                                )
                              : '--',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.7,
                            color: cs.onSurface,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_selectedMetric.unit} avg',
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  // Delta pill (seperti "↓ 8%" pada referensi)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (deltaPositive ? cs.primary : cs.secondary)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${deltaPositive ? '↑' : '↓'} ${deltaPct.abs().toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: deltaPositive ? cs.primary : cs.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  // Toggle Bar / Line compact
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF101210),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        _ModeChip(
                          icon: Icons.bar_chart_rounded,
                          selected: _chartMode == _ChartMode.bar,
                          onTap: () =>
                              setState(() => _chartMode = _ChartMode.bar),
                        ),
                        _ModeChip(
                          icon: Icons.show_chart_rounded,
                          selected: _chartMode == _ChartMode.line,
                          onTap: () =>
                              setState(() => _chartMode = _ChartMode.line),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Metric pills gelap
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: SensorChartMetric.values.map((metric) {
                final isSelected = metric == _selectedMetric;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedMetric = metric),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? cs.primary.withValues(alpha: 0.16)
                            : const Color(0xFF121412),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? cs.primary : cs.outlineVariant,
                        ),
                      ),
                      child: Text(
                        metric.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? cs.primary : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // Area Chart
          SizedBox(
            height: 195,
            child: widget.isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      color: cs.primary,
                      strokeWidth: 2.5,
                    ),
                  )
                : spots.isEmpty
                    ? Center(
                        child: Text(
                          'Belum ada data ${_selectedMetric.label} untuk periode ini.',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      )
                    : _chartMode == _ChartMode.bar
                        ? _buildKaloBarChart(validPoints, values, avgValue ?? 0)
                        : _buildKaloLineChart(spots, validPoints),
          ),

          // Ringkasan Min / Avg / Max
          if (!widget.isLoading && values.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            _buildStatsFooter(values),
          ],
        ],
      ),
    );
  }

  /// Bar Chart gradien lime + bar tertinggi berwarna amber (identik kartu "Calories intake").
  Widget _buildKaloBarChart(
    List<SensorData> allPoints,
    List<double> allValues,
    double avgValue,
  ) {
    final cs = Theme.of(context).colorScheme;
    // Ambil maks 10 bar agar bentuk kapsul bar selalu tegas seperti desain referensi
    final List<SensorData> points;
    final List<double> values;
    if (allPoints.length > 10) {
      final step = allPoints.length / 8;
      points = <SensorData>[];
      values = <double>[];
      for (var i = 0; i < 8; i++) {
        final idx = (i * step).floor().clamp(0, allPoints.length - 1);
        points.add(allPoints[idx]);
        values.add(allValues[idx]);
      }
    } else {
      points = allPoints;
      values = allValues;
    }

    final maxVal = values.reduce(max);
    final minVal = values.reduce(min);
    final bottomY = minVal < 0 ? minVal * 1.1 : 0.0;
    final yInterval = _niceStep((maxVal <= 0 ? 10.0 : maxVal * 1.15) / 3);
    final topY = (yInterval * 3) < maxVal * 1.05
        ? yInterval * 4
        : yInterval * 3;

    var peakIndex = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] > values[peakIndex]) peakIndex = i;
    }

    return BarChart(
      BarChartData(
        minY: bottomY,
        maxY: topY,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: Color(0xFF232722),
            strokeWidth: 1,
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: <HorizontalLine>[
            HorizontalLine(
              y: avgValue,
              color: const Color(0xFF5D655B),
              strokeWidth: 1,
              dashArray: <int>[4, 4],
            ),
          ],
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              interval: yInterval,
              getTitlesWidget: (value, meta) {
                if (value > topY * 0.99) return const SizedBox.shrink();
                return SideTitleWidget(
                  meta: meta,
                  space: 8,
                  child: Text(
                    value.toStringAsFixed(
                      _selectedMetric.decimals == 0 ? 0 : 1,
                    ),
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF747B72),
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (value, meta) {
                final idx = value.round();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                final ts = points[idx].timestamp;
                final label = ts == null
                    ? '#${idx + 1}'
                    : widget.selectedPeriod == SummaryPeriod.day
                        ? DateFormat('HH').format(ts)
                        : DateFormat('dd/M').format(ts);
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: idx == peakIndex
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: idx == peakIndex
                          ? cs.secondary
                          : const Color(0xFF747B72),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => const Color(0xFF232722),
            tooltipRoundedRadius: 10,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final idx = group.x.clamp(0, points.length - 1);
              final ts = points[idx].timestamp;
              final timeStr = ts == null
                  ? ''
                  : widget.selectedPeriod == SummaryPeriod.day
                      ? DateFormat('dd MMM, HH:mm').format(ts)
                      : DateFormat('dd MMM').format(ts);
              return BarTooltipItem(
                '${rod.toY.toStringAsFixed(_selectedMetric.decimals)} ${_selectedMetric.unit}\n$timeStr',
                TextStyle(
                  color: cs.onSurface,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        barGroups: List<BarChartGroupData>.generate(values.length, (i) {
          final isPeak = i == peakIndex;
          return BarChartGroupData(
            x: i,
            barRods: <BarChartRodData>[
              BarChartRodData(
                toY: values[i],
                width: 12,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                  bottom: Radius.circular(3),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isPeak
                      ? const <Color>[Color(0xFFF8CB66), Color(0xFFC4792B)]
                      : const <Color>[Color(0xFFCAE66B), Color(0xFF5D7A28)],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  /// Line Chart kurva lime dengan titik solid + sumbu Y kanan (identik kartu "Weight trend").
  Widget _buildKaloLineChart(List<FlSpot> spots, List<SensorData> points) {
    final cs = Theme.of(context).colorScheme;
    final values = spots.map((e) => e.y).toList();
    final minVal = values.reduce(min);
    final maxVal = values.reduce(max);
    final spread = maxVal - minVal;
    final padding = spread == 0
        ? (maxVal.abs() * 0.1).clamp(0.5, 10.0)
        : spread * 0.22;
    final minY = minVal - padding;
    final maxY = maxVal + padding;
    final horizontalInterval = ((maxY - minY) / 3).clamp(0.1, double.infinity);
    final labelStep = max(1, (points.length / 5).ceil());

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
          getDrawingHorizontalLine: (_) => const FlLine(
            color: Color(0xFF232722),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              interval: horizontalInterval,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 8,
                  child: Text(
                    value.toStringAsFixed(
                      _selectedMetric.decimals == 0 ? 0 : 1,
                    ),
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF747B72),
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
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
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF747B72),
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
            getTooltipColor: (_) => const Color(0xFF232722),
            tooltipRoundedRadius: 10,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.round().clamp(0, points.length - 1);
                final ts = points[idx].timestamp;
                final timeStr = ts == null
                    ? ''
                    : widget.selectedPeriod == SummaryPeriod.day
                        ? DateFormat('dd MMM, HH:mm').format(ts)
                        : DateFormat('dd MMM yyyy').format(ts);
                final valStr = spot.y.toStringAsFixed(_selectedMetric.decimals);
                return LineTooltipItem(
                  '$valStr ${_selectedMetric.unit}\n$timeStr',
                  TextStyle(
                    color: cs.onSurface,
                    fontSize: 11,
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
            curveSmoothness: 0.2,
            color: cs.primary,
            barWidth: 2.6,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: spots.length <= 12,
              getDotPainter: (spot, percent, barData, index) =>
                  FlDotCirclePainter(
                radius: 4,
                color: cs.primary,
                strokeWidth: 2,
                strokeColor: const Color(0xFF161816),
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  cs.primary.withValues(alpha: 0.22),
                  cs.primary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _niceStep(double rawStep) {
    if (rawStep <= 0) return 1.0;
    final exp = (log(rawStep) / ln10).floor();
    final magnitude = pow(10, exp).toDouble();
    final normalized = rawStep / magnitude;
    final double nice;
    if (normalized <= 1.0) {
      nice = 1.0;
    } else if (normalized <= 2.0) {
      nice = 2.0;
    } else if (normalized <= 2.5) {
      nice = 2.5;
    } else if (normalized <= 5.0) {
      nice = 5.0;
    } else {
      nice = 10.0;
    }
    return nice * magnitude;
  }

  Widget _buildStatsFooter(List<double> values) {
    final cs = Theme.of(context).colorScheme;
    final minVal = values.reduce(min);
    final maxVal = values.reduce(max);
    final avgVal = values.reduce((a, b) => a + b) / values.length;
    String fmt(double v) =>
        '${v.toStringAsFixed(_selectedMetric.decimals)} ${_selectedMetric.unit}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF111311),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          _StatItem(label: 'Min', value: fmt(minVal)),
          _StatItem(label: 'Rata-rata', value: fmt(avgVal), highlight: true),
          _StatItem(label: 'Max', value: fmt(maxVal)),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? cs.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(
          icon,
          size: 14,
          color: selected ? cs.onPrimary : cs.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: highlight ? cs.primary : cs.onSurface,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
