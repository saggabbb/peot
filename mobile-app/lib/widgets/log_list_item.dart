import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Menampilkan gambar log (annotated / raw) dengan fallback visual yang rapi
/// ketika gambar tidak tersedia atau perangkat sedang offline.
class LogPreviewImage extends StatelessWidget {
  const LogPreviewImage({
    super.key,
    required this.imageUrl,
    required this.fallbackTitle,
    required this.accentColor,
    required this.icon,
    this.fallbackSubtitle,
    this.isAnnotated = true,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.fit = BoxFit.cover,
  });

  final String? imageUrl;
  final String fallbackTitle;
  final String? fallbackSubtitle;
  final Color accentColor;
  final IconData icon;
  final bool isAnnotated;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final hasUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: hasUrl
            ? Image.network(
                imageUrl!,
                width: width,
                height: height,
                fit: fit,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: accentColor.withValues(alpha: 0.08),
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: accentColor,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => _buildFallback(),
              )
            : _buildFallback(),
      ),
    );
  }

  Widget _buildFallback() {
    final isCompact = (width != null && width! <= 100) ||
        (height != null && height! <= 100);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accentColor.withValues(alpha: 0.16),
            accentColor.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.28),
        ),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (isAnnotated)
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(isCompact ? 8 : 18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.5),
                      width: isCompact ? 1.5 : 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.all(isCompact ? 6 : 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  icon,
                  color: accentColor,
                  size: isCompact ? 26 : 44,
                ),
                if (!isCompact) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    fallbackTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                  if (fallbackSubtitle != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      fallbackSubtitle!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isAnnotated
                          ? 'Preview Annotated (Offline)'
                          : 'Preview Raw Image (Offline)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Item daftar reusable untuk Growth Log & Disease Log.
class LogListItem extends StatelessWidget {
  const LogListItem({
    super.key,
    required this.title,
    required this.badgeText,
    required this.badgeColor,
    required this.confidence,
    required this.timestamp,
    required this.icon,
    required this.onTap,
    this.thumbnailUrl,
    this.subtitle,
  });

  final String title;
  final String badgeText;
  final Color badgeColor;
  final double confidence;
  final DateTime timestamp;
  final IconData icon;
  final VoidCallback onTap;
  final String? thumbnailUrl;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final confidencePct = (confidence * 100).clamp(0.0, 100.0);
    final formattedTime = DateFormat('dd MMM yyyy, HH:mm').format(timestamp);

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              LogPreviewImage(
                imageUrl: thumbnailUrl,
                fallbackTitle: title,
                accentColor: badgeColor,
                icon: icon,
                width: 78,
                height: 78,
                borderRadius: 12,
              ),
              const SizedBox(width: 14),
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
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badgeText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A2421),
                      ),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: confidence.clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: Colors.grey.shade200,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(badgeColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${confidencePct.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            formattedTime,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
