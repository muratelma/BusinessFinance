import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../planning/subscriptions/service_catalog.dart';
import '../data/bank_catalog.dart';
import '../data/debt_book_models.dart';
import 'debt_person_parts.dart';

/// Borç ve alacak ekranlarının ortak parçaları: satır, baş harf dairesi,
/// bölüm kartı. Görsel dil Planlananlar ve Tekrarlayanlar satırıdır
/// (`stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §2).

/// Satırın başı ile yazının başı arası; ayırıcı yazının başladığı yerden
/// çizilir (16 kenar + 40 baş + 12 boşluk).
const double debtRowTextInset =
    AppSpacing.medium + AppSizes.menuButton + AppSpacing.compact;

/// Kuruşsuz tutar (`₺2.200`): satırdaki ve kutucuktaki gecikmiş tutar.
/// Kuruş varsa yazılır; yuvarlama yapılmaz.
String debtWholeAmount(String amount) {
  final text = MoneyText.format(amount, 'TRY');
  return text.endsWith(',00') ? text.substring(0, text.length - 3) : text;
}

/// Tarafın ikonu; işlem ayrıntısındaki `Alacağın` / `Borcun` satırlarıyla
/// aynı ikonlar.
IconData debtSideIcon(DebtSide side) =>
    side == DebtSide.receivable ? Icons.call_received : Icons.call_made;

/// Kişinin baş harfleri: ilk iki kelimenin ilk harfi. Türkçe `i` büyük `İ`
/// olur (Dart'ın `toUpperCase`'i yerel değildir).
String personInitials(String name) {
  // Harf olmayan işaretler (`Emre (kardeşim)`) baş harf sayılmaz.
  final words = name
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2);
  String upper(String letter) => switch (letter) {
    'i' => 'İ',
    'ı' => 'I',
    _ => letter.toUpperCase(),
  };
  final letters = words.map((word) => upper(word.characters.first)).join();
  return letters.isEmpty ? '?' : letters;
}

/// Bir sayfadaki kişilerin renkleri, sayfadaki sırayla
/// ([ServiceInitial.distinctTones]): komşu kişiler aynı renkte olmaz. Altındaki
/// [PersonInitials] rengini buradan okur; adı haritada yoksa adın kendi rengi.
class DebtPersonTones extends InheritedWidget {
  DebtPersonTones({
    required Iterable<String> names,
    required super.child,
    super.key,
  }) : tones = ServiceInitial.distinctTones(names);

  final Map<String, Color> tones;

  static Color toneOf(BuildContext context, String name) =>
      context
          .dependOnInheritedWidgetOfExactType<DebtPersonTones>()
          ?.tones[name] ??
      ServiceInitial.toneOf(name);

  @override
  bool updateShouldNotify(DebtPersonTones oldWidget) =>
      !_sameTones(tones, oldWidget.tones);

  static bool _sameTones(Map<String, Color> a, Map<String, Color> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }
}

/// Kişinin 40 dp renkli baş harf dairesi (abonelikteki kendi eklenen hizmetin
/// tonları; ad rengi belirler, listede [DebtPersonTones] komşuları ayırır).
/// Ekran okuyucuya okunmaz (ad satırda yazılıdır).
class PersonInitials extends StatelessWidget {
  const PersonInitials({required this.name, super.key, this.muted = false})
    : small = false;

  /// Form alanının içindeki baş harf (32): hesap alanının simgesiyle aynı
  /// boy; alan öbür alanlarla aynı boyda kalır (`AppSizes.fieldHeight`;
  /// 40'lık daire alanı 72'ye çıkarıyordu).
  const PersonInitials.field({required this.name, super.key})
    : muted = false,
      small = true;

  final String name;
  final bool small;

  /// Pasif ya da hesabı kapanmış kişi: soluk.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final size = small ? AppSizes.fieldMark : AppSizes.menuButton;
    // Adı bilinen bir banka olan kişi bankanın logosuyla çizilir (30 Kasım
    // 2026; abonelik logoları gibi yuvarlatılmış kare).
    final bank = bankEntryOf(name);
    if (bank != null) {
      return ExcludeSemantics(
        child: Opacity(
          opacity: muted ? 0.5 : 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * AppRadius.logoRatio),
            child: Image.asset(
              bank.asset,
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          ),
        ),
      );
    }
    return ExcludeSemantics(
      child: Opacity(
        opacity: muted ? 0.5 : 1,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: DebtPersonTones.toneOf(context, name),
            shape: BoxShape.circle,
          ),
          child: Text(
            personInitials(name),
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: small ? AppTextSizes.micro : AppTextSizes.compact,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
              height: 1,
              color: Color(0xFFFFFFFF),
            ),
          ),
        ),
      ),
    );
  }
}

