import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../accounts/presentation/account_directory.dart';
import '../data/debt_book_models.dart';
import '../data/debt_book_repository.dart';
import 'debt_book_parts.dart';
import 'debt_person_parts.dart';
import 'debt_discount_sheet.dart';
import 'debt_record_controller.dart';
import 'debt_record_edit.dart';
import 'debt_record_view.dart';
import 'debt_schedule_page.dart';
import 'debt_settle_sheet.dart';

/// Taksitli ya da kişisiz kaydın sayfası (Faz 7, `05-EKRAN-TASARIMI.md`
/// §3.5): ödeme ya da tahsilat, ödemeyi geri alma, indirim, plan değişikliği
/// ve iptal.
class DebtRecordPage extends StatefulWidget {
  const DebtRecordPage({
    required this.repository,
    required this.debtId,
    required this.title,
    super.key,
    this.changes,
    this.personPage,
  });

  final DebtBookRepositoryContract repository;
  final String debtId;

  /// Kayıt okunana kadar başlıkta yazan ad.
  final String title;
  final FinancialDataChanges? changes;

  /// Kişinin sayfası (kimlik, ad).
  final Widget Function(String counterpartyId, String name)? personPage;

  @override
  State<DebtRecordPage> createState() => _DebtRecordPageState();
}

enum _RecordAction { discount, cancel }

class _DebtRecordPageState extends State<DebtRecordPage> {
  late final DebtRecordController _controller = DebtRecordController(
    widget.repository,
    debtId: widget.debtId,
    changes: widget.changes,
  );
  late AccountChoices _choices;

