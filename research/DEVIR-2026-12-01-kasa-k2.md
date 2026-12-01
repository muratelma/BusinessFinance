# Devir — 1 Aralık 2026 (gece) · Kasa: K1 sunucu bitti, sıradaki K2 Flutter

Dal `borc-alacak-cari`. Son commit **`87f57ca`** (K1 + `Kime?` düzeltmesi).
Push kullanıcıda. Bu not bir öncekinin (`DEVIR-2026-12-01-kasa.md`, K1 öncesi)
devamıdır.

## 0. Yeni oturum nereden başlar

1. `AGENTS.md`, `docs/project-status.md` (en üstteki 1 Aralık K1 satırı),
   `stages/README.md` (06.3 Aktif).
2. **`stages/06.3-kasa/README.md`** → **`05-PLAN.md`**: §1 kararlaşanlar (kodun
   kaynağı), §2 henüz tasarlanmamış sayfalar, §3 K1 durumu ve sapmalar, **§4
   K2**. Tasarım ilkeleri `04-TASARIM.md`; panolar
   `tasarim-onizleme/kasa-2026-11-30/` (01–42; K2 için asıl olanlar aşağıda).
3. `git status --short --branch`, `git log -3 --oneline`.
4. İlk iş **K2 Flutter** (aşağıda §3). Kod başlamadan K2'nin iş sırası
   kullanıcıya kısa bir listeyle söylenir (onay beklemeden başlanabilir; kararlar
   verilmiş, bkz. hafıza "Karar verilmiş kapsam yeniden sorulmaz").

## 1. Bu oturumda olanlar (K1 sunucu)

Plan `05-PLAN.md` §3'ün yedi maddesi de uygulandı, commit `87f57ca`:

- **Kasa işareti** `Account.IsCashRegister`: kullanıcı başına en çok bir;
  yalnız etkin, şahsi olmayan nakit hesap (Domain + SQL kısıt
  `CK_Accounts_CashRegister` + süzgeçli tekil indeks
  `UX_Accounts_UserId_CashRegister`). Pasife alınan hesabın işareti düşer;
  kasa şahsi yapılamaz (`409 cash_register.personal_account`). Kasa değişimi
  iki yazmadır (önce eskisi kalkar) ve tek veritabanı işleminde
  (`ICashRegisterRepository.RunInTransactionAsync`).
- **Migration** `AddCashRegisterAndPosBank` (`20261130215918`): veri
  kaybettirmez; geri dönüş `THROW 50029`. **Geliştirme veritabanına ve
  `BusinessFinanceApiSqlTests`'e uygulandı.**
- **Yedek v18** (`accounts[].isCashRegister`, `posDefinitions[].bankKey`); v11–v17
  okunur, eskide ikisi boş gelir; iki kasalı dosya reddedilir.
- **D4:** gün sonu isteğinde `cashAccountId` **yok**; nakit satış kasaya
  yazılır, kasasızken `409 day_closes.cash_register_missing` (önizlemede
  `blockerCode`). Eski `cash_account_required/unavailable` kodları kalktı.
- **D6:** "zaten girilmiş" okumaları (nakit gelir, nakit tahsilat, tek
  seferlik alacağın nakit tahsili) yalnız kasayı okur.
- **D3:** kasanın sayımı kapsam sormaz (işletmesi olanda `business`, olmayanda
  `personal`; çelişen açık seçim `400 cash_counts.scope_conflict`). Kasa
  olmayan nakit hesapta eski zincir, taraf yoksa işletmesi olmayanda
  `personal`. **D5** zaten vardı, testle korundu.
- **POS'un bankası** `PosDefinition.BankKey` (küçük harf + rakam, ≤ 32;
  Flutter `bank_catalog.dart`'taki `BankEntry.key` ile aynı anahtarlar:
  `ziraat`, `garanti`, `isbank`…).
- Belgeler: `architecture.md` (Kasa bölümü), `permissions.md`, `flows.md`
  (gün sonu notu), `restore-runbook.md` (v18), `tests.md`, `CLAUDE.md` sürüm
  satırı, `05-PLAN.md` §3 durum ve **Sapmalar** tablosu.
- Tam testler geçti: Flutter 1373 (+287 ekran görüntüsü atlandı), Domain 420,
  Application 439, API 415, Infrastructure 295 + 2 atlandı (SQL dahil).

## 2. Sunucu sözleşmesi — K2'nin kullanacağı uçlar

Para alanları dört ondalıklı **metin**, tarih `yyyy-MM-dd`.

