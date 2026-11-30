import 'dart:io';

import 'package:business_finance_mobile/features/debt_book/data/bank_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Kişinin adı bankaysa logosu çizilir (30 Kasım 2026); kişi adları
  // bankaya karışmamalı.
  test('banka adı eşleşir, kişi adı eşleşmez', () {
    expect(bankEntryOf('Garanti BBVA')?.key, 'garanti');
    expect(bankEntryOf('Garanti')?.key, 'garanti');
    expect(bankEntryOf('ZİRAAT BANKASI Kadıköy')?.key, 'ziraat');
    expect(bankEntryOf('İş Bankası')?.key, 'isbank');
    expect(bankEntryOf('TEB')?.key, 'teb');
    expect(bankEntryOf('Enpara')?.key, 'enpara');

    expect(bankEntryOf('Deniz'), isNull);
    expect(bankEntryOf('Deniz Yılmaz'), isNull);
    expect(bankEntryOf('Ingrid Usta'), isNull);
    expect(bankEntryOf('Tebessüm Kırtasiye'), isNull);
    expect(bankEntryOf('Halk'), isNull);
    expect(bankEntryOf('Ayşe Terzi'), isNull);
  });

  test('her bankanın logosu var', () {
    expect(bankCatalog, hasLength(bankEntries.length));
    for (final bank in bankEntries) {
      expect(bank.asset, 'assets/banks/${bank.key}.png');
      expect(File(bank.asset).existsSync(), isTrue, reason: bank.asset);
    }
  });
}
