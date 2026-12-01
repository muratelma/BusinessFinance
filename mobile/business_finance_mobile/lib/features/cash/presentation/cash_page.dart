import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../day_close/presentation/day_close_controller.dart';
import '../../day_close/presentation/day_close_detail.dart';
import '../../day_close/presentation/day_close_sheets.dart';
import '../../pos/presentation/pos_all_settlements_page.dart';
import '../../pos/presentation/pos_controller.dart';
import '../../pos/presentation/pos_definitions_page.dart';
import '../../pos/presentation/pos_deposit_sheets.dart';
import '../../pos/presentation/pos_settlements_view.dart';
import '../data/cash_register_models.dart';
import 'cash_bank_section.dart';
import 'cash_controller.dart';
import 'cash_count_view.dart';
import 'cash_days_page.dart';
import 'cash_overview_card.dart';
import 'cash_parts.dart';
import 'cash_setup_view.dart';
import 'cash_withdrawal_sheet.dart';

/// `Kasa` (`stages/06.3-kasa/05-PLAN.md` §1): tek soruyu cevaplar — kasada
/// ne kadar olmalı, bugün ne kaldı. Tek büyük kart (tutar, hafta, nakit
/// işleri, bugünün iki adımı) ve `Bankadan gelecek`. Yalnız kasa olarak
/// işaretli hesap (D1-c); kurulmamışsa sayfa kurulumdur.
///
/// Kasa'nın renkleri Apple paletidir (yalnız burada; K4).
class CashPage extends StatefulWidget {
  const CashPage({
    required this.cashController,
    required this.posController,
    super.key,
    this.dayCloseController,
    this.ownsControllers = true,
    this.initialTab = 0,
    this.onOpenPersonalAccount,
    this.onPayFromCash,
    this.onTransfer,
    this.onOpenTodayFlows,
  });

  /// `Kendime aldım` panelindeki `Şahsi cüzdan aç` bağlantısı.
  final VoidCallback? onOpenPersonalAccount;

  /// Nakit işleri: var olan gider ve aktarım formları, kasa seçili açılır
  /// (KY5, KY8); kasanın kimliğini alır.
  final ValueChanged<String>? onPayFromCash;
  final ValueChanged<String>? onTransfer;

  /// Girdi/çıktıya dokununca İşlemler `Kasa · Bugün` süzülmüş açılır
  /// (kasanın kimliği ve adı).
  final void Function(String accountId, String accountName)? onOpenTodayFlows;

  final DayCloseController? dayCloseController;
  final CashCountController cashController;
  final PosController posController;
  final bool ownsControllers;

  /// `1`: açılışta yeni POS tahsilatı formu, `2`: gün sonu paneli açılır,
  /// `3`: sayfa `Bankadan gelecek` bölümüne kaydırılmış açılır.
  final int initialTab;

  @override
  State<CashPage> createState() => _CashPageState();
}

class _CashPageState extends State<CashPage> {
  CashCountController get _cash => widget.cashController;

  final _bankSectionKey = GlobalKey();
  late bool _scrollToBank = widget.initialTab == 3;

  /// Kasa bu oturumda kuruldu: üst kart `Bugün açıldı` der.
  bool _justOpened = false;

