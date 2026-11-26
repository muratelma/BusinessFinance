import 'package:flutter/material.dart';

import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_surfaces.dart';

/// Uygulamanın tek arama alanı (27 Kasım 2026): tam yuvarlak hap, gri zemin,
/// 48 dp yükseklik, 20 dp arama simgesi; yazı varken temizleme düğmesi.
/// Hap biçimi `Abonelikler` hapıyla ve Material 3 ile Apple'ın güncel arama
/// alanlarıyla aynı dildedir. Önceden altı ekran alanı ayrı ayrı yazıyordu
/// (köşe 16 dp, yazı ve simge boyları farklı).
///
/// [onClose] verilirse sağdaki düğme her zaman görünür ve aramayı kapatır
/// (başlıkta açılan arama). Verilmezse düğme yalnız yazı varken çıkar ve
/// alanı temizler; temizlemek [onChanged]'i boş metinle çağırır.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    required this.controller,
    required this.hint,
    super.key,
    this.onChanged,
    this.onClear,
    this.onClose,
    this.autofocus = false,
    this.focusNode,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  /// Temizleme sonrası ek iş; verilmezse alan temizlenir ve [onChanged]
  /// boş metinle çağrılır.
  final VoidCallback? onClear;

  /// Aramayı kapatan düğme (başlıkta açılan arama).
  final VoidCallback? onClose;
  final bool autofocus;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final theme = Theme.of(context);
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.chip)),
      borderSide: BorderSide.none,
    );
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final Widget? trailing = onClose != null
            ? IconButton(
                tooltip: 'Aramayı kapat',
                onPressed: onClose,
                icon: Icon(Icons.close, size: 20, color: surfaces.inkMuted),
              )
            : value.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Aramayı temizle',
                onPressed: () {
                  if (onClear != null) {
                    onClear!();
                  } else {
                    controller.clear();
                    onChanged?.call('');
                  }
                },
                icon: Icon(Icons.close, size: 20, color: surfaces.inkMuted),
              );
        return TextField(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: surfaces.cardMuted,
            hintText: hint,
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              color: surfaces.inkFaint,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.compact,
                right: AppSpacing.small,
              ),
              child: Icon(Icons.search, size: 20, color: surfaces.inkMuted),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: AppSpacing.compact + 20 + AppSpacing.small,
              minHeight: AppSizes.button,
            ),
            suffixIcon: trailing,
            constraints: const BoxConstraints(minHeight: AppSizes.button),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.medium,
              vertical: AppSpacing.compact,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: border,
          ),
        );
      },
    );
  }
}
