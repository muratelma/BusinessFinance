import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/formatters/money_text.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_page_bar.dart';
import '../../../core/widgets/app_list_row.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_responsive_grid.dart';
import '../../../core/widgets/app_state_views.dart';
import '../data/planning_models.dart';
import '../data/planning_repository.dart';
import 'planning_controller.dart';
import 'recurring_plan_form_page.dart';

class PlanningPage extends StatefulWidget {
  const PlanningPage({
    required this.repository,
    this.financialDataChanges,
    super.key,
  });

  final PlanningRepositoryContract repository;
  final FinancialDataChanges? financialDataChanges;

  @override
  State<PlanningPage> createState() => _PlanningPageState();
}

class _PlanningPageState extends State<PlanningPage> {
  late final PlanningController controller;

  @override
  void initState() {
    super.initState();
    controller = PlanningController(
      widget.repository,
      financialDataChanges: widget.financialDataChanges,
    )..addListener(_changed);
    controller.load();
  }

  @override
  void dispose() {
    controller.removeListener(_changed);
    controller.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    // Eski "Planlama ve raporlar"dan yalnız raporlar kaldı (kullanıcı kararı,
    // 25 Kasım 2026): Tekrarlayanlar ve Planlananlar'ın kendi sayfaları var.
    appBar: AppPageBar(title: const Text('Raporlar')),
    body: _body(),
  );

  Widget _body() {
    if (controller.unauthorized) return const AppUnauthorizedView();
    if (controller.isLoading && controller.snapshot == null) {
      return const AppLoadingView(message: 'Planlama verileri yükleniyor');
    }
    if (controller.errorMessage != null && controller.snapshot == null) {
      return AppErrorView(
        message: controller.errorMessage!,
        onRetry: controller.load,
      );
    }

    final snapshot = controller.snapshot!;
    return Column(
      children: [
        if (controller.isLoading) const LinearProgressIndicator(),
        if (controller.errorMessage != null ||
            controller.successMessage != null)
          MaterialBanner(
            leading: controller.isStale
                ? const Icon(Icons.cloud_off_outlined)
                : null,
            content: Text(
              controller.isStale
                  ? 'Son güncel veriler gösteriliyor. ${controller.errorMessage}'
                  : controller.errorMessage ?? controller.successMessage!,
            ),
            actions: [
              if (controller.isStale)
                TextButton(
                  onPressed: controller.load,
                  child: const Text('Yenile'),
                ),
              TextButton(
                onPressed: controller.clearMessage,
                child: const Text('Kapat'),
              ),
            ],
          ),
        Expanded(child: _reportsTab(snapshot.report)),
      ],
    );
  }