/// Taksitli kaydın simgesi: çevresinde ödenen payı gösteren halka (taksit
/// sayısından bağımsız; `05-EKRAN-TASARIMI.md` §6.13).
class DebtInstallmentMark extends StatelessWidget {
  const DebtInstallmentMark({
    required this.icon,
    required this.paid,
    required this.count,
    super.key,
  });

  final IconData icon;
  final int paid;
  final int count;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    const size = AppSizes.menuButton;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: count == 0 ? 0 : paid / count,
                strokeWidth: 2.5,
                strokeCap: StrokeCap.round,
                backgroundColor: surfaces.border,
                color: colors.neutral,
              ),
            ),
            AppIconCapsule(icon: icon, size: size - 8),
          ],
        ),
      ),
    );
  }
}

/// Bir bölümün satırları tek kartta; ayırıcı yazının başladığı yerden.
class DebtSectionCard extends StatelessWidget {
  const DebtSectionCard({
    required this.children,
    super.key,
    this.indent = debtRowTextInset,
    this.footer,
  });

  final List<Widget> children;

  /// Ayırıcının başladığı yer: satırın yazısının başı.
  final double indent;

  /// Kartın son satırı (`2 taksit daha ›`): üstündeki çizgi boydan boyadır,
  /// satırlardan ayrı bir bağlantı olduğu görünür.
  final Widget? footer;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0)
            Divider(height: 1, indent: indent, endIndent: AppSpacing.medium),

          child,
        ],
        if (footer != null) ...[const Divider(height: 1), footer!],
      ],
    ),
  );
}

/// Satırın ortak iskeleti: 36 dp baş, başlık ve tutar üstte, alt yazı ve
/// sağda isteğe bağlı ikinci değer altta.
class DebtRowFrame extends StatelessWidget {
  const DebtRowFrame({
    required this.leading,
    required this.title,
    required this.semanticLabel,
    super.key,
    this.trailing,
    this.subtitle,
    this.subtitleTrailing,
    this.footer,
    this.onTap,
    this.titleMuted = false,
  });

  final Widget leading;
  final String title;
  final Widget? trailing;
  final Widget? subtitle;

  /// Alt yazı satırının sağı (tutarın altında: `size borçlu`).
  final Widget? subtitleTrailing;

  /// Satırın en altı, sola yaslı (taksitli kayıtta kalan taksit).
  final Widget? footer;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool titleMuted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.compact,
            AppSpacing.medium,
            AppSpacing.compact,
          ),
          child: Row(
            crossAxisAlignment: subtitle == null && footer == null
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              leading,
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TitleLine(
                      title: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: titleMuted ? surfaces.inkMuted : null,
                        ),
                      ),
                      trailing: trailing,
                    ),
                    if (subtitle != null || subtitleTrailing != null) ...[
                      const SizedBox(height: AppGaps.rowText),
                      _SubtitleLine(
                        subtitle: subtitle,
                        trailing: subtitleTrailing,
                      ),
                    ],
                    if (footer != null) ...[
                      const SizedBox(height: AppGaps.rowText),
                      Align(alignment: Alignment.centerLeft, child: footer),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alt yazı ve sağındaki durum. Büyük yazıda durum alt satıra iner; normal
/// yazıda satırın en çok %60'ını alır ve sığmazsa küçülür (dar ekranda
/// `₺10.400 gecikmiş` alt yazıyı itmez).
class _SubtitleLine extends StatelessWidget {
  const _SubtitleLine({required this.subtitle, required this.trailing});

  final Widget? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle ?? const SizedBox.shrink();
    final trailing = this.trailing;
    if (trailing == null) return subtitle;
    if (context.usesLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          subtitle,
          const SizedBox(height: AppGaps.rowText),
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(fit: BoxFit.scaleDown, child: trailing),
          ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Expanded(child: subtitle),
          const SizedBox(width: AppSpacing.small),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: trailing,
            ),
          ),
        ],
      ),
    );
  }
}