**Hesap:** `AccountResponse`'a `isCashRegister` (bool) eklendi (liste ve
ayrıntı).
- `PUT /api/v1/accounts/{id}/cash-register` → `200 AccountResponse`
  (öbür hesabın işareti kalkar). Hatalar: `400 cash_register.account_not_cash`,
  `409 cash_register.personal_account`, `404 accounts.not_found`.
- `DELETE /api/v1/accounts/{id}/cash-register` → `204`.
- `PUT /api/v1/accounts/{id}` kasa hesabını `personal` yaparsa
  `409 cash_register.personal_account`; pasife alırsa işaret düşer.

**Kurulum (K-D, KY2):** `POST /api/v1/cash-register`
`{ accountId? , openingBalance? , name? }` — tam olarak biri: var olan hesap
**ya da** yeni kasanın açılış tutarı (`name` yalnız yenide, boşsa `Kasa`).
Cevap `CashRegisterAccountResponse { id, name, balance, defaultScope, currency }`.
Hatalar: `400 cash_register.invalid_setup`, `400 cash_register.invalid_opening_balance`,
`409 accounts.duplicate_name` (`Kasa` adı doluysa; ekran ad sorabilir).

**Kasa özeti:** `GET /api/v1/cash-register/overview?date=` (date isteğe bağlı,
cihaz günü; sayım kartıyla aynı kural):

```text
today
register            { id, name, balance, defaultScope, currency } | null  → null ise kurulum
candidates[]        { id, name, balance, defaultScope }   (yalnız register null iken; KY2 listesi)
count               CashCountTodayResponse | null  (cash-counts/today'in aynısı: expectedBalance
                    = "Kasada olması gereken", todayInflow/todayOutflow = girdi/çıktı, count, previousCount,
                    changeSinceCount, previousUnrecordedDifference, differenceSameAsPrevious, requiresRecount)
recentDays[7]       { date, closingBalance, hasDayClose, count{ id, counted, expected?, difference?,
                      adjustmentStatus: none|recorded|cancelled, adjustmentKind?: income|expense|tookForMyself } }
                    eskiden yeniye, bugün sonda → eğri ve gün işaretleri
dayClose            { isDone, cashTotal, cardTotal, hasAnyDayClose }   → "Bugün" adımı; hasAnyDayClose=false ise KY4 (davet)
inTransit           { total, count, items[], lastDeposit? }
  items[]           { settlementId, kind: sale|collection, posDefinitionId?, posName?, bankKey?,
                      counterpartyName?, accountName, settlementDate, expectedTransferDate, isLate,
                      netAmount, dayCloseId? }  → satır adı POS (kartla tahsilde kişi), logo bankKey
  lastDeposit       { id, date, amount, accountName }  → "yolda para yok" boş hâli
hasActivePos        → false ise "POS ekle" davet kartı
currency
```

**Günler:** `GET /api/v1/cash-register/days?month=yyyy-MM` (boşsa bu ay).
Kasasızken `409 cash_register.missing`; bozuk ay `400 cash_register.invalid_month`.

```text
month, register{…}
days[]   yalnız gün sonu ya da sayımı olan günler: { date, hasDayClose, dayCloseTotal, cashTotal,
         cardTotal, pos[]{ posDefinitionId?, name?, bankKey?, amount }, count{…yukarıdaki gibi} }
         → takvimi istemci çizer (pazar dahil); hücrede dayCloseTotal (112 bin / 1,25 mn biçimi)
totals   { elapsedDays, dayCloseDays, countedDays, dayCloseTotal, differenceTotal,
           shortageTotal, surplusTotal }  → "Girilen: 29 / 29 gün", "Sayılan: 27 / 29 gün", bölmeli çubuk
```

