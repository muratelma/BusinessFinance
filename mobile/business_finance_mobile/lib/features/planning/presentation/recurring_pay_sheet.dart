import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_text_action.dart';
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
    final income = widget.isIncome;
    final planAmount = widget.amount;
    final today = AppDateField.format(widget.today);
    // Vadesi bugünden önceyse ödeme gününün kısayolu: kayıt vade gününe.
    final dueInPast = widget.dueDate.compareTo(today) < 0;
    final typed = MoneyText.normalizeInput(_amount.text);
    return AppFormSheet<bool>(
      title: widget.title,
      header: _PayHeader(
        title: widget.title,
        dueDate: widget.dueDate,
        today: widget.today,
        isSubscription: widget.isSubscription,
        isIncome: income,
        mark: widget.mark,
        link: widget.onViewPlan == null
            ? null
            : AppTextAction(
                label: widget.isSubscription ? 'Abonelik' : 'Plan',
                trailingIcon: Icons.chevron_right,
                onPressed: widget.onViewPlan,
              ),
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
        AppFormField(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const [TurkishAmountInputFormatter()],
                decoration: InputDecoration(
                  labelText: income
                      ? 'Gelen tutar'
                      : widget.isSubscription
                      ? 'Ücret'
                      : 'Ödenen tutar',
                  suffixText: 'TRY',
                ),
              ),
              if (planAmount != null) ...[
                const SizedBox(height: AppSpacing.small),
                // Kısayol, borç panelindeki `Tamamı` dili: yazılan tutar
                // planınkine eşitse seçili görünür.
                ChoiceChip(
                  label: Text(
                    '${widget.isSubscription ? 'Abonelik ücreti' : 'Plan tutarı'} '
                    '${MoneyText.format(planAmount, 'TRY')}',
                  ),
                  showCheckmark: false,
                  selected:
                      typed != null &&
                      MoneyMath.parse(typed) == MoneyMath.parse(planAmount),
                  onSelected: (_) => _amount.text = MoneyText.field(planAmount),
                ),
              ],
            ],
          ),
        ),
        AppFormField(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppDateField(
                label: 'Ödeme günü',
                value: _date,
                lastDate: widget.today,
                onChanged: (value) => setState(() => _date = value),
              ),
              if (dueInPast) ...[
                const SizedBox(height: AppSpacing.small),
                Wrap(
                  spacing: AppSpacing.small,
                  runSpacing: AppSpacing.small,
                  children: [
                    ChoiceChip(
                      label: const Text('Bugün'),
                      showCheckmark: false,
                      selected: _date == today,
                      onSelected: (_) => setState(() => _date = today),
                    ),
                    ChoiceChip(
                      label: Text(
                        'Vade günü · ${DateText.dayMonth(widget.dueDate)}',
                      ),
                      showCheckmark: false,
                      selected: _date == widget.dueDate,
                      onSelected: (_) => setState(() => _date = widget.dueDate),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (_sources.isNotEmpty)
          AppFormField(
            child: AppAccountField(
              label: income ? 'Hesap' : 'Ödeme kaynağı',
              options: [
                for (final s in _sources)
                  s.isCard
                      ? choices.card(s.id, s.name)
                      : choices.account(s.id, s.name),
              ],
              value: _source,
              helperText: _isCard ? 'Kart borcunuza eklenir.' : null,
              onChanged: (value) => setState(() => _source = value),
            ),
          ),
      ],
    );
  }
}

/// Panelin başlığı: işaret; ad ve durum (`19 gün gecikti · Kasım vadesi`);
/// sağda kaydın sayfasına bağlantı. Bağlantının yazısı kenarda biter.
class _PayHeader extends StatelessWidget {
  const _PayHeader({
    required this.title,
    required this.dueDate,
    required this.today,
    required this.isSubscription,
    required this.isIncome,
    this.mark,
    this.link,
  });

  final String title;
  final String dueDate;
  final DateTime today;
  final bool isSubscription;
  final bool isIncome;
  final Widget? mark;
  final Widget? link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppFinanceColors.of(context);
    final due = DateTime.parse(dueDate);
    final status = dueStatus(dueDate, today);
    final late = due.isBefore(today);
    final period =
        '${DateText.months[due.month - 1]} '
        '${isSubscription ? 'ödemesi' : 'vadesi'}';
    return Row(
      children: [
        if (mark != null) ...[mark!, const SizedBox(width: AppSpacing.compact)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xxSmall),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: status,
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
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppSurfaces.of(context).inkMuted,
                ),
              ),
            ],
          ),
        ),
        if (link != null)
          Transform.translate(
            offset: const Offset(AppSpacing.small, 0),
            child: link,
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