  Widget _reportsTab(AdvancedReport report) => RefreshIndicator(
    onRefresh: controller.load,
    child: ListView(
      padding: AppPageInsets.list,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Önceki ay',
              onPressed: controller.isLoading
                  ? null
                  : () => controller.moveReportMonth(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            // Aynı ay seçici deseni: başlık iki ok butonu arasında esnek
            // olmazsa büyük yazı ölçeğinde satırı taşırır.
            Flexible(
              child: Text(
                '${controller.reportMonth.toString().padLeft(2, '0')}.${controller.reportYear}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Sonraki ay',
              onPressed: controller.isLoading
                  ? null
                  : () => controller.moveReportMonth(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.medium),
        _SummaryGrid(report: report),
        const SizedBox(height: AppGaps.section),
        const AppSectionHeader(title: 'Nakit akışı eğilimi'),
        AppCard(
          child: CashFlowChart(
            points: report.cashFlowTrend,
            currency: report.currency,
          ),
        ),
        const SizedBox(height: AppGaps.section),
        // Grafiğin metin alternatifi grafiğin yerine geçmez, onu tamamlar:
        // aynı sayılar okunabilir biçimde de durur. Kendi kartında toplanır,
        // yoksa on iki satır ekranı düz bir duvara çevirir.
        const AppSectionHeader(
          key: Key('cash-flow-text-alternative'),
          title: 'Aylık döküm',
        ),
        if (report.cashFlowTrend.isEmpty)
          const _EmptyNote('Bu dönem için nakit akışı kaydı yok.')
        else
          _RowGroup(
            children: [
              for (final point in report.cashFlowTrend)
                AppListRow(
                  title:
                      '${point.month.toString().padLeft(2, '0')}.${point.year}',
                  subtitle:
                      'Gelir ${MoneyText.format(point.income, report.currency)}'
                      ' • gider '
                      '${MoneyText.format(point.expense, report.currency)}',
                  trailing: AppMoneyText(
                    amount: point.net,
                    currency: report.currency,
                    effect: _netEffect(point.net),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
            ],
          ),
        const SizedBox(height: AppGaps.section),
        const AppSectionHeader(title: 'Bütçe sapmaları'),
        if (report.budgetVariances.isEmpty)
          const _EmptyNote('Bu dönem için bütçe sapması yok.')
        else
          _RowGroup(
            children: [
              for (final variance in report.budgetVariances)
                AppListRow(
                  icon: variance.isExceeded
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline,
                  iconColor: variance.isExceeded
                      ? AppFinanceColors.of(context).onExpenseContainer
                      : AppFinanceColors.of(context).onIncomeContainer,
                  iconBackground: variance.isExceeded
                      ? AppFinanceColors.of(context).expenseContainer
                      : AppFinanceColors.of(context).incomeContainer,
                  title: variance.categoryName,
                  subtitle:
                      'Limit ${MoneyText.format(variance.limit, report.currency)}'
                      ' • harcanan '
                      '${MoneyText.format(variance.spent, report.currency)}',
                  trailing: AppMoneyText(
                    amount: variance.remaining,
                    currency: report.currency,
                    effect: variance.isExceeded
                        ? AppMoneyEffect.expense
                        : AppMoneyEffect.income,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
            ],
          ),
        const SizedBox(height: AppGaps.section),
        _DistributionSection(
          title: 'Hesap dağılımı',
          items: report.accountDistribution,
          currency: report.currency,
        ),
        _DistributionSection(
          title: 'Kart borçları',
          items: report.cardDistribution,
          currency: report.currency,
          effect: AppMoneyEffect.expense,
        ),
      ],
    ),
  );

  static AppMoneyEffect _netEffect(String net) {
    final value = double.tryParse(net) ?? 0;
    if (value > 0) return AppMoneyEffect.income;
    if (value < 0) return AppMoneyEffect.expense;
    return AppMoneyEffect.neutral;
  }
}

/// Planı düzenleme formu (D1): tam sayfa; tür ve ritim değişmez, tutar,
/// kaynak ya da kategori [effectiveDates]'ten seçilen vadeden itibaren.
Future<void> showRecurringPlanEditForm(
  BuildContext context, {
  required PlanningSnapshot snapshot,
  required PlanningController controller,
  required RecurringTransactionItem plan,
  required List<String> effectiveDates,
}) => openRecurringPlanForm(
  context,
  controller: controller,
  snapshot: snapshot,
  editing: plan,
  effectiveDates: effectiveDates,
);

/// Yeni tekrarlayan planın tam sayfa formu; Tekrarlayanlar ve Planlama
/// ortak. [initialName] sonuçsuz aramadan gelir ve yalnız adı doldurur.
Future<void> showRecurringPlanForm(
  BuildContext context, {
  required PlanningSnapshot snapshot,
  required PlanningController controller,
  String? initialName,
}) => openRecurringPlanForm(
  context,
  controller: controller,
  snapshot: snapshot,
  initialName: initialName,
);

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.report});
  final AdvancedReport report;

  @override
  Widget build(BuildContext context) => AppResponsiveGrid(
    children: [
      _SummaryCard(
        title: 'Net varlık',
        amount: report.netWorth,
        currency: report.currency,
        detail:
            'Likit ${MoneyText.format(report.liquidAssets, report.currency)} • '
            '${MoneyText.isNegative(report.creditCardDebt) ? 'Kart alacağı' : 'Kart borcu'} '
            '${MoneyText.format(MoneyText.unsigned(report.creditCardDebt), report.currency)}',
      ),
      _SummaryCard(
        title: 'Dönem neti',
        amount: report.currentPeriod.net,
        currency: report.currency,
        detail:
            'Önceki dönem ${MoneyText.format(report.previousPeriod.net, report.currency)}',
      ),
      _SummaryCard(
        title: 'Gelecek ödeme yükü',
        amount: report.futureLoad,
        currency: report.currency,
        detail: 'Seçilen vade ufku',
      ),
    ],
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.currency,
    required this.detail,
  });
  final String title;
  final String amount;
  final String currency;
  final String detail;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpacing.small),
        Text(
          MoneyText.format(amount, currency),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(detail),
      ],
    ),
  );
}