Fark durumu metni: `adjustmentStatus none` → `Henüz kaydedilmedi · Kaydet ›`;
`recorded` + `income` → `Gelir olarak yazıldı`, `tookForMyself` → `Kendime aldım`,
`expense` → gider olarak yazıldı (pano 37'deki dil).

**POS:** `SavePosDefinitionRequest` ve `PosDefinitionResponse`'ta `bankKey`
(isteğe bağlı). Düzenleme tam hâli gönderir: `bankKey` gönderilmezse silinir.

**Gün sonu:** istekte `cashAccountId` artık okunmuyor (gönderilse de yok
sayılır); önizlemenin `cash.accountId/accountName` alanı kasayı gösterir.

## 3. K2 — yapılacaklar (`05-PLAN.md` §4)

Sıra önerisi (her adım sonunda ilgili testler + analyze; tam koşu commit'ten önce):

1. **Veri katmanı:** `cash_repository.dart`'a overview, days, kurulum, işaret
   uçları; açık Dart DTO'ları (ham Map yok). `AccountDto`'ya `isCashRegister`,
   POS DTO'suna `bankKey`.
2. **Gün sonu paneli D4:** `day_close_sheets.dart` ve
   `day_close_repository.dart`'tan kasa alanı ve `cashAccountId` kalkar;
   `day_closes.cash_register_missing` gelirse kurulum ekranı açılır. (Panelin
   yeni dile uyumu K3'te; burada yalnız alan kalkar.)
3. **Kurulum K-D** (pano 40–42; tutar alanı **pano 41'deki gibi**: kutu 64 dp,
   yazı `AppTextSizes.amount` 28): örnek önizleme + `Kasanızı kuralım` + soru +
   seçenekler (adaylar + `Yeni kasa hesabı`) + düğme. Kasa sayfası ilk
   açılışta ve gün sonu kasasızken açar.
4. **Kasa ana sayfası** (N1 + bankadan gelecek D2/L2 + boş hâller): panolar
   **21, 27, 31** (üst kart), **28, 29, 30** (bankadan gelecek), **40–42** (boş
   hâller). `cash_page.dart` / `cash_controller.dart` yeniden kurulur; eski
   seçici, `Son sayımlar` ve geçmiş simgesi kalkar (D1-c: yalnız kasa).
5. **Sayım paneli** (pano **24**; banknotla say pano 18, özenle):
   `cash_count_view.dart`. Kapsam çipi kalkar (D3).
6. **Günler + gün ayrıntısı** (pano **33, 37**).
7. **Hesap formunda `Kasa olarak kullan`** (`account_form_page.dart`;
   KY2'nin sonradan değiştirme yolu) ve Hesaplar'da `Kasa` etiketi.
8. **İşlemler filtresi:** `Hesap` bölümü ve Dönem'e `Bugün` (sunucu hazır:
   `accountId`, `dateFrom/dateTo`). Üst karttaki girdi/çıktı dokununca
   İşlemler `Kasa · Bugün` açılır.

Kurallar (hafıza ve `AGENTS.md`): ölçüler ortak kuraldan (`AppSpacing`,
`AppTextSizes`, `AppRadius`, `AppSizes`…), ekrana özel sayı yok; pano ile yan
yana kare karşılaştırması (kareler `tasarim-onizleme/<konu>-<tarih>/`);
360 ve 412 dp'de tek kelime taşması; istemci tutar hesaplamaz; Apple renkleri
**yalnız Kasa'da** (uygulama geneli K4 / backlog 27); arayüz metni doğal
Türkçe; emülatörde kör dokunma yok; kullanıcı emülatördeyken sürme.

## 4. Ortam

- **API:** bu oturumda yeni kodla `dotnet run --project src/BusinessFinance.Api
  --launch-profile http` (5284) açıldı; oturum kapanırken kapatıldı. Yeni
  oturumda aynı komutla açılır (Release testleri çalışırken Debug çıktısı
  kilitlenmez).
- **Geliştirme veritabanında hiçbir hesap kasa değil.** K2'nin kurulum ekranı
  gelene kadar uygulamada nakitli gün sonu `cash_register_missing` ile
  reddedilir. Gerekirse `PUT /api/v1/accounts/{id}/cash-register` ile elle
  işaretlenir.
- **SQL testleri:** `docker compose up -d`; bağlantı API user-secrets'tan.
  Önceki oturumların scratchpad'inde `sqltest.py` (dotnet test'i
  `BUSINESS_FINANCE_SQL_TEST_CONNECTION` ile koşar, veritabanı
  `BusinessFinanceApiSqlTests`) ve bu oturumun `efupdate.py` /
  `efupdate2.py`'si (`dotnet ef database update`; `-` verilirse geliştirme
  veritabanı) var; scratchpad temizlenmişse aynı mantıkla yeniden yazılır
  (bağlantı dizesi ekrana basılmaz). Yeni migration SQL test veritabanına
  uygulanmadan API SQL testleri 500 verir.
- `dotnet format` satır sonu (CRLF) uyarısı verirse:
  `dotnet format whitespace BusinessFinance.slnx --no-restore --include <dosyalar>`.

## 5. Commit edilmemiş olanlar

- Bu devir notu ve `stages/06.3-kasa/README.md`'deki "Sıradaki" satırı
  (karar belgesi; hafıza: belge commit'i öncesi kullanıcıya sorulur — K2'nin
  ilk commit'ine girebilir).
- `design/` altındaki değişiklikler Codex'in; `tasarim-onizleme/`, kök
  dizindeki `.png`'ler ve `research/` altındaki eski devirler önceden de Git
  dışındaydı; dokunulmadı.
