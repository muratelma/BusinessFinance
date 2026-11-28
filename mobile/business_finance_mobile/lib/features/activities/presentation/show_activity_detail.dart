import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../debt_book/data/debt_book_models.dart';
import '../../debt_book/data/debt_book_repository.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../day_close/data/day_close_repository.dart';
import '../../day_close/presentation/day_close_controller.dart';
import '../../day_close/presentation/day_close_detail.dart';
import '../../finance_pages/data/finance_page_repository.dart';
import '../../pos/data/pos_repository.dart';
import '../../pos/presentation/pos_deposit_sheets.dart';
import '../data/activity_models.dart';
import 'activity_controller.dart';
import 'activity_detail_sheet.dart';

/// İşlemler, kategori ve hesap sayfaları aynı ayrıntıyı açar.
///
/// Ayrıntıda bir şey değiştiyse (kayıt iptal edildi) `true` döner; çağıran
/// yalnız o zaman tazeler. Hiçbir şey değişmeden kapanan ayrıntıdan sonra
/// listeyi baştan okumak, kullanıcıyı listenin başına atıyordu.
Future<bool> showActivityDetail(
  BuildContext context, {
  required FinancialActivity activity,
  required ActivityController controller,
  FinancePageRepositoryContract? pageRepository,
  PosRepositoryContract? posRepository,
  DayCloseRepositoryContract? dayCloseRepository,
  FinancialDataChanges? changes,
  bool reloadOnCancel = false,
  Future<bool> Function(FinancialActivity activity)? onDiscount,
}) async {
  if (activity.kind == ActivityKind.posDeposit && posRepository != null) {
    await showPosDepositDetail(
      context,
      repository: posRepository,
      depositId: activity.activityId,
      changes: changes,
      initial: PosDepositSummary(
        depositedAmount: activity.amount,
        depositDate: activity.activityDate,
        accountName: activity.destinationName ?? '',
        currency: activity.currency,
        isCancelled: activity.isCancelled,
        deductionAmount: activity.hasFee ? activity.feeAmount : null,
        settlementCount: activity.settlementCount ?? 0,
      ),
    );
    // Yatış ayrıntısı geri almayı kendi içinde yapar ve sonucu söylemez;
    // tazelemek güvenli taraftır.
    return true;
  }
  final balances = activity.isCancelled
      ? null
      : controller.balancesAfter(activity);
  final parts = pageRepository?.parts(activity);
  // Satış ya da alımın vadesi, alınan ve kalanı (§6.28); bağlantı yoksa
  // (testler) okunmaz ve panel eski düzeninde kalır.
  final chargeStatus =
      activity.kind == ActivityKind.counterpartyCharge && !activity.isCancelled
      ? _chargeStatus(context, activity.activityId)
      : null;
  var changed = false;
  await AppAdaptiveSheet.show<void>(
    context: context,
    builder: (sheetContext) => AnimatedBuilder(
      animation: controller,
      builder: (_, _) => ActivityDetailSheet(
        activity: activity,
        balances: balances,
        parts: parts,
        chargeStatus: chargeStatus,
        errorMessage: controller.errorMessage,
        isCancelling: controller.isCancelling,
        onShowDayClose: activity.belongsToDayClose && dayCloseRepository != null
            ? () async {
                Navigator.pop(sheetContext);
                // Günün ekranında gün sonu geri alınabilir.
                changed = true;
                final dayController = DayCloseController(
                  dayCloseRepository,
                  changes: changes,
                );
                try {
                  if (context.mounted) {
                    await showDayCloseDay(
                      context,
                      controller: dayController,
                      date: activity.activityDate,
                    );
                  }
                } finally {
                  dayController.dispose();
                }
              }
            : null,
        onDiscount: onDiscount == null
            ? null
            : () async {
                if (await onDiscount(activity)) {
                  changed = true;
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                }
              },
        onCancel: activity.canCancel
            ? ({bool withPaidNow = false}) async {
                if (await controller.cancel(
                  activity,
                  reload: reloadOnCancel,
                  withPaidNow: withPaidNow,
                )) {
                  changed = true;
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                }
              }
            : null,
      ),
    ),
  );
  if (!context.mounted) return changed;
  final message = controller.successMessage ?? controller.errorMessage;
  if (message != null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
  controller.clearMessages();
  return changed;
}

Future<CounterpartyChargeStatus>? _chargeStatus(
  BuildContext context,
  String chargeId,
) {
  final ApiClient? client;
  try {
    client = context.read<ApiClient?>();
  } on ProviderNotFoundException {
    return null;
  }
  if (client == null) return null;
  final today = DateTime.now();
  final iso =
      '${today.year.toString().padLeft(4, '0')}-'
      '${today.month.toString().padLeft(2, '0')}-'
      '${today.day.toString().padLeft(2, '0')}';
  return DebtBookRepository(client).loadChargeStatus(chargeId, asOfDate: iso);
}