  @override
  void initState() {
    super.initState();
    _controller.load();
    _controller.addListener(_closeIfCancelled);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_closeIfCancelled)
      ..dispose();
    super.dispose();
  }

  void _closeIfCancelled() {
    if (_controller.cancelled && mounted) Navigator.maybePop(context);
  }

  bool get _scopeVisible {
    try {
      return context.read<ScopeController?>()?.isVisible ?? false;
    } on ProviderNotFoundException {
      return false;
    }
  }

  void _say(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pay(DebtRecordData record) => showDebtRecordPaySheet(
    context,
    controller: _controller,
    record: record,
    choices: _choices,
    onPerson: record.counterpartyId == null
        ? null
        : () {
            Navigator.of(context).pop();
            _openPerson(record);
          },
  );

  Future<void> _reverse(DebtRecordClosing closing) async {
    final installments = _controller.record?.isInstallment ?? false;
    final payment = closing.isDiscount ? 'İndirimi' : 'Ödemeyi';
    final confirmed = await AppConfirmDialog.show(
      context: context,
      subject: AppConfirmSubject(
        title: closing.isDiscount ? 'İndirim' : (closing.sourceName ?? 'Ödeme'),
        detail:
            '${MoneyText.format(closing.amount, 'TRY')} · '
            '${DateText.dayMonthYear(closing.date)}',
        mark: AppIconCapsule(
          icon: closing.isDiscount
              ? Icons.sell_outlined
              : Icons.payments_outlined,
        ),
      ),
      title: closing.isDiscount
          ? 'İndirim geri alınsın mı?'
          : 'Ödeme geri alınsın mı?',
      lines: [
        AppConfirmLine.removed(
          closing.isDiscount ? 'İndirim iptal edilir' : 'Ödeme iptal edilir',
        ),
        AppConfirmLine.restored(
          installments
              ? 'Kapattığı taksitler yeniden açılır'
              : 'Kalan tutar yeniden artar',
        ),
      ],
      confirmLabel: '$payment geri al',
      destructive: true,
    );
    if (!confirmed) return;
    final error = await _controller.reverse(closing);
    if (error != null && mounted) _say(error);
  }

  Future<void> _menu(DebtRecordData record, _RecordAction action) async {
    switch (action) {
      case _RecordAction.discount:
        await AppFormSheet.show<bool>(
          context: context,
          builder: (_) {
            final first = record.openInstallments.firstOrNull;
            return DebtDiscountSheet(
              title: record.title,
              amount: record.remaining,
              isSale: record.side == DebtSide.receivable,
              today: _controller.today,
              onSubmit: _controller.discount,
              mark: DebtSideMark(
                icon: record.isInstallment
                    ? Icons.event_repeat
                    : Icons.receipt_long_outlined,
                side: record.side,
                paid: record.isInstallment ? record.paidCount : 0,
                count: record.isInstallment ? record.installments.length : 0,
              ),
              firstInstallment:
                  record.isInstallment && first != null && first.dueDate != null
                  ? '${first.sequence}. taksit · '
                        '${DateText.dayMonth(first.dueDate!)}'
                  : null,
            );
          },
        );
      case _RecordAction.cancel:
        if (!await _confirmCancel(record, context)) return;
        final error = await _controller.cancel();
        if (error != null && mounted) _say(error);
    }
  }

  /// İptal onayı [over] sayfasının üstünde açılır: `Kaydı düzenle`den
  /// basılınca düzenle sayfası onay gelene kadar yerinde kalır (önceden
  /// önce kapanıyor, panel kayıt sayfasında açılıyordu; 27 Kasım 2026).
  Future<bool> _confirmCancel(DebtRecordData record, BuildContext over) {
    final person = record.counterpartyName;
    return AppConfirmDialog.show(
      context: over,
      subject: AppConfirmSubject(
        title: record.title,
        detail: [
          ?person,
          'kalan ${MoneyText.format(record.remaining, 'TRY')}',
        ].join(' · '),
        mark: person == null
            ? const AppIconCapsule(icon: Icons.receipt_long_outlined)
            : PersonInitials(name: person),
      ),
      title: 'Kayıt iptal edilsin mi?',
      lines: const [
        AppConfirmLine.removed(
          'Kayıt, ödemeleri ve indirimleriyle birlikte iptal edilir',
        ),
        AppConfirmLine.restored('Ödemelerin para hareketleri geri alınır'),
      ],
      confirmLabel: 'Kaydı iptal et',
      destructive: true,
    );
  }

  /// Kalem: `Kaydı düzenle` (§6.32–§6.35).
  Future<void> _edit(DebtRecordData record) => Navigator.of(context).push(
    MaterialPageRoute<bool>(
      builder: (editContext) => DebtRecordEditPage(
        record: record,
        today: _controller.today,
        preview: (count, first) => widget.repository.previewSchedule({
          'firstDueDate': first,
          'installmentCount': count,
          'amount': record.remaining,
        }),
        onSave: _controller.changePlan,
        onRename: _controller.rename,
        onCancelRecord: () async {
          if (!await _confirmCancel(record, editContext)) return;
          if (editContext.mounted) Navigator.of(editContext).pop();
          final error = await _controller.cancel();
          if (error != null && mounted) _say(error);
        },
      ),
    ),
  );

  Future<void> _openPerson(DebtRecordData record) async {
    final builder = widget.personPage;
    final id = record.counterpartyId;
    if (builder == null || id == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => builder(id, record.counterpartyName ?? ''),
      ),
    );
    if (mounted) await _controller.load();
  }

  @override
  Widget build(BuildContext context) {
    _choices = AccountChoices.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final record = _controller.record;
            void back() => Navigator.maybePop(context);
            if (_controller.unauthorized) {
              return _framed(back, const AppUnauthorizedView());
            }
            if (record == null) {
              return _framed(
                back,
                _controller.errorMessage != null
                    ? AppErrorView(
                        message: _controller.errorMessage!,
                        onRetry: _controller.load,
                      )
                    : const AppLoadingView(message: 'Kayıt yükleniyor'),
              );
            }
            return DebtRecordView(
              record: record,
              today: _controller.today,
              scopeVisible: _scopeVisible,
              onBack: back,
              onEdit: () => _edit(record),
              onDiscount: () => _menu(record, _RecordAction.discount),
              onPay: () => _pay(record),
              onOpenPerson: record.counterpartyId == null
                  ? null
                  : () => _openPerson(record),
              onShowSchedule: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DebtSchedulePage(
                    record: record,
                    today: _controller.today,
                  ),
                ),
              ),
              onOpenClosing: _reverse,
              onRefresh: _controller.load,
              notice: _controller.isStale
                  ? AppInlineNotice(
                      margin: EdgeInsets.zero,
                      message: 'Sayfa güncellenemedi.',
                      actionLabel: 'Tekrar dene',
                      onAction: _controller.load,
                    )
                  : null,
            );
          },
        ),
      ),
    );
  }

  Widget _framed(VoidCallback back, Widget body) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppPageHeader(title: widget.title, onBack: back),
      Expanded(child: body),
    ],
  );
}

