import 'package:flutter/material.dart';

import '../../../core/formatters/money_text.dart';
import '../../../core/network/client_request_id.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_category_field.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_pay_parts.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_section_empty.dart';
import '../data/debt_book_models.dart';
import 'counterparty_subpages.dart';
import 'debt_book_parts.dart';
import 'debt_entry_sheet.dart';
import 'debt_person_parts.dart';

/// Seçeneğin açtığı kayıt formu; tahsilat, ödeme ve silme formu açmaz
/// (`null`): onlar kişinin hesabına yazılır ve kendi panelleri vardır.
DebtEntryStart? debtStartOf(DebtAction action) => switch (action) {
  DebtAction.sale => const DebtEntryStart(DebtEntryKind.sale),
  DebtAction.purchase => const DebtEntryStart(DebtEntryKind.purchase),
  DebtAction.lend => const DebtEntryStart(DebtEntryKind.lend),
  DebtAction.borrow => const DebtEntryStart(DebtEntryKind.borrow),
  DebtAction.advanceOut => const DebtEntryStart(
    DebtEntryKind.advance,
    advanceSide: DebtSide.receivable,
  ),
  DebtAction.advanceIn => const DebtEntryStart(
    DebtEntryKind.advance,
    advanceSide: DebtSide.payable,
  ),
  DebtAction.installmentSale => const DebtEntryStart(
    DebtEntryKind.sale,
    installments: true,
  ),
  DebtAction.installmentPurchase => const DebtEntryStart(
    DebtEntryKind.purchase,
    installments: true,
  ),
  // Kredi taksitli alınan borçtur ve sunucuda kredi olarak işaretlenir
  // (§6.46, 28 Kasım 2026).
  DebtAction.credit => const DebtEntryStart(
    DebtEntryKind.borrow,
    installments: true,
    credit: true,
  ),
  DebtAction.collect ||
  DebtAction.pay ||
  DebtAction.writeOff ||
  DebtAction.forgiven => null,
};

/// Genel `Ne oldu?`dan tahsilat, ödeme ya da silme: kişi seçilir (30 Kasım
/// 2026; banka seçicinin dili). Arama alanı; üstte o tarafta açık hesabı
/// olanlar tutarlarıyla, büyükten küçüğe; aranınca öbür kişiler de çıkar
/// (fazla tahsilat ve ödeme kırpılmaz, kişinin hesabında kalır). Silme
/// yalnız açık hesabı olan kişiye yazılır.
class DebtPersonPickSheet extends StatefulWidget {
  const DebtPersonPickSheet({
    required this.people,
    required this.side,
    required this.title,
    super.key,
    this.othersAllowed = true,
  });

  final List<DebtBookPerson> people;
  final DebtSide side;
  final String title;

  /// Açık hesabı olmayan kişiler aranınca listelenir (tahsilat ve ödeme).
  final bool othersAllowed;

  @override
  State<DebtPersonPickSheet> createState() => _DebtPersonPickSheetState();
}

