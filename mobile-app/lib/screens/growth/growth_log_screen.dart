import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/growth_log.dart';
import '../../services/growth_service.dart';
import '../../widgets/log_list_item.dart';

/// Read-only riwayat deteksi fase pertumbuhan tanaman.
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
    if (lower.contains('stage 01')) return const Color(0xFF7CB342);
    if (lower.contains('stage 02')) return const Color(0xFF43A047);
    if (lower.contains('stage 03')) return const Color(0xFF00897B);
    if (lower.contains('stage 04')) return const Color(0xFF1B5E20);
    return const Color(0xFF2E7D32);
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _logs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.cloud_off_rounded, size: 52, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              const Text(
                'Gagal Memuat Log Pertumbuhan',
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
                onPressed: _loadLogs,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadLogs,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          if (_latestLog != null) ...<Widget>[
            _buildLatestStageCard(_latestLog!),
            const SizedBox(height: 18),
          ],
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Riwayat Deteksi Pertumbuhan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A2421),
                  ),
                ),
              ),
              Text(
                '${_logs.length} entri',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Belum ada riwayat pertumbuhan di database.',
                  style: TextStyle(color: Colors.grey.shade600),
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
                icon: Icons.eco_rounded,
                thumbnailUrl: log.annotatedImageUrl ?? log.imageUrl,
                subtitle: 'Log ID #${log.id}',
                onTap: () => _openDetail(log),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildLatestStageCard(GrowthLog latest) {
    final color = _stageColor(latest.growthStage.growthClass);
    final stageNum = latest.growthStage.stageNumber ?? 1;
    final pct = (latest.growthStage.confidence * 100).toStringAsFixed(1);
    final formattedTime =
        DateFormat('dd MMM yyyy, HH:mm').format(latest.timestamp);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.spa_rounded, color: color, size: 22),
              const SizedBox(width: 8),
              Text(
                'Fase Pertumbuhan Terbaru',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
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
          const SizedBox(height: 8),
          Text(
            latest.growthStage.growthClass,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A2421),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Terdeteksi pada $formattedTime • Tap item untuk melihat detail gambar',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 12),
          Row(
            children: List<Widget>.generate(4, (index) {
              final active = index + 1 <= stageNum;
              return Expanded(
                child: Container(
                  height: 7,
                  margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: active ? color : Colors.white.withValues(alpha: 0.7),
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
    final pct = (_log.growthStage.confidence * 100).toStringAsFixed(1);
    final formattedTime =
        DateFormat('dd MMM yyyy, HH:mm:ss').format(_log.timestamp);
    final activeUrl = _showAnnotated ? _log.annotatedImageUrl : _log.imageUrl;

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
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
                  color: Colors.grey.shade300,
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
                          fontWeight: FontWeight.w600,
                          color: widget.accentColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _log.growthStage.growthClass,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A2421),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Toggle Annotated vs Raw Image
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                    value: true,
                    icon: Icon(Icons.center_focus_strong_rounded, size: 18),
                    label: Text('Annotated Image'),
                  ),
                  ButtonSegment<bool>(
                    value: false,
                    icon: Icon(Icons.image_outlined, size: 18),
                    label: Text('Raw Image'),
                  ),
                ],
                selected: <bool>{_showAnnotated},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  setState(() => _showAnnotated = selection.first);
                },
              ),
            ),
            const SizedBox(height: 14),

            // Gambar besar (bisa pinch-to-zoom)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 3,
                child: LogPreviewImage(
                  imageUrl: activeUrl,
                  fallbackTitle: _log.growthStage.growthClass,
                  fallbackSubtitle:
                      'Confidence $pct% • Log #${_log.id}',
                  accentColor: widget.accentColor,
                  icon: Icons.eco_rounded,
                  isAnnotated: _showAnnotated,
                  width: double.infinity,
                  height: 250,
                  borderRadius: 16,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Cubit (pinch) gambar untuk memperbesar',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 18),

            // Metadata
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
        );
      },
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 126,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A2421),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
