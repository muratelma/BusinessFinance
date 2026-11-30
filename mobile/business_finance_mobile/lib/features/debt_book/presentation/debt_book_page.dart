import 'package:flutter/material.dart';

import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../data/debt_book_models.dart';
import '../data/debt_book_repository.dart';
import 'debt_book_controller.dart';
import 'debt_book_view.dart';
import 'debt_people_page.dart';
import '../../accounts/presentation/account_directory.dart';
import 'counterparty_page.dart';
import 'counterparty_subpages.dart';
import 'debt_actions.dart';
import 'debt_entry_sheet.dart';

/// `Borç ve alacak` sayfası: listeyi sunucudan okur ve [DebtBookView] ile
/// çizer. Kişi satırı [personPage]'i, kayıt satırı [recordPage]'i,
/// `Kapananlar` [closedPage]'i, `+` `Ne oldu?` sonrası [entryPage]'i açar;
/// dönüşte liste yenilenir.
class DebtBookPage extends StatefulWidget {
  const DebtBookPage({
    required this.repository,
    super.key,
    this.scopeController,
    this.changes,
    this.personPage,
    this.recordPage,
    this.closedPage,
    this.entryPage,
    this.openAdd = false,
  });

  /// `İşlem ekle → Borç veya alacak`: sayfa açılınca `Ne oldu?` paneli de
  /// açılır (30 Kasım 2026; önceden eski `DebtEntrySheet` açılıyordu). Panel
  /// seçimsiz kapanırsa sayfa da kapanır, kullanıcı geldiği yere döner.
  final bool openAdd;

  final DebtBookRepositoryContract repository;
  final ScopeController? scopeController;
  final FinancialDataChanges? changes;

  /// Kişinin sayfası (kimlik, ad); sayfa bu sayfanın üstüne açılır ve
  /// dönüşte liste yenilenir.
  final Widget Function(String counterpartyId, String name)? personPage;

  /// Taksitli ya da kişisiz kaydın sayfası (kimlik, başlık).
  final Widget Function(String debtId, String title)? recordPage;

  /// Seçili taraftaki kapanmış kayıtlar.
  final Widget Function(DebtSide side)? closedPage;

  /// `Ne oldu?` panelinde seçilen kayıt türü.
  /// Yeni kayıt formu (tür, varsa kişi); kaydedilince liste yenilenir.
  final DebtEntryBuilder? entryPage;

  @override
  State<DebtBookPage> createState() => _DebtBookPageState();
}

class _DebtBookPageState extends State<DebtBookPage> {
  late final DebtBookController _controller = DebtBookController(
    widget.repository,
    scopeController: widget.scopeController,
    changes: widget.changes,
  );

  @override
  void initState() {
    super.initState();
    final loading = _controller.load();
    if (widget.openAdd) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        // `Kimden?` kişileri listeden okur; liste gelmeden açılmaz.
        await loading;
        if (!mounted) return;
        final chosen = await _add();
        if (!chosen && mounted) Navigator.of(context).maybePop();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Hesap seçenekleri çizimde okunur (`watch`); `+` → `Tahsilat` / `Ödeme`
  /// olayın içinde okursa Flutter reddeder ve kişiye dokunmak hiçbir şey
  /// açmazdı (kullanıcı, 30 Kasım 2026).
  late AccountChoices _choices;

  /// `+` · `Ne oldu?` (§6.40): iki sütun, bütün seçenekler; tahsilat,
  /// ödeme ve silme önce kişiyi sorar.
  /// Bir seçenek seçildiyse `true`.
  Future<bool> _add() async {
    final action = await AppAdaptiveSheet.show<DebtAction>(
      context: context,
      builder: (_) => const DebtActionSheet(
        title: 'Ne oldu?',
        rows: DebtActionSheet.generalRows,
        wide: DebtAction.credit,
      ),
    );
    if (action == null || !mounted) return false;
    final start = debtStartOf(action);
    if (start != null) {
      final builder = widget.entryPage;
      if (builder == null) return true;
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<bool>(builder: (_) => builder(start, null)));
      if (mounted) await _controller.load();
      return true;
    }
    final people = _controller.book?.people ?? const <DebtBookPerson>[];
    final collect =
        action == DebtAction.collect || action == DebtAction.writeOff;
    final side = collect ? DebtSide.receivable : DebtSide.payable;
    final person = await AppAdaptiveSheet.show<DebtBookPerson>(
      context: context,
      builder: (_) => DebtPersonPickSheet(
        people: people,
        side: side,
        title: collect ? 'Kimden?' : 'Kime?',
        othersAllowed: action == DebtAction.collect || action == DebtAction.pay,
      ),
    );
    if (person == null || !mounted) return true;
    final done = action == DebtAction.collect || action == DebtAction.pay
        ? await openCounterpartySettle(
            context,
            repository: widget.repository,
            counterpartyId: person.counterpartyId,
            side: side,
            choices: _choices,
            changes: widget.changes,
          )
        : await openCounterpartyWriteOff(
            context,
            repository: widget.repository,
            counterpartyId: person.counterpartyId,
            side: side,
            changes: widget.changes,
          );
    if ((done ?? false) && mounted) await _controller.load();
    return true;
  }

