import 'package:flutter/material.dart';

import '../theme/app_finance_colors.dart';
import '../theme/app_surfaces.dart';
import '../theme/app_typography.dart';
import 'app_status_chip.dart';

/// Bir kaydın türünü gösteren işaret: satırın solundaki yuvarlak kapsül.
///
/// Üç ek biçimi vardır (`05-EKRAN-TASARIMI.md` §6.45, 28 Kasım 2026):
/// - **halka** ([progress]): taksitli plan; dolu payı kapanmış taksitlerdir,
///   içindeki simge kaydın ne olduğunu söyler (etiket, çanta, banka, ok).
/// - **₺'li para** ([lira]): avans ve borç para; köşedeki [badge] hangisi
///   olduğunu söyler (saat: önceden verilen/alınan, dönen ok: geri gelecek).
/// - **rozet** ([badge]): ana işaretin sağ altında küçük simge.
///
/// `Ne oldu?` paneli, İşlemler ve kişi sayfası aynı işareti kullanır: kullanıcı
/// kaydı hangi simgeye dokunarak açtıysa her yerde onu görür.
class AppRecordMark extends StatelessWidget {
  const AppRecordMark({
    super.key,
    this.icon,
    this.lira = false,
    this.badge,
    this.tone,
    this.progress,
    this.size = 40,
  }) : assert(icon != null || lira, 'Bir simge ya da ₺ gerekir.');

  final IconData? icon;
  final bool lira;
  final IconData? badge;
  final AppStatusTone? tone;

  /// Taksitli planın halkası: `0` boş, `1` dolu; `null` halka yok.
  final double? progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppFinanceColors.of(context);
    final surfaces = AppSurfaces.of(context);
    final (background, foreground, strong) = switch (tone) {
      AppStatusTone.income => (
        colors.incomeContainer,
        colors.onIncomeContainer,
        colors.income,
      ),
      AppStatusTone.expense => (
        colors.expenseContainer,
        colors.onExpenseContainer,
        colors.expense,
      ),
      AppStatusTone.neutral => (
        colors.neutralContainer,
        colors.onNeutralContainer,
        colors.neutral,
      ),
      AppStatusTone.planned => (
        colors.plannedContainer,
        colors.onPlannedContainer,
        colors.onPlannedContainer,
      ),
      AppStatusTone.cancelled => (
        colors.cancelledContainer,
        colors.onCancelledContainer,
        colors.onCancelledContainer,
      ),
      null => (surfaces.cardMuted, surfaces.ink, surfaces.ink),
    };
    final ring = progress != null;
    final capsule = ring ? size - 8 : size;
    final glyph = lira
        ? _LiraCoin(color: foreground, size: capsule * 0.6)
        : Icon(icon, size: capsule >= 40 ? 20 : 18, color: foreground);
    final inner = Container(
      width: capsule,
      height: capsule,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Rozet varken ana işaret biraz sola yukarı kayar ki ikisi
          // birbirini örtmesin.
          Transform.translate(
            offset: badge == null ? Offset.zero : const Offset(-2, -1),
            child: glyph,
          ),
          if (badge != null)
            Positioned(
              right: capsule * 0.1,
              bottom: capsule * 0.1,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(badge, size: 14, color: foreground),
              ),
            ),
        ],
      ),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: ring
            ? Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress!.clamp(0, 1),
                      strokeWidth: 3,
                      strokeCap: StrokeCap.round,
                      backgroundColor: background,
                      color: strong,
                    ),
                  ),
                  inner,
                ],
              )
            : inner,
      ),
    );
  }
}

/// Çember içinde ₺: madeni para.
class _LiraCoin extends StatelessWidget {
  const _LiraCoin({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color, width: 2),
    ),
    alignment: Alignment.center,
    child: Text(
      '₺',
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        color: color,
        fontSize: size * AppTextSizes.glyphRatio,
        fontWeight: FontWeight.w700,
        height: 1,
      ),
    ),
  );
}