/// Taksitli ya da kişisiz kaydın ödeme / tahsilat paneli. Kaydın sayfası ve
/// Planlananlar'ın taksit satırı aynı paneli açar (24 Kasım 2026).
Future<bool?> showDebtRecordPaySheet(
  BuildContext context, {
  required DebtRecordController controller,
  required DebtRecordData record,
  required AccountChoices choices,
  VoidCallback? onPerson,
}) async {
  final DebtSettleSources sources;
  try {
    sources = await controller.loadSources();
  } on Exception {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hesaplar okunamadı. Tekrar deneyin.')),
      );
    }
    return null;
  }
  if (!context.mounted) return null;
  final collect = record.side == DebtSide.receivable;
  final options = [
    for (final account in sources.accounts)
      choices
          .account(account.id, account.name, type: account.type)
          .withId('account:${account.id}'),
    if (collect)
      for (final pos in sources.posDefinitions)
        choices
            .pos(pos.id, pos.name, accountName: pos.note)
            .withId('pos:${pos.id}')
    else
      for (final card in sources.cards)
        choices.card(card.id, card.name).withId('card:${card.id}'),
  ];
  final next = record.openInstallments.firstOrNull;
  // Durum (§6.38): taksitte `2. taksit · 12 gün gecikti` (gecikme kırmızı),
  // tek ödemelide `Kalan ₺X`.
  final today = controller.today;
  final day = DateTime(today.year, today.month, today.day);
  final due = next?.dueDate == null ? null : DateTime.tryParse(next!.dueDate!);
  final late = due != null && due.isBefore(day)
      ? '${day.difference(due).inDays} gün gecikti'
      : null;
  final String subtitle;
  if (record.isInstallment && next != null) {
    subtitle = due == null || late != null
        ? '${next.sequence}. taksit'
        : '${next.sequence}. taksit · ${DateText.dayMonth(next.dueDate!)}';
  } else {
    subtitle = 'Kalan ${debtWholeAmount(record.remaining)}';
  }
  return AppFormSheet.show<bool>(
    context: context,
    builder: (_) => DebtSettleSheet(
      side: record.side,
      title: record.title,
      personName: record.counterpartyName ?? record.title,
      subtitle: subtitle,
      subtitleAlert: late,
      onPerson: onPerson,
      shortcuts: DebtShortcuts(full: record.remaining, overdue: '0.0000'),
      chips: [
        if (record.isInstallment &&
            next != null &&
            next.openAmount != record.remaining)
          ('${next.sequence}. taksit', next.openAmount),
        ('Kalanın tamamı', record.remaining),
      ],
      fixedAmount: record.fixedPaymentAmount,
      overLimitNote: 'Kalandan fazla yazılamaz.',
      allowDiscount: false,
      options: options,
      initialAccountId: options.firstOrNull?.id,
      today: controller.today,
      onSubmit: controller.pay,
    ),
  );
}

/// Planlananlar'dan: kaydın sayfası açılmadan ödeme / tahsilat paneli.
Future<bool?> openDebtRecordPay(
  BuildContext context, {
  required DebtBookRepositoryContract repository,
  required String debtId,
  required AccountChoices choices,
  FinancialDataChanges? changes,
}) async {
  final controller = DebtRecordController(
    repository,
    debtId: debtId,
    changes: changes,
  );
  try {
    await controller.load();
    final record = controller.record;
    if (!context.mounted) return null;
    if (record == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.errorMessage ?? 'Kayıt okunamadı.')),
      );
      return null;
    }
    return await showDebtRecordPaySheet(
      context,
      controller: controller,
      record: record,
      choices: choices,
    );
  } finally {
    controller.dispose();
  }
}
