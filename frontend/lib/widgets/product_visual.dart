import 'package:material_ui/material_ui.dart';

Color parseAccentColor(String hex, {Color fallback = const Color(0xFFF5A623)}) {
  final cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    if (parsed != null) return Color(parsed);
  }
  if (cleaned.length == 8) {
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed != null) return Color(parsed);
  }
  return fallback;
}

IconData categoryIconFor(String iconName) {
  switch (iconName) {
    case 'checkroom':
      return Icons.checkroom_rounded;
    case 'directions_run':
      return Icons.directions_run_rounded;
    case 'headphones':
      return Icons.headphones_rounded;
    case 'watch':
      return Icons.watch_rounded;
    case 'home':
      return Icons.home_max_rounded;
    case 'devices':
      return Icons.devices_other_rounded;
    case 'local_mall':
      return Icons.local_mall_rounded;
    default:
      return Icons.shopping_bag_rounded;
  }
}

class ProductVisual extends StatelessWidget {
  final String imageUrl;
  final String accentHex;
  final String categoryIconName;
  final String label;
  final double iconSize;
  final BorderRadius borderRadius;

  const ProductVisual({
    super.key,
    required this.imageUrl,
    required this.accentHex,
    required this.categoryIconName,
    this.label = '',
    this.iconSize = 44,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
  });

  @override
  Widget build(BuildContext context) {
    final accent = parseAccentColor(accentHex);

    Widget fallback() {
      return Container(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.38),
              const Color(0xFF1A1A26),
              const Color(0xFF101018),
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: iconSize * 2.1,
                height: iconSize * 2.1,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.14),
                ),
              ),
            ),
            Positioned(
              left: -24,
              bottom: -24,
              child: Container(
                width: iconSize * 1.8,
                height: iconSize * 1.8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.04),
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(iconSize * 0.28),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      categoryIconFor(categoryIconName),
                      size: iconSize,
                      color: accent,
                    ),
                  ),
                  if (label.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.72),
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

    if (imageUrl.trim().isEmpty) {
      return ClipRRect(borderRadius: borderRadius, child: fallback());
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.network(
        imageUrl.trim(),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => fallback(),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return fallback();
        },
      ),
    );
  }
}
