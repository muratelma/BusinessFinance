import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_pay_parts.dart';
import '../../accounts/presentation/account_directory.dart';
import '../data/planning_models.dart';
import 'planning_controller.dart';
import 'realize_day_sheet.dart';
import 'recurring_parts.dart';

/// Tekrarlayan bir dönemin ödemesi (ya da gelirin kaydı).
class RecurringPayment {
  const RecurringPayment({
    required this.paidOn,
    required this.amount,
    this.accountId,
    this.creditCardId,
  });

  final String paidOn;

  /// Bu dönemin tutarı; planın tutarı değişmez.
  final String amount;
  final String? accountId;
  final String? creditCardId;
}

/// Kaydın sonucu: yazıldı, reddedildi ya da planın daha önceki bir dönemi
/// bekliyor (sıra atlama onayı ister).
class RecurringPayResult {
  const RecurringPayResult.done()
    : error = null,
      pendingDate = null,
      pendingCount = null,
      earlierPending = false;
  const RecurringPayResult.failed(String this.error)
    : pendingDate = null,
      pendingCount = null,
      earlierPending = false;
  const RecurringPayResult.earlierPending({this.pendingDate, this.pendingCount})
    : error = null,
      earlierPending = true;

  final String? error;
  final bool earlierPending;
  final String? pendingDate;
  final int? pendingCount;
}

/// Ödeme panelinin kaynak seçeneği: hesap ya da kart.
class RecurringPaySource {
  const RecurringPaySource({
    required this.id,
    required this.name,
    this.isCard = false,
  });

  final String id;
  final String name;
  final bool isCard;
}

/// Tekrarlayan dönemin ödeme paneli (24 Kasım 2026 panoları, `tur-3/05`).
///
/// Başlıkta kim ve hangi vade: solda logo ya da kategori simgesi, ad ve
/// durum (`19 gün gecikti · Kasım vadesi`), sağda planın sayfasına `Plan ›`.
/// Alanlar: tutar (altında planın tutarı kısayol çipi), ödeme günü (`Bugün`
/// ve vadesi geçmişse `Vade günü` çipi), ödeme kaynağı. Tek, tam genişlik
/// düğme olayı söyler: `Ödemeyi kaydet`, kartla `Harcamayı kaydet`,
/// gelirde `Geliri kaydet`.
///
/// Kayıt panelin içinde yapılır: düğme kayıt sürerken kapalıdır (aynı dönem
/// iki kez yazılmaz). Önceki dönem bekliyorsa onay panelin üstünde sorulur.
/// Kaydedilince `true` döner.
Future<bool?> showRecurringPaySheet(
  BuildContext context, {
  required String title,
  required String dueDate,
  required String? amount,
  required bool isIncome,
  required String? sourceId,
  required List<RecurringPaySource> sources,
  required DateTime today,
  bool postsToCard = false,
  bool isSubscription = false,
  Widget? mark,
  required Future<RecurringPayResult> Function(
    RecurringPayment payment, {
    required bool allowEarlierPending,
  })
  onSubmit,
  VoidCallback? onViewPlan,
}) => AppFormSheet.show<bool>(
  context: context,
  builder: (_) => _RecurringPaySheet(
    title: title,
    dueDate: dueDate,
    amount: amount,
    isIncome: isIncome,
    postsToCard: postsToCard,
    isSubscription: isSubscription,
    mark: mark,
    sourceId: sourceId,
    sources: sources,
    today: DateUtils.dateOnly(today),
    onSubmit: onSubmit,
    onViewPlan: onViewPlan,
  ),
);

class _RecurringPaySheet extends StatefulWidget {
  const _RecurringPaySheet({
    required this.title,
    required this.dueDate,
    required this.amount,
    required this.isIncome,
    required this.postsToCard,
    required this.isSubscription,
    required this.sourceId,
    required this.sources,
    required this.today,
    required this.onSubmit,
    this.mark,
    this.onViewPlan,
  });

  final String title;
  final String dueDate;
  final String? amount;
  final bool isIncome;

  /// Plan karttan ödeniyor: kayıt kart harcamasıdır.
  final bool postsToCard;
  final bool isSubscription;
  final Widget? mark;
  final String? sourceId;
  final List<RecurringPaySource> sources;
  final DateTime today;
  final Future<RecurringPayResult> Function(
    RecurringPayment payment, {
    required bool allowEarlierPending,
  })
  onSubmit;
  final VoidCallback? onViewPlan;

