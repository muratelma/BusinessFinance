import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_confirm_dialog.dart';

/// Sıra atlamanın onayı. Bekleyen kalemi sunucu söyler
/// (`ApiException.isEarlierItemPending`); ekrandaki liste yalnız 30 ya da 90
/// günü gösterir ve ona bakılmaz.
///
/// Onaylanırsa yalnız seçilen kalem kapanır; önceki bekliyor olarak kalır.
Future<bool> confirmSkippingEarlierItem(
  BuildContext context, {
  required String title,
  required String dueDate,
  required String paidOn,
  String? pendingDate,
  int? pendingCount,
}) => AppConfirmDialog.show(
  context: context,
  subject: AppConfirmSubject(
    title: title,
    // Kayıt günü başlıkta: göz önce bekleyen vadeyi görür (pano 55).
    detail:
        'Vade ${DateText.dayMonth(dueDate)} · kayıt günü '
        '${DateText.dayMonth(paidOn)}',
    mark: const AppIconCapsule(icon: Icons.event_repeat),
  ),
  title: 'Önceki vade bekliyor',
  // Üç kısa satır; hiçbiri ikinci satıra taşmaz (kullanıcı, 27 Kasım 2026).
  lines: [
    AppConfirmLine.warning(_pendingSentence(pendingDate, pendingCount)),
    AppConfirmLine.note(
      'Bu kayıt yalnız ${DateText.dayMonth(dueDate)} vadesini kapatır',
    ),
    AppConfirmLine.note(
      (pendingCount ?? 1) > 1
          ? 'Öncekiler beklemeye devam eder'
          : pendingDate == null
          ? 'Önceki vade beklemeye devam eder'
          : '${DateText.dayMonth(pendingDate)} vadesi beklemeye devam eder',
    ),
  ],
  confirmLabel: 'Yine de gerçekleştir',
);

/// Hangi vadenin beklediğini söyler. Günü sunucu gönderir; göndermediyse
/// (eski sunucu) gün verilmeden söylenir.
String _pendingSentence(String? pendingDate, int? pendingCount) {
  if (pendingDate == null) {
    return 'Önceki bir vade hâlâ ödenmedi';
  }
  final day = DateText.dayMonth(pendingDate);
  if ((pendingCount ?? 1) > 1) {
    return '$pendingCount önceki vade ödenmedi; ilki $day';
  }
  return '$day vadesi hâlâ ödenmedi';
}
