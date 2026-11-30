import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/transaction_scope.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_category_field.dart';
import '../../../core/widgets/app_choice_parts.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../accounts/presentation/account_directory.dart';
import '../data/bank_catalog.dart';
import '../data/debt_book_models.dart';
import '../data/debt_book_repository.dart';
import 'credit_entry_form_view.dart';
import 'debt_book_parts.dart';
import 'debt_entry_form_view.dart';
import 'debt_entry_prefill.dart';
import 'debt_entry_sheet.dart';
import 'debt_entry_submitter.dart';

/// Yeni borç ya da alacak: formun seçeneklerini okur, kişi seçer, takvim
/// önizlemesini ve kaydı sunucuya bağlar. Kaydedilince `true` ile kapanır.
/// Fiş ve dekont yolları [prefill] ile açar.
class DebtEntryPage extends StatefulWidget {
  const DebtEntryPage({
    required this.repository,
    required this.kind,
    super.key,
    this.person,
    this.prefill,
    this.installments = false,
    this.advanceSide,
    this.credit = false,
    this.onSaved,
    this.changes,
  });

  final DebtBookRepositoryContract repository;
  final DebtEntryKind kind;

  /// Kişi sayfasından açıldıysa kişi; form onu değiştirmez.
  final DebtPersonChoice? person;

  /// Taksitli seçili açılır (`Taksitli satış`, `Kredi çektim`).
  final bool installments;

  /// Avansın yönü hazır gelir (`Avans verdim` / `Avans aldım`).
  final DebtSide? advanceSide;

  /// `Kredi çektim`: kayıt banka kredisi olarak yazılır.
  final bool credit;

  /// Belgeden gelen öneriler; kişi önerisi kilitlenmez.
  final DebtEntryPrefill? prefill;

  /// Kayıt yazıldıktan sonra (ör. dekonttaki ücreti yazmak); kaydın
  /// sonucunu değiştirmez.
  final Future<void> Function(DebtEntryDraft draft)? onSaved;
  final FinancialDataChanges? changes;

  @override
  State<DebtEntryPage> createState() => _DebtEntryPageState();
}

class _DebtEntryPageState extends State<DebtEntryPage> {
  late Future<DebtEntryOptions> _options = widget.repository.loadEntryOptions();
  late final DebtEntrySubmitter _submitter = DebtEntrySubmitter(
    widget.repository,
    changes: widget.changes,
  );
  List<DebtBookPerson>? _people;

  /// Açık kredisi olan kişiler (banka seçicide `Bankalarınız`).
  Set<String> _creditPersonIds = const {};

  String get _todayIso {
    final day = DateTime.now();
    return '${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
  }

  bool get _scopeVisible {
    try {
      return context.read<ScopeController?>()?.isVisible ?? false;
    } on ProviderNotFoundException {
      return false;
    }
  }

  Future<DebtPersonChoice?> _pickPerson() async {
    try {
      if (_people == null) {
        final book = await widget.repository.load(asOfDate: _todayIso);
        _people = book.people;
        _creditPersonIds = {
          for (final item in book.items)
            if (item.isCredit && item.counterpartyId != null)
              item.counterpartyId!,
        };
      }
    } on Exception {
      _people = const [];
    }
    if (!mounted) return null;
    if (widget.credit) {
      return AppAdaptiveSheet.show<DebtPersonChoice>(
        context: context,
        builder: (_) => DebtPersonPickerSheet(
          people: _people!,
          scopeVisible: _scopeVisible,
          defaultScope: TransactionScope.business,
          banks: true,
          creditPersonIds: _creditPersonIds,
        ),
      );
    }
    final trade =
        widget.kind == DebtEntryKind.sale ||
        widget.kind == DebtEntryKind.purchase;
    return AppAdaptiveSheet.show<DebtPersonChoice>(
      context: context,
      builder: (_) => DebtPersonPickerSheet(
        people: _people!,
        scopeVisible: _scopeVisible,
        // Yeni kişinin türünün ön değeri: satış ve alımda işletme, borç
        // parada şahsi (`02-TASARIM.md` §6.4).
        defaultScope: trade
            ? TransactionScope.business
            : TransactionScope.personal,
      ),
    );
  }

