import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_finance_icons.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_record_mark.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../planning/subscriptions/service_catalog.dart';
import '../data/activity_models.dart';
import '../../../core/theme/app_typography.dart';

/// Feed'in etki boyutunu tasarım sisteminin para/renk sözleşmesine çevirir.
AppMoneyEffect moneyEffectOf(ActivityEffect effect) => switch (effect) {
  ActivityEffect.income => AppMoneyEffect.income,
  ActivityEffect.expense => AppMoneyEffect.expense,
  ActivityEffect.neutral => AppMoneyEffect.neutral,
};

/// One row of the unified history. Deliberately plain: name, source and
/// amount. Description, origin, destination and anything technical belong to the
/// detail sheet, not to a list the user scans.
///
/// Tasarım teslimi (27 Eylül 2026): yuvarlak rol kapsülü 40, başlık 16/600,
/// alt satır kategori ve hesap, sağda işaretli tutar. İptal edilmiş kayıt
/// soluk (`0.55`), tutarı üstü çizili ve altında `İptal edildi` rozeti.
class ActivityTile extends StatelessWidget {
  const ActivityTile({
    required this.activity,
    super.key,
    this.onTap,
    this.showDate = true,
    this.title,
    this.subtitle,
    this.subtitleIcon,
    this.stateLabel,
    this.stateTone,
    this.amount,
    this.effect,
    this.signedByAmount = false,
    this.amountNote,
    this.hideParty,
    this.hideFee = false,
    this.alignTop = false,
    this.icon,
    this.mutedIcon = false,
    this.showScope = false,
  });

  final FinancialActivity activity;
  final VoidCallback? onTap;

  /// Gün başlığıyla gruplanmış listede tarih satırda tekrar yazılmaz.
  final bool showDate;
  final String? title;
  final String? subtitle;
  final IconData? subtitleIcon;
  final String? stateLabel;
  final AppStatusTone? stateTone;
  final String? amount;
  final ActivityEffect? effect;
  final bool signedByAmount;
  final String? amountNote;

  /// Sayfanın zaten gösterdiği kişinin adı; alt yazıdaki yerden düşülür.
  final String? hideParty;
  final bool hideFee;
  final bool alignTop;
  final IconData? icon;
  final bool mutedIcon;

  /// Kaydın kapsamı alt satırın başında küçük simgeyle (dükkân İşletme,
  /// kişi Şahsi) yazılır. Yalnız kapsam süzgeci yokken ve kullanıcı kapsamı
  /// görüyorken açılır; kapsamı olmayan kayıtta (ödeme, transfer) simge
  /// çizilmez (`05-EKRAN-TASARIMI.md` §6.45).
  final bool showScope;

  /// Satırın işaret kapsülü.
  static const double _capsule = 40;

  /// Üste hizalı satırda (kategori sayfası) kapsül ile yazının arası.
  static const double _topGap = AppSpacing.step14;

  /// Üste hizalı satırda yazı kapsülün 1 dp altından başlar.
  static const double _nudge = AppSpacing.xxSmall / 2;

  @override
  Widget build(BuildContext context) {
    if (!alignTop &&
        stateLabel == null &&
        subtitleIcon == null &&
        !context.usesLargeText) {
      return Semantics(
        button: onTap != null,
        label: _semanticsLabel(),
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: LayoutBuilder(builder: _fitted),
        ),
      );
    }
    final cancelled = activity.isCancelled;
    final dim = cancelled ? 0.55 : 1.0;
    final nudge = alignTop ? _nudge : 0.0;

