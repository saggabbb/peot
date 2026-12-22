class DiseaseResult {
  const DiseaseResult({
    required this.diseaseClass,
    required this.confidence,
    required this.isHealthy,
  });

  static const List<String> allClasses = <String>[
    'healthy',
    'Bacterial',
    'Downy_mildew_on_lettuce',
    'Powdery_mildew_on_lettuce',
    'Septoria_Blight_on_lettuce',
    'Viral',
    'Wilt_and_leaf_blight_on_lettuce',
  ];

  final String diseaseClass;
  final double confidence;
  final bool isHealthy;

  String get displayName => formatClassName(diseaseClass);

  static String formatClassName(String rawClass) {
    switch (rawClass) {
      case 'healthy':
        return 'Healthy (Sehat)';
      case 'Bacterial':
        return 'Bacterial';
      case 'Downy_mildew_on_lettuce':
        return 'Downy Mildew on Lettuce';
      case 'Powdery_mildew_on_lettuce':
        return 'Powdery Mildew on Lettuce';
      case 'Septoria_Blight_on_lettuce':
        return 'Septoria Blight on Lettuce';
      case 'Viral':
        return 'Viral';
      case 'Wilt_and_leaf_blight_on_lettuce':
        return 'Wilt & Leaf Blight on Lettuce';
      default:
        return rawClass.replaceAll('_', ' ');
    }
  }

  factory DiseaseResult.fromJson(Map<String, dynamic> json) {
    final diseaseClass = (json['disease_class'] ?? 'unknown').toString();
    final rawHealthy = json['is_healthy'];
    final isHealthy = rawHealthy is bool
        ? rawHealthy
        : diseaseClass.toLowerCase() == 'healthy';
    return DiseaseResult(
      diseaseClass: diseaseClass,
      confidence: _parseDouble(json['confidence']) ?? 0.0,
      isHealthy: isHealthy,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'disease_class': diseaseClass,
      'confidence': confidence,
      'is_healthy': isHealthy,
    };
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

class DiseaseLog {
  const DiseaseLog({
    required this.id,
    required this.timestamp,
    required this.diseaseResult,
    this.imageUrl,
    this.annotatedImageUrl,
  });

  final int id;
  final DateTime timestamp;
  final DiseaseResult diseaseResult;
  final String? imageUrl;
  final String? annotatedImageUrl;

  factory DiseaseLog.fromJson(Map<String, dynamic> json) {
    final resultMap = json['disease_result'];
    return DiseaseLog(
      id: (json['id'] as num?)?.toInt() ?? 0,
      timestamp: _parseDateTime(json['timestamp']) ?? DateTime.now(),
      diseaseResult: resultMap is Map<String, dynamic>
          ? DiseaseResult.fromJson(resultMap)
          : DiseaseResult(
              diseaseClass: (json['disease_class'] ?? 'unknown').toString(),
              confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
              isHealthy: json['is_healthy'] == true ||
                  (json['disease_class']?.toString().toLowerCase() ==
                      'healthy'),
            ),
      imageUrl: json['image_url']?.toString(),
      annotatedImageUrl: json['annotated_image_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'disease_result': diseaseResult.toJson(),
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
