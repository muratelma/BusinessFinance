# Devir — 1 Aralık 2026 (öğleden sonra) · Kasa K2 uygulandı, commit edilmedi

Dal `borc-alacak-cari`. Son commit hâlâ **`87f57ca`** (K1). Bu oturumun bütün
işi çalışma ağacında, **commit edilmedi**: kullanıcı bu oturumda emülatör
denemesi yapmadı ("bu sessionluk yapmıcam"). Push kullanıcıda. Önceki devir
`DEVIR-2026-12-01-kasa-k2.md`.

## 0. Yeni oturum nereden başlar

1. `AGENTS.md`, `docs/project-status.md` (en üstteki K2 satırı),
   `stages/06.3-kasa/README.md` → `05-PLAN.md` §4 (K2 durumu ve **Sapmalar
   (K2)** tablosu) ve §2 (kalan sayfalar).
2. İlk iş: **kullanıcının emülatör denemesi** (K2 ve aşağıdaki ekler), sonra
   **tek commit** (aşağıda §3 dosya listesi; `git add -A` yok, dosyalar tek
   tek). Deneme için API'yi yeni kodla açmak gerekir:
   `dotnet run --project src/BusinessFinance.Api --launch-profile http`.
   Geliştirme veritabanında hiçbir hesap kasa değil: Kasa sekmesi kurulumla
   açılır.
3. Sonra **K3**: ilk iş pano 43'ün kararı (KY1, aşağıda §2).

## 1. Bu oturumda yapılanlar