  @override
  void initState() {
    super.initState();
    _cash.addListener(_changed);
    _cash.load();
    widget.posController.load();
    if (widget.initialTab == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openPosForm());
    } else if (widget.initialTab == 2) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _openDayCloseForm(fromMenu: true),
      );
    }
  }

  @override
  void dispose() {
    _cash.removeListener(_changed);
    if (widget.ownsControllers) {
      widget.cashController.dispose();
      widget.posController.dispose();
      widget.dayCloseController?.dispose();
    }
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    if (_scrollToBank && _cash.overview != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showBankSection());
    }
  }

  void _showBankSection() {
    final target = _bankSectionKey.currentContext;
    if (!_scrollToBank || target == null) return;
    _scrollToBank = false;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _refresh() =>
      Future.wait([_cash.load(), widget.posController.load()]);

  /// Gün sonu paneli. Menüden gelen kullanıcı vazgeçerse geldiği ekrana
  /// döner; kaydederse Kasa'da kalır.
  Future<void> _openDayCloseForm({bool fromMenu = false}) async {
    final controller = widget.dayCloseController;
    if (!mounted || controller == null) return;
    final saved = await showDayCloseForm(
      context,
      controller,
      additional: _cash.overview?.dayClose.isDone ?? false,
      onSetUpCashRegister: _openSetUpPage,
    );
    if (saved == null && fromMenu && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  /// Gün sonundan açılan kurulum: ayrı sayfa, bitince panele dönülür.
  Future<bool> _openSetUpPage() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => CashPalette(
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppPageHeader(
                    title: 'Kasa',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: _cash,
                      builder: (context, _) => CashSetupView(
                        controller: _cash,
                        onDone: () => Navigator.of(context).pop(true),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (done == true) _justOpened = true;
    return done ?? false;
  }

  Future<void> _openDay(String date) async {
    final controller = widget.dayCloseController;
    if (controller == null) return;
    await showDayCloseDay(context, controller: controller, date: date);
  }

  /// Menüden gelen kullanıcı forma gelmişti: vazgeçerse geldiği ekrana döner.
  Future<void> _openPosForm() async {
    if (!mounted) return;
    final saved = await showPosSettlementForm(context, widget.posController);
    if (saved == null && mounted) Navigator.of(context).maybePop();
  }

  void _openDays() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CashDaysPage(
          cashController: _cash,
          dayCloseController: widget.dayCloseController,
          onDayClose: () => _openDayCloseForm(),
        ),
      ),
    );
  }

  void _openPosList() => Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => PosDefinitionsPage(controller: widget.posController),
    ),
  );

  Future<void> _openTransitItem(CashInTransitItem item) async {
    final controller = widget.posController;
    var match = controller.items
        .where((settlement) => settlement.id == item.settlementId)
        .firstOrNull;
    if (match == null) {
      await controller.load();
      match = controller.items
          .where((settlement) => settlement.id == item.settlementId)
          .firstOrNull;
    }
    if (match == null || !mounted) return;
    await openPosSettlementDetail(context, controller, match);
  }

  @override
  Widget build(BuildContext context) => CashPalette(
    child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Kasa',
              // Ana sekmedeyken geri gidilecek yer yok; `Diğer` altından ya
              // da `İşlem ekle` menüsünden açıldığında geri ok tek çıkıştır.
              onBack: Navigator.of(context).canPop()
                  ? () => Navigator.of(context).maybePop()
                  : null,
            ),
            Expanded(child: _body()),
          ],
        ),
      ),
    ),
  );

  Widget _body() {
    final controller = _cash;
    final overview = controller.overview;
    if (overview == null) {
      if (controller.unauthorized) return const AppUnauthorizedView();
      if (controller.errorMessage case final message?
          when !controller.isLoading) {
        return AppErrorView(message: message, onRetry: controller.load);
      }
      return const AppLoadingView(message: 'Kasa yükleniyor');
    }
    if (overview.needsSetup) {
      return CashSetupView(
        controller: controller,
        onDone: () => setState(() => _justOpened = true),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        // Bölüm ekranın altında kalsa da çizilmiş olmalı: açılışta ona
        // kaydırılabilmesi için.
        scrollCacheExtent: const ScrollCacheExtent.pixels(1500),
        padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
        children: [
          if (controller.isStale)
            Padding(
              padding: const EdgeInsets.only(bottom: AppGaps.notice),
              child: AppInlineNotice(
                message:
                    '${controller.errorMessage} Son bilinen kasa gösteriliyor.',
                actionLabel: 'Yenile',
                onAction: controller.load,
              ),
            ),
          CashOverviewCard(
            key: const ValueKey('cash-overview'),
            overview: overview,
            justOpened: _justOpened,
            busy: controller.isSubmitting,
            onDayClose: _openDayCloseForm,
            onOpenDay: _openDay,
            onCount: () => showCashCountSheet(context, controller),
            onSaveDifference: () => showCashDifferenceForm(
              context,
              controller,
              onOpenPersonalAccount: widget.onOpenPersonalAccount,
            ),
            onOpenDays: _openDays,
            onPayFromCash: () {
              final id = overview.register?.id;
              if (id != null) widget.onPayFromCash?.call(id);
            },
            onTransfer: () {
              final id = overview.register?.id;
              if (id != null) widget.onTransfer?.call(id);
            },
            onTookForMyself: () => showCashWithdrawal(
              context,
              controller,
              onOpenPersonalAccount: widget.onOpenPersonalAccount,
            ),
            onOpenTodayFlows: switch ((
              widget.onOpenTodayFlows,
              overview.register,
            )) {
              (final open?, final register?) => () => open(
                register.id,
                register.name,
              ),
              _ => null,
            },
          ),
          CashBankSection(
            key: _bankSectionKey,
            inTransit: overview.inTransit,
            hasActivePos: overview.hasActivePos,
            today: overview.today,
            onAddCollection: () =>
                showPosSettlementForm(context, widget.posController),
            onDeposit: () => showPosDepositForm(context, widget.posController),
            onPosList: _openPosList,
            onAddPos: () async {
              await openPosDefinitionForm(context, widget.posController);
              await _cash.load();
            },
            onShowAll: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    PosAllSettlementsPage(controller: widget.posController),
              ),
            ),
            onOpenItem: _openTransitItem,
          ),
        ],
      ),
    );
  }
}
