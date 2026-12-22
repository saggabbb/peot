import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/disease_log.dart';
import '../../services/disease_service.dart';
import '../../widgets/log_list_item.dart';

/// Read-only riwayat deteksi penyakit tanaman dengan filter dropdown by disease_class.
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
      return const Color(0xFF2E7D32);
    }
    switch (result.diseaseClass) {
      case 'Bacterial':
        return const Color(0xFFC2185B);
      case 'Downy_mildew_on_lettuce':
        return const Color(0xFFC62828);
      case 'Powdery_mildew_on_lettuce':
        return const Color(0xFFE65100);
      case 'Septoria_Blight_on_lettuce':
        return const Color(0xFF6A1B9A);
      case 'Viral':
        return const Color(0xFFD84315);
      case 'Wilt_and_leaf_blight_on_lettuce':
        return const Color(0xFF6D4C41);
      default:
        return const Color(0xFFD32F2F);
    }
  }

  Future<void> _openDetail(DiseaseLog log) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                'Gagal Memuat Log Penyakit',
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
                onPressed: _loadInitial,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          if (_latestLog != null) ...<Widget>[
            _buildLatestHealthBanner(_latestLog!),
            const SizedBox(height: 16),
          ],

          // Filter Dropdown by disease_class
          _buildFilterDropdown(),
          const SizedBox(height: 14),

          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Riwayat Deteksi Penyakit',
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

          if (_isFiltering)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Tidak ada log penyakit untuk kategori yang dipilih.',
                  style: TextStyle(color: Colors.grey.shade600),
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

  Widget _buildLatestHealthBanner(DiseaseLog latest) {
    final result = latest.diseaseResult;
    final color = _diseaseBadgeColor(result);
    final pct = (result.confidence * 100).toStringAsFixed(1);
    final formattedTime =
        DateFormat('dd MMM yyyy, HH:mm').format(latest.timestamp);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              result.isHealthy
                  ? Icons.health_and_safety_rounded
                  : Icons.warning_amber_rounded,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  result.isHealthy
                      ? 'Status Terbaru: Tanaman Sehat'
                      : 'Status Terbaru: Perlu Perhatian',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  result.displayName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A2421),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Confidence $pct% • $formattedTime',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.filter_list_rounded,
              size: 20,
              color: Color(0xFF2E7D32),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedClass,
                  isExpanded: true,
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
                                color: isHealthy
                                    ? const Color(0xFF2E7D32)
                                    : const Color(0xFFD32F2F),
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
    final result = _log.diseaseResult;
    final pct = (result.confidence * 100).toStringAsFixed(1);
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: widget.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          result.isHealthy ? 'SEHAT' : 'PENYAKIT TERDETEKSI',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: widget.accentColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        result.displayName,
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

            // Gambar besar (pinch-to-zoom)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 3,
                child: LogPreviewImage(
                  imageUrl: activeUrl,
                  fallbackTitle: result.displayName,
                  fallbackSubtitle:
                      'Confidence $pct% • Log #${_log.id}',
                  accentColor: widget.accentColor,
                  icon: result.isHealthy
                      ? Icons.verified_rounded
                      : Icons.bug_report_rounded,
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
              label: 'Status Kesehatan',
              value: result.isHealthy ? 'Sehat (is_healthy: true)' : 'Terindikasi Penyakit',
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