class _DebtPersonPickSheetState extends State<DebtPersonPickSheet> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String _owed(DebtBookPerson person) =>
      widget.side == DebtSide.receivable ? person.owedToYou : person.owedByYou;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final lower = _query.text.trim().toLowerCase();
    bool matches(DebtBookPerson person) =>
        lower.isEmpty || person.name.toLowerCase().contains(lower);
    final owing = [
      for (final person in widget.people)
        if (isPositiveAmount(_owed(person)) && matches(person)) person,
    ]..sort((a, b) => double.parse(_owed(b)).compareTo(double.parse(_owed(a))));
    final others = [
      if (widget.othersAllowed && lower.isNotEmpty)
        for (final person in widget.people)
          if (person.isActive &&
              !isPositiveAmount(_owed(person)) &&
              matches(person))
            person,
    ];
    Widget row(DebtBookPerson person, {bool amount = true}) => DebtRowFrame(
      leading: PersonInitials(name: person.name),
      title: person.name,
      trailing: amount ? DebtRowAmount(_owed(person)) : null,
      subtitle: Text(
        person.kindLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted),
      ),
      onTap: () => Navigator.of(context).pop(person),
      semanticLabel: person.name,
    );
    final receivable = widget.side == DebtSide.receivable;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: AppSheetInsets.detail(
          context,
          keyboard: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(widget.title, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: AppSpacing.compact),
            AppSearchField(
              controller: _query,
              hint: 'Kişi ara',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppGaps.block),
            if (owing.isEmpty && others.isEmpty)
              AppSectionEmpty(
                lower.isNotEmpty
                    ? 'Bu adla kişi yok.'
                    : receivable
                    ? 'Size borcu olan kişi yok.'
                    : 'Borçlu olduğunuz kişi yok.',
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (owing.isNotEmpty) ...[
                      DebtGroupLabel(
                        receivable
                            ? 'Size borcu olanlar'
                            : 'Borçlu olduklarınız',
                      ),
                      ...owing.map(row),
                    ],
                    if (others.isNotEmpty) ...[
                      const DebtGroupLabel('Diğer kişiler'),
                      for (final person in others) row(person, amount: false),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// `Alacağı sildim` / `Borç silindi`: kalanın bir kısmı ya da tamamı
/// silinir; alacakta gider, borçta gelir yazılır (vazgeçme).
class DebtWriteOffSheet extends StatefulWidget {
  const DebtWriteOffSheet({
    required this.side,
    required this.personName,
    required this.remaining,
    required this.categories,
    required this.today,
    required this.onSubmit,
    super.key,
  });

  final DebtSide side;
  final String personName;

  /// Kişinin o taraftaki kalanı (kısayol `Tamamı`).
  final String remaining;
  final List<AppCategoryOption> categories;
  final DateTime today;

  /// Yazıldıysa `null`, reddedildiyse formda gösterilecek cümle.
  final Future<String?> Function(Map<String, Object?> body) onSubmit;

  @override
  State<DebtWriteOffSheet> createState() => _DebtWriteOffSheetState();
}

class _DebtWriteOffSheetState extends State<DebtWriteOffSheet> {
  final TextEditingController _amount = TextEditingController();
  final String _requestId = newClientRequestId();
  late String _date = _iso(widget.today);
  AppCategoryValue? _category;
  String? _error;

  bool get _receivable => widget.side == DebtSide.receivable;

  static String _iso(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<bool?> _submit() async {
    final amount = MoneyText.normalizeInput(_amount.text);
    final category = _category;
    if (amount == null || category == null) {
      setState(() => _error = 'Tutarı ve kategoriyi seçin.');
      return null;
    }
    final error = await widget.onSubmit({
      'direction': widget.side.apiValue,
      'amount': amount,
      'currency': 'TRY',
      'categoryId': category.categoryId,
      'writeOffDate': _date,
      'scope': ?category.scope?.apiValue,
      'clientRequestId': _requestId,
    });
    if (error != null) {
      setState(() => _error = error);
      return null;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final title = _receivable ? 'Alacağı sildim' : 'Borç silindi';
    return AppFormSheet<bool>(
      title: title,
      header: AppPayHeader(
        title: widget.personName,
        mark: DebtSideMark(
          icon: Icons.money_off_outlined,
          side: widget.side,
          person: widget.personName,
        ),
        status: TextSpan(
          text:
              '$title · ${_receivable ? 'alacağınız' : 'borcunuz'} '
              '${debtWholeAmount(widget.remaining)}',
        ),
      ),
      fullWidthSubmit: true,
      submitLabel: _receivable ? 'Alacağı sil' : 'Borcu sil',
      onSubmit: _submit,
      errorMessage: _error,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.compact),
          child: AppPayAmountBlock(
            controller: _amount,
            label: 'Silinen tutar',
            onChanged: () => setState(() {}),
            shortcuts: [
              AppPayShortcut(label: 'Tamamı', amount: widget.remaining),
            ],
          ),
        ),
        AppPayGroup(
          children: [
            AppPayDayRow(
              label: 'Gün',
              value: _date,
              today: widget.today,
              lastDate: widget.today,
              onChanged: (value) => setState(() => _date = value),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.compact),
        AppFormField(
          child: AppCategoryField(
            label: _receivable ? 'Gider kategorisi' : 'Gelir kategorisi',
            options: widget.categories,
            value: _category,
            onChanged: (value) => setState(() => _category = value),
          ),
        ),
      ],
    );
  }
}
