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
    detail: 'Vade ${DateText.dayMonth(dueDate)}',
    mark: const AppIconCapsule(icon: Icons.event_repeat),
  ),
  title: 'Önceki vade bekliyor',
  lines: [
    AppConfirmLine.note(_pendingSentence(pendingDate, pendingCount)),
    AppConfirmLine.note(
      'Bu kayıt yalnız ${DateText.dayMonth(dueDate)} vadesini kapatır; '
      '${(pendingCount ?? 1) > 1 ? 'öncekiler' : 'önceki'} beklemeye devam '
      'eder.',
    ),
    AppConfirmLine.note('Kayıt günü: ${DateText.dayMonthYear(paidOn)}.'),
  ],
  confirmLabel: 'Yine de gerçekleştir',
);

/// Hangi vadenin beklediğini söyler. Günü sunucu gönderir; göndermediyse
/// (eski sunucu) gün verilmeden söylenir.
String _pendingSentence(String? pendingDate, int? pendingCount) {
  if (pendingDate == null) {
    return 'Bu planın daha önceki bir vadesi hâlâ bekliyor.';
  }
  final day = DateText.dayMonth(pendingDate);
  if ((pendingCount ?? 1) > 1) {
    return 'Bu planın daha önceki $pendingCount vadesi hâlâ bekliyor; ilki '
        '$day.';
  }
  return 'Bu planın $day vadesi hâlâ bekliyor.';
}
