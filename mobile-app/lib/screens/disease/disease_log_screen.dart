import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/disease_log.dart';
import '../../services/disease_service.dart';
import '../../widgets/log_list_item.dart';

/// Read-only riwayat deteksi penyakit tanaman bergaya dark obsidian + filter disease_class.
/// Sengaja TIDAK menyediakan fitur upload foto / prediksi baru.
class DiseaseLogScreen extends StatefulWidget {
  const DiseaseLogScreen({super.key, this.diseaseService});

  final DiseaseService? diseaseService;

  @override
  State<DiseaseLogScreen> createState() => _DiseaseLogScreenState();
}

class _DiseaseLogScreenState extends State<DiseaseLogScreen> {
  static const String _allFilter = '__ALL__';

  late final DiseaseService _diseaseService;

  DiseaseLog? _latestLog;
  List<DiseaseLog> _logs = const <DiseaseLog>[];
  String _selectedClass = _allFilter;

  bool _isLoading = true;
  bool _isFiltering = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _diseaseService = widget.diseaseService ?? DiseaseService();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _diseaseService.getLatest(),
        _fetchFilteredList(_selectedClass),
      ]);

      if (!mounted) return;
      setState(() {
        _latestLog = results[0] as DiseaseLog;
        _logs = results[1] as List<DiseaseLog>;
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

  Future<List<DiseaseLog>> _fetchFilteredList(String filterClass) {
    if (filterClass == _allFilter) {
      return _diseaseService.getHistory(limit: 50);
    }
    return _diseaseService.getByClass(filterClass);
  }

  Future<void> _onFilterChanged(String? newClass) async {
    if (newClass == null || newClass == _selectedClass) return;
    setState(() {
      _selectedClass = newClass;
      _isFiltering = true;
    });

    try {
      final filtered = await _fetchFilteredList(newClass);
      if (!mounted) return;
      setState(() {
        _logs = filtered;
        _isFiltering = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isFiltering = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memfilter log penyakit: $e')),
      );
    }
  }

  Color _diseaseBadgeColor(DiseaseResult result) {
    if (result.isHealthy || result.diseaseClass.toLowerCase() == 'healthy') {
      return const Color(0xFFB8D959); // Lime healthy
    }
    switch (result.diseaseClass) {
      case 'Bacterial':
        return const Color(0xFFE8635A); // Coral red
      case 'Downy_mildew_on_lettuce':
        return const Color(0xFFF07167); // Soft crimson
      case 'Powdery_mildew_on_lettuce':
        return const Color(0xFFF5B74F); // Warm amber
      case 'Septoria_Blight_on_lettuce':
        return const Color(0xFFC58AF9); // Muted violet
      case 'Viral':
        return const Color(0xFFFB8C5B); // Deep tangerine
      case 'Wilt_and_leaf_blight_on_lettuce':
        return const Color(0xFFD99B66); // Ochre brown
      default:
        return const Color(0xFFE8635A);
    }
  }

  Future<void> _openDetail(DiseaseLog log) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF141614),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _DiseaseDetailSheet(
        initialLog: log,
        diseaseService: _diseaseService,
        accentColor: _diseaseBadgeColor(log.diseaseResult),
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
                'Gagal Memuat Log Penyakit',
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
                onPressed: _loadInitial,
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
      onRefresh: _loadInitial,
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
                      'Log Penyakit',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Histori deteksi kesehatan & penyakit daun.',
                      style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _loadInitial,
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
            _buildLatestHealthBanner(_latestLog!, cs),
            const SizedBox(height: 16),
          ],

          _buildFilterDropdown(cs),
          const SizedBox(height: 18),

          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Riwayat Deteksi Penyakit',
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

          if (_isFiltering)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: cs.primary),
              ),
            )
          else if (_logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Tidak ada log penyakit untuk kategori yang dipilih.',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
            )
          else
            ..._logs.map((log) {
              final result = log.diseaseResult;
              final badgeColor = _diseaseBadgeColor(result);
              return LogListItem(
                title: result.displayName,
                badgeText: result.isHealthy ? 'SEHAT' : 'PENYAKIT TERDETEKSI',
                badgeColor: badgeColor,
                confidence: result.confidence,
                timestamp: log.timestamp,
                icon: result.isHealthy
                    ? Icons.verified_rounded
                    : Icons.bug_report_rounded,
                thumbnailUrl: log.annotatedImageUrl ?? log.imageUrl,
                subtitle: 'Kelas: ${result.diseaseClass} • ID #${log.id}',
                onTap: () => _openDetail(log),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildLatestHealthBanner(DiseaseLog latest, ColorScheme cs) {
    final result = latest.diseaseResult;
    final color = _diseaseBadgeColor(result);
    final pct = (result.confidence * 100).toStringAsFixed(1);
    final formattedTime =
        DateFormat('dd MMM yyyy, HH:mm').format(latest.timestamp);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFF1A1D18), Color(0xFF141614)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.34)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              result.isHealthy
                  ? Icons.health_and_safety_rounded
                  : Icons.warning_amber_rounded,
              color: color,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  result.isHealthy
                      ? 'Status Terbaru • Sehat'
                      : 'Status Terbaru • Perlu Perhatian',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  result.displayName,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Confidence $pct% • $formattedTime',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.filter_list_rounded,
            size: 19,
            color: cs.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedClass,
                isExpanded: true,
                dropdownColor: const Color(0xFF1A1D19),
                iconEnabledColor: cs.onSurfaceVariant,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
                items: <DropdownMenuItem<String>>[
                  const DropdownMenuItem<String>(
                    value: _allFilter,
                    child: Text('Semua Kelas Penyakit'),
                  ),
                  ...DiseaseResult.allClasses.map((cls) {
                    final isHealthy = cls == 'healthy';
                    return DropdownMenuItem<String>(
                      value: cls,
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isHealthy ? cs.primary : cs.error,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              DiseaseResult.formatClassName(cls),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                onChanged: _onFilterChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiseaseDetailSheet extends StatefulWidget {
  const _DiseaseDetailSheet({
    required this.initialLog,
    required this.diseaseService,
    required this.accentColor,
  });

  final DiseaseLog initialLog;
  final DiseaseService diseaseService;
  final Color accentColor;

  @override
  State<_DiseaseDetailSheet> createState() => _DiseaseDetailSheetState();
}

class _DiseaseDetailSheetState extends State<_DiseaseDetailSheet> {
  late DiseaseLog _log;
  bool _showAnnotated = true;

  @override
  void initState() {
    super.initState();
    _log = widget.initialLog;
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    try {
      final fresh = await widget.diseaseService.getById(_log.id);
      if (!mounted) return;
      setState(() => _log = fresh);
    } catch (_) {
      // Tetap gunakan data awal jika refresh detail gagal.
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final result = _log.diseaseResult;
    final pct = (result.confidence * 100).toStringAsFixed(1);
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: widget.accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          result.isHealthy ? 'SEHAT' : 'PENYAKIT TERDETEKSI',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: widget.accentColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        result.displayName,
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
            Container(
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
                      onTap: () => setState(() => _showAnnotated = true),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _showAnnotated
                              ? cs.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Annotated Image',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: _showAnnotated
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _showAnnotated
                                ? cs.onPrimary
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _showAnnotated = false),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: !_showAnnotated
                              ? cs.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Raw Image',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: !_showAnnotated
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: !_showAnnotated
                                ? cs.onPrimary
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 3,
                child: LogPreviewImage(
                  imageUrl: activeUrl,
                  fallbackTitle: result.displayName,
                  fallbackSubtitle: 'Confidence $pct% • Log #${_log.id}',
                  accentColor: widget.accentColor,
                  icon: result.isHealthy
                      ? Icons.verified_rounded
                      : Icons.bug_report_rounded,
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
                    label: 'Status Kesehatan',
                    value: result.isHealthy
                        ? 'Sehat (is_healthy: true)'
                        : 'Terindikasi Penyakit',
                  ),
                  _DetailInfoRow(
                    label: 'Disease Class',
                    value: result.diseaseClass,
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
