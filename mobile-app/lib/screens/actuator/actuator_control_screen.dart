import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/actuator_status.dart';
import '../../services/actuator_service.dart';
import '../../services/api_config.dart';
import '../../widgets/relay_toggle.dart';

class ActuatorControlScreen extends StatefulWidget {
  const ActuatorControlScreen({super.key, this.actuatorService});

  final ActuatorService? actuatorService;

  @override
  State<ActuatorControlScreen> createState() => _ActuatorControlScreenState();
}

class _ActuatorControlScreenState extends State<ActuatorControlScreen> {
  late final ActuatorService _actuatorService;

  ActuatorStatus _status = const ActuatorStatus();
  List<ActuatorStatus> _history = const <ActuatorStatus>[];

  bool _isLoading = true;
  String? _errorMessage;

  bool _isLedBusy = false;
  bool _isFanBusy = false;
  final Set<ActuatorPumpType> _busyPumps = <ActuatorPumpType>{};
  final Map<ActuatorPumpType, int> _pumpRemainingSeconds =
      <ActuatorPumpType, int>{};
  final Map<ActuatorPumpType, Timer> _pumpTimers = <ActuatorPumpType, Timer>{};

  @override
  void initState() {
    super.initState();
    _actuatorService = widget.actuatorService ?? ActuatorService();
    _loadData();
  }