  Future<String?> _submit(DebtEntryDraft draft) async {
    final error = await _submitter.submit(draft, asOfDate: _todayIso);
    if (error != null) return error;
    await widget.onSaved?.call(draft);
    if (mounted) Navigator.of(context).pop(true);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final choices = AccountChoices.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<DebtEntryOptions>(
          future: _options,
          builder: (context, snapshot) {
            void back() => Navigator.maybePop(context);
            final options = snapshot.data;
            if (options == null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppPageHeader(
                    title: widget.credit
                        ? 'Kredi çektim'
                        : widget.kind.titleFor(
                            installments: widget.installments,
                          ),
                    onBack: back,
                  ),
                  Expanded(
                    child: snapshot.hasError
                        ? AppErrorView(
                            message: 'Form açılamadı.',
                            onRetry: () => setState(() {
                              _options = widget.repository.loadEntryOptions();
                            }),
                          )
                        : const AppLoadingView(message: 'Form hazırlanıyor'),
                  ),
                ],
              );
            }
            final categories = widget.kind == DebtEntryKind.sale
                ? options.incomeCategories
                : options.expenseCategories;
            final accounts = [
              for (final account in options.sources.accounts)
                choices.account(account.id, account.name, type: account.type),
            ];
            Future<DebtSchedulePreview?> preview(
              Map<String, Object?> query,
            ) async {
              try {
                return await widget.repository.previewSchedule(query);
              } on Exception {
                return null;
              }
            }

            if (widget.credit) {
              return CreditEntryFormView(
                today: DateTime.now(),
                scopeVisible: _scopeVisible,
                accountOptions: accounts,
                initialAccountId: accounts.firstOrNull?.id,
                initialPerson: widget.person,
                feeCategoryOptions: [
                  for (final category in options.expenseCategories)
                    AppCategoryOption(
                      id: category.id,
                      name: category.name,
                      scope: category.scope,
                    ),
                ],
                onBack: back,
                onPickBank: widget.person == null ? _pickPerson : null,
                onPreview: preview,
                onSubmit: _submit,
              );
            }
            final prefill = widget.prefill;
            final categoryKnown =
                prefill?.categoryId != null &&
                categories.any(
                  (category) => category.id == prefill!.categoryId,
                );
            return DebtEntryFormView(
              kind: widget.kind,
              today: DateTime.now(),
              initialInstallments: widget.installments,
              credit: widget.credit,
              initialAdvanceSide: widget.advanceSide ?? DebtSide.payable,
              initialPerson: widget.person ?? prefill?.person,
              initialAmount: prefill?.amount,
              initialDate: prefill?.date,
              initialDueDate: prefill?.dueDate,
              initialDescription: prefill?.description,
              initialCategoryId: categoryKnown ? prefill!.categoryId : null,
              notices: prefill?.notices ?? const [],
              personLocked: widget.person != null,
              categoryOptions: [
                for (final category in categories)
                  AppCategoryOption(
                    id: category.id,
                    name: category.name,
                    scope: category.scope,
                  ),
              ],
              accountOptions: accounts,
              initialAccountId: accounts.firstOrNull?.id,
              onBack: back,
              onPickPerson: widget.person == null ? _pickPerson : null,
              onPreview: preview,
              onSubmit: _submit,
            );
          },
        ),
      ),
    );
  }
}

/// Kişi seçici: arama, kişiler ve `"…" kişisini ekle`. Kapsam görünen
/// kullanıcıda yeni kişinin kapsamı aynı panelde sorulur (Y1, pano 50).
/// Pasif kişi seçilemez (yeni kayıt yazılmaz).
///
/// [banks] (`Kredi çektim`, pano 52 B1): üstte `Bankalarınız` (kredisi
/// olan ya da adı bilinen bir banka olan kişiler), altında `Diğer bankalar`
/// (uygulamanın bildiği adlar). Katalogdan seçilen banka kişi olarak
/// eklenir, kapsamı İşletme. Arama bankaları ve kişileri birlikte süzer.
class DebtPersonPickerSheet extends StatefulWidget {
  const DebtPersonPickerSheet({
    required this.people,
    required this.scopeVisible,
    required this.defaultScope,
    super.key,
    this.banks = false,
    this.creditPersonIds = const {},
  });

  final List<DebtBookPerson> people;
  final bool scopeVisible;
  final TransactionScope defaultScope;
  final bool banks;

  /// Açık kredisi olan kişiler (`Bankalarınız`).
  final Set<String> creditPersonIds;

  @override
  State<DebtPersonPickerSheet> createState() => _DebtPersonPickerSheetState();
}

class _DebtPersonPickerSheetState extends State<DebtPersonPickerSheet> {
  final TextEditingController _query = TextEditingController();
  final TextEditingController _name = TextEditingController();
  late TransactionScope _scope = widget.defaultScope;
  bool _adding = false;

  @override
  void dispose() {
    _query.dispose();
    _name.dispose();
    super.dispose();
  }

  void _add() {
    final name = _query.text.trim();
    if (!widget.scopeVisible) {
      Navigator.of(context).pop(DebtPersonChoice(name: name));
    } else {
      _name.text = name;
      setState(() => _adding = true);
    }
  }

  void _pick(DebtBookPerson person) => Navigator.of(context).pop(
    DebtPersonChoice(
      id: person.counterpartyId,
      name: person.name,
      scope: person.scope,
    ),
  );

