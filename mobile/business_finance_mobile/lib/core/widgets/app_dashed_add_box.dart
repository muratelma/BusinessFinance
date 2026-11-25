import 'package:flutter/material.dart';

import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_surfaces.dart';
import 'app_dashed_border.dart';

/// Listede olmayanı ekleme alanı: kesik çizgili, ortalı `+ başlık` ve altında
/// soluk açıklama (kullanıcı kararı, 26 Kasım 2026; pano
/// `41-listede-olmayan`, A). Hizmet seç'te listenin en altında, aramada sonuç
/// yoksa (Hizmet seç, Tekrarlayanlar, Abonelikler) aramanın hemen altında
/// durur. Köşe ve en küçük boy hizmet kutusuyla aynıdır.
class AppDashedAddBox extends StatelessWidget {
  const AppDashedAddBox({
    required this.label,
    required this.detail,
    required this.onTap,
    super.key,
  });

  final String label;

  /// Başlığın altındaki soluk satır (`Adını yazarak ekleyin`).
  final String detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final radius = BorderRadius.circular(AppRadius.inner + 2);
    return Semantics(
      button: true,
      label: '$label. $detail',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: CustomPaint(
            foregroundPainter: AppDashedBorder(surfaces.borderStrong, radius),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.catalogTile,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.medium,
                  vertical: AppSpacing.small,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add, size: AppSpacing.step20),
                        const SizedBox(width: AppSpacing.step6),
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      detail,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: surfaces.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