  @override
  State<_RecurringPaySheet> createState() => _RecurringPaySheetState();
}

class _RecurringPaySheetState extends State<_RecurringPaySheet> {
  late final _amount = TextEditingController(
    text: widget.amount == null ? null : MoneyText.field(widget.amount!),
  )..addListener(_refresh);

  // Ön değer bugündür: gecikmiş kira bugün ödeniyorsa vade gününe, yani
  // geçmiş aya yazılmamalı. Vade günü çiple seçilebilir.
  late String _date = AppDateField.format(widget.today);
  late String? _source = _sources.any((s) => s.id == widget.sourceId)
      ? widget.sourceId
      : null;
  String? _error;

  List<RecurringPaySource> get _sources => widget.isIncome
      ? [
          for (final s in widget.sources)
            if (!s.isCard) s,
        ]
      : widget.sources;

  bool get _isCard =>
      _sources.where((s) => s.id == _source).firstOrNull?.isCard ?? false;

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// Sıra atlama onayı beklenirken ikinci gönderim yapılmaz.
  bool _confirming = false;

  Future<bool?> _submit() async {
    if (_confirming) return null;
    final amount = MoneyText.normalizeInput(_amount.text);
    final source = _source;
    // Seçenekler okunamadıysa kaynak sorulmaz: sunucu kalemin kaynağını
    // kullanır.
    if (amount == null || (source == null && _sources.isNotEmpty)) {
      setState(
        () => _error = widget.isIncome
            ? 'Tutarı ve hesabı seçin.'
            : 'Tutarı ve ödeme kaynağını seçin.',
      );
      return null;
    }
    final payment = RecurringPayment(
      paidOn: _date,
      amount: amount,
      accountId: _isCard || source == null ? null : source,
      creditCardId: _isCard ? source : null,
    );
    final result = await widget.onSubmit(payment, allowEarlierPending: false);
    if (!mounted) return null;
    if (result.earlierPending) {
      // Soru düğmenin bekleme süresinin dışında sorulur: panel açık kalır,
      // onaylanırsa aynı kayıt sıra atlama onayıyla yinelenir.
      _confirming = true;
      unawaited(_confirmEarlier(payment, result));
      return null;
    }
    if (result.error != null) {
      setState(() => _error = result.error);
      return null;
    }
    return true;
  }

  Future<void> _confirmEarlier(
    RecurringPayment payment,
    RecurringPayResult pending,
  ) async {
    try {
      final confirmed = await confirmSkippingEarlierItem(
        context,
        title: widget.title,
        dueDate: widget.dueDate,
        paidOn: _date,
        pendingDate: pending.pendingDate,
        pendingCount: pending.pendingCount,
      );
      if (!confirmed || !mounted) return;
      final result = await widget.onSubmit(payment, allowEarlierPending: true);
      if (!mounted) return;
      if (result.error == null && !result.earlierPending) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() => _error = result.error);
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final choices = AccountChoices.of(context);
    final colors = AppFinanceColors.of(context);
    final income = widget.isIncome;
    final planAmount = widget.amount;
    final today = AppDateField.format(widget.today);
    // Vadesi bugünden önceyse gün kutucuklarla sorulur: Bugün, Vade günü,
    // Başka gün (kullanıcı kararı, 25 Kasım 2026).
    final dueInPast = widget.dueDate.compareTo(today) < 0;
    final due = DateTime.parse(widget.dueDate);
    final late = due.isBefore(widget.today);
    final period =
        '${DateText.months[due.month - 1]} '
        '${widget.isSubscription ? 'ödemesi' : 'vadesi'}';
    return AppFormSheet<bool>(
      title: widget.title,
      header: AppPayHeader(
        title: widget.title,
        mark: widget.mark,
        status: TextSpan(
          children: [
            TextSpan(
              text: dueStatus(widget.dueDate, widget.today),
              style: late
                  ? TextStyle(
                      color: colors.expense,
                      fontWeight: FontWeight.w600,
                    )
                  : null,
            ),
            TextSpan(text: ' · $period'),
          ],
        ),
        linkLabel: widget.isSubscription ? 'Abonelik' : 'Plan',
        onLink: widget.onViewPlan,
      ),
      fullWidthSubmit: true,
      submitLabel: income
          ? 'Geliri kaydet'
          : _isCard
          ? 'Harcamayı kaydet'
          : 'Ödemeyi kaydet',
      onSubmit: _submit,
      errorMessage: _error,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.compact),
          child: AppPayAmountBlock(
            controller: _amount,
            label: income
                ? 'Gelen tutar'
                : widget.isSubscription
                ? 'Ücret'
                : 'Ödenen tutar',
            shortcuts: [
              if (planAmount != null)
                AppPayShortcut(
                  label: widget.isSubscription
                      ? 'Abonelik ücreti'
                      : 'Plan tutarı',
                  amount: planAmount,
                  returnLabel: widget.isSubscription
                      ? 'Abonelik ücretine dön'
                      : 'Plan tutarına dön',
                ),
            ],
          ),
        ),
        AppPayGroup(
          children: [
            if (dueInPast)
              AppPayDayTiles(
                label: 'Ödeme günü',
                value: _date,
                today: widget.today,
                dueDate: widget.dueDate,
                lastDate: widget.today,
                onChanged: (value) => setState(() => _date = value),
              )
            else
              AppPayDayRow(
                label: income ? 'Gün' : 'Ödeme günü',
                value: _date,
                today: widget.today,
                lastDate: widget.today,
                onChanged: (value) => setState(() => _date = value),
              ),
            if (_sources.isNotEmpty)
              AppAccountField(
                asRow: true,
                label: income ? 'Hesap' : 'Ödeme kaynağı',
                options: [
                  for (final s in _sources)
                    s.isCard
                        ? choices.card(s.id, s.name)
                        : choices.account(s.id, s.name),
                ],
                value: _source,
                onChanged: (value) => setState(() => _source = value),
              ),
          ],
        ),
      ],
    );
  }
}