  @override
  void dispose() {
    for (final timer in _pumpTimers.values) {
      timer.cancel();
    }
    _pumpTimers.clear();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _fetchCurrentStatus(),
        _actuatorService.getHistory(limit: 8),
      ]);

      if (!mounted) return;
      setState(() {
        _status = results[0] as ActuatorStatus;
        _history = results[1] as List<ActuatorStatus>;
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

  Future<ActuatorStatus> _fetchCurrentStatus() async {
    try {
      return await _actuatorService.getLiveStatus();
    } catch (_) {
      return _actuatorService.getLatest();
    }
  }

  Future<void> _handleToggleLed(bool turnOn) async {
    setState(() => _isLedBusy = true);
    try {
      final updated = await _actuatorService.toggleLed(turnOn);
      final history = await _actuatorService.getHistory(limit: 8);
      if (!mounted) return;
      setState(() {
        _status = updated;
        _history = history;
        _isLedBusy = false;
      });
      _showFeedback('LED Grow Light diubah ke ${turnOn ? 'ON' : 'OFF'}.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLedBusy = false);
      _showFeedback('Gagal mengubah LED: $e', isError: true);
    }
  }

  Future<void> _handleToggleFan(bool turnOn) async {
    setState(() => _isFanBusy = true);
    try {
      final updated = await _actuatorService.toggleFan(turnOn);
      final history = await _actuatorService.getHistory(limit: 8);
      if (!mounted) return;
      setState(() {
        _status = updated;
        _history = history;
        _isFanBusy = false;
      });
      _showFeedback('Exhaust Fan diubah ke ${turnOn ? 'ON' : 'OFF'}.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isFanBusy = false);
      _showFeedback('Gagal mengubah FAN: $e', isError: true);
    }
  }

  Future<void> _handleRunPump(
    ActuatorPumpType pumpType,
    int durationMs,
  ) async {
    setState(() => _busyPumps.add(pumpType));
    try {
      final updated = await _actuatorService.triggerPump(pumpType, durationMs);
      final history = await _actuatorService.getHistory(limit: 8);
      if (!mounted) return;

      final durationSec = (durationMs / 1000).ceil();
      setState(() {
        _status = updated;
        _history = history;
        _busyPumps.remove(pumpType);
        _pumpRemainingSeconds[pumpType] = durationSec;
      });

      _startPumpCountdown(pumpType, durationSec);
      _showFeedback(
        '${pumpType.label} dijalankan selama $durationSec detik ($durationMs ms).',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyPumps.remove(pumpType));
      _showFeedback('Gagal menjalankan ${pumpType.label}: $e', isError: true);
    }
  }

  void _startPumpCountdown(ActuatorPumpType pumpType, int totalSeconds) {
    _pumpTimers[pumpType]?.cancel();
    var remaining = totalSeconds;
    _pumpTimers[pumpType] = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        remaining--;
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (remaining <= 0) {
          timer.cancel();
          _pumpTimers.remove(pumpType);
          setState(() {
            _pumpRemainingSeconds.remove(pumpType);
            if (ApiConfig.useDummyData) {
              _status = _actuatorService.markDummyPumpIdle(pumpType);
            }
          });
        } else {
          setState(() {
            _pumpRemainingSeconds[pumpType] = remaining;
          });
        }
      },
    );
  }

  void _showFeedback(String message, {bool isError = false}) {
    final cs = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? cs.error : cs.surfaceContainerHigh,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: cs.primary));
    }

    if (_errorMessage != null && _history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.cloud_off_rounded, size: 52, color: cs.onSurfaceVariant),
              const SizedBox(height: 12),
              Text(
                'Gagal Memuat Status Aktuator',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadData,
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

    return RefreshIndicator(
      color: cs.primary,
      backgroundColor: cs.surfaceContainer,
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: <Widget>[
          // Heading bergaya Kalo
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Kontrol Aktuator',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Atur relay LED, kipas, dan pompa dosing.',
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _loadData,
                tooltip: 'Muat ulang',
                icon: Icon(
                  Icons.refresh_rounded,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _buildLiveStatusOverview(cs),
          const SizedBox(height: 20),

          const _SectionHeader(
            title: 'Kontrol Relay (ON / OFF)',
            subtitle: 'Toggle cepat lampu tumbuh dan sirkulasi udara',
          ),
          const SizedBox(height: 10),
          RelayToggleCard(
            title: 'LED Grow Light',
            subtitle: 'Pencahayaan buatan tanaman hidroponik',
            icon: Icons.lightbulb_outline_rounded,
            isOn: _status.isLedOn,
            activeColor: cs.secondary,
            isBusy: _isLedBusy,
            onChanged: _handleToggleLed,
          ),
          const SizedBox(height: 10),
          RelayToggleCard(
            title: 'Exhaust Fan',
            subtitle: 'Sirkulasi udara & pendinginan greenhouse',
            icon: Icons.air_rounded,
            isOn: _status.isFanOn,
            activeColor: cs.primary,
            isBusy: _isFanBusy,
            onChanged: _handleToggleFan,
          ),
          const SizedBox(height: 22),

          const _SectionHeader(
            title: 'Kontrol Pompa (Berbasis Durasi)',
            subtitle: 'Atur durasi detik (otomatis dikonversi ke ms saat kirim)',
          ),
          const SizedBox(height: 10),
          PumpControlCard(
            title: ActuatorPumpType.phUp.label,
            subtitle: ActuatorPumpType.phUp.description,
            apiName: ActuatorPumpType.phUp.apiName,
            icon: Icons.arrow_upward_rounded,
            accentColor: cs.primary,
            isActive: _status.isPumpActive(ActuatorPumpType.phUp),
            isBusy: _busyPumps.contains(ActuatorPumpType.phUp),
            remainingSeconds: _pumpRemainingSeconds[ActuatorPumpType.phUp],
            initialSeconds: 5,
            onRun: (ms) => _handleRunPump(ActuatorPumpType.phUp, ms),
          ),
          const SizedBox(height: 10),
          PumpControlCard(
            title: ActuatorPumpType.abMix.label,
            subtitle: ActuatorPumpType.abMix.description,
            apiName: ActuatorPumpType.abMix.apiName,
            icon: Icons.science_outlined,
            accentColor: cs.primary,
            isActive: _status.isPumpActive(ActuatorPumpType.abMix),
            isBusy: _busyPumps.contains(ActuatorPumpType.abMix),
            remainingSeconds: _pumpRemainingSeconds[ActuatorPumpType.abMix],
            initialSeconds: 10,
            onRun: (ms) => _handleRunPump(ActuatorPumpType.abMix, ms),
          ),
          const SizedBox(height: 10),
          PumpControlCard(
            title: ActuatorPumpType.phDown.label,
            subtitle: ActuatorPumpType.phDown.description,
            apiName: ActuatorPumpType.phDown.apiName,
            icon: Icons.arrow_downward_rounded,
            accentColor: cs.secondary,
            isActive: _status.isPumpActive(ActuatorPumpType.phDown),
            isBusy: _busyPumps.contains(ActuatorPumpType.phDown),
            remainingSeconds: _pumpRemainingSeconds[ActuatorPumpType.phDown],
            initialSeconds: 5,
            onRun: (ms) => _handleRunPump(ActuatorPumpType.phDown, ms),
          ),
          const SizedBox(height: 10),
          PumpControlCard(
            title: ActuatorPumpType.pump.label,
            subtitle: ActuatorPumpType.pump.description,
            apiName: ActuatorPumpType.pump.apiName,
            icon: Icons.water_outlined,
            accentColor: cs.secondary,
            isActive: _status.isPumpActive(ActuatorPumpType.pump),
            isBusy: _busyPumps.contains(ActuatorPumpType.pump),
            remainingSeconds: _pumpRemainingSeconds[ActuatorPumpType.pump],
            initialSeconds: 15,
            onRun: (ms) => _handleRunPump(ActuatorPumpType.pump, ms),
          ),
          const SizedBox(height: 22),

          const _SectionHeader(
            title: 'Riwayat Status Relay',
            subtitle: 'Log perubahan status aktuator terakhir',
          ),
          const SizedBox(height: 10),
          _buildHistoryCard(cs),
        ],
      ),
    );
  }

  Widget _buildLiveStatusOverview(ColorScheme cs) {
    final updatedStr = _status.timestamp != null
        ? DateFormat('dd MMM, HH:mm:ss').format(_status.timestamp!)
        : 'Real-time';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF191B18), Color(0xFF141614)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.power_settings_new_rounded, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Status Terkini Relay',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
              ),
              Text(
                updatedStr,
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _StatusPill(
                label: 'LED: ${_status.isLedOn ? 'ON' : 'OFF'}',
                isActive: _status.isLedOn,
                activeColor: cs.secondary,
              ),
              _StatusPill(
                label: 'FAN: ${_status.isFanOn ? 'ON' : 'OFF'}',
                isActive: _status.isFanOn,
                activeColor: cs.primary,
              ),
              _StatusPill(
                label: 'PH_UP: ${_status.phUp == true ? 'AKTIF' : 'OFF'}',
                isActive: _status.phUp == true,
                activeColor: cs.primary,
              ),
              _StatusPill(
                label: 'AB_MIX: ${_status.abMix == true ? 'AKTIF' : 'OFF'}',
                isActive: _status.abMix == true,
                activeColor: cs.primary,
              ),
              _StatusPill(
                label: 'PH_DOWN: ${_status.phDown == true ? 'AKTIF' : 'OFF'}',
                isActive: _status.phDown == true,
                activeColor: cs.secondary,
              ),
              _StatusPill(
                label: 'PUMP: ${_status.pump == true ? 'AKTIF' : 'OFF'}',
                isActive: _status.pump == true,
                activeColor: cs.secondary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(ColorScheme cs) {
    if (_history.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Center(
          child: Text(
            'Belum ada riwayat kontrol aktuator.',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF191B18), Color(0xFF141614)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _history.length,
        separatorBuilder: (context, index) => Divider(
          height: 1,
          color: cs.outlineVariant,
        ),
        itemBuilder: (_, index) {
          final item = _history[index];
          final ts = item.timestamp != null
              ? DateFormat('dd MMM, HH:mm:ss').format(item.timestamp!)
              : '-';
          final activePumps = <String>[
            if (item.phUp == true) 'PH_UP',
            if (item.abMix == true) 'AB_MIX',
            if (item.phDown == true) 'PH_DOWN',
            if (item.pump == true) 'PUMP',
          ];

          return ListTile(
            dense: true,
            leading: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '#${item.id ?? index + 1}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
            ),
            title: Text(
              'LED ${item.led ?? '-'} • FAN ${item.fan ?? '-'}'
              '${activePumps.isNotEmpty ? ' • ${activePumps.join(', ')}' : ''}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
            subtitle: Text(
              ts,
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.isActive,
    required this.activeColor,
  });

  final String label;
  final bool isActive;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = isActive ? activeColor : cs.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isActive ? color.withValues(alpha: 0.14) : const Color(0xFF101210),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? color.withValues(alpha: 0.42) : cs.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? color : const Color(0xFF4F554E),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
