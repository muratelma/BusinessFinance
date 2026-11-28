import 'package:flutter/material.dart';

import '../../../core/theme/app_finance_colors.dart';

import '../../../core/formatters/money_text.dart';
import '../../../core/network/client_request_id.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_pay_parts.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';
import 'debt_person_parts.dart';

/// Kişinin hesabına tahsilat ya da ödeme (`05-EKRAN-TASARIMI.md` §3.3). Tek
/// panel, tek adım; hedef sormaz (K6). Kısayol tutarları sunucudandır ve
/// yalnız kişinin hesabınındır.
class DebtSettleSheet extends StatefulWidget {
  const DebtSettleSheet({
    required this.side,
    required this.personName,
    required this.shortcuts,
    required this.options,
    required this.today,
    required this.onSubmit,
    super.key,
    this.initialAccountId,
    this.initialAmount,
    this.initialDiscount = false,
    this.subtitle,
    this.chips,
    this.fixedAmount,
    this.overLimitNote,
    this.allowDiscount = true,
    this.title,
    this.dueAmount,
    this.onPerson,
    this.subtitleAlert,
  });

  /// Durum satırının sonuna kırmızı eklenen parça (`12 gün gecikti`).
  final String? subtitleAlert;

  /// Başlık; verilmezse kişinin adı (kayıttan açılınca kaydın adı).
  final String? title;

  /// Planlananlar'dan açılınca vadenin tutarı: alan dolu açılır, altında
  /// soluk `Vadenin tutarı`, değişince `Geri al` (§6.37).
  final String? dueAmount;

  /// Sağdaki `Kişi ›` hapı (Planlananlar'dan ya da kayıttan açılınca).
  final VoidCallback? onPerson;

  /// Başlığın altındaki satır; verilmezse kişinin adı ve kalan.
  final String? subtitle;

  /// Tutar kısayolları (ad, tutar); verilmezse `Tamamı` ve `Gecikmiş`.
  final List<(String, String)>? chips;

  /// Faizli kayıtta yalnız tam taksit ödenir: tutar sabittir, alan kapalı.
  final String? fixedAmount;

  /// Tutar kalanı aşınca alanın altındaki not; verilmezse kişinin hesabının
  /// notu (fazlası karşı yönde kalır).
  final String? overLimitNote;

  /// `Kalanı indirim say` yalnız kişinin hesabında.
  final bool allowDiscount;

  /// `receivable` tahsilat, `payable` ödeme.
  final DebtSide side;
  final String personName;
  final DebtShortcuts shortcuts;

  /// Tahsilatta hesaplar ve POS'lar, ödemede hesaplar ve kredi kartları.
  final List<AppAccountOption> options;
  final DateTime today;
  final String? initialAccountId;

  /// Sunucu biçiminde (`3500.0000`); verilirse alan dolu açılır.
  final String? initialAmount;
  final bool initialDiscount;

  /// Yazıldıysa `null`, reddedildiyse formun içinde gösterilecek cümle.
  final Future<String?> Function(DebtSettlement settlement) onSubmit;

  @override
  State<DebtSettleSheet> createState() => _DebtSettleSheetState();
}

/// Panelin gönderdiği kayıt; istek gövdesini depo kurar.
class DebtSettlement {
  const DebtSettlement({
    required this.side,
    required this.amount,
    required this.date,
    required this.sourceId,
    required this.clientRequestId,
    this.description,
    this.closeRemainderAsDiscount = false,
  });

  final DebtSide side;

  /// Dört ondalıklı sunucu biçimi.
  final String amount;

  /// `yyyy-MM-dd`.
  final String date;

  /// `account:…`, `pos:…` ya da `card:…`.
  final String sourceId;
  final String? description;
  final bool closeRemainderAsDiscount;

  /// Panel açılırken bir kez üretilir: yinelenen gönderim ikinci kayıt
  /// yazmaz.
  final String clientRequestId;
}

class _DebtSettleSheetState extends State<DebtSettleSheet> {
  late final TextEditingController _amount = TextEditingController(
    text:
        (widget.fixedAmount ?? widget.dueAmount ?? widget.initialAmount) == null
        ? null
        : MoneyText.field(
            (widget.fixedAmount ?? widget.dueAmount ?? widget.initialAmount)!,
          ),
  );
  final TextEditingController _description = TextEditingController();
  final String _requestId = newClientRequestId();
  late String _date = _iso(widget.today);
  late String? _source = widget.initialAccountId;
  late bool _discount = widget.initialDiscount;
  String? _error;

  bool get _isCollect => widget.side == DebtSide.receivable;