/// Başlık ve tutar. Büyük yazıda tutar başlığın altına iner (`AppRow` ile
/// aynı kural); normal yazıda satırın en çok %60'ını alır ve sığmazsa
/// küçülür, başlık hiçbir zaman sıfıra itilmez.
class _TitleLine extends StatelessWidget {
  const _TitleLine({required this.title, required this.trailing});

  final Widget title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    if (trailing == null) return title;
    if (context.usesLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          const SizedBox(height: AppGaps.rowText),
          Align(alignment: Alignment.centerLeft, child: trailing),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: title),
          const SizedBox(width: AppSpacing.small),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: trailing,
            ),
          ),
        ],
      ),
    );
  }
}

/// Satır tutarı: 16/700, renksiz. Taraf sekmeden ve alt yazıdan okunur.
class DebtRowAmount extends StatelessWidget {
  const DebtRowAmount(this.amount, {super.key});

  final String amount;

  @override
  Widget build(BuildContext context) => AppMoneyText(
    amount: amount,
    currency: 'TRY',
    size: AppMoneySize.row,
    style: const TextStyle(fontWeight: FontWeight.w700),
  );
}

/// Alt yazının parçaları `·` ile; gecikme parçası gider renginde.
class DebtRowSubtitle extends StatelessWidget {
  const DebtRowSubtitle({required this.parts, super.key, this.alert});

  final List<String> parts;

  /// Başta duran ve gider renginde yazılan parça (`₺2.000,00 gecikmiş`).
  final String? alert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    final rest = parts.join(' · ');
    return Text.rich(
      TextSpan(
        children: [
          if (alert != null)
            TextSpan(
              text: alert,
              style: small?.copyWith(
                color: colors.expense,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (alert != null && rest.isNotEmpty) const TextSpan(text: ' · '),
          TextSpan(text: rest),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: small,
    );
  }
}

/// Kapsamın küçük simgesi (kapsam menüsündekilerle aynı): dükkân İşletme,
/// kişi Şahsi.
class DebtScopeIcon extends StatelessWidget {
  const DebtScopeIcon(this.scope, {super.key});

  final TransactionScope scope;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.xSmall),
    child: Icon(
      scope == TransactionScope.business
          ? Icons.storefront_outlined
          : Icons.person_outline,
      size: AppTextSizes.body,
      color: AppSurfaces.of(context).inkMuted,
      semanticLabel: scope.label,
    ),
  );
}

/// Liste ve kişi sayfasındaki satır (`05-EKRAN-TASARIMI.md` §6.10–§6.13):
/// ad ve kalan; kısa tür (ya da kişi) ve durum; taksitli kayıtta üçüncü
/// satırda kalan taksit ve son taksidin ayı.
class DebtBookItemRow extends StatelessWidget {
  const DebtBookItemRow({
    required this.item,
    super.key,
    this.showScope = false,
    this.sideMark = false,
    this.onTap,
  });

  final DebtBookItem item;

  /// `Hepsi` görünümünde ikinci satırın başında kapsam simgesi.
  final bool showScope;

  /// Kişi sayfasında: simgenin köşesinde taraf rozeti (§6.29).
  final bool sideMark;
  final VoidCallback? onTap;

  String? get _state {
    if (item.hasOverdue) return '${debtWholeAmount(item.overdue)} gecikmiş';
    final due = item.nextDueDate;
    return due == null ? null : DateText.dayMonth(due);
  }

