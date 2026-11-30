import 'package:flutter/material.dart';

import '../../../core/widgets/app_filter_sheet.dart';
import '../data/activity_models.dart';

/// İşlemler'in filtre paneli: öbür listelerin ortak düzeni
/// ([AppFilterSheet]; kullanıcı, 30 Kasım 2026: eski `Gelişmiş filtre`
/// tikli çipler ve üç düğmeyle ayrı bir dil konuşuyordu).
///
/// Dönem burada seçilir, sessizce uygulanmaz: geçmişi daraltmak her zaman
/// kullanıcının seçimidir. `İptal edilenleri göster` bir filtre değil, ortak
/// görünüm seçimidir ([AppFilterSwitchRow]); `Sıfırla` onu değiştirmez.
class ActivityFilterSheet extends StatefulWidget {
  const ActivityFilterSheet({required this.filter, super.key});

  final ActivityFilter filter;

  @override
  State<ActivityFilterSheet> createState() => _ActivityFilterSheetState();
}

/// `Tür` bölümünün seçenekleri: gelir, gider ve ikisi de olmayan para
/// hareketi (transfer, tahsilat, ödeme, kart ödemesi).
const _effects = <ActivityEffect?>[
  null,
  ActivityEffect.income,
  ActivityEffect.expense,
  ActivityEffect.neutral,
];

String _effectLabel(ActivityEffect? effect) => switch (effect) {
  null => 'Tümü',
  ActivityEffect.income => 'Gelir',
  ActivityEffect.expense => 'Gider',
  ActivityEffect.neutral => 'Para hareketi',
};

class _ActivityFilterSheetState extends State<ActivityFilterSheet> {
  late ActivityFilter _draft = widget.filter;

  bool get _isDefault =>
      _draft.dateRange == ActivityDateRange.all && _draft.effect == null;

  @override
  Widget build(BuildContext context) => AppFilterSheet(
    title: 'İşlemleri filtrele',
    onReset: _isDefault
        ? null
        : () => setState(
            () => _draft = _draft.copyWith(
              dateRange: ActivityDateRange.all,
              clearEffect: true,
            ),
          ),
    onSubmit: () => Navigator.of(context).pop(_draft),
    sections: [
      AppFilterSection(
        title: 'Dönem',
        child: AppFilterSegments<ActivityDateRange>(
          values: ActivityDateRange.values,
          selected: _draft.dateRange,
          label: (value) => value.label,
          onChanged: (value) =>
              setState(() => _draft = _draft.copyWith(dateRange: value)),
          semanticLabel: 'Dönem',
        ),
      ),
      AppFilterSection(
        title: 'Tür',
        child: AppFilterSegments<ActivityEffect?>(
          values: _effects,
          selected: _draft.effect,
          label: _effectLabel,
          onChanged: (value) => setState(
            () => _draft = value == null
                ? _draft.copyWith(clearEffect: true)
                : _draft.copyWith(effect: value),
          ),
          semanticLabel: 'Tür',
        ),
      ),
      AppFilterSwitchRow(
        label: 'İptal edilenleri göster',
        value: _draft.includeCancelled,
        onChanged: (value) =>
            setState(() => _draft = _draft.copyWith(includeCancelled: value)),
      ),
    ],
  );
}