class CashFlowChart extends StatelessWidget {
  const CashFlowChart({
    required this.points,
    required this.currency,
    super.key,
  });
  final List<CashFlowPoint> points;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final colors = AppFinanceColors.of(context);
    final description = points.isEmpty
        ? 'Nakit akışı grafiğinde veri yok.'
        : points
              .map(
                (point) =>
                    '${point.month}.${point.year} net ${MoneyText.format(point.net, currency)}',
              )
              .join(', ');
    return Semantics(
      key: const Key('cash-flow-chart'),
      container: true,
      image: true,
      label: 'Nakit akışı grafiği. $description',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 260,
          width: double.infinity,
          child: Column(
            children: [
              Expanded(
                child: CustomPaint(
                  painter: _CashFlowPainter(
                    points: points,
                    // Artı ay gelir, eksi ay giderdir; renkleri de finans
                    // token'larından gelir. Önceden artı çubuklar akromatik
                    // marka renginden siyah, eksi çubuklar Material'in
                    // `error` kırmızısından geliyordu: ikisi de uygulamanın
                    // gelir/gider paletinin dışındaydı.
                    positiveColor: colors.incomeFill,
                    negativeColor: colors.expenseFill,
                    axisColor: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              Row(
                key: const Key('cash-flow-chart-labels'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final point in points)
                    Expanded(
                      child: Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              MoneyText.format(point.net, currency),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                          Text(
                            '${point.month.toString().padLeft(2, '0')}.${point.year}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CashFlowPainter extends CustomPainter {
  const _CashFlowPainter({
    required this.points,
    required this.positiveColor,
    required this.negativeColor,
    required this.axisColor,
  });
  final List<CashFlowPoint> points;
  final Color positiveColor;
  final Color negativeColor;
  final Color axisColor;

  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    final baseline = size.height / 2;
    canvas.drawLine(Offset(0, baseline), Offset(size.width, baseline), axis);
    if (points.isEmpty) return;
    final maximum = points
        .map((point) => point.netValue.abs())
        .fold<double>(1, math.max);
    final slot = size.width / points.length;
    final barWidth = math.min(36.0, slot * .55);
    for (var index = 0; index < points.length; index++) {
      final value = points[index].netValue;
      final centerX = index * slot + slot / 2;
      if (value == 0) {
        canvas.drawCircle(
          Offset(centerX, baseline),
          3,
          Paint()..color = axisColor,
        );
        continue;
      }
      final height = value.abs() / maximum * (baseline - 16);
      final left = index * slot + (slot - barWidth) / 2;
      final rect = value >= 0
          ? Rect.fromLTWH(left, baseline - height, barWidth, height)
          : Rect.fromLTWH(left, baseline, barWidth, height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()..color = value >= 0 ? positiveColor : negativeColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CashFlowPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.positiveColor != positiveColor ||
      oldDelegate.negativeColor != negativeColor ||
      oldDelegate.axisColor != axisColor;
}

class _DistributionSection extends StatelessWidget {
  const _DistributionSection({
    required this.title,
    required this.items,
    required this.currency,
    this.effect,
  });
  final String title;
  final List<DistributionItem> items;
  final String currency;

  /// Satırdaki tutarın finansal rolü.
  ///
  /// **Hesap bakiyesinde null**, yani metnin varsayılan mürekkep rengi: para
  /// orada duruyor, ne kazanıldı ne harcandı ve rol tonu taşımıyor. `neutral`
  /// tonu verilmişti, ama o ton **maviyi** getiriyor (ADR 0008) — bakiye
  /// listesi bir anda renkli bir role sahipmiş gibi okunuyordu.
  ///
  /// Kart borcu ise gerçekten bir rol taşır: **yükümlülüktür**. Bakiyeyle aynı
  /// renkte yazılması "elimde 12.000 var" ile "12.000 borçluyum" farkını tek
  /// bakışta göstermiyordu.
  final AppMoneyEffect? effect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSectionHeader(title: title),
      if (items.isEmpty)
        const _EmptyNote('Gösterilecek dağılım yok.')
      else
        _RowGroup(
          children: [
            for (final item in items)
              AppListRow(
                title: item.name,
                trailing: AppMoneyText(
                  amount: item.primaryAmount,
                  currency: currency,
                  effect: effect,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
          ],
        ),
      const SizedBox(height: AppGaps.section),
    ],
  );
}

/// Satırları tek kartta toplayıp ince ayırıcılarla ayırır.
///
/// Her satırı ayrı karta koymak listeyi parçalıyor, hiç kart kullanmamak ise
/// bölümleri birbirine yapıştırıyordu: raporlar sekmesi baştan sona tek bir
/// düz metin duvarı gibi okunuyordu.
class _RowGroup extends StatelessWidget {
  const _RowGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: AppSpacing.medium),
          children[i],
        ],
      ],
    ),
  );
}

/// Bölümün boş olduğunu söyleyen tek satır; en soluk mürekkep kademesinde.
class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
    child: Text(message, style: Theme.of(context).textTheme.bodySmall),
  );
}
