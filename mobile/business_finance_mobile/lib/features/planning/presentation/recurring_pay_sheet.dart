import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../accounts/presentation/account_directory.dart';
import '../data/planning_models.dart';
import 'planning_controller.dart';
import 'realize_day_sheet.dart';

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

/// Tekrarlayan dönemin ödeme paneli; tekrarlayanın kendi panelidir
/// (kullanıcı, 24 Kasım 2026: borç panelinin "Tamamı" çipi ve değişmeyen
/// "kalan"ı burada anlamsızdı; ödemenin tekrarlayan olduğu da hiçbir yerde
/// yazmıyordu).
///
/// Başlık planın adıdır; altında `Tekrarlayan ödeme · vade 20 Kasım` (ve
/// gecikmişse kaç gün) ve `Planı görüntüle ›`. Alanlar: `Tutar` (bu dönemin;
/// altında planın tutarı), `Gün`, `Hesap ya da kart` (gelirde yalnız hesap).
/// Düğme olayı söyler: `Ödemeyi kaydet`, `Harcamayı kaydet` (kartla),
/// `Geliri kaydet`.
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
    required this.sourceId,
    required this.sources,
    required this.today,
    required this.onSubmit,
    this.onViewPlan,
  });

  final String title;
  final String dueDate;
  final String? amount;
  final bool isIncome;

  /// Plan karttan ödeniyor: türü `Tekrarlayan harcama`.
  final bool postsToCard;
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
  );

  // Ön değer bugündür: gecikmiş kira bugün ödeniyorsa vade gününe, yani
  // geçmiş aya yazılmamalı.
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
            : 'Tutarı ve hesabı ya da kartı seçin.',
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
    final kind = income
        ? 'Tekrarlayan gelir'
        : widget.postsToCard
        ? 'Tekrarlayan harcama'
        : 'Tekrarlayan ödeme';
    final late = widget.today.difference(DateTime.parse(widget.dueDate)).inDays;
    return AppFormSheet<bool>(
      title: widget.title,
      description: [
        kind,
        'vade ${DateText.dayMonth(widget.dueDate)}',
        if (late > 0) '$late gün gecikti',
      ].join(' · '),
      submitLabel: income
          ? 'Geliri kaydet'
          : _isCard
          ? 'Harcamayı kaydet'
          : 'Ödemeyi kaydet',
      onSubmit: _submit,
      errorMessage: _error,
      headerAction: widget.onViewPlan == null
          ? null
          : AppSheetLink(
              label: 'Planı görüntüle',
              onPressed: widget.onViewPlan!,
            ),
      children: [
        AppFormField(
          child: TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [TurkishAmountInputFormatter()],
            decoration: InputDecoration(
              labelText: income ? 'Gelen tutar' : 'Ödenen tutar',
              prefixText: '₺',
              // Sabit bir not: yazılan tutara göre değişen bir "kalan" yok;
              // farklı tutar yalnız bu dönemi etkiler.
              helperText: planAmount == null
                  ? 'Bu dönemin tutarını yazın.'
                  : 'Planın tutarı ${MoneyText.format(planAmount, 'TRY')}; '
                        'farklıysa değiştirin.',
              helperMaxLines: 2,
            ),
          ),
        ),
        AppFormField(
          child: AppDateField(
            label: 'Gün',
            value: _date,
            lastDate: widget.today,
            onChanged: (value) => setState(() => _date = value),
          ),
        ),
        if (_sources.isNotEmpty)
          AppFormField(
            child: AppAccountField(
              label: income ? 'Hesap' : 'Hesap ya da kart',
              options: [
                for (final s in _sources)
                  s.isCard
                      ? choices.card(s.id, s.name)
                      : choices.account(s.id, s.name),
              ],
              value: _source,
              helperText: _isCard
                  ? 'Kart harcaması olarak yazılır; kart borcunuza eklenir.'
                  : null,
              onChanged: (value) => setState(() => _source = value),
            ),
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
}) {
  final snapshot = controller.snapshot;
  return showRecurringPaySheet(
    context,
    title: title,
    dueDate: dueDate,
    amount: amount,
    isIncome: isIncome,
    postsToCard: plan?.creditCardId != null,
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