  /// Katalogdaki banka: kişi olarak eklenir (kapsam İşletme; pano 50'deki
  /// `İşletme · Müşteri, tedarikçi, banka, usta`).
  void _pickBank(String bank) => Navigator.of(context).pop(
    DebtPersonChoice(
      name: bank,
      scope: widget.scopeVisible ? TransactionScope.business : null,
    ),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Padding(
      padding: AppSheetInsets.detail(
        context,
        keyboard: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: _adding ? _newPerson(context) : _picker(context),
    ),
  );

  /// Y1: başlık ve soru, adın yanında baş harf (yazdıkça değişir), kapsam
  /// iki seçenek kartı, tek düğme.
  Widget _newPerson(BuildContext context) {
    final name = _name.text.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSheetTitle(
          title: 'Yeni kişi',
          subtitle: 'Adını kontrol edin ve kapsamını seçin.',
        ),
        const SizedBox(height: AppSpacing.large),
        Row(
          children: [
            PersonInitials(name: name.isEmpty ? '?' : name),
            const SizedBox(width: AppSpacing.compact),
            Expanded(
              child: TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Ad'),
              ),
            ),
          ],
        ),
        const AppChoiceLabel('Kapsam'),
        AppRadioCard(
          title: TransactionScope.business.label,
          subtitle: 'Müşteri, tedarikçi, banka, usta',
          selected: _scope == TransactionScope.business,
          onTap: () => setState(() => _scope = TransactionScope.business),
        ),
        const SizedBox(height: AppSpacing.small),
        AppRadioCard(
          title: TransactionScope.personal.label,
          subtitle: 'Aile, arkadaş, komşu',
          selected: _scope == TransactionScope.personal,
          onTap: () => setState(() => _scope = TransactionScope.personal),
        ),
        const SizedBox(height: AppSpacing.large),
        FilledButton(
          onPressed: name.isEmpty
              ? null
              : () => Navigator.of(
                  context,
                ).pop(DebtPersonChoice(name: name, scope: _scope)),
          child: const Text('Kişiyi ekle'),
        ),
      ],
    );
  }

  Widget _picker(BuildContext context) {
    final theme = Theme.of(context);
    final query = _query.text.trim();
    final lower = query.toLowerCase();
    bool matches(String name) =>
        lower.isEmpty || name.toLowerCase().contains(lower);
    final active = [
      for (final person in widget.people)
        if (person.isActive) person,
    ];
    final exact =
        widget.people.any((person) => person.name.toLowerCase() == lower) ||
        (widget.banks &&
            bankCatalog.any((bank) => bank.toLowerCase() == lower));
    final rows = <Widget>[];
    Widget personRow(DebtBookPerson person, {String? note}) => DebtRowFrame(
      leading: PersonInitials(name: person.name),
      title: person.name,
      subtitle: note != null
          ? DebtRowSubtitle(parts: [note])
          : widget.scopeVisible && person.scope != null
          ? DebtRowSubtitle(parts: [person.scope!.label])
          : null,
      onTap: () => _pick(person),
      semanticLabel: person.name,
    );
    if (widget.banks) {
      final known = <String>{};
      final yours = <DebtBookPerson>[];
      final others = <DebtBookPerson>[];
      for (final person in active) {
        final bank = catalogBankOf(person.name);
        if (bank != null) known.add(bank);
        if (widget.creditPersonIds.contains(person.counterpartyId) ||
            bank != null) {
          yours.add(person);
        } else {
          others.add(person);
        }
      }
      final shownYours = [
        for (final person in yours)
          if (matches(person.name)) person,
      ];
      final catalog = [
        for (final bank in bankCatalog)
          if (!known.contains(bank) && matches(bank)) bank,
      ];
      if (shownYours.isNotEmpty) {
        rows.add(DebtGroupLabel(lower.isEmpty ? 'Bankalarınız' : 'Bankalar'));
        for (final person in shownYours) {
          rows.add(
            personRow(
              person,
              note: widget.creditPersonIds.contains(person.counterpartyId)
                  ? 'Açık kredi var'
                  : null,
            ),
          );
        }
      }
      if (catalog.isNotEmpty) {
        rows.add(
          DebtGroupLabel(
            shownYours.isEmpty && lower.isNotEmpty
                ? 'Bankalar'
                : 'Diğer bankalar',
          ),
        );
        for (final bank in catalog) {
          rows.add(
            DebtRowFrame(
              leading: PersonInitials(name: bank),
              title: bank,
              onTap: () => _pickBank(bank),
              semanticLabel: bank,
            ),
          );
        }
      }
      // Kredi bir kişiden ya da kooperatiften de alınmış olabilir: kişiler
      // yalnız aranınca listelenir.
      if (lower.isNotEmpty) {
        final people = [
          for (final person in others)
            if (matches(person.name)) person,
        ];
        if (people.isNotEmpty) {
          rows.add(const DebtGroupLabel('Kişiler'));
          rows.addAll(people.map(personRow));
        }
      }
    } else {
      rows.addAll([
        for (final person in active)
          if (matches(person.name)) personRow(person),
      ]);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.banks ? 'Banka' : 'Kişi',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.compact),
        AppSearchField(
          controller: _query,
          hint: widget.banks
              ? 'Banka ara ya da yeni ad yaz'
              : 'Kişi ara ya da yeni ad yaz',
          autofocus: !widget.banks,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppGaps.block),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              if (query.isNotEmpty && !exact)
                DebtRowFrame(
                  leading: const Icon(Icons.person_add_alt_1_outlined),
                  title: widget.banks
                      ? '“$query” ekle'
                      : '“$query” kişisini ekle',
                  onTap: _add,
                  semanticLabel: '$query kişisini ekle',
                ),
              ...rows,
            ],
          ),
        ),
      ],
    );
  }
}
