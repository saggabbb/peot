import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/growth_log.dart';
import '../../services/growth_service.dart';
import '../../widgets/log_list_item.dart';

/// Read-only riwayat deteksi fase pertumbuhan tanaman bergaya dark obsidian + lime.
/// Sengaja TIDAK menyediakan fitur upload foto / prediksi baru.
class GrowthLogScreen extends StatefulWidget {
  const GrowthLogScreen({super.key, this.growthService});

  final GrowthService? growthService;

  @override
  State<GrowthLogScreen> createState() => _GrowthLogScreenState();
}

class _GrowthLogScreenState extends State<GrowthLogScreen> {
  late final GrowthService _growthService;

  GrowthLog? _latestLog;
  List<GrowthLog> _logs = const <GrowthLog>[];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _growthService = widget.growthService ?? GrowthService();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _growthService.getLatest(),
        _growthService.getHistory(limit: 50),
      ]);

      if (!mounted) return;
      setState(() {
        _latestLog = results[0] as GrowthLog;
        _logs = results[1] as List<GrowthLog>;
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

  Color _stageColor(String growthClass) {
    final lower = growthClass.toLowerCase();
    if (lower.contains('stage 01')) return const Color(0xFF9AC95B);
    if (lower.contains('stage 02')) return const Color(0xFFB8D959);
    if (lower.contains('stage 03')) return const Color(0xFFCCE86F);
    if (lower.contains('stage 04')) return const Color(0xFFF5B74F);
    return const Color(0xFFB8D959);
  }

  String _stageShortBadge(GrowthStage stage) {
    final num = stage.stageNumber;
    if (num != null) return 'FASE 0$num / 04';
    return 'GROWTH LOG';
  }

  Future<void> _openDetail(GrowthLog log) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF141614),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _GrowthDetailSheet(
        initialLog: log,
        growthService: _growthService,
        accentColor: _stageColor(log.growthStage.growthClass),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: cs.primary));
    }

    if (_errorMessage != null && _logs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.cloud_off_rounded, size: 52, color: cs.onSurfaceVariant),
              const SizedBox(height: 12),
              Text(
                'Gagal Memuat Log Pertumbuhan',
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
                onPressed: _loadLogs,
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
      onRefresh: _loadLogs,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: <Widget>[
          // Heading gaya Kalo
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Log Pertumbuhan',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Histori fase pertumbuhan tanaman dari database.',
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _loadLogs,
                tooltip: 'Muat ulang',
                icon: Icon(
                  Icons.refresh_rounded,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_latestLog != null) ...<Widget>[
            _buildLatestStageCard(_latestLog!, cs),
            const SizedBox(height: 20),
          ],

          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Riwayat Deteksi Pertumbuhan',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                '${_logs.length} entri',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Belum ada riwayat pertumbuhan di database.',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            )
          else
            ..._logs.map((log) {
              final color = _stageColor(log.growthStage.growthClass);
              return LogListItem(
                title: log.growthStage.growthClass,
                badgeText: _stageShortBadge(log.growthStage),
                badgeColor: color,
                confidence: log.growthStage.confidence,
                timestamp: log.timestamp,
                icon: Icons.spa_rounded,
                thumbnailUrl: log.annotatedImageUrl ?? log.imageUrl,
                subtitle: 'Log ID #${log.id}',
                onTap: () => _openDetail(log),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildLatestStageCard(GrowthLog latest, ColorScheme cs) {
    final color = _stageColor(latest.growthStage.growthClass);
    final stageNum = latest.growthStage.stageNumber ?? 1;
    final pct = (latest.growthStage.confidence * 100).toStringAsFixed(1);
    final formattedTime =
        DateFormat('dd MMM yyyy, HH:mm').format(latest.timestamp);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF1A1D18), Color(0xFF141614)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.spa_rounded, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                'Fase Terbaru',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'Confidence $pct%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            latest.growthStage.growthClass,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Terdeteksi $formattedTime • Tap item untuk detail gambar',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Row(
            children: List<Widget>.generate(4, (index) {
              final active = index + 1 <= stageNum;
              return Expanded(
                child: Container(
                  height: 7,
                  margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: active ? color : const Color(0xFF282C27),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _GrowthDetailSheet extends StatefulWidget {
  const _GrowthDetailSheet({
    required this.initialLog,
    required this.growthService,
    required this.accentColor,
  });

  final GrowthLog initialLog;
  final GrowthService growthService;
  final Color accentColor;

  @override
  State<_GrowthDetailSheet> createState() => _GrowthDetailSheetState();
}

class _GrowthDetailSheetState extends State<_GrowthDetailSheet> {
  late GrowthLog _log;
  bool _showAnnotated = true;

  @override
  void initState() {
    super.initState();
    _log = widget.initialLog;
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    try {
      final fresh = await widget.growthService.getById(_log.id);
      if (!mounted) return;
      setState(() => _log = fresh);
    } catch (_) {
      // Tetap gunakan data awal jika refresh detail gagal.
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pct = (_log.growthStage.confidence * 100).toStringAsFixed(1);
    final formattedTime =
        DateFormat('dd MMM yyyy, HH:mm:ss').format(_log.timestamp);
    final activeUrl = _showAnnotated ? _log.annotatedImageUrl : _log.imageUrl;

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF343A33),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Detail Growth Log #${_log.id}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: widget.accentColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _log.growthStage.growthClass,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: cs.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Toggle Annotated vs Raw bergaya capsule Kalo
            _ImageModeCapsule(
              showAnnotated: _showAnnotated,
              onChanged: (v) => setState(() => _showAnnotated = v),
            ),
            const SizedBox(height: 14),

            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 3,
                child: LogPreviewImage(
                  imageUrl: activeUrl,
                  fallbackTitle: _log.growthStage.growthClass,
                  fallbackSubtitle: 'Confidence $pct% • Log #${_log.id}',
                  accentColor: widget.accentColor,
                  icon: Icons.spa_rounded,
                  isAnnotated: _showAnnotated,
                  width: double.infinity,
                  height: 250,
                  borderRadius: 18,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Cubit (pinch) gambar untuk memperbesar',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF191B18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                children: <Widget>[
                  _DetailInfoRow(label: 'ID Log', value: '#${_log.id}'),
                  _DetailInfoRow(
                    label: 'Fase Pertumbuhan',
                    value: _log.growthStage.growthClass,
                  ),
                  _DetailInfoRow(label: 'Confidence', value: '$pct%'),
                  _DetailInfoRow(label: 'Waktu Deteksi', value: formattedTime),
                  _DetailInfoRow(
                    label: 'Annotated URL',
                    value: _log.annotatedImageUrl ?? 'Tidak tersedia',
                  ),
                  _DetailInfoRow(
                    label: 'Raw Image URL',
                    value: _log.imageUrl ?? 'Tidak tersedia',
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ImageModeCapsule extends StatelessWidget {
  const _ImageModeCapsule({
    required this.showAnnotated,
    required this.onChanged,
  });

  final bool showAnnotated;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF101210),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(true),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: showAnnotated ? cs.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Annotated Image',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        showAnnotated ? FontWeight.w700 : FontWeight.w500,
                    color:
                        showAnnotated ? cs.onPrimary : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(false),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: !showAnnotated ? cs.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Raw Image',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        !showAnnotated ? FontWeight.w700 : FontWeight.w500,
                    color:
                        !showAnnotated ? cs.onPrimary : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
