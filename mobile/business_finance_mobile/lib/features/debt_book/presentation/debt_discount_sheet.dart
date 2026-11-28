import 'package:flutter/material.dart';

import '../../../core/formatters/money_text.dart';
import '../../../core/network/client_request_id.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_pay_parts.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';

/// İndirim paneli (pano 40 İ2, 27 Kasım 2026): kişinin hesabındaki bir
/// satış ya da alım (`POST /api/v1/counterparty-charges/{id}/discounts`) ya
/// da taksitli/kişisiz kayıt (`POST /api/v1/debts/{id}/discounts`). Ödeme
/// panelinin dili: başlıkta kayıt, durumda kalan; gri tutar bloğu, gün ve
/// sonucu söyleyen satırlar. Bedel düşer; gelir ya da gider kaydın gününde
/// azalır, para hareket etmez. Kişi hapı yoktur: panel kişiye zaten
/// ulaşılan sayfalarda açılır.
class DebtDiscountSheet extends StatefulWidget {
  const DebtDiscountSheet({
    required this.title,
    required this.amount,
    required this.isSale,
    required this.today,
    required this.onSubmit,
    required this.mark,
    super.key,
    this.amountLabel = 'kalan',
    this.firstInstallment,
  });

  /// Kaydın adı ve durum satırındaki tutar (`İndirim · kalan ₺5.000`).
  final String title;
  final String amount;

  /// Durum satırında tutarın adı: kayıtta `kalan`, satış ya da alımda `bedel`.
  final String amountLabel;

  /// Başlığın işareti (kaydın simgesi ve taraf rozeti).
  final Widget mark;

  /// Taksitli kayıtta indirimin önce düşeceği taksit (`2. taksit · 15
  /// Kasım`): indirim ödeme gibi en eski açık taksitten düşer.
  final String? firstInstallment;
  final bool isSale;
  final DateTime today;

  /// Yazıldıysa `null`, reddedildiyse formda gösterilecek cümle.
  final Future<String?> Function(
    String amount,
    String date,
    String clientRequestId,
  )
  onSubmit;

  @override
  State<DebtDiscountSheet> createState() => _DebtDiscountSheetState();
}

class _DebtDiscountSheetState extends State<DebtDiscountSheet> {
  final TextEditingController _amount = TextEditingController();
  final String _requestId = newClientRequestId();
  late String _date =
      '${widget.today.year.toString().padLeft(4, '0')}-'
      '${widget.today.month.toString().padLeft(2, '0')}-'
      '${widget.today.day.toString().padLeft(2, '0')}';
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<bool?> _submit() async {
    final amount = MoneyText.normalizeInput(_amount.text);
    if (amount == null || !isPositiveAmount(amount)) {
      setState(() => _error = 'İndirim tutarını yazın.');
      return null;
    }
    final error = await widget.onSubmit(amount, _date, _requestId);
    if (error != null) {
      setState(() => _error = error);
      return null;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return AppFormSheet<bool>(
      title: 'İndirim',
      header: AppPayHeader(
        title: widget.title,
        mark: widget.mark,
        status: TextSpan(
          text:
              'İndirim · ${widget.amountLabel} '
              '${debtWholeAmount(widget.amount)}',
        ),
      ),
      fullWidthSubmit: true,
      submitLabel: 'İndirimi kaydet',
      onSubmit: _submit,
      errorMessage: _error,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.compact),
          child: AppPayAmountBlock(
            controller: _amount,
            label: 'İndirim tutarı',
            onChanged: () => setState(() {}),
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
            if (widget.firstInstallment != null)
              AppPayRow(
                icon: Icons.format_list_numbered,
                label: 'Önce düşeceği taksit',
                value: widget.firstInstallment!,
              ),
            AppPayRow(
              icon: Icons.trending_down,
              label: widget.isSale ? 'Satışın geliri' : 'Alımın gideri',
              value: widget.isSale
                  ? 'Satış gününde azalır'
                  : 'Alım gününde azalır',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.compact),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              size: AppSpacing.medium,
              color: surfaces.inkMuted,
            ),
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Text(
                'Para hareket etmez; hesaba bir şey girmez.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: surfaces.inkMuted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
