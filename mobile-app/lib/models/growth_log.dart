class GrowthStage {
  const GrowthStage({
    required this.growthClass,
    required this.confidence,
  });

  static const List<String> allClasses = <String>[
    'Stage 01: Early Growth',
    'Stage 02: Leafy Growth',
    'Stage 03: Head Formation',
    'Stage 04: Harvest Stage',
  ];

  final String growthClass;
  final double confidence;

  factory GrowthStage.fromJson(Map<String, dynamic> json) {
    return GrowthStage(
      growthClass: (json['growth_class'] ?? 'Unknown Stage').toString(),
      confidence: _parseDouble(json['confidence']) ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'growth_class': growthClass,
      'confidence': confidence,
    };
  }

  /// Menampilkan nomor fase (1..4) jika cocok dengan format standar backend.
  int? get stageNumber {
    final lower = growthClass.toLowerCase();
    if (lower.contains('stage 01')) return 1;
    if (lower.contains('stage 02')) return 2;
    if (lower.contains('stage 03')) return 3;
    if (lower.contains('stage 04')) return 4;
    return null;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

class GrowthLog {
  const GrowthLog({
    required this.id,
    required this.timestamp,
    required this.growthStage,
    this.imageUrl,
    this.annotatedImageUrl,
  });

  final int id;
  final DateTime timestamp;
  final GrowthStage growthStage;
  final String? imageUrl;
  final String? annotatedImageUrl;

  factory GrowthLog.fromJson(Map<String, dynamic> json) {
    final stageMap = json['growth_stage'];
    return GrowthLog(
      id: (json['id'] as num?)?.toInt() ?? 0,
      timestamp: _parseDateTime(json['timestamp']) ?? DateTime.now(),
      growthStage: stageMap is Map<String, dynamic>
          ? GrowthStage.fromJson(stageMap)
          : GrowthStage(
              growthClass: (json['growth_class'] ?? 'Unknown Stage').toString(),
              confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
            ),
      imageUrl: json['image_url']?.toString(),
      annotatedImageUrl: json['annotated_image_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'growth_stage': growthStage.toJson(),
      'image_url': imageUrl,
      'annotated_image_url': annotatedImageUrl,
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value)?.toLocal();
    }
    return null;
  }
}