  Future<void> _openPerson(String id, String name) async {
    final builder = widget.personPage;
    if (builder == null) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => builder(id, name)));
    if (mounted) await _controller.load();
  }

  Future<void> _openRecord(String id, String title) async {
    final builder = widget.recordPage;
    if (builder == null) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => builder(id, title)));
    if (mounted) await _controller.load();
  }

  Future<void> _openClosed(DebtSide side) async {
    final builder = widget.closedPage;
    if (builder == null) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => builder(side)));
    if (mounted) await _controller.load();
  }

  /// `Kişiler ›` hapı: kişiler aynı uçtan okunur; dönüşte liste yenilenir.
  Future<void> _openPeople() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DebtPeoplePage(
          repository: widget.repository,
          scopeController: widget.scopeController,
          changes: widget.changes,
          personPage: widget.personPage,
        ),
      ),
    );
    if (mounted) await _controller.load();
  }

  void _openItem(DebtBookItem item) {
    if (item.isLedger) {
      _openPerson(item.id, item.title);
    } else {
      _openRecord(item.id, item.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    _choices = AccountChoices.of(context);
    return _scaffold(context);
  }

  Widget _scaffold(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final book = _controller.book;
          void back() => Navigator.maybePop(context);
          if (_controller.unauthorized) {
            return _framed(back, const AppUnauthorizedView());
          }
          if (book == null) {
            return _framed(
              back,
              _controller.errorMessage != null
                  ? AppErrorView(
                      message: _controller.errorMessage!,
                      onRetry: _controller.load,
                    )
                  : const AppLoadingView(message: 'Borç ve alacak yükleniyor'),
            );
          }
          return DebtBookView(
            // Kapsam değişince sekme ve arama baştan kurulmaz; liste yenilenir.
            book: book,
            scope: _controller.scope,
            scopeVisible: _controller.scopeVisible,
            onScope: _controller.selectScope,
            onBack: back,
            onAdd: _add,
            onOpenItem: _openItem,
            onOpenPerson: (person) =>
                _openPerson(person.counterpartyId, person.name),
            onOpenPeople: _openPeople,
            onOpenClosed: widget.closedPage == null ? null : _openClosed,
            onRefresh: _controller.load,
            notice: _controller.isStale
                ? AppInlineNotice(
                    margin: EdgeInsets.zero,
                    message: 'Liste güncellenemedi.',
                    actionLabel: 'Tekrar dene',
                    onAction: _controller.load,
                  )
                : null,
          );
        },
      ),
    ),
  );

  Widget _framed(VoidCallback back, Widget body) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppPageHeader(title: 'Borç ve alacak', onBack: back),
      Expanded(child: body),
    ],
  );
}