/// Planlama ekranlarının ödeme paneli: kaynak seçenekleri planlama
/// okumasından, kayıt [PlanningController] ile; önceki dönem bekliyorsa onay
/// sorulur. Kaydedilince `true` döner.
Future<bool?> payRecurringFromPlanning(
  BuildContext context, {
  required PlanningController controller,
  required RecurringTransactionItem? plan,
  required String title,
  required String dueDate,
  required String? amount,
  required bool isIncome,
  required String? occurrenceId,
  String? planId,
  VoidCallback? onViewPlan,
  String? categoryName,
}) {
  final snapshot = controller.snapshot;
  return showRecurringPaySheet(
    context,
    title: title,
    dueDate: dueDate,
    amount: amount,
    isIncome: isIncome,
    postsToCard: plan?.creditCardId != null,
    isSubscription: plan?.isSubscription ?? false,
    mark: plan == null
        ? null
        : RecurringMark(
            plan: plan,
            categoryName:
                categoryName ??
                snapshot?.categories
                    .where((c) => c.id == plan.categoryId)
                    .firstOrNull
                    ?.name,
            size: AppSizes.menuButton + AppSpacing.xSmall,
          ),
    sourceId: plan?.accountId ?? plan?.creditCardId,
    sources: [
      for (final a in snapshot?.accounts ?? const <PlanningChoice>[])
        RecurringPaySource(id: a.id, name: a.name),
      for (final c in snapshot?.creditCards ?? const <PlanningChoice>[])
        RecurringPaySource(id: c.id, name: c.name, isCard: true),
    ],
    today: DateTime.now(),
    onViewPlan: onViewPlan,
    onSubmit: (payment, {required allowEarlierPending}) async {
      final done = occurrenceId != null
          ? await controller.realizeOccurrence(
              occurrenceId,
              paidOn: payment.paidOn,
              amount: payment.amount,
              accountId: payment.accountId,
              creditCardId: payment.creditCardId,
              allowEarlierPending: allowEarlierPending,
            )
          : await controller.realizeDue(
              planId ?? plan!.id,
              dueDate,
              paidOn: payment.paidOn,
              amount: payment.amount,
              accountId: payment.accountId,
              creditCardId: payment.creditCardId,
              allowEarlierPending: allowEarlierPending,
            );
      if (done) return const RecurringPayResult.done();
      if (controller.earlierItemPending) {
        return RecurringPayResult.earlierPending(
          pendingDate: controller.earlierPendingDate,
          pendingCount: controller.earlierPendingCount,
        );
      }
      return RecurringPayResult.failed(
        controller.errorMessage ?? 'Kaydedilemedi.',
      );
    },
  );
}
