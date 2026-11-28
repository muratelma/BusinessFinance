import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Liste ve altında ekranın kalanını dolduran bir alan ([fill]). [fill]
/// yoksa düz `ListView`'dir. Varsa liste satırlarının altında
/// `SliverFillRemaining` durur: kısa ekranda kendi boyu kadar uzar ve sayfa
/// kayar; içindeki hiçbir şey ekranın altında görünmez kalmaz (27 Kasım
/// 2026, boş süzgeç hâli).
class AppFillList extends StatelessWidget {
  const AppFillList({
    required this.padding,
    required this.children,
    super.key,
    this.fill,
    this.controller,
    this.physics,
  });

  final EdgeInsets padding;
  final List<Widget> children;
  final Widget? fill;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final fill = this.fill;
    if (fill == null) {
      return ListView(
        controller: controller,
        physics: physics,
        padding: padding,
        children: children,
      );
    }
    return CustomScrollView(
      controller: controller,
      physics: physics,
      slivers: [
        SliverPadding(
          padding: padding.copyWith(bottom: 0),
          sliver: SliverList(delegate: SliverChildListDelegate(children)),
        ),
        SliverPadding(
          padding: padding.copyWith(top: 0),
          sliver: SliverFillRemaining(hasScrollBody: false, child: fill),
        ),
      ],
    );
  }
}

/// Boş liste hâlinin yerleşimi ([AppFillList.fill] içinde). Alt satır
/// ([footer]: `Kapanan alacaklar`, `Aktif olmayan kişiler`) kalan alanın
/// dibinde durur. Blok:
///
/// - [topGap] verilirse üstteki içerikten o kadar aşağıda (üstü dolu sayfa:
///   borç-alacak ana sayfası);
/// - verilmezse kalan alanda göze göre ortalanır (üstte 1, altta 2 pay; tam
///   orta aşağıda görünür, kullanıcı: biraz yukarı). Üstü kısa sayfalar böylece boş kalmaz.
class AppEmptyFill extends StatelessWidget {
  const AppEmptyFill({
    required this.child,
    super.key,
    this.footer,
    this.topGap,
  });

  final Widget child;
  final Widget? footer;
  final double? topGap;

  /// Alt satırın altı: ekranın alt kenarından 40 dp yukarıda (hareket çizgisine yakın, yapışık değil) (kullanıcı,
  /// 27 Kasım 2026). Kısa ekranda alan kendi boyu kadar uzar ve sayfa kayar;
  /// satır görünmez kalmaz.
  static const double footerBottom = AppSpacing.xLarge + AppSpacing.small;

  @override
  Widget build(BuildContext context) {
    final footer = this.footer;
    final gap = topGap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (gap != null) SizedBox(height: gap) else const Spacer(),
        child,
        Spacer(flex: gap != null ? 1 : 2),
        if (footer != null) ...[
          const SizedBox(height: AppGaps.section),
          footer,
          const SizedBox(height: footerBottom),
        ],
      ],
    );
  }
}
