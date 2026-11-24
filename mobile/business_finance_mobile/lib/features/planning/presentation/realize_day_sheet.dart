import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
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
  icon: Icons.low_priority,
  title: 'Önceki kalem bekliyor',
  highlight: '$title\nvade ${DateText.dayMonth(dueDate)}',
  message:
      '${_pendingSentence(pendingDate, pendingCount)}\n'
      'Kayıt günü: ${DateText.dayMonthYear(paidOn)}.',
  confirmLabel: 'Yine de gerçekleştir',
);

/// Hangi kalemin beklediğini söyler. Günü sunucu gönderir; göndermediyse
/// (eski sunucu) kalem adı verilmeden sorulur.
String _pendingSentence(String? pendingDate, int? pendingCount) {
  if (pendingDate == null) {
    return 'Bu plandan daha önceki bir kalem hâlâ bekliyor. Bu kayıt yalnız '
        'seçtiğiniz kalemi kapatır; önceki kalem beklemeye devam eder.';
  }
  final day = DateText.dayMonth(pendingDate);
  if ((pendingCount ?? 1) > 1) {
    return 'Bu planın daha önceki $pendingCount kalemi hâlâ bekliyor; ilki '
        '$day vadeli. Bu kayıt yalnız seçtiğiniz kalemi kapatır; öncekiler '
        'beklemeye devam eder.';
  }
  return 'Bu planın $day vadeli kalemi hâlâ bekliyor. Bu kayıt yalnız '
      'seçtiğiniz kalemi kapatır; o beklemeye devam eder.';
}
