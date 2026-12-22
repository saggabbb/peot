import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/actuator_status.dart';
import '../../services/api_config.dart';
import '../../services/actuator_service.dart';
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
      _showFeedback('Kipas (FAN) diubah ke ${turnOn ? 'ON' : 'OFF'}.');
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.cloud_off_rounded, size: 52, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              const Text(
                'Gagal Memuat Status Aktuator',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          _buildLiveStatusOverview(),
          const SizedBox(height: 18),
          const _SectionHeader(
            title: 'Kontrol Relay (ON / OFF)',
            subtitle: 'Toggle cepat untuk lampu tumbuh dan sirkulasi udara',
          ),
          const SizedBox(height: 8),
          RelayToggleCard(
            title: 'LED Grow Light',
            subtitle: 'Pencahayaan buatan tanaman hidroponik',
            icon: Icons.lightbulb_rounded,
            isOn: _status.isLedOn,
            activeColor: const Color(0xFFF57C00),
            isBusy: _isLedBusy,
            onChanged: _handleToggleLed,
          ),
          const SizedBox(height: 10),
          RelayToggleCard(
            title: 'Exhaust Fan',
            subtitle: 'Sirkulasi udara & pendinginan greenhouse',
            icon: Icons.air_rounded,
            isOn: _status.isFanOn,
            activeColor: const Color(0xFF00897B),
            isBusy: _isFanBusy,
            onChanged: _handleToggleFan,
          ),
          const SizedBox(height: 20),
          const _SectionHeader(
            title: 'Kontrol Pompa (Berbasis Durasi)',
            subtitle: 'Atur durasi dalam detik (otomatis dikonversi ke ms)',
          ),
          const SizedBox(height: 8),
          PumpControlCard(
            title: ActuatorPumpType.phUp.label,
            subtitle: ActuatorPumpType.phUp.description,
            apiName: ActuatorPumpType.phUp.apiName,
            icon: Icons.arrow_upward_rounded,
            accentColor: const Color(0xFF00897B),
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
            icon: Icons.science_rounded,
            accentColor: const Color(0xFF2E7D32),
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
            accentColor: const Color(0xFFEF6C00),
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
            icon: Icons.water_rounded,
            accentColor: const Color(0xFF1976D2),
            isActive: _status.isPumpActive(ActuatorPumpType.pump),
            isBusy: _busyPumps.contains(ActuatorPumpType.pump),
            remainingSeconds: _pumpRemainingSeconds[ActuatorPumpType.pump],
            initialSeconds: 15,
            onRun: (ms) => _handleRunPump(ActuatorPumpType.pump, ms),
          ),
          const SizedBox(height: 20),
          const _SectionHeader(
            title: 'Riwayat Status Relay',
            subtitle: 'Log perubahan status aktuator terakhir dari backend',
          ),
          const SizedBox(height: 8),
          _buildHistoryCard(),
        ],
      ),
    );
  }

  Widget _buildLiveStatusOverview() {
    final updatedStr = _status.timestamp != null
        ? DateFormat('dd MMM, HH:mm:ss').format(_status.timestamp!)
        : 'Real-time';

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: Color(0xFF2E7D32),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Status Terkini Semua Relay',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A2421),
                    ),
                  ),
                ),
                Text(
                  updatedStr,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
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
                  activeColor: const Color(0xFFF57C00),
                ),
                _StatusPill(
                  label: 'FAN: ${_status.isFanOn ? 'ON' : 'OFF'}',
                  isActive: _status.isFanOn,
                  activeColor: const Color(0xFF00897B),
                ),
                _StatusPill(
                  label: 'PH_UP: ${_status.phUp == true ? 'AKTIF' : 'OFF'}',
                  isActive: _status.phUp == true,
                  activeColor: const Color(0xFF00897B),
                ),
                _StatusPill(
                  label: 'AB_MIX: ${_status.abMix == true ? 'AKTIF' : 'OFF'}',
                  isActive: _status.abMix == true,
                  activeColor: const Color(0xFF2E7D32),
                ),
                _StatusPill(
                  label: 'PH_DOWN: ${_status.phDown == true ? 'AKTIF' : 'OFF'}',
                  isActive: _status.phDown == true,
                  activeColor: const Color(0xFFEF6C00),
                ),
                _StatusPill(
                  label: 'PUMP: ${_status.pump == true ? 'AKTIF' : 'OFF'}',
                  isActive: _status.pump == true,
                  activeColor: const Color(0xFF1976D2),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard() {
    if (_history.isEmpty) {
      return Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text(
              'Belum ada riwayat kontrol aktuator.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _history.length,
        separatorBuilder: (context, index) => Divider(
          height: 1,
          color: Colors.grey.shade200,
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
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF2E7D32).withValues(alpha: 0.1),
              child: Text(
                '#${item.id ?? index + 1}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ),
            title: Text(
              'LED ${item.led ?? '-'} • FAN ${item.fan ?? '-'}'
              '${activePumps.isNotEmpty ? ' • ${activePumps.join(', ')}' : ''}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              ts,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A2421),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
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
    final color = isActive ? activeColor : Colors.grey.shade600;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isActive ? color.withValues(alpha: 0.12) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive ? color.withValues(alpha: 0.35) : Colors.grey.shade300,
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
              color: isActive ? color : Colors.grey.shade400,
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