**K2 Flutter (05-PLAN §4'ün sekiz adımı):**
- Veri katmanı: `cash_register_models.dart` (özet, Günler, kurulum DTO'ları),
  `CashRepository.loadOverview/loadMonth/setUpRegister`; eski
  `loadCashAccounts/loadToday/list` kalktı. Hesapta `isCashRegister`,
  `AccountRepository.setCashRegister`; POS'ta `bankKey` (düzenleme var olanı
  korur).
- Gün sonu: kasa alanı ve `cashAccountId` kalktı; `cash_register_missing`
  gelirse `Kasayı kur` → kurulum sayfası → önizleme yenilenir.
- Kasa sayfası yeniden kuruldu (`cash_page.dart`, `cash_overview_card.dart`,
  `cash_bank_section.dart`, `cash_setup_view.dart`, `cash_days_page.dart`,
  `cash_parts.dart`); sayım paneli (`cash_count_view.dart`) pano 24/18'e göre;
  eski bugün kartı, `Son sayımlar`, seçici ve kapsam alanı kalktı. Apple
  paleti `AppSurfaces.apple` + `CashPalette` (yalnız Kasa). Yeni ölçü adları
  `AppSizes.setupAmount/cashCurve/cashDay/cashDayMark`.
- Hesap formunda `Kasa olarak kullan` (`account_form_page.dart`), Hesaplar'da
  `Kasa` etiketi (`accounts_overview_page.dart`).
- İşlemler: Dönem'e `Bugün` (`dateTo`), filtre panelinde `Hesap`; girdi/çıktı
  `/transactions?accountId=…&accountName=…&period=today` ile `Kasa · Bugün`
  açar.

**Sunucu ekleri (iç tasarım, sözleşmeyi kırmaz):**
- Özetin gün sonu adımına `total` ve `zNumber`.
- Hesaplar okumasına (`accounts/overview`) `isCashRegister`.
- Planlananlar aralık okumasına `sourceId` (backlog 28).

**K2 sonrası ekler:**
- **Backlog 28 kapandı:** Planlananlar filtre panelinde `Hesap` bölümü
  (hesaplar ve kartlar, `AccountChoices.sources`); etiket tür ile birlikte;
  `Filtreyi temizle` ikisini de kaldırır.
- **Nakit işlerinde kasa ön seçimi (KY5, KY8):** `Kasadan öde` gider formunu
  (`QuickAddPrefill.accountId`), `Aktar` transferi (`TransferPrefill.
  sourceAccountId`) kasa seçili açar. Fiş uyarısı bu öneride çizilmez
  (`isContextOnly`).
- **Backlog 12 kapandı** (eski Kasa'daki çakışan yüzen düğme artık yok).
- **Pano 43** (KY1): `tasarim-onizleme/kasa-2026-11-30/43-hesap-sayfasinda-sayim.png`,
  üreteç `_uretim/test/kasa43_test.dart`.

Belgeler: `flows.md` (Kasa sayfası, sayım, Günler, gün sonu paneli,
Planlananlar hesap seçimi), `design-system.md` (Kasa bölümü yeniden),
`architecture.md` (K2 notu), `tests.md` (K2 bloğu), `permissions.md`
(`sourceId`), `financial-activity-api-contract.md` (`sourceId`),
`docs/backlog.md` (12 ve 28 kapandı), `05-PLAN.md` (§2, §4, sapmalar),
`04-TASARIM.md` (pano 43), `stages/06.3-kasa/README.md`, `project-status.md`.

## 2. Açık konular (kullanıcıya sorulacak / K3)

- **KY1 boşluğu (önemli):** K2'de Kasa'daki seçici kalktığı için kasa olmayan
  nakit hesap (çelik kasa, cüzdan, pazar tezgâhı) **hiçbir yerde
  sayılamıyor**. Karar A (hesap sayfasından) verilmişti; yerleşim pano 43'te
  üç seçenekle, öneri A (bakiye kartının dibinde gri şerit, `Say ›` /
  `Farkı kaydet ›`). Uygulama için gereken: hesap sayfasında nakit hesaba
  şerit; `GET /api/v1/cash-counts/today?accountId=` okuması depoya geri
  eklenir; sayım paneli ve fark paneli o hesabın denetleyicisiyle açılır
  (`CashCountController` şu an yalnız kasayı okur).
- K2 sapmaları kullanıcıya sunuldu ama onayı alınmadı (`05-PLAN` §4):
  etiket kendi satırında, `Bugün açıldı` yalnız kurulum oturumunda, Günler'de
  `Kaydet ›` yalnız güncel sayımda, kural cümleleri adımların altında,
  banknot sayacı 48 dp.
- K3'ün kalan sayfaları (§2): Bankadan gelecek `Tümü` + filtre, POS formu
  (logolu banka seçici), tahsilat ve yatış panelleri, gün sonu panelinin yeni
  dili, banknotla say'ın son hâli. Hepsi önce pano.

## 3. Commit'e girecek dosyalar

`git status` ile doğrula. Bu oturumun dosyaları: `mobile/business_finance_mobile/lib/…`
ve `test/…` altındaki değişenler (Kasa, gün sonu, hesaplar, İşlemler,
Planlananlar, POS, tema), `src/…` (CashRegister, FinancePages,
FinancialActivities ve testleri), `documentation/…` (yukarıdaki liste),
`docs/backlog.md`, `docs/project-status.md`, `stages/06.3-kasa/*`, bu devir
notu ve önceki `DEVIR-2026-12-01-kasa-k2.md`. **Girmeyecekler:** `design/`
altındakiler (Codex), kök dizindeki `.png`'ler, `tasarim-onizleme/` (Git dışı),
eski `research/DEVIR-*` dosyaları (önceden de Git dışıydı; sorulmadan
eklenmez). Commit mesajı İngilizce, örnek: `feat: rebuild the till page around
one card, set up the till, count by banknotes, add the days calendar, and
filter planned items by account`.

## 4. Ortam

- API bu oturumda açılmadı; 5284 boş.
- SQL testleri: scratchpad'deki `sqltest.py` (API user-secrets'tan bağlantı,
  veritabanı `BusinessFinanceApiSqlTests`, ekrana basmaz); scratchpad
  silinmişse aynı mantıkla yeniden yazılır.
- Pano karşılaştırma kareleri: `SCREENSHOT_DIR=<klasör> flutter test
  test/screenshots/kasa_k2_screenshot_test.dart` (`SCREENSHOT_WIDTH=360`
  ile dar ekran).
