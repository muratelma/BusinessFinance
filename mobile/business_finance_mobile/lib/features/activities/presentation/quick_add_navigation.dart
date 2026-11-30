import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_locations.dart';
import '../../cards/presentation/transfer_prefill.dart';
import 'quick_add_launcher.dart';
import 'quick_add_models.dart';

/// Shared entry used by the shell FAB and the İşlemler FAB, so both open the same
/// launcher instead of each deciding what "add" means.
Future<void> openQuickAdd(BuildContext context) async {
  final option = await QuickAddLauncher.show(context);
  if (option == null || !context.mounted) return;

  switch (option) {
    case QuickAddOption.expense:
      context.push('/transactions/new/expense');
    // Fiş de gider yazar; yalnız formun önünü fotoğraftan dolduran bir adım
    // önce gelir. Ayrı bir kayıt yolu değil, aynı yolun girişi.
    case QuickAddOption.receipt:
      context.push('/transactions/new/receipt');
    // `Borç ve alacak` sayfasındaki `+` ile aynı yol ve aynı `Ne oldu?`
    // paneli (30 Kasım 2026): sayfa açılır ve paneli kendisi açar; panel
    // seçimsiz kapanırsa sayfa da kapanır.
    case QuickAddOption.debt:
      context.push('$debtBookLocation?add=1');
    case QuickAddOption.income:
      context.push('/transactions/new/income');
    // POS tahsilatının kendi formu `Kasa` ekranındadır ve orada kalır: tahsilat
    // listesiyle aynı yerde durması, kullanıcının yoldaki parayı girdiği anda
    // görmesini sağlıyor. Menü ikinci bir kopya form açmıyor, oraya götürüyor.
    case QuickAddOption.posCollection:
      context.push('$cashLocation?tab=pos');
    // Gün sonunun paneli de Kasa'da açılır: kaydedince kullanıcı günün
    // kapandığını ve yoldaki parayı aynı ekranda görür.
    case QuickAddOption.dayClose:
      context.push('$cashLocation?tab=day-close');
    // Dekontun kendi sayfası var: yön sormaz, üç banka belgesini de okur ve
    // "bu tutar ne?" sorusunu okuma bittikten sonra karar sayfasında sorar.
    case QuickAddOption.bankSlip:
      context.push(bankSlipScanLocation);
    // Transfers belong to accounts and card payments to cards; recurring
    // plans to planning. The launcher routes to them rather than growing a
    // second copy of forms that already exist.
    case QuickAddOption.transfer:
      context.push(transferLocation);
    // Kart ödemesi kartın kendi ödeme panelini açar (30 Kasım 2026): tek
    // kartta doğrudan, birden çok kartta önce karta dokunulur.
    case QuickAddOption.cardPayment:
      context.push('/more/cards', extra: const CardPaymentPrefill.open());
    // Tekrarlayanlar açılır ve `Tekrarlayan plan / Abonelik` sorusunu kendisi
    // sorar; seçimsiz kapanırsa sayfa da kapanır.
    case QuickAddOption.recurringPlan:
      context.push('$recurringLocation?add=1');
  }
}