    return Semantics(
      button: onTap != null,
      label: _semanticsLabel(),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.medium,
              vertical: AppSpacing.compact,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: !alignTop && stateLabel == null
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Opacity(opacity: dim, child: _mark(context)),
                    SizedBox(width: alignTop ? _topGap : AppSpacing.medium),
                    Expanded(
                      child: Padding(
                        // Üste hizalı satırda yazı kapsülün 1 dp altından
                        // başlar (teslim).
                        padding: EdgeInsets.only(top: nudge),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Opacity(
                              opacity: dim,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Kayıt adı kullanıcının yazdığı serbest metindir
                                  // ve bir cümle olabilir; tamamı ayrıntıdadır.
                                  _titleText(context),
                                  if ((subtitle ?? _subtitle).isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.xxSmall),
                                    _subtitleText(context),
                                  ],
                                ],
                              ),
                            ),
                            if (stateLabel != null && !alignTop)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.xSmall,
                                ),
                                child: Text(
                                  stateLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: stateTone == AppStatusTone.income
                                            ? AppFinanceColors.of(
                                                context,
                                              ).income
                                            : stateTone == AppStatusTone.neutral
                                            ? AppFinanceColors.of(
                                                context,
                                              ).neutral
                                            : null,
                                      ),
                                ),
                              ),
                            if (cancelled) ...[
                              const SizedBox(height: AppSpacing.xSmall),
                              const AppStatusChip(
                                label: 'İptal edildi',
                                icon: Icons.block,
                                tone: AppStatusTone.cancelled,
                              ),
                            ],
                            if (context.usesLargeText) ...[
                              const SizedBox(height: AppSpacing.xSmall),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Opacity(opacity: dim, child: _amount),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (!context.usesLargeText) ...[
                      SizedBox(width: alignTop ? _topGap : AppSpacing.medium),
                      Padding(
                        padding: EdgeInsets.only(top: nudge),
                        child: Opacity(opacity: dim, child: _amount),
                      ),
                    ],
                  ],
                ),
                if (stateLabel != null && alignTop)
                  Padding(
                    padding: const EdgeInsets.only(
                      left:
                          AppIconCapsule.rowInset -
                          AppSpacing.medium -
                          AppSpacing.xxSmall,
                    ),
                    child: Text(
                      stateLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: AppTextSizes.caption,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: stateTone == AppStatusTone.income
                            ? AppFinanceColors.of(context).income
                            : stateTone == AppStatusTone.neutral
                            ? AppFinanceColors.of(context).neutral
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tutar ve, varsa, kaydın parçası olan gider (komisyon / kesinti).
  ///
  /// Parça ayrı bir satır değildir: beş satışın beş komisyonu alt alta beş
  /// kırmızı satır olunca hangisinin hangi satışa ait olduğu okunmuyordu.
  /// Tutarın altında durur ki sol alt satır kısa kalsın ve taşmasın.
  Widget get _amount => Builder(
    builder: (context) {
      final amount = AppMoneyText(
        amount: signedByAmount
            ? (this.amount ?? activity.amount)
            : (this.amount?.replaceFirst('-', '') ?? activity.amount),
        currency: activity.currency,
        effect: moneyEffectOf(effect ?? activity.effect),
        isCancelled: activity.isCancelled,
        signed: true,
        signedByAmount: signedByAmount,
        textAlign: TextAlign.end,
        size: AppMoneySize.row,
        style: const TextStyle(height: 1.25),
      );
      final fee = amountNote ?? (hideFee ? null : _feeLabel);
      if (fee == null) return amount;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          amount,
          const SizedBox(height: AppSpacing.xxSmall),
          Text(
            fee,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: AppTextSizes.caption,
              height: 1.35,
              decoration: activity.isCancelled
                  ? TextDecoration.lineThrough
                  : null,
            ),
          ),
        ],
      );
    },
  );

  /// `komisyon ₺97,50` (POS satışı) · `kesinti ₺7,50` (yatış).
  String? get _feeLabel {
    final discount = activity.discountAmount;
    if (discount != null && discount != '0.0000') {
      return 'indirim ${MoneyText.format(discount, activity.currency)}';
    }
    if (activity.interestPortion != null &&
        activity.interestPortion != '0.0000') {
      return 'faizi ${MoneyText.format(activity.interestPortion!, activity.currency)}';
    }
    if (!activity.hasFee) return null;
    final name = activity.kind == ActivityKind.posDeposit
        ? 'kesinti'
        : activity.kind == ActivityKind.transfer ||
              activity.kind == ActivityKind.debtOpening
        ? 'masraf'
        : 'komisyon';
    return '$name ${MoneyText.format(activity.feeAmount!, activity.currency)}';
  }

  AppStatusTone? get _tone => mutedIcon
      ? null
      : activity.isCancelled
      ? AppStatusTone.cancelled
      : switch (effect ?? activity.effect) {
          ActivityEffect.income => AppStatusTone.income,
          ActivityEffect.expense => AppStatusTone.expense,
          ActivityEffect.neutral => AppStatusTone.neutral,
        };

  /// Satırın işareti: verilen simge, abonelikte hizmet logosu ya da türün
  /// işareti (`activityMark`).
  Widget _mark(BuildContext context) {
    if (icon != null) return AppIconCapsule(icon: icon!, tone: _tone);
    return activityLeadingMark(activity, tone: _tone);
  }

  /// Kişinin adı: sunucunun gönderdiği, yoksa yönün gösterdiği yer.
  String? get _person {
    final name = activity.counterpartyName;
    if (name != null) return name;
    return switch (activity.kind) {
      ActivityKind.counterpartyCharge => activity.sourceName,
      ActivityKind.counterpartySettlement ||
      ActivityKind.counterpartyLoan => activity.destinationName,
      _ => null,
    };
  }

  /// Kişiyle ilgili satır (`05-EKRAN-TASARIMI.md` §6.45): başlık kaydın adı,
  /// yoksa kişi; alt satır `Tür • kişi • hesap`. Ödeme, tahsilat ve silmede
  /// açıklama not olarak ayrıntıda kalır, başlık kişidir.
  bool get _isPersonRow => switch (activity.kind) {
    ActivityKind.counterpartyCharge ||
    ActivityKind.counterpartySettlement ||
    ActivityKind.counterpartyLoan ||
    ActivityKind.counterpartyWriteOff ||
    ActivityKind.debtOpening ||
    ActivityKind.debtPayment ||
    ActivityKind.debtCollection ||
    ActivityKind.obligation ||
    ActivityKind.obligationSettlement => true,
    _ => false,
  };

  String get _titleValue {
    if (title != null) return title!;
    final person = _person;
    final named = activity.title.isEmpty ? null : activity.title;
    final value = switch (activity.kind) {
      // Ödeme ve silmenin açıklaması ad değil nottur.
      ActivityKind.counterpartySettlement ||
      ActivityKind.counterpartyWriteOff => person ?? named,
      _ => named ?? person,
    };
    // Kişinin kendi sayfasında başlık kişi olamaz: türün adı yazar.
    if (value == null || value == hideParty) return activity.kindLabel;
    return value;
  }

  /// Alt satırın parçaları; ayraçtan bölünür.
  List<String> get _parts {
    final override = subtitle;
    if (override != null) {
      return override.isEmpty ? const [] : override.split(_separator);
    }
    if (!_isPersonRow) {
      final legacy = _subtitle;
      return legacy.isEmpty ? const [] : legacy.split(_separator);
    }
    final title = _titleValue;
    final person = _person;
    final kind = activity.kindLabel;
    final account = switch (activity.kind) {
      ActivityKind.counterpartySettlement when activity.isCardCollection =>
        activity.channelName ?? activity.sourceName,
      ActivityKind.counterpartySettlement ||
      ActivityKind.counterpartyLoan ||
      ActivityKind.obligationSettlement ||
      ActivityKind.debtOpening ||
      ActivityKind.debtPayment ||
      ActivityKind.debtCollection => activity.sourceName,
      _ => null,
    };
    // Taksit ödemesinde kişi yazılmaz: başlık kaydın adıdır, kişi ayrıntıda.
    final showPerson = switch (activity.kind) {
      ActivityKind.debtPayment || ActivityKind.debtCollection => false,
      _ => true,
    };
    return [
      if (kind != title) kind,
      if (showPerson &&
          person != null &&
          person != title &&
          person != hideParty)
        person,
      if (account != null && account != title) account,
      if (showDate) _readableDate,
    ];
  }

  /// Satırın düzeni (`05-EKRAN-TASARIMI.md` §6.45; sırayla, ilk tutan):
  /// A alt satır tutarın yanına sığar, tutar sağda ortada; A2 alt satırlar
  /// bölünüp tutarın yanına sığar, tutar ortada; B tutar başlığın yanında,
  /// tek alt satır tam genişlikte; B3 tür tutarın yanında, kalanı tam
  /// genişlikte alt satırda, tutar ilk iki satırın ortasında; B+ ayraçtan
  /// bölme. Üç bilgili satırda tür her ekranda ayrı satırdır. Tutarın altında
  /// not (komisyon, faiz, masraf) varsa tutar başlığın hizasındadır.
  Widget _fitted(BuildContext context, BoxConstraints constraints) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final small = theme.textTheme.bodySmall?.copyWith(height: 1.35);
    final cancelled = activity.isCancelled;
    final dim = cancelled ? 0.55 : 1.0;
    final note = amountNote ?? (hideFee ? null : _feeLabel);
    final parts = _parts;

    double width(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final value = painter.width;
      painter.dispose();
      return value;
    }

    final scope = showScope ? activity.scope : null;
    final scopeWidth = scope == null
        ? 0.0
        : AppTextSizes.body + AppSpacing.xSmall;
    final full = constraints.maxWidth.isFinite
        ? constraints.maxWidth -
              2 * AppSpacing.medium -
              _capsule -
              AppSpacing.medium
        : double.infinity;
    final moneyText = MoneyText.format(
      signedByAmount
          ? (amount ?? activity.amount)
          : (amount?.replaceFirst('-', '') ?? activity.amount),
      activity.currency,
    );
    final amountWidth = width('+$moneyText', theme.textTheme.titleSmall);
    final noteWidth = note == null
        ? 0.0
        : width(note, small?.copyWith(fontSize: AppTextSizes.caption));
    final column = amountWidth > noteWidth ? amountWidth : noteWidth;
    final beside = full - column - AppSpacing.medium;

    bool fits(List<String> lines, double room) {
      for (var i = 0; i < lines.length; i++) {
        if (width(lines[i], small) + (i == 0 ? scopeWidth : 0) > room) {
          return false;
        }
      }
      return true;
    }

    List<String> greedy(double room) {
      final out = <String>[];
      var current = '';
      for (final part in parts) {
        final next = current.isEmpty ? part : '$current$_separator$part';
        final extra = out.isEmpty ? scopeWidth : 0.0;
        if (current.isEmpty || width(next, small) + extra <= room) {
          current = next;
        } else {
          out.add(current);
          current = part;
        }
      }
      if (current.isNotEmpty) out.add(current);
      return out;
    }

    final joined = parts.join(_separator);
    final three = parts.length >= 3;
    final typeFirst = parts.length < 2
        ? [joined]
        : [parts.first, parts.skip(1).join(_separator)];

    // (satırlar, tutar başlığın yanında mı, kaç satır tutarın yanında)
    late final List<String> lines;
    var amountOnTitle = false;
    var besideCount = 0; // B3: tutarın yanında duran alt satır sayısı
    if (parts.isEmpty || (!three && fits([joined], beside))) {
      lines = parts.isEmpty ? const [] : [joined];
    } else if (three && fits(typeFirst, beside)) {
      lines = typeFirst;
    } else if (note != null) {
      lines = fits(typeFirst, beside) ? typeFirst : greedy(beside);
    } else if (!three && fits([joined], full)) {
      lines = [joined];
      amountOnTitle = true;
    } else if (parts.length > 1 &&
        fits([parts.first], beside) &&
        fits([parts.skip(1).join(_separator)], full + scopeWidth)) {
      lines = typeFirst;
      besideCount = 1;
    } else if (fits(greedy(beside), beside) &&
        greedy(beside).length <= greedy(full).length) {
      lines = greedy(beside);
    } else {
      lines = greedy(full);
      amountOnTitle = true;
    }

    final muted = AppSurfaces.of(context).inkMuted;
    Widget line(int index) {
      final text = Text(
        lines[index],
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: small,
      );
      if (index > 0 || scope == null) return Opacity(opacity: dim, child: text);
      return Opacity(
        opacity: dim,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xSmall),
              child: Icon(
                scope == TransactionScope.business
                    ? Icons.storefront_outlined
                    : Icons.person_outline,
                size: AppTextSizes.body,
                color: muted,
                semanticLabel: scope.label,
              ),
            ),
            Flexible(child: text),
          ],
        ),
      );
    }

    Widget gap() => const SizedBox(height: AppSpacing.xxSmall);
    final chip = cancelled
        ? const [
            SizedBox(height: AppSpacing.xSmall),
            AppStatusChip(
              label: 'İptal edildi',
              icon: Icons.block,
              tone: AppStatusTone.cancelled,
            ),
          ]
        : const <Widget>[];
    final titleWidget = Opacity(opacity: dim, child: _titleText(context));
    final money = Opacity(opacity: dim, child: _amount);

    Widget body;
    if (besideCount > 0) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [titleWidget, gap(), line(0)],
                ),
              ),
              const SizedBox(width: AppSpacing.medium),
              money,
            ],
          ),
          for (var i = 1; i < lines.length; i++) ...[gap(), line(i)],
          ...chip,
        ],
      );
    } else if (amountOnTitle) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: titleWidget),
              const SizedBox(width: AppSpacing.medium),
              money,
            ],
          ),
          for (var i = 0; i < lines.length; i++) ...[gap(), line(i)],
          ...chip,
        ],
      );
    } else {
      body = Row(
        crossAxisAlignment: note != null && lines.length > 1
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleWidget,
                for (var i = 0; i < lines.length; i++) ...[gap(), line(i)],
                ...chip,
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.medium),
          money,
        ],
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.compact,
        ),
        child: Row(
          children: [
            Opacity(opacity: dim, child: _mark(context)),
            const SizedBox(width: AppSpacing.medium),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _titleText(BuildContext context) {
    final text = _titleValue;
    final style = Theme.of(context).textTheme.titleSmall?.copyWith(height: 1.3);
    if (text.contains(' → ')) {
      final parts = text.split(' → ');
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${parts.first} '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(Icons.arrow_forward, size: 16, color: style?.color),
            ),
            TextSpan(text: ' ${parts.skip(1).join(' → ')}'),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    return Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  Widget _subtitleText(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.35);
    final full = subtitle ?? _subtitle;
    // Alt satır sığmazsa ayraçtan bölünür: parça bütün olarak ikinci satıra
    // iner, satır sonunda ayraç kalmaz ve tek kelime alta düşmez (kullanıcı
    // kararı, 11 Kasım 2026).
    final text = LayoutBuilder(
      builder: (context, constraints) => Text(
        _brokenAtSeparator(
          full,
          style,
          constraints.maxWidth,
          MediaQuery.textScalerOf(context),
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
    if (subtitleIcon == null) return text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(subtitleIcon, size: 16, color: style?.color),
        const SizedBox(width: AppSpacing.xSmall),
        Expanded(child: text),
      ],
    );
  }

  static const String _separator = ' • ';

  /// [text] tek satıra sığıyorsa aynen döner; sığmıyorsa ilk satıra sığan
  /// parçalar kalır, gerisi ikinci satıra iner. Tek parçası bile satırdan
  /// uzun olan metin olduğu gibi bırakılır.
  static String _brokenAtSeparator(
    String text,
    TextStyle? style,
    double maxWidth,
    TextScaler scaler,
  ) {
    final parts = text.split(_separator);
    if (parts.length < 2 || !maxWidth.isFinite) return text;
    bool fits(String value) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final result = painter.width <= maxWidth;
      painter.dispose();
      return result;
    }

    if (fits(text) || !fits(parts.first)) return text;
    var first = 1;
    while (first < parts.length - 1 &&
        fits(parts.take(first + 1).join(_separator))) {
      first++;
    }
    return '${parts.take(first).join(_separator)}\n'
        '${parts.skip(first).join(_separator)}';
  }

  String get _subtitle {
    // Source and destination read as one route, so they are joined by the arrow
    // rather than separated like unrelated facts.
    // Kişinin kendi sayfasında kişinin adı yerin parçası olarak tekrar
    // yazılmaz (`Ayşe Terzi → Nakit kasa` yerine `Nakit kasa`).
    final source = activity.sourceName == hideParty
        ? null
        : activity.sourceName;
    final destination = activity.destinationName == hideParty
        ? null
        : activity.destinationName;
    final route = switch ((source, destination)) {
      // Kartla tahsilde para POS'tan geçer: yer POS'tur, hesap ayrıntıdadır.
      (final String account, final String person)
          when activity.isCardCollection =>
        '$person → ${activity.channelName ?? '$account (kartla)'}',
      // Tahsilatta para karşı taraftan hesaba gelir: ok ters yazılır.
      (final String account, final String person) when activity.isCollection =>
        '$person → $account',
      (final String from, final String to) => '$from → $to',
      (final String from, null) => from,
      (null, final String to) => to,
      _ => null,
    };
    // POS satışında satırı tanıtan şey POS'tur; paranın geçeceği hesap
    // ayrıntıdadır. POS seçilmeden girilen satışta hesap yazılır.
    final place = activity.kind == ActivityKind.posSale
        ? (activity.channelName ?? route)
        : route;
    return [
      ?_categoryLabel,
      // Kaydın bir gün sonuna ait olduğu satırda okunur.
      if (activity.isWrittenByDayClose) 'Gün sonu',
      // Tek POS'un tahsilatlarını kapatan yatışta POS'un adı.
      if (activity.kind == ActivityKind.posDeposit) ?activity.channelName,
      // Başlık zaten bu adsa tekrar yazılmaz.
      if (place != null && place != activity.title) place,
      ?_settlementCountLabel,
      if (showDate) _readableDate,
    ].join(_separator);
  }

  /// Birden çok tahsilatı kapatan yatışta kaç tahsilat olduğu.
  String? get _settlementCountLabel {
    final count = activity.settlementCount;
    return count == null || count < 2 ? null : '$count tahsilat';
  }

  /// Kategori satırın ilk bilgisidir çünkü hareketin **ne olduğunu** o söyler.
  ///
  /// Başlık kullanıcının yazdığı addır ("İstanbulkart'a yükleme yaptım") ve
  /// hangi kovaya düştüğünü söylemez. Kullanıcı bir açıklama yazdığı anda
  /// kategori satırdan tamamen kayboluyordu; oysa listeyi tarayan kişinin
  /// aradığı ilk şey odur.
  ///
  /// Kullanıcı açıklama yazmadıysa sunucu başlığı zaten kategori adından
  /// üretir; o durumda kategori tekrar yazılmaz.
  String? get _categoryLabel {
    final category = activity.categoryName;
    if (category == null || category.isEmpty) return null;
    return category == activity.title ? null : category;
  }

  String get _readableDate => DateText.dayMonth(activity.activityDate);

  /// Borç taksidinin faiz payı.
  ///
  /// Faiz ayrı bir satır değil — ayrı yazılsaydı işlemler toplamı hesaptan
  /// çıkan parayla tutmazdı (2.600 + 100 = 2.700). Muhasebede de tek kaydın
  /// bir ayağıdır. Ama tutarın hangi kısmının gerçekten gider olduğu, ödemenin
  /// göründüğü yerde okunabilmeli; yoksa 2.600'ün nesi gider anlaşılmıyor.
  String? get _interestLabel {
    final interest = activity.interestPortion;
    if (interest == null || interest == '0.0000') return null;
    return 'faizi ${MoneyText.format(interest, activity.currency)}';
  }

  /// One sentence carrying kind, amount, date, source and cancellation, so a
  /// screen reader conveys everything the colour and icon imply visually.
  String _semanticsLabel() {
    final buffer = StringBuffer()
      ..write(activity.kindLabel)
      ..write('. ')
      ..write(activity.title.isEmpty ? '' : '${activity.title}. ')
      ..write(switch (activity.effect) {
        ActivityEffect.income => 'Gelir',
        ActivityEffect.expense => 'Gider',
        ActivityEffect.neutral => 'Bakiye etkisi nötr',
      })
      ..write(' ')
      ..write(MoneyText.format(activity.amount, activity.currency))
      ..write('. ')
      ..write(_readableDate);
    if (title != null) buffer.write('. $title');
    if (subtitle != null) buffer.write('. $subtitle');
    if (stateLabel != null) buffer.write('. $stateLabel');
    if (amount != null) {
      buffer.write(
        '. Satır tutarı ${MoneyText.format(amount!, activity.currency)}',
      );
    }
    if (amountNote != null) buffer.write('. $amountNote');
    if (_interestLabel case final interest?) {
      buffer.write('. Bunun $interest');
    }
    if (_categoryLabel case final category?) {
      buffer.write('. Kategori $category');
    }
    if (activity.sourceName != null) {
      buffer.write('. Kaynak ${activity.sourceName}');
    }
    if (activity.destinationName != null) {
      buffer.write('. Hedef ${activity.destinationName}');
    }
    if (activity.isCancelled) buffer.write('. İptal edildi');
    return buffer.toString();
  }
}

/// Hareketin türünü gösteren ikon; liste satırı ve ayrıntı paneli aynı ikonu
/// kullanır.
IconData activityIcon(FinancialActivity activity) => switch (activity.kind) {
  ActivityKind.accountTransaction =>
    activity.categoryName != null
        ? AppFinanceIcons.forCategory(activity.categoryName!)
        : activity.effect == ActivityEffect.income
        ? Icons.south_west
        : Icons.north_east,
  ActivityKind.transfer => Icons.swap_horiz,
  ActivityKind.cardCharge => Icons.credit_card,
  ActivityKind.cardPayment => Icons.credit_card,
  // `Ne oldu?` panelinin simgeleri (28 Kasım 2026): satış etiket, alım
  // çanta, tahsilat ↙, ödeme ↗. El sıkışma yalnız bölümün simgesidir.
  ActivityKind.debtPayment || ActivityKind.obligationSettlement
      when activity.direction != ActivityDirection.receivable =>
    Icons.north_east,
  ActivityKind.debtPayment ||
  ActivityKind.debtCollection ||
  ActivityKind.obligationSettlement => Icons.south_west,
  ActivityKind.debtOpening ||
  ActivityKind.counterpartyCharge => switch (activity.effect) {
    ActivityEffect.income => Icons.sell_outlined,
    ActivityEffect.expense => Icons.shopping_bag_outlined,
    ActivityEffect.neutral => Icons.replay,
  },
  ActivityKind.counterpartySettlement =>
    activity.direction == ActivityDirection.receivable
        ? Icons.south_west
        : Icons.north_east,
  ActivityKind.counterpartyLoan => Icons.replay,
  ActivityKind.counterpartyWriteOff => Icons.money_off_outlined,
  ActivityKind.obligation => Icons.receipt_long_outlined,
  ActivityKind.posSale => Icons.point_of_sale_outlined,
  // Para yolda değil artık: hesaba indi.
  ActivityKind.posDeposit => Icons.move_to_inbox_outlined,
};

/// Satırın, ayrıntının ve onay panelinin işareti: abonelikte hizmet logosu,
/// diğerlerinde [activityMark]. Üçü aynı işareti çizer.
Widget activityLeadingMark(FinancialActivity activity, {AppStatusTone? tone}) {
  final service = activity.serviceKey;
  if (service != null) {
    return ServiceMark(
      serviceKey: service,
      name: activity.title,
      dimmed: activity.isCancelled,
    );
  }
  return activityMark(activity, tone: tone);
}

/// Türün işareti (`05-EKRAN-TASARIMI.md` §6.45): taksitli
/// kayıtta halka (açılışta boş, taksit ödemesinde kapanan taksitler kadar
/// dolu), borç parada ₺'li para + dönen ok; diğerlerinde [activityIcon].
Widget activityMark(FinancialActivity activity, {AppStatusTone? tone}) {
  final count = activity.installmentCount;
  final ring = count != null && count > 0
      ? switch (activity.kind) {
          ActivityKind.debtOpening => 0.0,
          ActivityKind.debtPayment || ActivityKind.debtCollection =>
            (activity.installmentsClosed ?? 0) / count,
          _ => null,
        }
      : null;
  // Avans: ₺'li para + saat (önceden verilen ya da alınan para).
  if (activity.kind == ActivityKind.counterpartySettlement &&
      activity.isAdvance) {
    return AppRecordMark(lira: true, badge: Icons.schedule, tone: tone);
  }
  // Kredi: halka + banka.
  if (activity.kind == ActivityKind.debtOpening && activity.isCredit) {
    return AppRecordMark(
      icon: Icons.account_balance_outlined,
      tone: tone,
      progress: ring,
    );
  }
  final loan =
      activity.kind == ActivityKind.counterpartyLoan ||
      (activity.kind == ActivityKind.debtOpening &&
          activity.effect == ActivityEffect.neutral);
  if (loan) {
    return AppRecordMark(
      lira: true,
      // Halkada rozet sığmaz; halka zaten planı söyler.
      badge: ring == null ? Icons.replay : null,
      tone: tone,
      progress: ring,
    );
  }
  return AppRecordMark(
    icon: activityIcon(activity),
    tone: tone,
    progress: ring,
  );
}