  String? get _plan {
    if (!item.isInstallment) return null;
    final left = item.openInstallmentCount;
    final last = item.lastDueDate;
    if (last == null) return '$left taksit kaldı';
    final date = DateTime.parse(last);
    return '$left taksit kaldı · son taksit '
        '${DateText.monthYear(date.year, date.month)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    final state = _state;
    final plan = _plan;
    final scope = showScope ? item.scope : null;
    final kind = item.kindLabel;
    final Widget leading;
    if (item.isLedger) {
      leading = PersonInitials(name: item.title);
    } else if (sideMark) {
      leading = DebtSideMark(
        icon: item.recordIcon,
        side: item.side,
        paid: item.isInstallment ? item.paidInstallmentCount : 0,
        count: item.isInstallment ? (item.installmentCount ?? 0) : 0,
      );
    } else if (item.isInstallment) {
      leading = DebtInstallmentMark(
        icon: item.recordIcon,
        paid: item.paidInstallmentCount,
        count: item.installmentCount ?? 0,
      );
    } else {
      leading = const AppIconCapsule(icon: Icons.receipt_long_outlined);
    }
    return DebtRowFrame(
      leading: leading,
      title: item.title,
      trailing: DebtRowAmount(item.remaining),
      subtitle: Row(
        children: [
          if (scope != null) DebtScopeIcon(scope),
          Expanded(
            child: Text(
              kind,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
          ),
        ],
      ),
      subtitleTrailing: state == null
          ? null
          : Text(
              state,
              style: item.hasOverdue
                  ? small?.copyWith(
                      color: colors.expense,
                      fontWeight: FontWeight.w600,
                    )
                  : small,
            ),
      footer: plan == null
          ? null
          : Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: plan.split(' · ').first,
                    style: TextStyle(
                      color: surfaces.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (plan.contains(' · '))
                    TextSpan(text: ' · ${plan.split(' · ').last}'),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
      onTap: onTap,
      semanticLabel: [
        item.title,
        MoneyText.format(item.remaining, 'TRY'),
        kind,
        ?scope?.label,
        ?state,
        ?plan,
      ].join('. '),
    );
  }
}

/// Kişiler sayfasının satırı (§6.16–§6.19): ad ve tutar (iki yönlü kişide
/// net); tür adı ve sağda yön (`↙ Size borçlu` yeşil, `↗ Borçlusunuz`).
/// Bakiyesi olmayan kişi tek satır.
class DebtPersonRow extends StatelessWidget {
  const DebtPersonRow({
    required this.person,
    super.key,
    this.showScope = false,
    this.inactiveSection = false,
    this.onTap,
  });

  final DebtBookPerson person;
  final bool showScope;

  /// `Aktif olmayan kişiler` sayfasında: hesabı kapanan kişi ikinci satırda
  /// son hareketin gününü yazar; pasif kişinin satırı bütünüyle soluktur ve
  /// `Pasif` kelimesini tekrarlamaz (bölüm başlığı söyler; 27 Kasım 2026).
  final bool inactiveSection;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    final scope = showScope ? person.scope : null;
    if (person.isSettled) {
      final last = person.lastActivityDate;
      final lastLine = inactiveSection && person.isActive && last != null
          ? 'Son hareket ${DateText.dayMonth(last)}'
          : null;
      return DebtRowFrame(
        leading: PersonInitials(name: person.name, muted: true),
        title: person.name,
        titleMuted: true,
        subtitle: lastLine == null
            ? null
            : Text(
                lastLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: small,
              ),
        onTap: onTap,
        semanticLabel: [
          person.name,
          person.isActive ? 'Hesabı kapandı' : 'Pasif',
          ?lastLine,
        ].join('. '),
      );
    }
    final faded = inactiveSection && !person.isActive;
    final DebtSide side;
    final String amount;
    if (person.isTwoWay) {
      side = person.netSide ?? DebtSide.receivable;
      amount = person.netAmount;
    } else if (isPositiveAmount(person.owedToYou)) {
      side = DebtSide.receivable;
      amount = person.owedToYou;
    } else {
      side = DebtSide.payable;
      amount = person.owedByYou;
    }
    final receivable = side == DebtSide.receivable;
    final sideLabel = receivable ? 'Size borçlu' : 'Borçlusunuz';
    final sideColor = faded
        ? surfaces.inkMuted
        : receivable
        ? colors.income
        : surfaces.ink;
    final kind = person.isTwoWay
        ? person.kindLabel
        : person.kindLabel.isEmpty
        ? ''
        : person.kindLabel;
    return DebtRowFrame(
      leading: PersonInitials(name: person.name, muted: faded),
      title: person.name,
      titleMuted: faded,
      trailing: faded
          ? AppMoneyText(
              amount: amount,
              currency: 'TRY',
              size: AppMoneySize.row,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: surfaces.inkMuted,
              ),
            )
          : DebtRowAmount(amount),
      subtitle: Row(
        children: [
          if (scope != null) DebtScopeIcon(scope),
          Expanded(
            child: Text(
              person.isActive || faded ? kind : 'Pasif · $kind',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
          ),
        ],
      ),
      subtitleTrailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            receivable ? Icons.south_west : Icons.north_east,
            size: AppTextSizes.caption,
            color: sideColor,
          ),
          const SizedBox(width: AppSpacing.xxSmall),
          Text(
            sideLabel,
            style: small?.copyWith(
              color: sideColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      onTap: onTap,
      semanticLabel: [
        person.name,
        MoneyText.format(amount, 'TRY'),
        sideLabel,
        if (kind.isNotEmpty) kind,
        ?scope?.label,
        if (!person.isActive) 'Pasif',
      ].join('. '),
    );
  }
}

/// Liste sonundaki kapı satırı (`Kapananlar`), Tekrarlayanlar'daki
/// `Duraklatılan ve bitenler` satırının aynısı.
class DebtGateRow extends StatelessWidget {
  const DebtGateRow({
    required this.label,
    super.key,
    this.count,
    this.icon = Icons.task_alt,
    this.onTap,
  });

  final String label;

  /// Soluk sayı (`Aktif olmayan kişiler · 6`); boşsa yazılmaz.
  final int? count;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      button: true,
      label: count == null ? label : '$label, $count',
      excludeSemantics: true,
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: AppTextSizes.section,
                  color: surfaces.inkMuted,
                ),
                const SizedBox(width: AppSpacing.compact),
                Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
                if (count != null)
                  Text(
                    '$count',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: surfaces.inkMuted,
                    ),
                  ),
                const SizedBox(width: AppSpacing.xSmall),
                Icon(Icons.chevron_right, color: surfaces.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Listenin altındaki açıklama: sayfanın simgesi (girişteki [DebtGateRow]
/// simgesi) ve soluk yazı (`Ödemesi biten taksitli ve kişisiz kayıtlar.`).
class DebtFootnote extends StatelessWidget {
  const DebtFootnote({required this.text, required this.icon, super.key});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppSurfaces.of(context).inkMuted;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxSmall),
      child: Row(
        children: [
          Icon(icon, size: AppTextSizes.body, color: muted),
          const SizedBox(width: AppSpacing.xSmall),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bölüm başlığı (`Gecikmesi olanlar`); ilk başlık sağında listenin
/// denetimini taşır ([trailing]). Sayı yazılmaz (kullanıcı, 27 Kasım 2026).
class DebtSectionTitle extends StatelessWidget {
  const DebtSectionTitle({required this.title, super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xxSmall,
        bottom: AppGaps.sectionTitle,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: trailing == null ? 0 : AppSizes.rowButton,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Listenin denetimi: süzgeç simgesi ve seçili kapsam (`Hepsi`). Kapsam
/// dışında bir süzgeç açıkken simgenin üstünde nokta; seçim varken dolu.
class DebtListControl extends StatelessWidget {
  const DebtListControl({
    required this.label,
    required this.onTap,
    super.key,
    this.active = false,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback onTap;

  /// Kapsam dışında bir süzgeç seçili: simgede nokta.
  final bool active;

  /// Kapsam `Hepsi` değil ya da bir süzgeç seçili: hap dolu.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final on = highlighted || active;
    final ink = on ? colors.onNeutralContainer : surfaces.ink;
    return Semantics(
      button: true,
      label: 'Filtre, $label${active ? ', filtre açık' : ''}',
      excludeSemantics: true,
      child: Material(
        color: on ? colors.neutralContainer : surfaces.card,
        shape: StadiumBorder(
          side: BorderSide(color: on ? Colors.transparent : surfaces.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.rowButton),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.compact,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(Icons.tune, size: AppTextSizes.section, color: ink),
                      if (active)
                        Positioned(
                          right: -3,
                          top: -3,
                          child: Container(
                            width: AppSpacing.small,
                            height: AppSpacing.small,
                            decoration: BoxDecoration(
                              color: colors.neutral,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.step6),
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Üstteki seçici ray (pano 07 C, gecikme satırı pano 08 4): iki taraf gri
/// rayın içinde; seçili olan beyaz ve hafif gölgeli. Her tarafta toplam ve
/// altında ince ayraçla `Gecikmiş` ve kırmızı tutar (yoksa `Gecikme yok`).
/// Başlık yazıları koyu (kullanıcı, 27 Kasım 2026: renkli hâli panoda).
class DebtSideRail extends StatelessWidget {
  const DebtSideRail({
    required this.book,
    required this.side,
    required this.onSide,
    super.key,
  });

  final DebtBook book;
  final DebtSide side;
  final ValueChanged<DebtSide> onSide;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xSmall),
      decoration: BoxDecoration(
        color: surfaces.cardMuted,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: surfaces.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, value) in DebtSide.values.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpacing.xSmall),
              Expanded(child: _segment(context, value)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, DebtSide value) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final selected = value == side;
    final label = value == DebtSide.receivable ? 'Alacağınız' : 'Borcunuz';
    final total = book.totalOf(value);
    final overdue = book.overdueOf(value);
    final hasOverdue = isPositiveAmount(overdue);
    final small = theme.textTheme.bodySmall?.copyWith(
      fontSize: AppTextSizes.caption,
      color: surfaces.inkMuted,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: [
        label,
        MoneyText.format(total, 'TRY'),
        hasOverdue ? '${debtWholeAmount(overdue)} gecikmiş' : 'Gecikme yok',
      ].join('. '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSide(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.compact,
            AppSpacing.compact,
            AppSpacing.compact,
            AppSpacing.compact,
          ),
          decoration: BoxDecoration(
            color: selected ? surfaces.card : Colors.transparent,
            borderRadius: BorderRadius.circular(
              AppRadius.card - AppSpacing.xSmall,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: theme.colorScheme.shadow.withValues(alpha: 0.08),
                      blurRadius: AppSpacing.small,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    debtSideIcon(value),
                    size: AppTextSizes.row,
                    color: selected ? surfaces.ink : surfaces.inkMuted,
                  ),
                  const SizedBox(width: AppSpacing.xSmall),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: selected ? surfaces.ink : surfaces.inkMuted,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xSmall),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  MoneyText.format(total, 'TRY'),
                  maxLines: 1,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: AppTextSizes.metric,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    fontFeatures: AppTypography.tabularFigures,
                    color: selected ? surfaces.ink : surfaces.inkMuted,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              Divider(height: 1, color: surfaces.border),
              const SizedBox(height: AppSpacing.step6),
              // Etiket solda, tutar kutucuğun sağ kenarında (ikisi alanı eşit
              // paylaşmaz; paylaşınca tutar ortada kalıyordu).
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      hasOverdue ? 'Gecikmiş' : 'Gecikme yok',
                      maxLines: 1,
                      style: small,
                    ),
                  ),
                  if (hasOverdue) ...[
                    const SizedBox(width: AppSpacing.xSmall),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          debtWholeAmount(overdue),
                          maxLines: 1,
                          style: small?.copyWith(
                            color: colors.expense,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTypography.tabularFigures,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Koyu özet kartının zemini ve yazı renkleri (plan ayrıntısının kartı).
/// Gecikme kırmızısı koyu zeminde zıt temanın gider rengidir.
class DebtInkCard extends StatelessWidget {
  const DebtInkCard({required this.child, super.key});

  final Widget child;

  static Color onInk(BuildContext context) =>
      Theme.of(context).colorScheme.onInverseSurface;

  static Color onInkMuted(BuildContext context) =>
      onInk(context).withValues(alpha: 0.8);

  static Color alertOnInk(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
      ? AppFinanceColors.dark.expense
      : AppFinanceColors.light.expense;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.medium),
    decoration: BoxDecoration(
      color: AppSurfaces.of(context).ink,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: child,
  );
}

/// Alanın altındaki tek satırlık bilgi: soluk ikon ve cümle. Kutu değildir;
/// kaydı engellemeyen bir bilgi alanın yardım yazısı kadar yer kaplar.
class DebtFieldNote extends StatelessWidget {
  const DebtFieldNote(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxSmall),
            child: Icon(
              Icons.info_outline,
              size: AppTextSizes.body,
              color: surfaces.inkMuted,
            ),
          ),
          const SizedBox(width: AppSpacing.xSmall),
          Expanded(child: Text(message, style: style)),
        ],
      ),
    );
  }
}

/// Seçici panellerindeki bölüm adı (`Bankalarınız`, `Diğer bankalar`,
/// `Size borcu olanlar`, `Kişiler`): soluk, 14/600.
class DebtGroupLabel extends StatelessWidget {
  const DebtGroupLabel(this.text, {super.key});

  final String text;

  static const _inset = EdgeInsets.only(
    top: AppSpacing.compact,
    bottom: AppSpacing.xSmall,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: _inset,
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: AppSurfaces.of(context).inkMuted,
      ),
    ),
  );
}