  static String _iso(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Yazılan tutar sunucu biçiminde; okunamıyorsa `null`.
  String? get _entered => MoneyText.normalizeInput(_amount.text);

  /// Yazılan tutarın kalanla karşılaştırması (hesap değil, karşılaştırma).
  int? get _comparedToFull {
    final entered = double.tryParse(_entered ?? '');
    final full = double.tryParse(widget.shortcuts.full);
    if (entered == null || full == null || entered <= 0) return null;
    return entered.compareTo(full);
  }

  Future<bool?> _submit() async {
    final amount = _entered;
    final source = _source;
    if (amount == null || source == null) {
      setState(() => _error = 'Tutarı ve hesabı seçin.');
      return null;
    }
    final error = await widget.onSubmit(
      DebtSettlement(
        side: widget.side,
        amount: amount,
        date: _date,
        sourceId: source,
        clientRequestId: _requestId,
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        closeRemainderAsDiscount:
            widget.allowDiscount &&
            !_isCollect &&
            _discount &&
            (_comparedToFull ?? 0) < 0,
      ),
    );
    if (error != null) {
      setState(() => _error = error);
      return null;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final shortcuts = widget.shortcuts;
    final compared = _comparedToFull;
    final chips =
        widget.chips ??
        [
          if (shortcuts.hasFull) ('Tamamı', shortcuts.full),
          if (shortcuts.hasOverdue && shortcuts.overdue != shortcuts.full)
            ('Gecikmiş', shortcuts.overdue),
        ];
    final due = widget.dueAmount;
    final fixed = widget.fixedAmount != null;
    // Durum tek satır; gecikmiş yalnız kısayolda yazılır (aynı bilgi iki
    // yerde yazılmaz; §6.37).
    final action = _isCollect ? 'Tahsilat' : 'Ödeme';
    final status =
        widget.subtitle ??
        (shortcuts.hasFull
            ? '$action · ${_isCollect ? 'alacağınız' : 'borcunuz'} '
                  '${debtWholeAmount(shortcuts.full)}'
            : action);
    final showDiscount =
        widget.allowDiscount && !_isCollect && compared != null && compared < 0;
    final note = fixed
        ? const DebtFieldNote('Faizli kayıtta tam taksit ödenir.')
        : compared != null && compared > 0
        ? DebtFieldNote(
            widget.overLimitNote ??
                (_isCollect
                    ? 'Kalandan fazla; fazlası kişinin sizdeki alacağı olur.'
                    : 'Kalandan fazla; fazlası sizin alacağınız olur.'),
          )
        : null;
    return AppFormSheet<bool>(
      title: _isCollect ? 'Tahsilat' : 'Ödeme',
      header: AppPayHeader(
        title: widget.title ?? widget.personName,
        mark: DebtSideMark(
          icon: _isCollect ? Icons.south_west : Icons.north_east,
          side: widget.side,
          person: widget.personName,
        ),
        status: TextSpan(
          text: status,
          children: [
            if (widget.subtitleAlert != null)
              TextSpan(
                text: ' · ${widget.subtitleAlert}',
                style: TextStyle(
                  color: AppFinanceColors.of(context).expense,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        linkLabel: widget.onPerson == null ? null : 'Kişi',
        onLink: widget.onPerson,
      ),
      fullWidthSubmit: true,
      submitLabel: _isCollect ? 'Tahsilatı kaydet' : 'Ödemeyi kaydet',
      onSubmit: _submit,
      errorMessage: _error,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.compact),
          child: AppPayAmountBlock(
            controller: _amount,
            label: _isCollect ? 'Alınan tutar' : 'Ödenen tutar',
            readOnly: fixed,
            onChanged: () => setState(() {}),
            shortcuts: fixed
                ? const []
                : due != null
                ? [
                    AppPayShortcut(
                      label: 'Vadenin tutarı',
                      amount: due,
                      returnLabel: 'Geri al',
                    ),
                  ]
                : [
                    for (final (label, amount) in chips)
                      AppPayShortcut(label: label, amount: amount),
                  ],
            note: note,
          ),
        ),
        AppPayGroup(
          children: [
            AppPayDayRow(
              label: _isCollect ? 'Tahsilat günü' : 'Ödeme günü',
              value: _date,
              today: widget.today,
              lastDate: widget.today,
              onChanged: (value) => setState(() => _date = value),
            ),
            AppAccountField(
              asRow: true,
              label: _isCollect ? 'Hesap ya da POS' : 'Hesap ya da kart',
              options: widget.options,
              value: _source,
              onChanged: (value) => setState(() => _source = value),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.step10),
              child: Row(
                children: [
                  const AppIconCapsule(
                    icon: Icons.notes_outlined,
                    size: AppSizes.rowButton,
                  ),
                  const SizedBox(width: AppSpacing.compact),
                  Expanded(
                    child: TextField(
                      controller: _description,
                      textCapitalization: TextCapitalization.sentences,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: AppTextSizes.compact,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        hintText: 'Açıklama (isteğe bağlı)',
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: surfaces.inkMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showDiscount)
              MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.small,
                  ),
                  child: Row(
                    children: [
                      const AppIconCapsule(
                        icon: Icons.local_offer_outlined,
                        size: AppSizes.rowButton,
                      ),
                      const SizedBox(width: AppSpacing.compact),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kalanı indirim say',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontSize: AppTextSizes.compact,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Kalan tutar alım indirimi olarak kapanır.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: AppTextSizes.micro,
                                color: surfaces.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _discount,
                        onChanged: (value) => setState(() => _discount = value),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
