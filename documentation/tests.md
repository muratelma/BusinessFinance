# Test Kapsam Haritası

### Kasa K2 (Flutter) · 1 Aralık 2026

- `cash_register_test.dart`: özet, kurulum ve Günler okumaları para metnini
  olduğu gibi taşır (sayı gelirse `FormatException`), kurulum ya hesap ya
  tutar gönderir, ay `yyyy-MM`; hücre tutarı kısaltması (`9.870`, `112 bin`,
  `1,25 mn`); Günler takvimi, iki kutu, farkı olan günler (geçmiş sayımda
  `Kaydet` yok), gün ayrıntısı POS'lara bölünür, ay okla gezilir, gelecek
  aya gidilmez, boş ay ve "her sayım tuttu" hâlleri, 2.0× yazıda taşma yok.
- `cash_pos_feature_test.dart`: tek büyük kart (tutar, kuruşsuz girdi/çıktı,
  nakit işleri, `₺10.620 · Z 3143`, eski seçici ve `Son sayımlar` yok);
  birincil iş gün sonu → sayım → fark, iş bitince düğme kalkar; KY4 yalnız
  sayım; kural satırları (yeniden sayım, iptal edilen fark kaydı, önceki
  sayımın farkı, aynı fark); kurulum (aday seçimi, yeni kasa tutarı, hesap
  yokken yalnız tutar, sunucunun nedeni); bankadan gelecek (satır adı,
  gecikme, kartla tahsil, son yatış, POS daveti); sayım fişi ve banknot
  sayfası tam aritmetikle; kapsam sorulmaz (D3); 2.0× yazı ve dokunma kapıları.
- `day_close_test.dart`: panelde kasa alanı yok, `cash_register_missing`
  gelirse `Kasayı kur` kurulumu açar ve önizleme yenilenir; istekte
  `cashAccountId` yok.
- `account_feature_test.dart`: `Kasa olarak kullan` açılır/kapanır, sunucu
  reddederse işaret yerinde kalır; şahsi ve banka hesabında satır yok;
  işaret `PUT`/`DELETE` ile gider.
- `activity_repository_test` / `activity_feed_page_test`: `Bugün` iki uçlu
  tarih ve hesap süzgeci; İşlemler `Kasa · Bugün` ile açılır.
- `CashRegisterEndpointTests` (SQL): gün sonu adımının `total` ve `zNumber`
  alanları, Hesaplar okumasında `isCashRegister`.
- `test/screenshots/kasa_k2_screenshot_test.dart`: pano karşılaştırma kareleri
  (`SCREENSHOT_DIR` ile).
- Planlananlar hesap süzgeci (backlog 28):
  `FinancialActivityEndpointTests.PlannedRange_NarrowsToTheChosenSource`
  (liste ve dönem özeti seçilen hesaptan, yabancı kimlik boş liste);
  `planned_activity_test` → kaynak sunucuya gider, tür değişince kalır,
  `Filtreyi temizle` kaldırır.

### Kasa K1 (sunucu) · 1 Aralık 2026

- `AccountTests.CashRegister_IsAnActiveCashAccountThatIsNotPersonal`,
  `PosDefinitionTests.BankKey_IsALowerCaseCatalogKeyOrEmpty`.
- `CashRegisterEndpointTests`: kurulum yeni kasayı açar (işletmesi olanda
  `İşletme`) ya da var olanı işaretler, kullanıcı başına tek kasa; banka ve
  şahsi hesap kasa olamaz, kasa şahsi yapılamaz, pasife alınan kasanın işareti
  düşer; gün sonu kasasızken `cash_register_missing` (önizleme ve kayıt),
  işaretten sonra kasaya yazar (D4); kasanın sayımı kapsamsız `business`,
  çelişen `personal` reddedilir (D3); iki kapsama açık kategorideki fark
  sayımın kapsamını alır (D5); işletmesi olmayanda sayım `personal`; özet
  (adaylar, yedi günün kapanış bakiyesi, gün sonu adımı, sayım farkı, yoldaki
  para POS'un bankasıyla) ve Günler (POS'lara bölünüş, ayın kutuları, kasasız
  `409 cash_register.missing`, geçersiz ay); yabancı hesapla kurulum 404.
- `OwnershipIsolationTests`: `PUT`/`DELETE /accounts/{id}/cash-register`.
- `DataPortabilityTests.BackupV18_CarriesTheCashRegisterAndPosBanksAndReadsV17WithoutThem`;
  POS gidiş-dönüşünde banka; yedek sürüm beklentileri 18.
- `MigrationHistoryTests.AddCashRegisterAndPosBank_BackfillsTheMarkBeforeItsGuards`.
- SQL: `AddCashRegisterAndPosBank_LeavesExistingAccountsUnmarked` (dolu
  veritabanında yükseltme, kalıcı DEFAULT yok),
  `CashRegister_SqlKeepsOneTillAndReadsItsDays` (ikinci kasa tekil indekse,
  banka hesabı kısıta takılır; kapanış bakiyeleri, adaylar, yoldaki para,
  `Kendime aldım` okuması SQL'e çevrilir; kasa değişimi tek işlemde),
  `DayClose_LinksItsRecords…` (D6: cüzdandaki işletme geliri "zaten girilmiş"
  listesine girmez; varsayılan kasa işaretli hesap).
- Gün sonu kullanan API testleri kasayı işaretler; v12 yedeğinden geri yükleme
  testi (`DebtMergeBaselineTests`) geri yüklenen kasayı bir kez seçer (v12
  işareti taşımaz).

### Onay paneli · 27 Kasım 2026

- `app_confirm_dialog_test.dart`: kayıt, soru, dört tür sonuç satırı ve
  adlı eylem çizilir; onay `true`, `Vazgeç` ve dışarı dokunmak `false`;
  kaydı olmayan karar; `choose` seçilenin değerini, vazgeçmek `null` döner.
- `activity_detail_sheet_test.dart`: peşinli satışın iptali tek panelde iki
  seçenek; `Vazgeç` hiçbir şeyi iptal etmez.
- `debt_book_test.dart`: hareketi olan kişi `hasHistory` (silinmez, pasife
  alınır).
- `PosDefinitionEndpointTests.Definition_WithSettlements_IsDeactivatedNotDeleted`:
  `usage` uçları; tahsilatı olan POS ve hesabı (eski elle tutulan listede
  olmayan POS tahsilatıyla) kullanılmış, boş hesap kullanılmamış; yabancı
  kullanıcıya 404. `OwnershipIsolationTests`: iki `usage` ucu.
- `account_feature_test.dart`, `pos_definition_test.dart`: kullanılmış hesap
  ve POS'ta silme yerine pasife alma paneli; onay pasif kaydeder.
- `planning_feature_test.dart` (`ay şeridi`): ayın sonundaki yakın günlerin
  işaretleri çakışmadan ve şeridin içinde dizilir, hiçbiri düşmez.
- Diğer ekran testleri yeni soru ve düğme adlarına göre güncellendi (bütçe,
  POS tahsilatı ve yatış, gün sonu, plan silme, taksit, sıra atlama).

### Ay şeridi ve yıldız · 26 Kasım 2026

- `RecurringEndpointTests.Star_AllowsSixPlansAndRefusesTheSeventhUntilOneIsRemoved`:
  altı yıldız, yedincisi `409 recurring.star_limit`; yıldızlıyı yeniden
  yıldızlamak ve kaldırmak serbest; duraklatılan plan yer tutmaz.
- `RecurringEndpointTests.Star_KeepsTheTwoStripsApartAndTheSubscriptionsStripForSubscriptions`:
  sıradan plan Abonelikler şeridine `400 recurring.not_subscription`;
  bilinmeyen şerit 400; abonelik yıldızı Tekrarlayanlar yıldızını değiştirmez.
- `OwnershipIsolationTests`: `/star` başka kullanıcıya 404.
- `DataPortabilityTests.BackupV16_CarriesBothStarsAndV15RestoresUnstarred`;
  yedek sürüm beklentileri 16.
- `MigrationHistoryTests.AddRecurringStars_BackfillsBeforeMakingTheColumnsRequired`.
- `planning_feature_test.dart` (`ay şeridi`): yıldızlılar işaretlenir; yıldız
  yoksa ücreti en yüksek altı; günlük plan ve başka ayın vadesi girmez;
  Abonelikler süzgeci; ayın gerçek son günü (28, 31). Yıldız düğmesi
  Tekrarlayanlar şeridine istek gönderir, ilk yıldızda notu söyler; sınır
  doluysa istek gitmeden yer tutanları adlarıyla yazar; duraklatılan plana
  yıldız verilmez. Abonelikte yıldız iki şeritli menüyü açar ve seçilen
  şeride istek gider.

### Düzenlemede ritim · 26 Kasım 2026

- `planning_feature_test.dart` (`düzenlemede ritim`): dokunulmamış ritim
  değişmiş sayılmaz; yeni ilk vade bugünden ve son ödemenin ertesinden önce
  olamaz; yeni ilk vadeden önceki ödenmemiş vadeler sayılır ve not yazılır;
  gönderilen ritim alanları; "Ödenmemiş" yalnız günü geçmiş vadede yazar.
- `planning_feature_test.dart`: deneme sorusu hatırlatma gününden başlar,
  başlığı bitişten önce `… bitiyor`, sonra `… günü bitti`.

### Kendi eklenen hizmetin işareti · 26 Kasım 2026

- `service_mark_test.dart`: baş harf Türkçe büyük harfle (`iCloud+` → `İ`);
  aynı ad yazımı ne olursa olsun aynı renk; adı olan özel hizmet baş harf, adı
  boş olan ortak simge gösterir.

### Planı vadeden itibaren değiştirme ve sona erdirme · 22 Kasım 2026

- `RecurringEndpointTests.ChangeFromADueDate_…`: önceki dönemler eski tutarla
  üretilir, plan yeni tutar ve sıradaki vadeyle döner; ritme düşmeyen vade 400.
- `RecurringEndpointTests.EndAfterADueDate_…`: plan tamamlanır, bitiş son vade;
  planlanan görünümde son vadeye kadarki bekleyenler kalır, sonrası yok;
  ritme düşmeyen vade 400.
- `OwnershipIsolationTests`: `/end` ucu başka kullanıcıya 404.
- `planning_feature_test.dart`: düzenleme formu tutar değişince `effectiveFrom`
  ve ritmi aynen gönderir; sona erdirme paneli sonucu yazar ve seçilen vadeyi
  gönderir.

### Plan ayrıntısı · 22 Kasım 2026

- `planning_feature_test.dart`: ayrıntı ritmi, açık vadeleri (gecikmiş bekleyen
  ve sıradaki), son iki geçmişi ve `Tümü`'nü yazar; geçmişi olan planda `Planı
  sil` yok; vadeye dokununca gün paneli ve gerçekleştirme; silme ve duraklatma
  ayrıntı sayfasından.

### Tekrarlayanlar · 22 Kasım 2026

- `planning_feature_test.dart`: satır yön ve sıklığı Türkçe yazar, en eski açık
  vadeyi gecikme olarak gösterir; duraklatılan ve bitenler ayrı sayfada; arama
  Türkçe büyük/küçük harfe duyarsız, sonuçsuz aramada yazılan adla form açılır.
- `more_page_test.dart`: Diğer → Planlama'da Planlananlar ve Tekrarlayanlar.

### Planlananlar · 22 Kasım 2026

- `PlannedActivityUseCaseTests`: özel aralıkta seçim içindeki açık kayıtlar ve
  seçimden önce gecikenler, dönem içindeki gecikmenin bir kez sayılması, ileri
  aralıkta aradaki günlerin gecikmiş sayılmaması, tür seçiminin liste ve özeti
  birlikte süzmesi, ters ve bir yıldan uzun aralığın reddi.
- `FinancialActivityEndpointTests.PlannedFeed_…`: `from`/`to`/`type` ve
  `period` sözleşmesi, eksik aralık ve geçersiz tür 400.
- `planned_activity_test.dart` (yeniden yazıldı): Özet girişi aynı haftayı
  ister, dönem kartı yalnız kaydı olan toplamları yazar, tanınmayan tür atlanıp
  sayılır, tür sunucuya gider, aynı seçimin başarısız yenilemesi son listeyi
  korur, satırın tamamı eylemi açar, günü gelmemiş taksit yansıtılmaz.

### Özet düzeltmeleri · 22 Kasım 2026

- `GetMonthlyReportUseCaseTests` (yeni): içinde bulunulan ay önceki ayın aynı
  gününe kadar, geçmiş ay iki tam ayla karşılaştırılır; önceki ay kısaysa son
  günü sınırdır; önceki ayda gider yoksa ya da ileri ay okunuyorsa karşılaştırma
  dönmez. Depo sorgusunun SQL karşılığı bu turda gerçek SQL ile koşulmadı.
- `dashboard_sections_test.dart`: kategori kartı en büyük pay yerine farkı
  yazar; Yaklaşanlar'da bütün ödemeler satırlarda görünüyorsa ödeme adedi
  yazılmaz ve aynı günün iki kaydı da tarihini yazar.

### Özet kabulü · 21 Kasım 2026

- `PlannedActivityUseCaseTests` hafta son sınırını, eski istemcinin bitiş
  tarihini, tahsilat ve karta yansımaların nakit toplamından ayrılmasını sınar.
  Beş ödemeden birinin tutarı belirsizken bilinen toplam ₺7.500’dür.
- `CreditCardStatementEndpointTests` karma ekstrenin kısmi ödeme sonrası
  tam kalanını, sahiplik izolasyonunu ve borç kapandıktan sonra yeni
  ekstrenin tek kapsama dönmesini iki farklı sağlayıcıda sınar.
- `dashboard_sections_test.dart` tek/üç/dört ve daha fazla bütçeyi, büyük
  yazıyı, koyu temayı, dört satırlık önizlemeye sığmayan ödemelerin
  sayılmasını ve belirsiz tutar metnini kapsar. `planned_activity_test.dart`
  iki Özet girişinde aynı referans gününü, haftayı ve eski vadenin görünürlüğünü sınar.

Bu belge uygulanmış davranışların hangi test katmanında kanıtlandığını gösterir.
Planlanan testler tamamlanmış gibi listelenmez.

## Son doğrulanmış koşum — 21 Ağustos 2026

Repo `BusinessFinance` olarak kurulduktan, isimler değiştikten ve migration'lar
tek `InitialCreate`'e çökertildikten sonra çalıştırıldı:

| Takım | Sonuç |
|---|---|
| `BusinessFinance.Domain.Tests` | 187 geçti |
| `BusinessFinance.Application.Tests` | 263 geçti |
| `BusinessFinance.Api.Tests` | 144 geçti (SQL testleri dahil) |
| `BusinessFinance.Infrastructure.Tests` | 139 geçti, 1 atlandı |
| **Backend toplam** | **733 geçti**, 1 atlandı |
| Flutter | **637 geçti**, `analyze` ve `format` temiz |

Atlanan tek test `GeminiLiveContractTests`: `BUSINESS_FINANCE_GEMINI_TEST_KEY`
yokken açık skip olur.

Bu kontroller her push'ta `.github/workflows/ci.yml` ile otomatik koşar.
İki iş de **windows-latest** üzerinde çalışır: `dotnet format --verify-no-changes`
satır sonuna duyarlıdır ve geliştirme ortamı CRLF kullandığı için Linux runner
aynı kaynağı sebepsiz düşürüyordu. SQL ve Gemini testleri CI'da ortam değişkeni
olmadığı için skip olur.

**iOS derleme denetimi** (6 Kasım 2026): `.github/workflows/ios.yml` mobil kod
değişen her push'ta ve elle tetiklemede **macos-latest** üzerinde imzasız
`flutter build ios` koşar ve .ipa'yı artefakt bırakır (cihaz testi için,
`local-setup-and-acceptance.md` §4.2). Birim test koşmaz; testler platformdan
bağımsızdır ve `ci.yml`'de koşar. Bu denetimin yakaladığı türden ilk hata elle
bulundu: iOS dosya seçicisi tür grubunda Apple tür kimliği ister, uzantı yetmez;
`picker_type_identifiers_test.dart` veri araçlarındaki her seçicinin kimliği
olduğunu korur.

iPhone'da bulunan iki dokunma sorununun testleri (7 Kasım 2026):
`tap_outside_dismisses_keyboard_test.dart` dışarı dokunmanın klavyeyi
kapattığını, kaydırmanın kapatmadığını, başka alana dokunmanın odağı
taşıdığını, düğmenin hem çalıştığını hem klavyeyi kapattığını ve
sarmalayıcısız telefonun klavyeyi açık tuttuğunu üç mobil platformda doğrular.
`auth_flow_test.dart` (o gün `auth_pages_test.dart`) giriş ekranındaki
bağlantıların yanındaki boşluğun bağlantı olmadığını telefon genişliğinde
doğrular (800 px'lik test ekranında
form ortada 440 px kaldığı için hata görünmüyordu).

Taşımada iki test değişti:

- `Stage125Migration_BackfillsExistingRecurringRowsAsAccountSource` **silindi**.
  Migration zincirini yürüyerek v2 satırların backfill'ini doğruluyordu; zincir
  taşınmadığı için çalıştırılamıyor. Koruduğu kural (kaynak invariant'ı) Domain,
  Application ve API seviyesinde testli kalmaya devam ediyor.
- `MigrationHistoryTests` **yeniden yazıldı**: 21 migration'lık zincirin adları
  ve sırası yerine tekliği, modelle örtüşmeyi ve yapısal sayımları doğruluyor.

Şema denkliği ayrıca test dışında da kanıtlandı: gerçek veriyi taşıyan
veritabanı ile tek `InitialCreate`'ten kurulan veritabanının 543 satırlık tam
şema dökümü (kolon, indeks, CHECK, FK, PK/UQ) birebir eşleşti.

## Aşama 01 Grup 2 — kapsam boyutu testleri

22 Ağustos 2026 itibarıyla eklenen ve değişen testler:

| Test | Ne kanıtlıyor |
|---|---|
| `TransactionScopeTests` (Domain, yeni) | Kapsam zorunlu olan altı modelde tanımsız kapsamın reddi ve değerin korunması |
| `TransactionScopeTests.MoneyMovingModels_DoNotCarryScope` | `Transfer` ve `CreditCardPayment` kapsam alanı **taşımıyor**; eklenirse test kırılır |
| `TransactionScopeTests.MonthlyBudget_Progress_CountsOnlyItsOwnScope` | Aynı kategoriye giren şahsi harcama işletme bütçesini tüketmiyor |
| `TransactionScopeTests` varsayılan kapsam testleri | `Account`/`Category`/`CreditCard` varsayılanı boş başlıyor, kurulabiliyor ve kaldırılabiliyor |
| `MigrationHistoryTests` (**yeniden yazıldı**) | Artık tekliği değil zinciri koruyor: beklenen sıra, id'lerin artan olması, `HasPendingModelChanges` yok |
| `MigrationHistoryTests.AddTransactionScope_AddsColumnsBeforeConstraintsAndLeavesNoDefault` | Kolonlar CHECK'lerden önce ekleniyor, zorunlu kolonlar kalıcı veritabanı varsayılanı bırakmıyor, isteğe bağlı olanlar nullable |
| `DataPortabilityTests.BackupBeforeScope_IsRejectedAndWritesNothing` (v2 yükseltme testinin **yerine**) | v5 yedeği `restore.unsupported_version` ile reddediliyor ve hedefe hiçbir şey yazılmıyor |
| `DataPortabilityTests.Backup_ValidatesAndRestoresCompleteSyntheticGraphToEmptyOwner` (genişletildi) | v6 yedeğinde hem kaydın kapsamı hem hesap/kategori varsayılanı geri yüklemede korunuyor |
| `ImportConfirmationUseCaseTests` (genişletildi) | İçe aktarılan satırın kapsamı hesabın varsayılanından çözülüyor |

## Aşama 01 Grup 3 — kapsam türetme zinciri testleri

| Test | Ne kanıtlıyor |
|---|---|
| `TransactionScopeResolutionTests` (Application) | 8 Ekim 2026'da ADR 0020 kuralıyla yeniden yazıldı; aşağıda "Aşama 06.3 Grup 8 — taraf kuralı" |
| `...CreateTransaction_WithoutScope_TakesTheAccountLabel` | Kapsam gönderilmeden oluşturulan hareket hesabın etiketini alıyor |
| `...CreateTransaction_WithNothingToGoOn_IsRejectedAndWritesNothing` | Çözülemeyen kapsam isteği reddediyor ve repository'ye **hiçbir şey yazmıyor** |
| `...CreateBudget_WithoutScope_TakesTheCategoryDefaultOrIsRejected` | Bütçenin hesabı olmadığı için zincir kategori ile bitiyor |
| `TransactionScopeEndpointTests` (API, yeni) | Aynı davranışın HTTP sözleşmesindeki hâli: türetme, açık seçimin üstünlüğü, `scope_unresolved` ve `invalid_scope` ayrımı, listede kayıt oluşmaması |
| `...UpdateAccount_WithoutDefaultScope_ClearsTheLabel` | Güncellemede `defaultScope` yetkilidir; boş göndermek etiketi kaldırır |

## Aşama 01 Grup 5 — kategori setleri ve onboarding testleri

| Test | Ne kanıtlıyor |
|---|---|
| `DefaultCategorySetTests` (Infrastructure, yeni) | İki setin de her kalemi kapsam taşıyor, aynı `(ad, tip)` ikilisi bir sette iki kez geçmiyor, raporların kanonik adla aradığı faiz kategorileri iki sette de var |
| `...PersonalSet_IsEntirelyPersonal` | Kapsam arayüzde hiç görünmese bile her kayıt sessizce şahsi oluyor |
| `...BusinessSet_CarriesBothSidesOfTheOwnersLife` ve `...CoversTheTradeItems` | İşletme seti hem işletme kalemlerini hem patronun gündelik şahsi kalemlerini taşıyor |
| `...KeepsPaymentMethodOutOfCategoryNames` | "Satış geliri (kart)" gibi bir kalem açılmadığını koruyor |
| `OnboardingEndpointTests` (API, yeni) | Kaydolurken verilen cevap hangi setin kurulduğunu belirliyor; profil okunabiliyor ve değiştirilebiliyor |
| `...ATransactionWithoutAScope_ResolvesFromTheInstalledCategorySet` | Türetme zincirinin son halkası dolu: istemci kapsam göndermeden kayıt oluşturabiliyor |
| `...ChangingTheAnswerLater_MovesTheProfileAndLeavesTheCategoriesAlone` | Cevap değişince kategoriler değişmiyor |
| `TransactionScopeEndpointTests.CreateTransaction_WithNothingToGoOn_...` (güncellendi) | Reddi görebilmek için artık kullanıcının kendi açtığı, kapsamsız bir kategori gerekiyor — varsayılan setin tamamı kapsam taşıyor |

## Aşama 01 Grup 6 — kapsama duyarlı okuma testleri

| Test | Ne kanıtlıyor |
|---|---|
| `ScopeFilter_SplitsIncomeAndExpenseButLeavesBalanceAndNetWorthWhole` (gerçek SQL, yeni) | Aynı ay üç kapsamda okunduğunda gelir/gider bölünüyor ve iki taraf toplamı veriyor; **hesap bakiyesi, kart borcu ve net varlık üç okumada da aynı** |
| `FinancialActivityFeed_AppliesFiltersWithoutLeakingOtherSources` (genişletildi) | Feed kapsam filtresi alıyor, kapsamsız satırlar (transfer, kart ödemesi) filtreli okumada düşüyor ve iki tarafın toplamı + kapsamsızlar = toplam |

## Aşama 01 Grup 7 — Flutter kapsam anahtarı ve formlar

| Test | Neyi kanıtlıyor |
|---|---|
| `scope_controller_test.dart` (yeni) | Seçim cihazda hatırlanıyor ve `Hepsi` boş değer olarak yazılmıyor; sunucudaki cevap cihazdaki kopyayı tazeliyor; **profil okunamazsa kopya geçerli kalıyor** ve boyut kaybolmuyor; işletmesi olmayan kullanıcıda depoda seçim dursa bile filtre uygulanmıyor; `ensureLoaded` tek okuma yapıyor; çıkışta seçim ve cevap unutuluyor |
| `app_scope_selector_test.dart` (yeni) | Anahtar üç konumu gösteriyor ve dokunulanı bildiriyor; seçili olmak **yalnız renkle değil** onay işaretiyle de taşınıyor; erişilebilirlik kapısı ve 2.0× yazı ölçeği; form alanı iki kapsamı sunuyor, değerin nereden geldiğini yazıyor, hata metni yardımcı metnin yerine geçiyor |
| `dashboard_scope_test.dart` (yeni) | Aktif kapsam aylık **ve** gelişmiş rapora iniyor; `Hepsi` konumunda filtre gönderilmiyor; işletmesi olmayan kullanıcıda hiç gönderilmiyor; konum değişince ekran yeniden okunuyor, aynı konuma dokunmak ikinci istek üretmiyor; anahtar yükleme durumunda da yerinde duruyor; **bölünmeyen bölüm toplam gösterdiğini yazıyor** ve filtre yokken bu not çıkmıyor |
| `activity_scope_test.dart` (yeni) | Kapsam feed ve planlanan sorgusuna query parametresi olarak iniyor; her sayfada uygulanıyor; konum değişince liste **birinci sayfadan** okunuyor; işletmesi olmayan kullanıcıda gönderilmiyor; yetkisiz cevap kapsamla birlikte de görünür ele alınıyor; bölünen ekranların başlığı aktif kapsamı yazıyor |
| `quick_add_scope_test.dart` (yeni) | Çip kaynağın etiketiyle doluyor, kaynak kapsamsızsa kategoriye düşüyor, kullanıcının seçimi ikisini de yeniyor; **yazılan kapsam ekranda görünenle aynı**; zincir çözülemezse kayıt yazılmıyor ve alanın yanında söyleniyor; kart harcaması da kapsam taşıyor; kapsam boyutu görünmeyen kullanıcıda alan hiç çizilmiyor |
| `profile_repository_test.dart` (yeni) | `GET`/`PUT /api/v1/profile` sözleşmesi; eksik alan sessizce "işletmesi yok" diye okunmuyor |
| `business_answer_test.dart` (yeni) | Onboarding sorusu kayıt formunda varsayılan kapalı ve cevap istekle birlikte gidiyor; `Diğer`den değiştirilince kapsam boyutu ona uyuyor; sunucu reddederse boyut değişmiyor ve sebebi söyleniyor |

## Aşama 01 Grup 8 — özet ekranının hero metriği

| Test | Neyi kanıtlıyor |
|---|---|
| `ScopeFilter_SplitsIncomeAndExpense...` (gerçek SQL, genişletildi) | Filtresiz okumanın kırılımı, iki tarafı ayrı ayrı okumakla **birebir aynı** cevabı veriyor; iki net toplamı raporun netini veriyor; filtreli okuma kırılım taşımıyor |
| `TransactionScopeEndpointTests.MonthlyReport_ReportsBothSidesAndTheirSum` (yeni) | Hero'nun üç sayısı **tek istekte** geliyor; şahsi taraf eksi net olarak dönüyor ve istemcinin çıkarma yapmasına gerek kalmıyor |
| `...MonthlyReport_WithAScopeFilter_CarriesNoBreakdown` (yeni) | Filtreli okumada alan `null`; dışlanan taraf sıfır olarak gösterilmiyor |
| `dashboard_hero_test.dart` (yeni) | Kırılım sözleşmeden okunuyor ve yoksa sıfır uydurulmuyor; işletme kullanıcısında üç sayı birlikte ve **birbirini tutuyor**; şahsi taraf artıdayken "çekim" denmiyor; işletmesi olmayan kullanıcıda ekran bugünkü hâlini koruyor; bir taraf seçiliyken hero hangi tarafı okuduğunu yazıyor; **"kâr" kelimesi ekranda geçmiyor**; üç sayılı hero 2.0× ölçekte taşmıyor ve erişilebilirlik kapısını geçiyor |

## Aşama 01 Grup 9 — CSV kapsam kolonu ve yedek tatbikatı

| Test | Neyi kanıtlıyor |
|---|---|
| `DataPortabilityTests.TransactionsCsv_CarriesTheScopeOfEachRow` (yeni) | Dışa aktarılan her satır kapsamını taşıyor, kolon `type`'ın hemen yanında ve değer kararlı makine metni (`business`/`personal`) |
| `csv_import_settings_test.dart` (genişletildi) | Kendi dışa aktarımını tanıma kolon **eklenince de** çalışıyor: eşleşme tam başlık dizesine değil, yalnız bu dosyada bulunan kolonlara bakıyor. Koruma kalkarsa kullanıcı kendi dosyasını içe aktarıp her hareketi ikinci kez yazdırır |
| `DataPortabilityTests.Backup_ValidatesAndRestoresCompleteSyntheticGraphToEmptyOwner` (Grup 2'de genişletilmişti) | v6 yedeği boş kullanıcıya geri yüklendiğinde hem kaydın kapsamı hem hesap/kategori varsayılanı korunuyor — Grup 9'un çıkış ölçütü budur |

Kapsam boyutunun test yüzeyi bu grupla tamamlandı.

## Aşama 02 Grup 2 — cari hesabın domain kuralları

| Test | Neyi kanıtlıyor |
|---|---|
| `CounterpartyTests` (Domain — 18 test) | Ad/not normalizasyonu ve sınırları; borçlandırmanın yöne göre gelir ya da gider tanıması; **yönle çelişen kategorinin reddi**; sahiplik ve aktiflik kuralları; kapsamın borçlandırmada zorunlu olması; opsiyonel vadenin işlem tarihinden önce olamaması |
| `...Payment_CarriesNeitherCategoryNorScope` | Tahsilatta kategori ve kapsam alanı **yok**; alan sonradan eklenirse test kırılır (ADR 0013, ADR 0014) |
| `...Payment_MovesTheAccountAccordingToDirection` | Tahsilat kasaya para koyar, ödeme kasadan alır; işaret tek yerde |
| `...AnInactiveCounterparty_TakesNoNewChargeButCanStillSettle` | Pasif karşı tarafa yeni borçlandırma yazılamaz, tahsilat yazılabilir |
| `CounterpartyBalances_ComeFromOneQueryAndStayInsideTheOwner` (Infrastructure, gerçek SQL) | 53 karşı taraflı sentetik veride cari bakiye **tek okuma komutuyla** geliyor; iptal edilmiş borçlandırma sayılmıyor, fazla tahsilat kırpılmıyor, kapanmış cari listede kalıyor; yabancının birebir aynı grafiği ne listede ne tekil okumada görünüyor |
| `AddCounterparties_OnlyCreatesEmptyTablesWithOwnerScopedKeys` (Infrastructure) | Migration yalnız üç boş tablo kuruyor (mevcut tabloya kolon/kısıt eklemiyor); hareketler karşı tarafa `(UserId, Id)` ile bağlı; tahsilat tablosunda kategori ve kapsam kolonu yok |
| `LinkDebtsToCounterparties_TurnsEveryExistingNameIntoOneOwnedCounterparty` (Infrastructure, gerçek SQL) | **Dolu veritabanında yükseltme yolu**: şema `AddCounterparties` adımında durdurulup eski şemayla borç satırları yazılıyor, sonra yükseltiliyor. Her ad bir karşı taraf oluyor, var olan kayıt yeniden kurulmuyor, aynı ad başka kullanıcıda ayrı kayıt, hiçbir sözleşme karşı tarafını kaybetmiyor |
| `CreateDebt_FindsTheCounterpartyByNameOrCreatesItOnce` (API) | Aynı adla açılan iki sözleşme aynı `counterpartyId`'ye bağlanıyor; farklı ad yeni kayıt üretiyor; başka kullanıcının aynı adı ayrı karşı taraf |
| `CounterpartyWithBothLedgers_CountsEachAmountOnce` (Infrastructure, gerçek SQL) | Aynı karşı tarafın taksitli sözleşmesi ve açık carisi birbirini toplamıyor: net varlık ikisini de bir kez sayıyor, gider tek yazılıyor, kasa yalnız tahsilatı görüyor |
| `CreditSalesAndPartialCollections_AgreeAcrossBalanceReportAndCash` (API) | **Aşamanın çıkış senaryosu**: üç veresiye satış + iki kısmi tahsilat. Gelir bir kez yazılıyor, kasa yalnız tahsilatla değişiyor, cari bakiye tutuyor; feed beş boyutu dolduruyor; tahsilat iptali parayı geri alıp açık bakiyeyi yeniden doğuruyor |
| `CreditPurchase_RecognisesExpenseAndPaymentOnlyMovesCash` (API) | Vadeli alım gideri o gün yazıyor ve kategori dağılımı toplamla tutuyor; ödeme yalnız kasayı azaltıyor; yönle çelişen kategori reddediliyor |
| `DeactivatedCounterparty_TakesNoNewChargeButStillSettlesAndIsNotDeleted` (API) | Pasif tarafa borçlandırma 409, tahsilat geçerli; hareketi olan kayıt silinemiyor, hiç hareketi olmayan silinebiliyor; kapanmış cari ayrı okunuyor |
| `AnotherUsersLedger_IsNeitherReadableNorWritable` (API) | Yabancının karşı tarafı okunamıyor, hareketi iptal edilemiyor, adına tahsilat yazılamıyor; aynı ad iki kullanıcıda iki ayrı kayıt |
| `FinancialActivityFeed_ClassifiesEveryRealizedKindOnce` (Infrastructure, gerçek SQL — genişletildi) | İki cari hareket türü feed'de: borçlandırma `income`/`counterparty`/kapsamlı, tahsilat `neutral`/kapsamsız/kategorisiz; ikisi de `canCancel` |
| `Execute_WhenTheNameMatchesAKnownCounterparty_SuggestsIt` (Application) | Fişten okunan ad kullanıcının kayıtlı karşı tarafıyla eşleşiyor ve **öneri** olarak taslağa giriyor; ad yerinde kalıyor |
| `Execute_WhenOnlyASimilarNameExists_SuggestsNothing` (Application) | Benzeyen ad eşleşme değil: "Sentetik Manav" ile "Sentetik Market" aynı kişi sayılmıyor |
| `CounterpartyNameMatcherTests` (Application, 40 durum; 8 Ekim 2026) | Belgedeki adın kişilerle eşleşmesi. **Eşleşenler:** Türkçe büyük harf, noktalama, sondaki unvan (`A.Ş.`, `San. ve Tic. Ltd. Şti.`), boşluk farkı (`A 101`/`A101`), kısa ad uzun adın başında ya da içinde bitişik, tek uzun kelimede tek harf (eksik, fazla, yanlış, yer değiştirmiş). **Eşleşmeyenler:** sektör kelimesi (`Market`, `Elektrik`), dağınık kelimeler, kısa kelime (`Su`), `Ali Kaya`/`Ali Kara`, `Yılmaz`/`Yıldız`, `Demir`/`Demirel`, iki kelimede birden fark. Aynı ölçüde uyan iki aday kimseyi önermez; daha çok kelimesi uyan ve aynı ad öne geçer; unvan kelimesi adın içindeyse atılmaz |
| `ScannedName_MatchesOnlyTheOwnersActivePeopleAndCreatesNobody` (Infrastructure, gerçek SQL) | Eşleşme yalnız kullanıcının kendi aktif kişilerine bakar: başkasının kişisi ve pasif kişi önerilmez; kimse açılmaz |
| `CounterpartyTests.NameKey_*`, `KeptApartCounterparty_*` (Domain) | Ad anahtarı: harf büyüklüğü ve boşluk farkı aynı addır (`IKEA`/`ikea`, `IŞIK`/`ışık`, `İkea`/`IKEA`); `Örnek`/`Ornek`, `Ahmet`/`Ahmed` ayrı kalır (9 Ekim 2026'dan beri boşluk ve noktalama da sayılmaz: `A101`/`A 101` aynı addır; bkz. belgenin sonu). Ayrı tutulan eski kişi, yalnız yazımı düzeltilince anahtarını korur |
| `CounterpartyEndpointTests.SameNameInAnotherCasing_IsRejectedOnCreateAndOnRename`, `CloseButDifferentNames_AndAnotherUsersSameName_AreAccepted` | Aynı ad başka harf büyüklüğüyle açılamaz ve başka kişiye verilemez (`409 counterparties.duplicate_name`); kişi kendi adının yazımını düzeltebilir; yakın adlar ve başka kullanıcının aynı adı kabul edilir |
| `CounterpartyName_IsUniquePerUserAcrossTurkishCasing` (Infrastructure, gerçek SQL) | Teklik veritabanında da durur: uygulamadaki denetimi atlayan yazma aynı kişiyi açamaz |
| `AddCounterpartyNameKey_BackfillsTheKeyAndKeepsOldDuplicatesApart` (gerçek SQL, yükseltme yolu), `MigrationHistoryTests.AddCounterpartyNameKey_*` | Eski şemada meşru olan aynı adlı iki kişi yükseltmeden sonra da durur; biri adı tutar, öteki kimliğiyle ayrılır. SQL'in doldurduğu anahtar uygulamanın hesapladığıyla aynıdır; kolon önce boş bırakılabilir gelir, teklik en son kurulur, hiçbir satır silinmez |
| `DataPortabilityTests.Backup_WithTwoPeopleOfTheSameNameRestoresBothAndKeepsThemApart` | Eski yedekteki aynı adlı iki kişi birleştirilmeden geri gelir |
| `Execute_WhenTheMatchingNameBelongsToSomeoneElse_SuggestsNothing` (Application) | Başka kullanıcının aynı adlı karşı tarafı önerilmiyor |
| `Execute_WhenTheNameIsUnreadable_DoesNotAskForAMatch` (Application) | Ad okunamadıysa arama hiç yapılmıyor |
| `counterparties_page_test` (Flutter, 16 test) | Liste: net işareti ve gecikmiş bakiye metinli rozetle okunuyor, sorgu tarihi API'ye taşınıyor, kapanmış cari ayrı filtreyle geliyor, boş/hata/yetkisiz durumları görünür. Ayrıntı iki tarafı ve vade kırılımını ayrı gösteriyor; borçlandırma formu opsiyonel vadeyi isteğe ekliyor; tahsilat kategori/kapsam taşımıyor; erişilebilirlik kapısı |
| `FinancialActivityFeed_ClassifiesEveryRealizedKindOnce` (`counterpartyId` filtresi) | Bir kişinin bütün geçmişi tek soruyla: cari hareketleri **ve** o kişiyle yapılmış sözleşmenin hareketleri |
| `...ThreeSalesAndTwoPartialCollections_LeaveTheRemainderOpen` | Aşamanın çıkış senaryosunun domain hâli: 1.000 satış, 600 tahsilat, 400 açık; tahsilat geliri ikinci kez artırmıyor |
| `...BothSidesOfTheSamePersonAreKeptApart` | Aynı kişinin alacak ve borç tarafı ayrı yürüyor, `Net` ikisini birleştiriyor |
| `...CancelledMovementsLeaveTheBalanceUntouched` | İptal edilmiş hareket bakiyeye girmiyor |
| `...OverCollectingTurnsTheSideNegativeInsteadOfClampingToZero` | Fazla tahsilat kırpılmıyor; para ekranda yok edilmiyor |

Kalan test yüzeyi (projection sorgusu, API sözleşmesi, feed, yedek v7) kendi
gruplarında gelir; bu grup yalnız domain katmanına dokundu ve EF modeline
girmediği için migration üretmedi. `ScopePreferences`'ın kendisinin doğrudan testi yok;
`ReceiptPreferences` ile aynı gerekçe — `flutter_secure_storage` sarmalayıcısı
platform kanalı ister, sözleşme (`ScopeStore`) sahte uygulamayla testli.

## Aşama 03 Grup 1 — yükümlülük domain kuralları

| Test | Neyi kanıtlıyor |
|---|---|
| `ObligationTests` (Domain, yeni — 13 test vakası) | Tek seferlik yükümlülük yöne göre gelir/gider tanıyor ve hesap taşımıyor; karşı taraf isteğe bağlı, verilirse owner-scoped ve aktif |
| `...IssueDateCannotBeFutureButPastAndFutureDueDatesAreValid` | Belge tarihi gelecekte olamıyor; vade geçmişte veya gelecekte olabiliyor ama belge tarihinden önce olamıyor |
| `...OverdueStateIsDerivedFromTheDateAndOnlyWhileOpen` | `Overdue` kalıcı durum değil; aynı kayıt sorgu tarihine göre gecikiyor ve kapanınca gecikmiş sayılmıyor |
| `...SettlementMovesCashWithoutCategoryOrScope` | Kapanış hesabı yöne göre artırıyor/azaltıyor; ikinci gelir/gider üretmemesi için settlement'ta kategori ve kapsam alanı yok |
| `...SettlingTwiceReturnsTheOriginalCashMovement` | İkinci kapanış çağrısı yeni hareket üretmiyor, ilk settlement kimliğini döndürüyor |
| `...CancellationIsIdempotentAndReversesAnExistingSettlement` | Silme yerine UTC damgalı idempotent iptal var; kapanmış kaydın tanıma ve taşıma tarafı birlikte iptal ediliyor |

Grup 1 yalnız Domain katmanına dokunmuştu. EF modeli, migration ve gerçek SQL
kanıtları aşağıdaki Grup 2 checkpoint'inde eklendi; endpoint ve eşzamanlı
kapanış use case'i yükümlülük davranışı açıldığında tamamlanacak.

## Aşama 03 Grup 2 — cari vadesi ve yükümlülük kalıcılığı

| Test | Neyi kanıtlıyor |
|---|---|
| `Charge_CarriesAnOptionalDueDateThatCannotPrecedeTheCharge` | Cari borçlandırma vadesiz kalabiliyor; vade verilirse işlem tarihinden önce olamıyor |
| `DueDatedCharges_ReportOverdueAndNotOverdueBalancesSeparately` (API) | İki gecikmiş, bir ileri vadeli ve bir vadesiz alacakla kısmi tahsilat sonrası toplam `650`, gecikmiş `150`, diğer `500`; liste ve ayrıntı aynı sonucu veriyor, geçersiz vade reddediliyor |
| `CounterpartyBalances_ComeFromOneQueryAndStayInsideTheOwner` (gerçek SQL, genişletildi) | Vade kırılımı 53 karşı taraf için hâlâ tek SQL okumasında; alacak ve borç yönleri ayrı, yabancı kullanıcı görünmüyor |
| `ObligationMapping_UsesOwnerScopedRelationshipsAndOneSettlement` | Yükümlülüğün kategori/karşı tarafı ile settlement'ın hesap/yükümlülük FK'leri owner-scoped; bir yükümlülüğe tek settlement; para `decimal(19,4)` |
| `ObligationRoundTrip_MaterializesItsSettlementFromTheBackingField` | EF, get-only aggregate'i ve `_settlement` backing field'ını kaydedip geri okuyabiliyor |
| `AddObligationsAndCounterpartyDueDates_PreservesUnknownHistoryAndOwnerScope` | Migration'da eski `DueDate` nullable ve varsayılansız; yeni iki tablo boş doğuyor, tanıma ile ödeme alanları karışmıyor ve bileşik FK'ler `Restrict` |
| `AddObligationsAndCounterpartyDueDates_PreservesLegacyDueAndRoundTripsSettlement` (gerçek SQL) | Şema önceki migration'da durdurulup eski cari satırı yazılıyor; yükseltmede vade `null` kalıyor, yeni yükümlülük ve settlement birlikte okunuyor; iki stale kapanış yazarı tekil indeks nedeniyle yalnız bir settlement bırakıyor |
| `counterparties_page_test` (Flutter, genişletildi) | Gecikme ikon+metinle görünür, sorgu tarihi taşınır, opsiyonel vade formdan API gövdesine gider ve 2.0× metin/a11y kapısı korunur |

## Aşama 02 Grup 8 — yedek v7 ve cari defterin dışa aktarımı

| Test | Neyi kanıtlıyor |
|---|---|
| `DataPortabilityTests.Backup_ValidatesAndRestoresCompleteSyntheticGraphToEmptyOwner` (genişletildi) | v7 yedeği karşı tarafı (ad, not, aktiflik), iki borçlandırmayı ve iki tahsilatı kayıpsız geri yüklüyor; **pasif** karşı tarafın geçmişi de dönüyor (pasifleştirme hareketlerden sonra uygulanıyor), iptal edilmiş tahsilat iptal olarak dönüyor |
| `DataPortabilityTests.BackupBeforeCounterpartyLedger_IsRejectedAndWritesNothing` (yeni) | v6 dosyası `restore.unsupported_version` ile reddediliyor ve hedefe hiçbir şey yazılmıyor: o dosyada cari defter yok, yükseltmek kullanıcının alacağını sıfırlamak olurdu |
| `SqlServerPersistenceIntegrationTests.DataPortability_RoundTripAndFailedRestoreAreAtomic` (genişletildi) | **Gerçek SQL**: geri yüklenen hesapta üç karşı taraf, iki borçlandırma ve iki tahsilat var; başarısız restore hâlâ atomik |
| `DataPortabilityTests.CounterpartyLedgerCsv_CarriesBothRecordKindsWithTheirOwnFields` (yeni) | Cari CSV'sinde borçlandırma kategori/kapsam taşıyor ve hesap kolonu boş; tahsilat hesap taşıyor ve kategori/kapsam kolonları boş; iptal edilmiş hareket dosyada kalıp iptal olduğunu söylüyor |
| `DataPortabilityTests.CounterpartyLedgerCsv_IncludesInactiveCounterpartiesAndIsFormulaSafe` (yeni) | Pasif karşı tarafın geçmişi dosyada; formül başlangıcı ve virgüllü metin hücrede güvenli |
| `DataPortabilityEndpointTests.CounterpartyLedgerCsv_IsOwnerScopedAndCarriesBothRecordKinds` (yeni) | Uç nokta kimlik istiyor (401), sahibinin iki hareket türünü de döndürüyor, **başka kullanıcının defteri boş geliyor** |
| `export_file_details_test` (Flutter, yeni) | Cari dosyası kendi özet cümlesini kuruyor (`n cari hareket satırı`); iki dosya ekranda birbirinden ayırt ediliyor |

## Aşama 02 — fiş öneri rozeti ve kabul turunun bulgusu

| Test | Neyi kanıtlıyor |
|---|---|
| `debts_page_test` — `fişten gelen ad defterdeki kişiyle eşleştiğini söyler` | Sunucu eşleşme bulduysa form bunu ekranda **söylüyor**; sessizce bağlamıyor (ADR 0011) |
| `debts_page_test` — `eşleşme yoksa rozet gösterilmez` | O adla ilk kez iş yapılması olağandır; her fişte uyarı göstermek uyarıyı görünmez yapardı |
| `debts_page_test` — `yanlış eşleşme tek dokunuşla reddedilir` | `Bu kişi değil` adı siliyor ve öneri geri gelmiyor — Grup 6'nın ölçütünün arayüz yarısı |
| `debts_page_test` — `ad değiştirilince rozet düşer` | Ad değişince eşleşme hükümsüz; olmayan bir bağ varmış gibi gösterilmiyor |
| `counterparties_page_test` — `ayrıntı okuması sözleşmeler için tarih taşır` | **Kabul turunun bulgusu**: sözleşme listesi tarihsiz sorulunca sunucu `request.invalid_format` döndürüyordu ve ayrıntı ekranı gerçek API'de hiç açılmıyordu. Sahte repository ile geçen bir ekranın gerçek sözleşmeyi tutması ancak böyle sabitlenir |

## Mevcut kabul kanıtı

| Use case | Kural / deny durumu | Beklenen sonuç | Kanıt | Durum |
|---|---|---|---|---|
| Health | SQL olmadan process yaşamaya devam eder | live 200; ready 503, toparlanınca 200 | `HealthEndpointTests`; kontrollü Compose stop/start | Geçti |
| Auth yaşam döngüsü | Eski refresh ve logout sonrası restore reddedilir | Rotation, protected çağrı, local temizlik | `stage9_auth_acceptance_test.dart` | Pixel 8 geçti |
| Kullanıcı izolasyonu | B, A kaynağını okuyamaz | Boş liste/aggregate; A kendi verisini görür | auth ve finance integration | Pixel 8 geçti |
| Finans matematiği | İptal kayıt toplamından çıkar | 1000+250-125,5=1124,5; iptal sonrası 1250 | `stage9_finance_acceptance_test.dart` | Pixel 8 geçti |
| Filtreler | Filtre owner kapsamından sonra uygulanır | Tarih/tür/hesap/kategori doğru satırı döndürür | Finance integration + transaction widget | Geçti |
| Bütçe | Gider ve iptal server-side hesaplanır | spent/remaining/exceeded doğru | Finance integration + API tests | Geçti |
| Pasif kaynak | Yeni hareket için seçilemez/kullanılamaz | Choice'tan düşer; doğrudan istek 400 | Finance integration | Geçti |
| Ağ/timeout/401 | Secret ve iç hata gösterilmez | Güvenli hata, tek refresh/tek retry | `api_client_test.dart`, auth repository tests | Geçti |
| Validation/double submit | Geçersiz veya eşzamanlı ikinci submit yazmaz | Alan hatası ve controller kilidi | transaction/budget widget ve controller tests | Geçti |
| Temiz APK | Eski local session kalmaz | İlk açılış login ekranı | adb uninstall/install + UI Automator | Pixel 8 geçti |
| Transfer sınıflandırması | Hesaplar arası taşıma gelir/gider değildir | Kaynak -250, hedef +250; rapor ±0 | Domain/Application/API + gerçek SQL | Geçti |
| Kartta çifte gider | Kart ödemesi yeni tüketim değildir | 300 harcama, 100 ödeme; gider 300, borç 200 | API + gerçek SQL | Geçti |
| Ekstre dönemi | Kesim ve ödeme zamanları ayrılır | Önceki devir/dönem/kalan/status doğru | Domain/API + gerçek SQL | Geçti |
| Asgari ödeme | Oran karta aittir, tutarı sunucu hesaplar | %40 kartta 400 borç → 160 asgari; kesim sonrası ödeme asgariyi eritir | Domain/Application/API | Geçti |
| Güncel ekstre | Kesimi geçmiş en son dönem döner | 15 Mayıs → mayıs, 5 Mayıs → nisan; kesim yoksa `null` | API + Flutter | Geçti |
| Ekstreden ödeme | Ekstre kayıt değil, ödeme döneme bağlanmaz | Kısayol ödeme panelini kalan/asgari tutarla açar, alan düzenlenebilir | Flutter | Geçti |
| Gecikmiş yükümlülük | Onaylanmayan hareket sessiz kalmaz | Özette sayı ve en eski vade; gelir ve alacak sayılmaz; tutar toplanmaz | API + Flutter | Geçti |
| Planlanan satırın eylemi | Görülen yükümlülük yerinde onaylanabilir | `realize` tek dokunuş + onay; ödeme kendi ekranına yollar; engelli satırda buton kapalı | Flutter | Geçti |
| Borç faizi | Faiz gider/gelirdir ve adı vardır | Toplam ile kategori dağılımı birbirini tutar; faiz `Faiz ve finansman gideri` kovasında | Gerçek SQL | Geçti |
| Hedef modu görünür | Manuel katkı para taşımaz, ekran söyler | Kartta mod rozeti + açıklama; bakiye modunda hesap adı; katkı formunda uyarı | Flutter | Geçti |
| Faiz feed'de bölünmedir | Faiz ayrı kayıt değil | Borç taksidi tek satır; alt satırda faiz, ayrıntıda anapara/faiz; faizsizde satır yok | Flutter | Geçti |
| Dönem seçici yerleşimi | Çubuk satırı birebir kaplar | Genişlik = satır − 2×medium; en büyük yazı ölçeğinde taşma yok | Flutter | Geçti |
| Geçmiş sınırı | Liste tüm geçmişi çekmez | Pencere dışı satır gelmez; tavan aşılınca kırpılır ve `hasMore` bildirilir; `all` tavanı kaldırmaz | Application + gerçek SQL + Flutter | Geçti |
| Taksit/idempotency | Plan gelecektir; yalnız realize giderdir | 100 = 33,3333+33,3333+33,3334; retry tek kayıt | Domain/API/SQL + Pixel 8 | Geçti |
| Recurring idempotency | Aynı dönem ikinci kez üretilmez | İki generate çağrısı, tek occurrence | Domain/Application/API/SQL + Pixel 8 | Geçti |
| Recurring bitiş sınırı | 12 occurrence üreten plan 13'üncüyü üretmez; retry boş döner | Sayaç 12, plan pasif, sonraki tarih `null` | Domain/Application/API + migration/gerçek SQL | Geçti |
| Ay sonu ve pasif plan | 28/29/30/31 ile active sınırı korunur | Clamp/skip doğru; pasif plan üretmez | Domain/Application | Geçti |
| Upcoming birleşimi | Üç plan kaynağı doğru sınıflanır | Gecikmiş/bugün/yaklaşan; yabancı owner dışarıda | Application/API/gerçek SQL | Geçti |
| Gelişmiş rapor | Transfer/kart ödeme çifte sayılmaz | Net varlık, trend, sapma ve gelecek yük fixture ile eşit | Application/API/gerçek SQL | Geçti |
| Büyük veri | Kart sayısı sorgu patlaması üretmez | 5.000 hareket/20 kart, ≤30 reader ve <5 saniye | Gerçek SQL interceptor testi | Geçti |
| Erişilebilir grafik | Görsel olmadan aynı bilgi okunur | Semantics etiketi + görünür aylık metin listesi | Flutter widget + Pixel 8 | Geçti |
| Fiş analizi salt-okuma sınırı | Model çıktısı doğrudan finansal kayıt değildir | Owner kategorileriyle taslak; yabancı kategori yok; bütün owner finans tablo sayıları değişmez | `AnalyzeReceiptUseCaseTests`, `ReceiptEndpointTests`, gerçek SQL API testi | Geçti |

## Önerilen sonraki testler

- Fiziksel Android cihazda gerçek Wi-Fi/USB ve hardware-backed secure storage.
- Production signing/HTTPS tamamlandığında release APK üzerinde kurulum kapısı.
- İdempotency key eklendiğinde aynı transaction POST'un ağ seviyesinde
  tekrarına negatif integration testi.
- Daha geniş ekran, font scaling ve TalkBack ile manuel erişilebilirlik turu.

## Aşama 03 Grup 3 — tekrarlayan plan bitiş sınırı

| Kanıt | Kapsam |
|---|---|
| `RecurringTransactionTests.AdvanceAfter_OccurrenceLimitCompletesAndDeactivatesSchedule` | Sayaç sınırında plan pasifleşir, sonraki tarih temizlenir ve tamamlanmış plan yeniden açılamaz |
| `RecurringUseCaseTests.Generate_WithTwelveOccurrenceLimit_StopsAtTwelveAndRetryCreatesNothing` | 12 aylık plan 12 occurrence üretir; aynı ve daha ileri pencere retry'ı yeni satır açmaz |
| `RecurringEndpointTests.OccurrenceLimitedPlan_GeneratesTwelveThenCompletesAndRetryIsEmpty` | `occurrenceLimit` create/list sözleşmesinden geçer; cevap üretilen sayacı ve tamamlanmış durumu taşır |
| `MigrationHistoryTests.AddRecurringOccurrenceLimit_BackfillsBeforeChecksAndLeavesNoDefault` | Kolonlar → occurrence sayımı backfill'i → `NOT NULL` → CHECK sırası; kalıcı DEFAULT yok |
| `SqlServerPersistenceIntegrationTests.AddRecurringOccurrenceLimit_BackfillsExistingGeneratedCount` | Önceki şemadaki iki occurrence yeni sayaca gerçek SQL yükseltmesinde `2` olarak taşınır |

## Aşama 03 Grup 4 — planlanan yükümlülük ve gecikme

| Test | Neyi kanıtlıyor |
|---|---|
| `PlannedActivities_ProjectEveryKindWithReadinessAndNoDuplicates` (gerçek SQL, genişletildi) | İki yükümlülük yönü owner'ın kanonik projection'ına birer kez girer; yabancı owner dışarıda, gecikme/readiness güncel durumdan türetilir ve bütün yükümlülük satırları tek SQL komutunda okunur |
| `UpcomingPayments_ReadNarrowedSliceOfPlannedProjectionWithoutDrift` (gerçek SQL, genişletildi) | Ödenecek tek seferlik yükümlülük aynı kimlik/tutar/vadeyle yaklaşan ödemeye girer; tahsil edilecek yön ikinci sorgu kuralı üretmeden dışarıda kalır |
| `PlannedObligation_DropsFromCanonicalAndUpcomingViewsWhenSettled` (gerçek SQL, yeni) | Settlement yazıldığı anda kalıcı durum güncellemesi olmadan hem planlanan hem yaklaşan görünümden düşer |
| `PlannedFeed_ProjectsOpenOneTimeObligationsWithoutOwnerLeakage` (API, yeni) | Kablo türleri/eylemleri, nötr ödeme etkisi, kapsam filtresi ve pozitif-negatif owner izolasyonu |
| `planned_activity_test` + `dashboard_sections_test` (Flutter, genişletildi) | İki yükümlülük türü/eylemi parse edilir; tür filtresi iki yönü kapsar ve gecikmiş ödenecek yükümlülük mevcut Özet bandını besler |

## Aşama 03 Grup 5 — ödenmemiş fatura yazma akışı

| Test | Neyi kanıtlıyor |
|---|---|
| `ObligationEndpointTests` (API, yeni) | Ödenmemiş fatura gideri belge tarihinde tanır, hesabı değiştirmez, feed/net varlık raporuna girer; yabancı kategori/karşı taraf ve yabancı owner okuması reddedilir |
| `AdvancedReport_LargeFixtureStaysWithinQueryCountAndTimeBudget` (gerçek SQL, güncellendi) | Yükümlülük rapor dilimleriyle gelişmiş rapor en çok 60 sabit okuma komutunda kalır; sayı yükümlülük adediyle büyümez |
| `invoice_decision_page_test` (Flutter, genişletildi) | Belge tarihi ile son ödeme tarihi ayrı öneriler olarak yükümlülük formuna taşınır |
| `obligation_form_page_test` (Flutter, yeni) | Form hesap ve sıklık istemez; payable payload'ında ayrı `issueDate`/`dueDate`, kategori ve isteğe bağlı karşı taraf taşır; erişilebilirlik kapısını geçer |
| `bank_document_router_test` (Flutter, genişletildi) | “Henüz ödemedim” kardeş rotadaki yükümlülük formuna Navigator çakışması olmadan geçer |

## Aşama 03 Grup 6 — yükümlülük kapanışı ve Flutter

| Test | Neyi kanıtlıyor |
|---|---|
| `ObligationEndpointTests.UnpaidInvoice_RecognizesExpenseWithoutMovingCash_AndIsOwnerScoped` | Liste gecikmeyi türetir; kişiye bağlı yükümlülük cari bakiyeye girmez, toplamı `openPayableObligations` ile bilgi olarak döner (9 Ekim 2026; eskiden bakiyeye giriyordu); tekrarlanan settlement idempotenttir; hesap/net varlık/feed değişir, aylık gider değişmez; planlanan satır düşer; yabancı okuma/yazma reddedilir |
| `obligations_page_test` | Gecikmiş satır yalnız renkle değil etiketle görünür; hesap seçimiyle ödenir ve panel kapanır |
| `planning_feature_test` | `occurrenceLimit` ve üretilen sayaç açık DTO'da okunur; plan satırı sınır ilerlemesini gösterir |
| `AdvancedReport_LargeFixtureStaysWithinQueryCountAndTimeBudget` (gerçek SQL) | Settlement hesap etkisi eklendikten sonra gelişmiş rapor en çok 61 sabit okuma komutunda kalır; sayı kayıt adediyle büyümez |

## Aşama 03 Grup 6 eki — yükümlülüğün elle girişi ve planın bitiş tarihi

Aşama kapatılmadan önceki kod denetimi iki arayüz boşluğu buldu: yükümlülük
yalnız fiş okuma dalından açılabiliyordu ve plan formu bitiş tarihini sabit
boş gönderiyordu. İkisi de kapatıldı.

| Test | Neyi kanıtlıyor |
|---|---|
| `quick_add_test` (yeni durum) | `İşlem ekle` listesi `Ödenmemiş fatura` satırını taşıyor ve satır paranın bugün hareket etmediğini yazıyor |
| `bank_document_router_test` (yeni durum) | Yükümlülük rotası **önerisiz** açılıyor: başlık `Yükümlülük ekle`, hata ekranı yok, yön sorusu görünüyor |
| `obligation_form_page_test` (yeni durum) | Elle açılan form yönü soruyor; `Tahsil edilecek` seçilince kategori listesi gelir türüyle yeniden okunuyor ve istek `direction: receivable` gönderiyor |
| `obligation_form_page_test` (genişletildi) | Fiş dalında yön **sorulmuyor**: prefill yönü taşıyor, başlık `Ödenmemiş faturayı kaydet` kalıyor |
| `planning_feature_test` (yeni durum) | Plan formu bitiş tarihi ile tekrar sınırını **birlikte** gönderiyor; onay düğmesi metinle değil türle bulunuyor ki dil ayarı testi sessizce kırmasın |

## Aşama 03 Grup 7 — yedek v8

| Test | Neyi kanıtlıyor |
|---|---|
| `DataPortabilityTests.BackupV8_RoundTripsObligationsDueDatesAndOccurrenceLimits` (yeni) | Açık ve kapanmış yükümlülük, kapanışın hesabı ve tutarı, karşı taraf bağının hedef kullanıcının kendi kaydına yeniden bağlanması, cari borçlandırmanın vadesi (ve vadesizin `null` kalması), planın bitiş sınırı ile üretilen sayacı kayıpsız dönüyor; gecikme dosyadan değil geri yüklenen vadeden türüyor |
| `DataPortabilityTests.BackupBeforeObligations_IsRejectedAndWritesNothing` (yeni) | v7 dosyası `restore.unsupported_version` ile reddediliyor ve hedefe hiçbir şey yazılmıyor: o dosyada yükümlülük yok, yükseltmek gideri uydurulmuş bir aya ve tarafa yazmak olurdu |
| `DataPortabilityTests.Backup_ValidatesAndRestoresCompleteSyntheticGraphToEmptyOwner` (genişletildi) | Yazılan sürüm v8; sentetik graf yükümlülük ve settlement'ı da içeriyor ve entity sayımı ikisini de sayıyor |
| `SqlServerPersistenceIntegrationTests.DataPortability_RoundTripAndFailedRestoreAreAtomic` (genişletildi) | **Gerçek SQL**: geri yüklenen hesapta iki yükümlülük, bire bir bağlı tek settlement, vadeli bir borçlandırma ve sınırlı bir plan var; başarısız restore hâlâ atomik |
| `DataPortabilityEndpointTests` (güncellendi) | Uç noktanın doğrulama cevabı v8 raporluyor ve restore edilen entity sayısı doğrulananla aynı |

| `DataPortabilityTests.Backup_TamperedOccurrenceCountIsRejectedAndWritesNothing` (yeni) | Hash'i ve uzunluğu yeniden hesaplanmış, yalnız sayacı büyütülmüş dosya `restore.invalid_backup` ile hem doğrulamada hem restore'da düşüyor; hedefe hiçbir şey yazılmıyor |

Sayaç dosyadan kopyalanmadığı için sınırı dolmuş bir planı yedek üzerinden
yeniden üretir hâle getiren yol yoktur. Tutarsızlık **doğrulama adımında**
söylenir: doğrulama grafiği kuru olarak kurar, kullanıcı restore'a basmadan
önce dosyanın içeriğinin tutarsız olduğunu öğrenir.

## Aşama 04 Grup 8 — yedek v9 ve feed sözleşmesi

| Test | Neyi kanıtlıyor |
|---|---|
| `DataPortabilityTests.BackupV9_RoundTripsCashCountsAndPosSettlements` (yeni) | Kapatılmış ve duran sayım, sayımın fark hareketine **yeni** kimliğiyle bağlanması, yolda olan ve geçmiş tahsilat kayıpsız dönüyor; net tutar ile komisyon oranı dosyadan değil paradan çözülüyor |
| `DataPortabilityTests.BackupBeforeCashAndPos_IsRejectedAndWritesNothing` (yeni) | v8 dosyası `restore.unsupported_version` ile reddediliyor ve hedefe hiçbir şey yazılmıyor: boş dizi yazarak yükseltmek, elle girilmiş bir POS gelirini ikinci kez saydırabilirdi |
| `DataPortabilityTests.Backup_ValidatesAndRestoresCompleteSyntheticGraphToEmptyOwner` (genişletildi) | Yazılan sürüm v9; sentetik graf iki sayımı ve iki tahsilatı da içeriyor ve entity sayımı hepsini sayıyor |
| `SqlServerPersistenceIntegrationTests.DataPortability_RoundTripAndFailedRestoreAreAtomic` (genişletildi) | **Gerçek SQL**: geri yüklenen hesapta iki sayım (biri iptal), fark hareketine bağlı açık sayım, yolda ve geçmiş iki tahsilat var. Sayımlardaki filtreli tekil indeks geri yüklemede de geçiliyor |
| `FinancialActivityEndpointTests.Feed_ProjectsAPosSettlementAsSaleCommissionAndTransfer` (yeni) | Tek tahsilat feed'de üç satır: brüt gelir ve komisyon tahsilat gününde, net tutar geçiş gününde. Üçü de `canCancel:false`; kapsam filtresi yalnız geçiş satırını eliyor; yabancı kullanıcı hiçbirini görmüyor |
| `FinancialActivityEndpointTests.Feed_LeavesMoneyStillInTransitOutOfTheTransferRow` (yeni) | Geçmemiş tahsilatın geçiş satırı yok — feed hesabın almadığı parayı almış gibi göstermiyor; komisyonsuz tahsilatın komisyon satırı da yok |
| `activity_models_test` (yeni durum) | Sunucunun gönderdiği bütün kablo değerleri istemcide karşılanıyor. İstemcinin kendi listesini gezen eski döngü bu boşluğu göremiyordu: `obligation-settlement` sunucuda vardı, istemcide yoktu ve yükümlülüğünü ödeyen kullanıcının İşlemler sayfası `FormatException` ile açılmıyordu |

## Aşama 04 Grup 2 — gün sonu kasa sayımı (Domain)

| Test | Neyi kanıtlıyor |
|---|---|
| `CashCountTests.CashCount_IsAnObservation_NotAMovement` | Kayıtta `ExpectedBalance` ve `Difference` alanı **yok**; sayım tek başına düzeltme taşımıyor |
| `CashCountTests.Difference_IsDerivedFromTheBalanceItIsReadAgainst` | Fazla, eksik ve dengede üç durum doğru türetiliyor |
| `CashCountTests.Difference_FollowsTheBalanceWhenAMovementIsLaterCancelled` | **Aynı sayım**, beklenen bakiye değişince farklı fark veriyor — farkın saklanmadığının kanıtı |
| `CashCountTests.Difference_CarriesTheTypeAndAPositiveAmountForItsAdjustment` | Fazla gelir, eksik gider tarafında; düzeltme tutarı her zaman pozitif (`Money` sözleşmesi) |
| `CashCountTests.BalancedDifference_HasNoTypeAndNoAdjustmentAmount` | Sıfır farkın türü sorulamaz ve sıfır tutarlı düzeltme yazılamaz |
| `CashCountTests.CashCount_ProducesNoFinancialRecordWithoutAnExplicitConfirmation` | **Grubun çıkış ölçütü**: onaysız hiçbir finansal kayıt üretilmiyor |
| `CashCountTests.RecordAdjustment_IsIdempotentAndRefusesASecondDifferentRecord` | İkinci onay ikinci kayıt üretmiyor, ilk damga korunuyor; farklı kimlikle ikinci düzeltme reddediliyor |
| `CashCountTests.SecondCountOfTheSameDay_CancelsTheFirstInsteadOfOverwritingIt` | İkinci sayım öncekini iptal ediyor; eski gözlemin tutarı yerinde kalıyor |
| `CashCountTests.SupersedeWith_RefusesAnotherDayAnotherAccountOrItself` | Başka gün, başka hesap ve kendisi bir sayımı kapatamıyor |
| `CashCountTests.CancelledCount_IsIdempotentAndCannotRecordAnAdjustment` | İptal idempotent; iptal edilmiş sayım düzeltme yazamıyor |
| `CashCountTests.EmptyTillIsALegitimateCountButNegativeCashIsNot` | Sıfır sayım meşru; negatif ve dört basamağı aşan tutar reddediliyor |
| `CashCountTests.OnlyAnOwnedActiveCashAccountCanBeCounted` | Banka hesabı, pasif hesap ve başkasının hesabı sayılamıyor |
| `CashCountTests.CountDateCannotBeInTheFutureAndScopeIsRequired` | İleri tarihli sayım ve tanımsız kapsam reddediliyor; dünün sayımı meşru |
| `CashCountTests.Note_IsOptionalTrimmedAndBounded` | Not isteğe bağlı, kırpılıyor ve sınırı aşamıyor |

## Aşama 04 Grup 3 — POS tahsilatı (Domain)

| Test | Neyi kanıtlıyor |
|---|---|
| `PosSettlementTests.Settlement_RecognizesOnCollectionDayAndCarriesOnlyOnTransferDay` | **Grubun çıkış ölçütü**: tahsilat günü gelir brüt kadar tanınıyor ve hesap kıpırdamıyor; geçiş günü hesap net kadar artıyor ve brüt/komisyon değişmiyor — hiçbir şey ikinci kez sayılmıyor |
| `PosSettlementTests.Commission_IsReadBesideTheGrossAmountNotFoldedIntoIt` | Komisyon brüte eklenmiyor ve ondan düşülerek gizlenmiyor; net ile brüt ayrı okunuyor |
| `PosSettlementTests.CommissionFromRate_ResolvesTheAmountAndTheRateComesBackFromMoney` | Oran tutara çevriliyor, saklanmıyor ve paradan geri çözülüyor (ADR 0009'un aynı kararı) |
| `PosSettlementTests.CommissionFromRate_RefusesAnImpossibleRate` | Negatif oran, tamamı komisyon olan oran ve dört basamağı aşan oran reddediliyor |
| `PosSettlementTests.ZeroCommission_IsLegitimateAndCarriesNoExpenseCategory` | Komisyonsuz tahsilat meşru; gider kategorisi taşımıyor |
| `PosSettlementTests.CommissionAndItsCategoryAppearTogetherOrNotAtAll` | Komisyon ile gider kategorisi birlikte bulunuyor ya da hiç bulunmuyor |
| `PosSettlementTests.Commission_CannotBeNegativeOrConsumeTheWholeSettlement` | Negatif komisyon ve brütün tamamını yiyen komisyon reddediliyor |
| `PosDepositTests.DepositDate_CannotPrecedeASettlementOrSitInTheFuture` | Para satıştan önce ve gelecekte hesaba geçemiyor (2 Ekim 2026'dan beri geçişi yatış yazar; önceki `MarkTransferred_*` ve `TransferDate_*` testlerinin yerini aldı) |
| `PosSettlementTests.CancelledSettlement_LosesItsRecognitionAndLeavesTheRoad` | İptal tanımayı ve yoldaki tutarı birlikte kaldırıyor; iptal idempotent |
| `PosSettlementTests.TransitBalance_SumsOnlyTheNetOfWhatHasNotArrivedYet` | Yoldaki tutar yalnız bekleyenlerin **net** toplamı; geçmiş ve iptal olan sayılmıyor |
| `PosSettlementTests.TransitBalance_IsEmptyWhenNothingIsWaiting` | Bekleyen yokken toplam sıfır ve `HasMoneyInTransit` yanlış |
| `PosSettlementTests.PosMoneyArrivesInABankAccountAndTheSaleNeedsAnIncomeCategory` | Kasa, pasif hesap, başkasının hesabı ve gider kategorisi reddediliyor |
| `PosSettlementTests.ExpectedTransferDateMayBeInTheFutureButNotBeforeTheSale` | Beklenen geçiş günü gelecekte olabilir, satıştan önce olamaz; ileri tarihli tahsilat reddediliyor |
| `PosSettlementTests.Scope_IsRequiredAndDescriptionIsOptionalTrimmedAndBounded` | Kapsam zorunlu; açıklama isteğe bağlı, kırpılıyor ve sınırlı |

## Aşama 04 Grup 4 — kalıcılık, bakiye ve net varlık

| Test | Neyi kanıtlıyor |
|---|---|
| `SqlServerPersistenceIntegrationTests.PosSettlementAndCashCount_SeparateUsableBalanceFromNetWorth` (yeni, **gerçek SQL**) | **Grubun ölçütü**: net varlık ile kullanılabilir bakiyenin farkı tam olarak yoldaki tutar. Geçmiş tahsilat hesaba net giriyor, yoldaki girmiyor, iptal edilen hiç sayılmıyor; sayım hiçbir bakiyeye dokunmuyor; yabancı kullanıcı sıfır görüyor |
| `SqlServerPersistenceIntegrationTests.SecondOpenCashCountOfTheSameDay_IsRefusedBySql` (yeni, **gerçek SQL**) | Aynı gün ikinci **açık** sayımı filtreli tekil indeks reddediyor; domain yolu (öncekini iptal et) çalışıyor ve iki satır da kalıyor |
| `MigrationHistoryTests.AddCashCountsAndPosSettlements_CreatesEmptyTablesWithOwnerScopedGuards` (yeni) | Tablolar boş doğuyor (kolon ekleme yok, DEFAULT yok), sahiplik bileşik anahtarla bağlı, filtreli tekil indeks yerinde ve türetilenler (net tutar, oran, beklenen bakiye, fark) **kolon değil** |
| `MigrationHistoryTests.Migrations_FormTheExpectedChainAndMatchTheModel` (genişletildi) | Zincir yeni migration'la büyüdü ve model ile şema arasında fark kalmadı |
| `PosSettlementAndCashCount_SeparateUsableBalanceFromNetWorth` (genişletildi, **gerçek SQL**) | Satış tahsil edildiği gün tanınıyor: iki açık tahsilatın brütü gelire, komisyonları gidere giriyor; geçiş günü rapora hiçbir şey eklemiyor ve iptal edilen hiç görünmüyor. Komisyon kendi kategorisinde ayrı duruyor, eğilim de aynı tanımayı gösteriyor |
| `AdvancedReport_LargeFixtureStaysWithinQueryCountAndTimeBudget` (güncellendi) | POS önce iki (61 → 63), tanıma ile altı **sabit** sorgu daha ekledi (63 → 69); hiçbiri tahsilat adediyle büyümüyor |
| `dashboard_sections_test` (yeni durumlar) | Özet kartında `Yolda` satırı likit varlıktan ayrı duruyor, alt başlığı `Kartla gelecek` (5 Ekim 2026; önce `POS tahsilatı`), `Bloke` kelimesi hiç geçmiyor; beklenen gün bugünse ya da ilerideyse yalnız gün, geçmişse `gün · Gecikti` ve uyarı ikonu; yolda para yokken satır çizilmiyor; net varlık = likit + yolda − kart borcu + alacak − borç |

## Aşama 04 Grup 7 — kasa ve POS yazma uçları

| Test | Neyi kanıtlıyor |
|---|---|
| `CashCountEndpointTests.CashCount_RecordsNothingUntilTheDifferenceIsConfirmed` (yeni, API) | **Grubun ölçütü**: sayım yazıldıktan sonra bakiye ve aylık rapor kıpırdamıyor; onaydan sonra tek gider kaydı doğuyor, ikinci onay ikinci kayıt yazmıyor; yabancı kullanıcı ne okuyabiliyor ne onaylayabiliyor |
| `CashCountEndpointTests.SecondCountOfTheSameDay_SupersedesTheFirst` (yeni, API) | İkinci sayım öncekini iptal ediyor, ikisi de listede kalıyor ve günün ucu ikinciyi gösteriyor; geçmiş satırda fark yeniden hesaplanmıyor |
| `CashCountEndpointTests.Create_RejectsABankAccount` (yeni, API) | Banka bakiyesi elle sayılamıyor |
| `CashCountEndpointTests.Confirm_RefusesWhenTheCountMatchesTheExpectedBalance` (yeni, API) | Sayım tuttuğunda sıfır tutarlı bir kayıt yazılmıyor (`409`) |
| `PosSettlementEndpointTests.PosSale_RecognizesOnTheSaleDay_AndOnlyMovesCashWhenItTransfers` (yeni, API) | **Grubun ölçütü**: tahsilat günü gelir/gider yazılıyor ve hesap kıpırdamıyor; geçiş günü hesap net kadar artıyor ve rapora hiçbir şey eklenmiyor; yoldaki toplam sıfırlanıyor; tekrarlanan geçiş idempotent; yabancı kullanıcı sıfır görüyor ve yazamıyor |
| `PosSettlementEndpointTests.Create_RejectsCommissionSentAsBothAmountAndRate` (yeni, API) | Komisyon ya tutar ya oran; iki gerçek arasında sunucu seçim yapmıyor |
| `PosSettlementEndpointTests.Create_RejectsACashAccountAsTheDestination` (yeni, API) | POS parası bankaya geçiyor, tezgâhın çekmecesine değil |
| `cash_pos_feature_test.dart` — kasa repository/controller (yeni, Flutter) | Para string olarak korunuyor; sayım yalnız `cashRevision` yükseltiyor, farkın açık onayı feed/dashboard/bütçe/hesap/kasa hedeflerini bir kez yeniliyor |
| `cash_pos_feature_test.dart` — POS repository/controller (yeni, Flutter) | Brüt, komisyon ve net ayrı okunuyor; tahsilat dashboard/bütçe/kasayı, geçiş dashboard/hesap/kasayı yeniliyor ve feed Grup 8'e kadar bilerek değişmiyor |
| `cash_pos_feature_test.dart` — Kasa ekranı (yeni, Flutter) | `Gün sonu` ve `POS tahsilatları` 2.0× metin ölçeğinde taşmıyor; Android dokunma hedefi, adlandırma ve metin kontrastı kapıları geçiyor |

## Aşama 04 Grup 5 — profil ön ayarlı ana sekmeler

| Test | Neyi kanıtlıyor |
|---|---|
| `widget_test.dart` — işletme profili (genişletildi) | Dört ana hedefte üçüncü sekme `Kasa`; gerçek Kasa içeriğine açılıyor, `Bütçeler` görünmüyor ve `Diğer` altındaki kapısından açılabiliyor |
| `widget_test.dart` — kişisel profil (genişletildi) | Dört ana hedefte üçüncü sekme `Bütçeler`; gerçek bütçe içeriğine açılıyor, `Kasa` görünmüyor ve `Diğer` altındaki kapısından açılabiliyor |
| `more_page_test.dart` (güncellendi) | Kişisel ön ayarda `Kasa` satırı, `Kredi kartlarım` adlandırması, tek kart/ayırıcı yapısı ve erişilebilirlik kapısı korunuyor |

## Bilinen test boşlukları

- Fiziksel cihaz kanıtı yoktur; emulator kabulü bunun yerine sunulmaz.
- Backend transaction create henüz idempotency key taşımadığı için iki ayrı HTTP
  POST iki finans kaydı üretebilir. Bugünkü test yalnız istemci submit kilidini
  kanıtlar.
- CI pipeline ve `main` merge gate henüz yoktur. Kontroller yerel çalıştırılır;
  branch birleştirmeden önce aynı kalite komutları tekrar edilmelidir.
- Production release signing ve internet-facing deployment test edilmemiştir.

## Domain unit testleri

| Alan | Senaryo sayısı | Doğrulanan ana davranışlar |
|---|---:|---|
| Money | 7 | Pozitif tutar, TRY, değer eşitliği, toplama, null koruması |
| Account | 12 | Kimlik/sahiplik, ad uzunluğu/tür/currency, açılış bakiyesi ve aktif–pasif yaşam döngüsü |
| Category | 9 | Kimlik/sahiplik, ad uzunluğu/tür ve aktif–pasif yaşam döngüsü |
| BudgetTransaction | 19 | Sahiplik, aktiflik, tür uyumu, tarih/açıklama ve UTC idempotent iptal |
| MonthlyBudget | 20 | Gider kategorisi, dönem sınırı, iptal edilen hareketi dışlama, harcanan/kalan/aşılan tutar |
| RefreshSession | 9 | UTC yaşam döngüsü, hash uzunluğu, expiry, rotation, revoke ve reuse tespiti |
| Transfer | 6 | Farklı/aktif/aynı owner hesap, TRY, tarih ve idempotent iptal |
| CreditCard | 5 | Limit, kesim/ödeme günü 1–28, aktiflik, hesaplanan kullanılabilir limit ve 0–100 asgari ödeme oranı |
| Kart activity | 4 | Harcama/ödeme sahipliği, pasif kart ödeme davranışı ve idempotent iptal |
| Ekstre | 11 | Dönem sınırı, son ödeme tarihi, önceki devir, kalan, ödeme durumu; asgari tutarın orandan türemesi, yukarı yuvarlanması, ekstre borcunu aşmaması ve kalanın altında kalması |
| Taksit planı | 5 | 2–60 sınırı, dört ondalık bölme, son parçaya kalan ve realize yaşam döngüsü |
| Recurring plan ve occurrence | 16 | Sıklık, ay sonu, tarih aralığı, active durum, dönem anahtarı ve planned/realized yaşam döngüsü |
| Toplam | 187 | Debug test çalıştırmasında 187/187 başarılı |

Test projesi: `src/BusinessFinance.Domain.Tests`

## Application mimari testleri

| Alan | Senaryo sayısı | Doğrulanan ana davranışlar |
|---|---:|---|
| Bağımlılık yönü | 1 | Application yalnız Domain project reference'ı taşır ve dış paket içermez |
| Fiş taslağı doğrulama | 41 | Tutar ayırıcı çözümü (`847,50`, `1.234,56`, `1,234.56`, `1.234`, `847,5000`, `₺` ve `TL` ekli), sayı olmayan/negatif/aralık dışı tutarın düşürülmesi; ISO ve `gg.aa.yyyy` tarih, gelecek ve 10 yıldan eski tarihin düşürülmesi; ara toplam+KDV tutarlılığı ve yuvarlama toleransı (KDV yalnız bu denetimde okunur, taslağa taşınmaz); yabancı para biriminin `Suspect` yapılması; kategorinin yalnız kullanıcının kendi listesinden çözülmesi; modelin okunamadı dediği alanın hiç parse edilmemesi; hiç okunamayan fişin uydurulmuş değil boş taslak üretmesi |
| Fiş analiz use case'i | 12 | Kimliksiz, boş, sınır üstü ve gerçek uzunluğu uyuşmayan dosya; ortak denetçi reddi; PDF kapısı; çözülemeyen görsel; disabled/unavailable/provider-429/unreadable aktarımı; yalnız aktif owner gider kategorileri; tutarsız toplamın `Suspect` olması |
| Hesap oluşturma komutu | 3 | Current user sahipliği, Domain doğrulamasından sonra persistence, cancellation aktarımı |
| Hesap listeleme sorgusu | 6 | Pagination/filter/sort sözleşmesi, DTO eşleme, boş sonuç, cancellation ve geçersiz girdiler |
| Tek hesap okuma | 4 | Current-user sahipliği, DTO eşleme, NotFound, Unauthorized ve geçersiz ID |
| Hesap pasifleştirme | 4 | Sahiplik kapsamlı bulma/update, Domain davranışı, NotFound ve Unauthorized |
| Kullanıcı izolasyonu integration | 4 | A'nın B kaydını okuyamaması/değiştirememesi, kendi kaydı ve User/Admin girdisi bulunmaması |
| Sonuç ve hata sözleşmesi | 6 | Result invariant'ı, hata kod/türleri, validation, unauthorized ve duplicate conflict |
| Kayıt ve giriş use case'leri | 8 | Başarı, duplicate, parola politikası, genel credential hatası ve cancellation |
| Token yenileme ve çıkış | 8 | Rotation, expiry, revoke/reuse, pasif kullanıcı, bilinmeyen token ve idempotent logout |
| Transfer use case'leri | 5 | Current-user sahipliği, iki hesap doğrulaması, create/list/get/cancel |
| Kart/ekstre/taksit use case'leri | 10 | Limit/borç, activity, projection, idempotent plan, atomik realize; oran gönderilmediğinde oluşturmada varsayılan, güncellemede mevcut oranın korunması |
| Recurring/upcoming/advanced report | 16 | Current-user plan üretimi/onayı, bounded tarih girdileri, üç kaynaklı feed ve rapor orkestrasyonu |
| Toplam | 191 | Release test çalıştırmasında 191/191 başarılı |

Test projesi: `src/BusinessFinance.Application.Tests`

## Infrastructure güvenlik testleri

| Alan | Senaryo sayısı | Doğrulanan ana davranışlar |
|---|---:|---|
| Identity modeli ve sınır | 6 | GUID kimlik, UTC zaman, aktiflik, düz parola alanı bulunmaması ve Domain bağımsızlığı |
| Identity kayıt ve giriş | 8 | Hashing, parola politikası, normalizasyon, duplicate, geçerli/geçersiz ve pasif kullanıcı girişi |
| Aktif kullanıcı ID sorgusu | 2 | Aktif kullanıcının dönmesi ve pasif kullanıcının reddedilmesi |
| JWT ve refresh üretimi | 4 | İmza/issuer/audience/claim'ler, süre, rastgelelik, hash ve signing key alt sınırı |
| EF Core/Identity persistence modeli | 3 | SQL Server provider ve EF store DI, Identity tabloları/unique email index'i, eksik connection string reddi |
| Finans/session mapping'leri | 9 | Finans ve planlama tabloları, recurring/occurrence rowversion, composite sahiplik FK'leri ve owner-scoped index'ler |
| Migration tekliği ve model eşitliği | 1 | Tek `InitialCreate`, `HasPendingModelChanges` yok, 27 tablo / 65 indeks / 81 check / 58 FK / 11 unique sayımı ve finansal kuralı taşıyan adlandırılmış kısıt-indeksler |
| Gerçek SQL persistence | 35 | Önceki senaryolar + recurring/upcoming/advanced report, attachment/import/debt/savings kapsamları, owner izolasyonu ve 5.000 hareket/20 kart performans sınırı |
| Fiş görüntüsü ön işleme | 10 | EXIF rotasyonun piksele işlenmesi, uzun kenar ölçekleme, koşullu kontrast (karanlık kalkıyor, aydınlık dokunulmuyor), PNG→JPEG, bozuk içeriğin istisna değil `Reject` dönmesi, pass-through varyantının byte'ları değiştirmemesi |
| Gemini fiş okuyucu | 21 | Anahtar yokken hiç istek çıkmaması, `status != completed` yorumları, bozuk/JSON olmayan/düzyazı yanıt, `number` tipinde tutarın string taşınması, boş alanın `null` olması, kategori sentinel'ı, adımlara bölünmüş metnin birleşmesi, 429'un retry edilmemesi, 5xx'te tek retry, çift timeout, anahtarın URL'ye sızmaması, sağlayıcı etkileşim kaydının `store=false` ile kapatılması, kategori enum'unun kullanıcı listesiyle sınırlı olması, token maliyetinin raporlanması. **Hepsi sahte HTTP handler ile; gerçek ağ çağrısı yok** |
| Gemini canlı sözleşme | 1 | Çizilerek üretilen sentetik fiş görseliyle gerçek çağrı: `completed` dönüyor, alanlar parse ediliyor, token maliyeti raporlanıyor, kategori ve ödeme ipucu kapalı kümenin dışına çıkmıyor. `BUSINESS_FINANCE_GEMINI_TEST_KEY` yoksa **açık skip** |
| Toplam | 130 | Gerçek SQL bağlantılı Release testinde 129/129 başarılı; yalnız secret isteyen Gemini canlı sözleşme testi açık skip |

Test projesi: `src/BusinessFinance.Infrastructure.Tests`

Manuel sağlayıcı ölçümü test paketinin parçası değildir. 30 sentetik fişlik,
resume ve fiziksel kota kapılı koşum `src/BusinessFinance.ReceiptMeasurement`
projesindedir; yöntem ve tarihli sonuçlar
[`receipt-measurement.md`](receipt-measurement.md) belgesindedir.

## API sözleşme ve güvenlik testleri

| Alan | Senaryo sayısı | Doğrulanan ana davranışlar |
|---|---:|---|
| Pipeline ve DI | 2 | Güvenli 500 ProblemDetails, `AnalyzeReceiptUseCase` dahil use case kayıtları |
| Auth HTTP akışları | 7 | Register/login, duplicate, parola, rotation/reuse, logout, 429 |
| Development OpenAPI | 1 | Auth, finans, planlama ve fiş analizi path-metot/response sözleşmelerinin doğrulanması |
| Current-user claim sınırı | 5 | Geçerli sub GUID ve eksik/bozuk/boş claim reddi |
| Secret yapılandırması | 2 | appsettings içinde JWT signing key ve connection string bulunmaması |
| Hesap HTTP ve izolasyon | 9 | 201/400/401/409, pagination/filter/sort, iki kullanıcı ayrımı |
| Transaction contract/query | 11 | 401/200, sekiz filtre hatası, binding formatı ve boş owner-scoped sayfa |
| Finansal yazma HTTP | 3 | Açılış+hareket-iptal bakiyesi, owner-scoped varsayılan kategoriler, çapraz kullanıcı/pasif/tür uyumu reddi |
| Sorgu/bütçe/rapor HTTP | 3 | Ay sınırı ve deterministik sıra; bütçe kullanım/aşım/güncelleme; iptal ve başka kullanıcı verisini dışlayan rapor |
| Bozuk JSON sözleşmesi | 1 | Boş 400 yerine request.invalid_format ProblemDetails |
| Gerçek SQL API akışı | 1 | Register/login, account, hazır category, expense transaction, monthly budget ve report zinciri |
| Finans HTTP | 13 | Transfer/izolasyon, kart CRUD, charge/payment, ekstre, güncel ekstre ucu (sahiplik dâhil), asgari ödeme alanları, 100 üstü oran reddi ve idempotent taksit realize |
| Planlama HTTP | 4 | Recurring create/generate/realize, upcoming sınıflandırma ve advanced report money-string sözleşmesi |
| Fiş analizi HTTP | 9 | Auth 401; JPEG/PNG, magic byte ve 5 MiB kapıları; owner kategori pozitif/negatif; provider hata statüleri; kullanıcı-partition'lı 429; InMemory ve gerçek SQL'de analiz sonrası owner finans satırlarının değişmemesi; sağlayıcı sahte, ağ yok |
| Toplam | 117 | Gerçek SQL bağlantılı Release API testinde 117/117 başarılı |

Test projesi: `src/BusinessFinance.Api.Tests`

## Flutter unit ve widget testleri

| Alan | Senaryo sayısı | Doğrulanan ana davranışlar |
|---|---:|---|
| Config ve network | 10 | Base URL doğrulaması, bearer, ProblemDetails, timeout, güvenli hata ve tek 401 retry |
| Auth ve route guard | 21 | DTO/service/repository, rotation, secure session, form ve üç durumlu redirect akışı |
| App shell ve ortak durum | 6 | Telefon/geniş ekran, tema, semantics, retry ve büyük metin |
| Hesap ve kategori | 7 | DTO/repository, empty/unauthorized, form validation ve çift submit kilidi |
| İşlem ve bütçe | 9 | Query/body sözleşmesi, filtre/pagination, iptal, aylık state, aşım ve form davranışı |
| Dashboard ve para | 4 | String-money biçimi, input normalizasyonu, backend toplamları ve 2× metin ölçeği |
| Transfer/kart/taksit | 20 | Açık DTO para tipi, request body, 401/double-submit, form validation; kart özetindeki ekstre manşeti, kesim gelmemiş kart, ödenmiş ekstre, toplanabilir hesap özeti, ödeme tutarının önceden doldurulması asgari ödeme oranı formu ve özet kutusunun en yoğun hâlinin (ekstre + altı eylem) en büyük yazı ölçeğinde taşmaması |
| Planlama ve gelişmiş rapor | 4 | DTO/query/PATCH sözleşmesi, unauthorized/stale ayrımı, grafik Semantics ve görünür metin alternatifi |
| Toplam | 498 | `flutter test` çalıştırmasında 498/498 başarılı |

Test klasörü: `mobile/business_finance_mobile/test`

## Flutter gerçek API integration testi

| Alan | Senaryo sayısı | Doğrulanan ana davranışlar |
|---|---:|---|
| Android emulator smoke | 1 | Gerçek SQL/API ile register, login, hesap oluşturma, gider kaydı ve dashboard bakiye zinciri |
| Auth kabul | 1 | Restore, refresh rotation, eski token reddi, logout temizliği ve A/B izolasyonu |
| Finans kabul | 1 | Gelir/gider matematiği, dört filtre, bütçe, iptal, pasifleştirme ve A/B izolasyonu |
| Finans kabul | 1 | Transfer, kart harcama/ödeme, ekstre, plan create ve item realize retry idempotency |
| Planlama kabul | 1 | Recurring create, çift generate/tek occurrence, upcoming, realize ve advanced report |
| Toplam | 5 | Pixel 8 emulatoründe her senaryo bağımsız gerçek API penceresinde 5/5 başarılı |

Test klasörü: `mobile/business_finance_mobile/integration_test`

## Kalite kontrolleri

- Release Domain testleri: 128/128 başarılı
- Release Application testleri: 77/77 başarılı
- Release Infrastructure testleri: gerçek SQL ile 68/68 başarılı
- Release API testleri: gerçek SQL ile 73/73 başarılı
- Release solution build: 0 hata, 0 uyarı
- Release backend toplamı: resmi .NET SDK container'ında gerçek SQL ile 346/346 başarılı,
  skip yok
- `dotnet format --verify-no-changes`: Başarılı
- `git diff --check`: Başarılı
- NuGet vulnerability denetimi: Bütün projelerde bilinen açık bulunmadı
- Secret kalıp taraması: Özel anahtar, account key ve shared signature bulunmadı
- Flutter format: kaynak/test kapsamındaki 83 dosyada değişiklik gerektirmedi
- Flutter analyze: Sorun bulunmadı
- Flutter unit/widget testleri: 71/71 başarılı
- Flutter gerçek API emulator integration testleri: smoke 1/1; auth 1/1;
  finance 1/1; kart/transfer 1/1; planning 1/1 başarılı
- Android debug APK build: Başarılı

## Bilinen ortam engeli

Windows Uygulama Denetimi bazı çalıştırmalarda üretilen assembly'leri
`0x800711C7` ile engelliyor. Güvenlik politikası değiştirilmedi. Aynı
kaynak, repository salt bind mount edilerek resmi `.NET SDK 10.0` Linux
container'ında çalıştırıldı. Devralınan tabanın finalinde Compose SQL bağlantısıyla Domain
128/128, Application 77/77, Infrastructure 68/68 ve API 73/73 olmak üzere
346/346 geçti. Migration, constraint, yarış, backup round-trip ve SQL-backed
finans HTTP akışları doğrulandı. API executable wrapper'ı
entegrasyon kabulünde yine policy tarafından engellendi; aynı derlenmiş API DLL'i
`dotnet` hostuyla loopback üzerinde çalıştırıldı.

## Ertelenen test katmanları

- Fiziksel Android cihazda auth ve işlem ekleme akışı; cihaz bulunmadığı için
  yerel MVP kapısında Pixel 8 emulatorü kullanıcı onayıyla kabul edildi
- Geniş gerçek ekran ve erişilebilirlik servisleriyle manuel kontrol

## Import, attachment ve restore test kapsamı

| Katman | Yeni kanıt |
|---|---|
| Domain | Import/debt/goal invariant'ları, dört ondalık plan ve kaynak dışlama |
| Application | Atomik confirm, row sınırı/concurrency mapping, auth ve restore hataları |
| Infrastructure | CSV parser, migration geçmişi, fingerprint/duplicate, SQL yarışları, schema v2 round-trip, attachment composite FK |
| API | CSV stage/map/confirm, duplicate kararı, export/restore, debt/goal/attachment owner izolasyonu ve body sınırları |
| Flutter | Multipart+binary network, controller stale/mutation, beş sekmeli veri araçları widget'ı |

### Frontend kabul sonrası UX otomasyonu — 14 Ağustos 2026

- Kararlı ProblemDetails kodundan Türkçe auth/authorization mesajı eşleme,
  yanlış parola özelinde bağımsız network testiyle doğrulandı.
- CSV import sonucu içe aktarılan/atlanan/hatalı sayaçları controller testinde;
  ayrı `Cihaza kaydet` eylemi enjekte edilen sahte file saver ile widget testinde
  doğrulandı.
- CSV, finans JSON ve backup metadata/önizleme modeli üç bağımsız testle
  doğrulandı; backup payload metni UI önizlemesine verilmedi.
- Hedef testler 24/24, bütün Flutter paketi 102/102 geçti. `flutter analyze`
  temiz ve Android debug APK build başarılıdır. Native `ACTION_CREATE_DOCUMENT`
  akışının gerçek dosya oluşturması Pixel 8 manuel kabulünde açık kalır.

### CSV eşleme profilleri ve export/import sınırı — 14 Ağustos 2026

- Türkçe profilin `Tarih`/`Tutar`/`Açıklama`, `dd.MM.yyyy` ve virgül ondalık;
  İngilizce profilin `date`/`amount`/`description`, `yyyy-MM-dd` ve nokta ondalık
  ayarlarını API alanlarına çevirmesi pure unit testlerle doğrulandı.
- Boş isteğe bağlı açıklama ve referans kolonlarının request'e eklenmediği test
  edildi; bu sayede olmayan bir header yanlışlıkla zorunlu hâle gelmiyor.
- Uygulamanın sabit transaction export header'ı ayrı testte tanınıyor; normal
  Türkçe banka CSV'si yanlış pozitif üretmiyor. Böylece `type` kolonundaki yön
  bilgisinin signed-amount importer tarafından yanlış yorumlanması engelleniyor.
- Bu eklerle hedef testler 28/28, bütün Flutter paketi 106/106 geçti ve
  `flutter analyze` temizdir. Profil seçimi ile engel dialogunun Pixel 8 manuel
  kabulü checklist'te `[~]` olarak açık kalır.

Devralınan taban için final kalite kapısı 11 Ağustos 2026 tarihinde tamamlandı:

- Domain 128/128, Application 77/77, Infrastructure 68/68 ve API 73/73;
  toplam 346/346, skip yok
- Infrastructure gerçek SQL testleri geçici benzersiz veritabanları, API SQL
  kabul testleri migration uygulanmış yerel `BusinessFinance` veritabanını kullandı
- Release solution build 0 hata/uyarı ve `dotnet format --verify-no-changes`
  başarılı
- Flutter format/analyze temiz, unit/widget testleri 71/71 ve debug APK başarılı
- Fiziksel Android cihazda picker/share manuel kabulü çalıştırılmadı; yayın
  öncesi kapıda açık kalır

## Tasarım sistemi test kapsamı

### Token ve kontrast kapısı

- `test/core/theme/app_finance_colors_test.dart`: beş finans rolünün
  (`income`, `expense`, `neutral`, `planned`, `cancelled`) yüzey üzerindeki
  metin rengi, aydınlık ve karanlık temada üç yüzeye karşı (`surface`,
  `surfaceContainerLow`, `surfaceContainerHighest`) WCAG AA 4.5:1 eşiğini
  geçmelidir. Chip çiftleri (`on*Container` / `*Container`) aynı eşikle,
  chip zemininin yüzeyden ayırt edilebilirliği ayrıca ölçülür.
- Kontrast **hesaplanarak** doğrulanır (`test/helpers/contrast.dart`, WCAG 2.1
  bağıl parlaklık); gözle onay veya golden görüntü kullanılmaz.
- Kapı kurulduğunda kodda duran ham renklerin hiçbiri eşiği geçmiyordu:
  `Colors.green.shade700` karanlık kartta 4,16:1 ve aydınlık kartta 3,72:1,
  `Colors.deepPurple.shade400` karanlık kartta 3,28:1, `Colors.green`
  aydınlık yüzeyde 2,65:1.
- Renklerin birbirinden *ayırt edilebilirliği* sayısal olarak test edilmez:
  kontrast oranı parlaklık farkını ölçer, ton farkını değil ve renk körlüğünde
  yeşil/kırmızı ayrımı hiçbir ölçütle garanti edilemez. Bunun yerine rollerin
  aynı token'a düşmediği doğrulanır; gerçek koruma "hiçbir bilgi yalnız renkle
  taşınmaz" kuralıyla ikon + metinden gelir ve widget katmanında test edilir.
- `AppFinanceColors.of()` uzantı yoksa `FlutterError` atar; sessiz varsayılana
  düşüş testle engellenir.

### Pencere sınıfı ve yerleşim

- `test/core/theme/app_breakpoints_test.dart`: eşik değerlerinin hangi sınıfa
  girdiği ve `context.windowSize`'ın genişlikten doğru sınıfı okuması.
- `test/widget_test.dart`: shell üç pencere sınıfında sırasıyla
  `NavigationBar`, daraltılmış `NavigationRail` ve `extended: true` ray kurar;
  geniş ekranda sayfa içeriği 720 dp sınırını aşmaz.
- `test/core/widgets/app_content_width_test.dart`: sınırın altında şeffaftır,
  üstünde sınırlar ve ortalar.
- `test/core/widgets/app_adaptive_sheet_test.dart`: compact'ta `BottomSheet`,
  medium ve expanded'da `Dialog`; dialog içeriği 720 dp'yi aşmaz ve her iki
  kademede de sonuç değeri çağırana döner.
- `test/core/widgets/app_responsive_grid_test.dart`: sütun sayısı eşikleri ve
  gerçek yerleşim genişlikleri. Eski elle hesabın 700 dp üstünde her zaman iki
  sütunda kalması bu testle regresyona kapatıldı.

### Ölçüm tuzağı (yazılırken iki kez düşüldü)

Sarmalayıcı widget'ların kök kutusu (`Align`, `Dialog`) tanım gereği tam
genişliği kaplar; genişlik sınırını içerideki kutu uygular. Bu testlerde
ölçülen daima **sınırlanan içeriktir**, sarmalayıcı değil. Sarmalayıcı
ölçülürse test geçmez ya da geçse bile yanlış şeyi ölçer.

### Adaptif panellerde kapsam kaybı riski

Flutter'ın varsayılan test ekranı 800 dp'dir, yani `expanded` sınıfına düşer.
Ekran boyutu ayarlamayan bir panel testi, panel adaptif hale geldiği anda
sessizce yalnız dialog yolunu sürmeye başlar ve telefonun asıl yolu olan bottom
sheet hiç test edilmez. `QuickAddLauncher.show` testinde tam olarak bu oldu ve
test iki kademede birden çalışacak biçimde parametrelendi. Yeni panel testleri
genişliği açıkça vermelidir.

### Ortak bileşen testleri (Grup 3)

- `app_money_text_test.dart`: işaret kuralı (nötr hareket işaret almaz),
  her etkinin kendi finans token rengini alması, karanlık temada karanlık
  paletten okuması, iptal edilmiş tutarın etkiden bağımsız nötrleşmesi,
  sabit genişlikli rakam ve ekran okuyucu cümlesi.
- `app_status_chip_test.dart`: rozetin ikon **ve** metni birlikte taşıması,
  ton başına container çifti ve 2.0x metin ölçeğinde taşmama.
- `app_submit_button_test.dart`: istek uçarken ikinci dokunuşun yutulması,
  bitince yeniden basılabilmesi, dışarıdan yönetilen meşguliyet ve kaçan
  hatanın hem bildirilmesi hem kilidi açması.
- `app_confirm_dialog_test.dart`: onay, vazgeçme ve barrier ile kapatmanın
  onay sayılmaması.

Bileşenler tema uzantısını okuduğu için test harness'ı `AppTheme.light()` ya
da `AppTheme.dark()` vermek zorundadır. `AppFinanceColors.of()` uzantı yoksa
sessiz varsayılana düşmez, hata verir; bu sayede temasız bir harness sessizce
yanlış renk üretmek yerine testi düşürür.

### Yapısal tasarım kapısı (Grup 4)

`test/architecture/design_tokens_test.dart` kaynak kodu tarar. Bu kurallar tek
tek widget testleriyle korunamaz: kural "hiçbir ekran kendi rengini/boşluğunu
uydurmasın"dır, yani ihlal her zaman henüz testi olmayan **yeni** bir dosyada
ortaya çıkar. Backend'de mimari testlerin katman bağımlılıklarını koruduğu
mantığın Flutter tarafındaki karşılığıdır.

| Kural | Gerekçe |
|---|---|
| Ham Material renk sabiti yok (`Colors.transparent` hariç) | Karanlık temaya tepki vermez ve kontrast kapısından geçmez |
| Boşluklar `AppSpacing` adlarından gelir | Sayı sayı uydurulan boşluk ekranlar arası görünür tutarsızlık üretir |
| Ekran genişliği doğrudan karşılaştırılmaz | Aynı kavramın iki eşiği (720/700) ekranları farklı davrandırmıştı |

Yorum satırları kural dışıdır; bu kararların nedenini anlatan yorumlar
yasaklanan ifadeyi örnek olarak yazar. Grafik/boş durum kutusu gibi yerleşim
yükseklikleri (`SizedBox(height: N, child: …)`) boşluk sayılmaz ve ölçeğe
zorlanmaz.

Kapının çalıştığı, üç ihlali birden içeren geçici bir dosyayla doğrulandı;
üçü de dosya ve satır numarasıyla raporlandı.

### Erişilebilirlik kapısı (Grup 5)

`test/helpers/accessibility.dart` üç yardımcı sunar ve sekiz ana ekranda
uygulanır (Özet, İşlem akışı, Bütçeler, İşlemler, Kartlar, Planlama, Veri
Araçları, Giriş):

- `pumpAtLargestTextScale` — Android'in en büyük ayarına karşılık gelen 2.0×
  ölçekte çizer.
- `expectNoOverflow` — `RenderFlex overflowed` bir exception olarak raporlanır;
  sessizce geçmemesi için açıkça tüketilip iddia edilir.
- `expectMeetsAccessibility` — `androidTapTargetGuideline` (48 dp dokunma
  hedefi), `labeledTapTargetGuideline` (adsız ikon butonu yok) ve
  `textContrastGuideline`. Ayrı kural yazılmadı; asıl kaynak platform
  kılavuzudur.

Kapı kurulduğunda dört gerçek taşma buldu ve hepsi aynı desendi: bir metin iki
buton arasında esnek değildi. Bütçeler 82 px, Özet 36 px, Planlama 152 px
taşıyordu; Planlama'nın rapor sekmesindeki ikinci ay seçici de aynı hatayı
taşıyordu. Bazı ekranların 2.0× ölçekte çalışan testi zaten vardı, ama taşmayı
iddia eden bir kontrol yoktu — ölçekte çizmek ile ölçekte doğru çizildiğini
doğrulamak aynı şey değildir.

Yeni bir ekran eklendiğinde bu kapı da eklenir; aksi hâlde ekran ölçek ve
kontrast kurallarının dışında kalır.

## Form paneli ve seçici test kapsamı

### Panel kapanışı — gerçek bir çökmeyi kapatan regresyon

`test/features/data_tools/data_tools_feature_test.dart` içindeki iki test
(`borç paneli vazgeçildikten sonra kırılmaz`, `borç paneli kaydettikten sonra
kırılmaz`) paneli açar, alanları doldurur ve **kapanışı sonuna kadar sürer**
(`pumpAndSettle`), ardından `tester.takeException()`'ın null olduğunu iddia
eder.

Testler yazıldıktan sonra eski `data_tools_page.dart` geri konularak
çalıştırıldı ve ikisi de düştü:

```text
A TextEditingController was used after being disposed.
'_dependents.isEmpty': is not true.   (framework.dart:6268)
```

Bu, kullanıcının cihazda gördüğü kırmızı ekranın aynısıdır. Sebep, panellerin
`await showDialog` döner dönmez controller'ı bırakmasıydı; o `await`
`Navigator.pop` anında döner, kapanma animasyonu daha bitmemiştir.

Mevcut testler bunu yakalamıyordu çünkü hiçbiri paneli **kapatmıyordu**:
doğrulama testi panel açıkken bitiyordu.

### Bileşen sözleşmeleri

| Test | Neyi sabitler |
|---|---|
| `test/core/widgets/app_form_sheet_test.dart` | Başlık ve iki eylem her zaman var; gönderim `null` dönerse panel açık kalır; vazgeçmek sonuç üretmez; üçüncü eylem kendi sonucunu döndürür; gönderim yokken buton devre dışı; kapanış sonrası hata yok |
| `test/core/widgets/app_date_field_test.dart` | Tarih alanı `InputDecorator` kullanır (metin alanlarıyla aynı dekorasyon), değer yokken durumunu söyler, seçilen günü `yyyy-MM-dd` olarak bildirir, 2.0× ölçekte erişilebilirlik kapısını geçer |
| `test/widget_test.dart` | `MaterialLocalizations` Türkçedir (`okButtonLabel == 'Tamam'`); delege düşerse Material metinleri sessizce İngilizceye dönerdi |

### Liste satırında kategori

`test/features/activities/activity_feed_page_test.dart` iki davranışı sabitler:
kullanıcı serbest metin yazdığında kategori alt satırda kalır ve başlık tek
satıra sınırlanır; kayıt adı zaten kategori adıysa kategori tekrar yazılmaz.

### Borç formu alanları

`borç paneli seçilen tarihleri ve notu gönderir` testi isteğe `startDate`,
`firstDueDate` ve `description` alanlarının gerçekten girdiğini doğrular. Eski
form ilk ikisini `today` sabitliyor, üçüncüsünü hiç göndermiyordu.


## Sekme başına taşma kapısı — geçen ama yanlış şeyi ölçen test

Veri Araçları'nın erişilebilirlik kapısı sayfayı yalnız ilk sekmesinde
çiziyordu; kalan dört sekme hiç ölçülmüyordu. Kullanıcı `Belgeler` sekmesinde
`RenderFlex overflowed` hatası gördü.

Sekme başına ölçen ilk deneme de geçti ve bu daha tehlikeliydi: sekme çubuğu
kaydırılabilir olduğu için 2.0× yazı ölçeğinde sondaki sekmeler görünür alanın
dışında kalıyor, `tester.tap` sessizce ıskalıyor ve test beş sekme için de ilk
sekmeyi ölçüyordu.

Düzeltilmiş kapı üç şey yapıyor:

1. `tester.ensureVisible` ile sekmeyi görünür alana getiriyor,
2. sekmeye özgü bir işaretin göründüğünü **ayrıca** iddia ediyor
   (`reason: '… sekmesine gerçekten geçilmedi.'`),
3. `Belgeler` sekmesinde bir işlem seçiyor — taşma ancak seçici, seçili öğenin
   metnini çizince ortaya çıkıyor.

Sahte veri de gerçeğe yaklaştırıldı: işlem açıklaması ve belge dosya adı artık
gerçekte olabilecekleri kadar uzun. Kısa örnekler (`Lunch`) taşmayı
gizliyordu — sahte verinin kısa olması, testin geçmesinin sebebiydi.

Kapı `isExpanded` geri alınarak doğrulandı: 1717 px taşmayla düştü.

## Borç test kapsamı

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Anüite iki yön | `AmortizationScheduleTests` | Oran 0, n=1, n=360, üst sınır; gidiş-dönüş toleransı; taşma yerine `1/(1+i)` çarpanı |
| Basit faizden ayrım | `AnnuityCostsLessThanSimpleInterest` | 300/%10/3'te 305,0138 < 307,50; iki model karışırsa düşer |
| Kaynak invariant'ı | `DebtAgreementTests` | İki kaynak dolu / hiçbiri dolu / alacakta gider / gelir kategorisi — dördü de reddedilir |
| SQL check constraint'i | `MigrationHistoryTests` | `CK_DebtAgreements_Source`, `CK_DebtInstallments_Split` ve ayrım kolonlarının nullable olması |
| Açılış aritmetiği | `DebtPayment_ConcurrentWriters…` | 1000 + 300 açılış − 400 taksit = 900 (eskiden 600 diyordu) |
| Faiz gideri | `LegacyInstallmentWithoutSplit…` | Ayrım doluyken 100 gider; `null` olunca 0 ve bakiye değişmez |
| Sorgu bütçesi | `AdvancedReport_LargeFixture…` | 44 komut sınırı; borç başına sorgu yüzlere çıkarırdı |
| Açılış tamamlama | `RecordDebtOpeningUseCaseTests` | Tek kez çalışır, ikincisi conflict; yabancı borç 404 |
| API sözleşmesi | `DebtEndpointTests` | Toplam↔oran çevirimi, çelişki reddi, `unrecorded` gönderilemez, taksit ayrımı |
| Flutter form | `data_tools_feature_test` | Kaynağa göre alan değişimi, tek maliyet alanı, kayıtsız açılış notu ve tamamlama |

**İki tuzak yeniden çıktı ve yeniden kayda geçti.** Borç panelinin alanları
varsayılan 800×600 test yüzeyine sığmıyor: `enterText` görünmeyen alanda
çalışır, `tap` sessizce ıskalar. Test yüzeyi büyütülmeden yazılan bir sürüm,
açılır listeyi hiç açmadan "geçiyordu". Kaynak alanına ayrıca bir `Key`
verildi; alanı sırasına göre bulmak, araya yeni bir alan eklendiğinde sessizce
başka bir alanı ölçmeye başlar.

## Yön, belge türleri ve belge başına dallanma

| Ne kanıtlanıyor | Nerede | Nasıl |
|---|---|---|
| Kapı matrisi: her (belge türü × niyet) kombinasyonu | `AnalyzeReceiptUseCaseTests` | Teori; tanınmayan değer reddeden tarafa düşüyor |
| Belge seviyesi retler yönden bağımsız | aynı | İade fişi hem gelir hem transfer niyetinde `refund_document` döndürüyor — **sıra hatası önce yeniden üretildi** |
| `bank_slip` üç banka türünü de okuyor | aynı | Teori; alışveriş belgesi `not_a_bank_slip` ile reddediliyor |
| İade eşleşmesi sahibine kapsamlı | `ReceiptEndpointTests` | Gerçek SQL: başka kullanıcının aynı harcaması eşleşmiyor |
| Kısmi iadenin kalanı sunucuda hesaplanıyor | aynı | 200 iade / 847,50 harcama → `remainingAmount = 647.5000` |
| Harcamadan büyük iade eşleşmiyor | aynı | Aritmetiği tutmayan aday sunulmuyor |
| Vade tarihi belgenin tarihinin yerine geçmiyor | `ReceiptDraftValidatorTests` | Gelecek vade korunuyor, `purchasedAt` değişmiyor |
| Taksit sayısı yalnız 2–360 | aynı | Teori: `1`, `0`, `400`, `üç`, `3 TAKSİT` → `null` |
| Ücret ana kayıtla aynı kaynağa yazılıyor | `quick_add_test` | Hesap ve kart kaynağı ayrı ayrı; ana tutar değişmiyor |
| Ücret kategorisi yoksa söyleniyor | aynı | Ana kayıt yazılı kalıyor, uyarı çıkıyor |
| Ücret satırı yalnız ücret varsa | `bank_document_decision_page_test` | Yok / okunamamış / sıfır → anahtar hiç çizilmiyor |
| Kart ödeme önerisi tek kullanımlık | `finance_feature_test` | Form kendini yeniden açmıyor, ücret bir kez yazılıyor |
| Elle açılan ödeme ücret yazmıyor | aynı | Dekontla ilgisiz ödemeye ücret iliştirilmiyor |
| Taksitli fiş plan formunu toplam tutarla açıyor | aynı | Bölme istemcide yapılmıyor; plan yazılmamış kalıyor |
| Borç verme varsayımları | `debts_page_test` | Tek taksit, vade +1 ay, faiz 0; ücret açılış hesabından |
| İade sayfası hiçbir şeyi kendiliğinden yapmıyor | `refund_decision_page_test` | Onay öncesi çağrı yok; eşleşme yoksa düğme yok |
| Fatura sorusu ön seçim yapmıyor | `invoice_decision_page_test` | İki cevap ayrı raporlanıyor; plan vadeden başlıyor |
| Her karar yolu Navigator'ı patlatmıyor | `bank_document_router_test` | Dört karar seçeneği + iade + faturanın iki cevabı, gerçek router ile |
| Menü fişi ve dekontu ayrı adlandırıyor | `quick_add_test` | `Fiş veya fatura okut` ve `Dekont okut` ayrı satır; `Fiş ile ekle` hiç yok |
| Dekont sayfası yön sormuyor | `receipt_scan_page_test` | Seçici hiç çizilmiyor, niyet dokunmadan `bank_slip` |
| Fiş sayfası yalnız yönü soruyor | aynı | `Harcama`/`Gelir` var, `Dekont`/`Transfer` yok — aynı soru iki kez sorulmuyor |
| Dekont rotası karar sayfasına ulaşıyor | `bank_document_router_test` | `bankSlipScanLocation` → karar sayfası → aktarma yolu, gerçek router ile |
| `Yükümlülükler` listesi formunu çökmeden açıyor | `bank_document_router_test` | `Diğer` → liste → `+`; form listenin altındaki rotaya (`obligationListCreateLocation`) açılır, gerçek router ile. Liste shell'in dışındadır; shell içindeki adrese açmak Navigator'ı aynı sayfa anahtarıyla patlatıyordu |
| Borç kartı yönü, kalanı ve faizi ayırıyor | `debts_page_test` | Yön rozetle; faiz satırı yalnız faiz varsa |
| Taksit satırı durumu ve eylemi aynı yerde | aynı | Rozet + `Öde`; tarih okunur biçimde |
| Tahsilat hesabı önceden seçili değil | aynı | `Seç` hesap seçilene kadar pasif |
| Taksit planı satırları aynı boyda | `finance_feature_test` | `Gerçekleşti` rozeti / `Gerçekleştir` metin butonu; dolgulu buton yok |

## Flutter fiş yakalama

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Büyük fotoğraf sınıra iniyor | `receipt_photo_test` | 3000×4000 fotoğraf uzun kenarı 2400'e, boyutu 2 MB kapısının altına iniyor |
| Merdivenin son basamağı | `receipt_photo_test` | Hiç sıkışmayan görselde kalite ve çözünürlük sırayla düşüyor, 1400'de duruyor |
| Küçük fotoğraf büyütülmüyor | `receipt_photo_test` | 800×1200 aynen kalıyor; büyütmek bilgi eklemeden dosyayı şişirirdi |
| EXIF yönü piksele işleniyor | `receipt_photo_test` | `orientation=6` görselde 1200×600 → 600×1200; etiket küçültmede kaybolur, yön kaybolmamalı |
| Orijinal korunuyor | `receipt_photo_test` | Yüklenen kopya küçülürken orijinal byte'lar birebir aynı nesne (Grup 7'nin belgesi) |
| Okunamayan görsel cihazda duruyor | `receipt_photo_test` | Boş ve bozuk byte'lar `ReceiptImageException`; kota ve süre boşa harcanmıyor |
| İki bekleme ayrı | `receipt_scan_controller_test` | `picking` → `analyzing` → `idle`; tek "yükleniyor" ikisini aynı sanmaya iterdi |
| Vazgeçme hata değil | `receipt_scan_controller_test` | Seçici boş dönerse `noImageSelected`, hata mesajı yok |
| Hata kodu taşınıyor | `receipt_scan_controller_test` | `receipt.provider_unavailable` ve 401 ayrı ayrı; 401 `unauthorized` |
| Eski taslak silinmiyor | `receipt_scan_controller_test` | Başarılı okumadan sonraki başarısız deneme taslağı korur ve `isStale` yapar |
| İptal edilen sonuç düşer | `receipt_scan_controller_test` | `cancel()` sonrası geç gelen taslak ekrana basılmaz |
| Yeniden okuma fişi tekrar çektirmez | `receipt_scan_controller_test` | `retryAnalysis` seçiciyi açmadan ikinci analizi yapar (`pickCount` 1, `analyzeCount` 2) |
| Boş taslak "okundu" değil | `receipt_scan_controller_test` | Dört alan da `missing` gelen 200 yanıtı `draftIsEmpty` |
| Bilinmeyen alan durumu reddediliyor | `receipt_repository_test` | `probably` durumu `FormatException`; doğrulanmamışı doğrulanmış göstermez |
| Para biçimi zorunlu | `receipt_repository_test` | `847.5` reddedilir; dört ondalık sözleşmesi istemcide de kapalı |
| Yüklenen dosya JPEG | `receipt_repository_test` | `name="file"`, `filename="fis.jpg"`, `content-type: image/jpeg` |
| İsteğe özel zaman aşımı | `api_client_test` | Varsayılan bütçe 20 ms iken analiz çağrısı 5 sn ile geçiyor, override'sız çağrı `network.timeout` düşüyor |

**Bir kusur testte ortaya çıktı ve düzeltildi.** İlk sürümde fotoğraf yalnız
**başarılı** okumadan sonra saklanıyordu; sağlayıcı hata verdiğinde "yeniden
dene" hiçbir zaman çalışamazdı, çünkü elde fotoğraf kalmıyordu. Fotoğraf artık
okumadan önce saklanıyor.

**Bir test girdisi gerçekçi değildi.** Boyut kapısı önce saf gürültüyle
sınandı; gürültü JPEG'de hiç sıkışmadığı için görsel merdivenin en altına
düşüyordu ve "2400'e iniyor" kapısı yanlış sebeple kırmızıydı. Girdi gerçek
fotoğraf entropisine (yumuşak geçiş + hafif doku) çevrildi, patolojik durum
ayrı bir kapı oldu.

## Fiş onay formu

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Form önü dolu açılıyor | `quick_add_test` | Tutar, tarih, ad ve kategori önerilerden geliyor; her biri "Fişten okundu" diyor |
| Kaynak boş ve zorunlu | `quick_add_test` | Öneriler dolu olsa da `Kaydet` kaynak seçilmeden geçmiyor, hiçbir yazma olmuyor |
| Düzenlenen değer gönderiliyor | `quick_add_test` | Öneri 847,50 iken kullanıcı 900,25 yazınca sunucuya giden 900.25 |
| Okunamayan alan boş | `quick_add_test` | Tarih önerisi yoksa bugüne düşüyor, uydurulmuş fiş tarihi yazılmıyor |
| Şüpheli alan ayrı anlatılıyor | `quick_add_test` | `suspect` alanın yardımcı metni "şüpheli" diyor; sunucu uyarısı ayrıca görünüyor |
| İpucu sıralar, gizlemez | `quick_add_test` | Kart ipucunda kartlar üstte, hesaplar listede duruyor ve not görünüyor |
| Hiç okunmayan taslak | `quick_add_test` | Boş öneri kümesinde form "elle girebilirsiniz" diyor |
| Kamera ve galeri eşit | `receipt_scan_page_test` | İki giriş de ekranda; biri diğerinin arkasında değil |
| İki bekleme ayrı, iptal edilebilir | `receipt_scan_page_test` | "Fotoğraf seçiliyor" → "Fiş okunuyor" → `Vazgeç` sonrası iptal notu |
| Taslak forma öneri olarak geçiyor | `receipt_scan_page_test` | Tutar, ad ve kart ipucu `QuickAddPrefill` olarak çağırana veriliyor |
| Sağlayıcı hatası akışı tıkamıyor | `receipt_scan_page_test` | Hata ekranından `Bilgileri elle gir` formu **öneri olmadan** açıyor |
| Vazgeçme hata tonunda değil | `receipt_scan_page_test` | Seçici boş dönünce nötr not, hata görünümü yok |
| Oturum bitişi ayrı | `receipt_scan_page_test` | 401'de okuma hatası değil, oturum ekranı |
| Çeviri tahmin üretmiyor | `receipt_scan_page_test` | `missing` alan öneri üretmiyor, `suspect` durumu düzleştirilmiyor, bilinmeyen ipucu hiçbir kaynağı seçmiyor |

**İki kapı kod bozularak sınandı.** Kart ipucunun sıralamayı değiştirmesi ve
kategori önerisinin forma yazılması ayrı ayrı kırıldı; ikisi de kırmızıya
düştü, geri alınınca yeşile döndü.

## Fiş kaydı, belge ve rıza kapısı

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Rıza olmadan çağrı yok | `receipt_scan_controller_test` | `consentGranted` false iken `scan` seçiciyi hiç açmıyor, analiz çağrısı olmuyor |
| Rıza ekranı önce geliyor | `receipt_scan_page_test` | Kabul edilmeden `Fotoğraf çek` görünmüyor; kabul sonrası görünüyor ve cihaza yazılıyor |
| Reddetmek elle girişi bozmuyor | `receipt_scan_page_test` | `Bilgileri elle gir` formu açıyor, rıza `false` kalıyor |
| Cihazda hatırlananlar okunuyor | `receipt_scan_controller_test` | Rıza ve `Fişi sakla` son durumu depodan geliyor, değişince yazılıyor |
| Orijinal fotoğraf taşınıyor | `receipt_scan_page_test` | Forma giden byte'lar orijinal; anahtarın hatırlanan durumu da taşınıyor |
| Belge kayıttan sonra ekleniyor | `quick_add_test` | Yazılan işlemin kimliğine, orijinal byte'larla |
| Anahtar kapalıyken hiçbir yere yazılmıyor | `quick_add_test` | Gider yazılıyor, yükleme çağrısı hiç yapılmıyor |
| Belge hatası gideri geri almıyor | `quick_add_test` | Yükleme 503 dönse de işlem duruyor; uyarı form kapandıktan **sonra** görünüyor |
| Kart harcamasında sebep yazıyor | `quick_add_test` | Anahtar kapalı, gerekçe ekranda, harcama yine yazılıyor, yükleme denenmiyor |
| Fotoğraf yoksa anahtar yok | `quick_add_test` | Belgesiz taslakta `Fişi sakla` hiç çizilmiyor |

**Bir test gerçeği sınamıyordu.** Belge hatası uyarısı önce formu **kök
rotaya** koyan yardımcıyla sınandı; sayfa kapanınca altında ekran kalmadığı
için SnackBar da kayboluyordu ve kapı yalnız `pumpAndSettle` yapılmadığında
geçiyordu. Test, formu gerçekte olduğu gibi bir rotanın üstüne açacak biçimde
yeniden yazıldı; artık uyarının form kapandıktan sonra görüldüğünü sınıyor.

**İki kapı kod bozularak sınandı:** anahtar kapalıyken belgenin gönderilmemesi
ve belge hatasının kullanıcıya söylenmesi ayrı ayrı kırıldığında kırmızıya
düştüler.

## Belge türü kapısı (19 Ağustos 2026 cihaz bulgusundan)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Dekont okunmuyor | `AnalyzeReceiptUseCaseTests` | `bank_document` → `receipt.bank_document`; mesaj transferi işaret ediyor |
| Fiş olmayan her şey reddediliyor | `AnalyzeReceiptUseCaseTests` | `other_document`, `not_a_document` ve **tanınmayan** değer → `receipt.not_a_receipt` |
| Boş okuma tek hata | `AnalyzeReceiptUseCaseTests` | Dört alan da okunamazsa `receipt.unreadable`; alan başına uyarı yok |
| Yarım okuma taslak üretiyor | `AnalyzeReceiptUseCaseTests` | Tek alan okunduysa taslak dönüyor — eksiği kullanıcı doldurur |
| Tür taşınıyor | `GeminiReceiptAnalyzerTests` | `documentType` yanıttan okunuyor |
| Bilinmeyen tür reddeden tarafa düşüyor | `GeminiReceiptAnalyzerTests` | Alan yoksa veya tanınmıyorsa `Unknown` — "fiş" varsayılmıyor |
| Prompt sınıflandırma istiyor | `GeminiReceiptAnalyzerTests` | İstek gövdesinde `bank_document` ve "ASLA toplama" var; eski "sana bir fiş veriliyor" cümlesi yok |
| HTTP sözleşmesi | `ReceiptEndpointTests` | İki yeni kod da `400` ve kod adıyla dönüyor |
| Dekontta yeniden dene yok | `receipt_scan_controller_test` | `canRetry` yalnız geçici hatalarda; dekont/fiş değil hatalarında kapalı |
| Dekont transfer ekranına yolluyor | `receipt_scan_page_test` | `Transfer olarak kaydet` görünüyor, `Yeniden dene` görünmüyor |
| Alakasız fotoğraf tek cümle | `receipt_scan_page_test` | Tek hata cümlesi + `Bilgileri elle gir`; transfer düğmesi yok |

**Kapı kod bozularak sınandı:** `canRetry` eski hâline (her hatada açık)
çevrildiğinde dekont testi kırmızıya düştü.

## Fiş saha koşumu düzeltmeleri (19 Ağustos 2026)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| İade reddediliyor | `AnalyzeReceiptUseCaseTests` | `refund_receipt` → `receipt.refund_document`; mesaj paranın geri geldiğini söylüyor |
| İade türü taşınıyor | `GeminiReceiptAnalyzerTests` | `refund_receipt` yanıttan okunuyor |
| Prompt iadeyi ve kategori sıkılığını istiyor | `GeminiReceiptAnalyzerTests` | İstek gövdesinde `refund_receipt` ve "restoran, kafe" örneği var |
| Eski tarih siliniyor değil şüpheleniliyor | `ReceiptDraftValidatorTests` | 2016 tarihi korunuyor, `Suspect` ve `receipt.date_too_old` |
| Gelecek tarih hâlâ atılıyor | `ReceiptDraftValidatorTests` | Olmamış aya gider yazılamaz |
| HTTP sözleşmesi | `ReceiptEndpointTests` | `receipt.refund_document` → 400 |

Ayrıntılı saha koşumu: 2026-08-19 saha koşumu kaydında; belge önceki repoda (`Kisisel-Butce-Mobil`).


## Aynı belge koruması dört rafta (20 Ağustos 2026)

Grup 2'nin kapsamı yalnız gelir/gider tablosuydu; dekont ise transfer, kart
ödemesi veya alacak da olabiliyor ve o üç yolda uyarı **hiç** çalışmıyordu.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Dekont dört rafta aranıyor | `SqlServerPersistenceIntegrationTests.ReceiptDuplicateLookup_FindsSlipRecordsOnEveryShelf` | Aynı gün/tutar/ad ile yazılmış transfer bulunuyor; sahibi olmayan kullanıcıya görünmüyor |
| Üçüncü ayak katı | aynı test | Ad değişince eşleşme yok — güvenilmeyen uyarı sonrakilerin bedelini öder |
| Niyet rafı seçiyor | aynı test | `Expense` niyeti transfer/kart/alacak raflarına hiç bakmıyor |
| Her raf gerçekten okunuyor | `…_FallsThroughToPaymentThenReceivable` | Transfer yokken kart ödemesi, o iptal edilince alacak raporlanıyor |
| Uyarı türü söylüyor | `AnalyzeReceiptUseCaseTests.Execute_BankSlipAlreadyRecorded_NamesTheKindInTheWarning` | `aktarma` / `kart ödemesi` / `alacak kaydı` mesajda geçiyor |
| Transfer niyeti de sorguluyor | `AnalyzeReceiptUseCaseTests.Execute_TransferIntent_IsCheckedForDuplicatesToo` | Erken `return` kalktı; lookup çağrılıyor |
| Kart ödemesi adı taşıyor | `receipt_scan_page_test` | `receiptCardPaymentPrefillFrom(...).description` karşı tarafı taşıyor; okunmamışsa `null` |

**Kapı kod bozularak sınandı:** `EfReceiptDuplicateLookup` eski hâline (yalnız
`Transactions`) çevrildiğinde iki SQL testi de kırmızıya düştü.

## Kart yüzeyi ve satır ritmi (20 Ağustos 2026)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Menü kutuları yapışmıyor | `more_page_test` | Ardışık `AppCard`'ların dikdörtgenleri değmiyor |
| Menü satırı `AppListRow` | `more_page_test` | Sıra ve adlar satır bileşeninden okunuyor |
| Gecikme rozetle | `planned_activity_test` | `AppStatusChip('Gecikmiş')`, gider tonu; ham `Card` yok |
| Vakti gelmemiş plan tonunda | `planned_activity_test` | `Yaklaşan` rozeti `planned` tonunda |
| Özet kartı okunur tarih | `planned_activity_test` | `En yakını 20 Ağustos` — ham ISO değil |
| İptal edilmiş hareket | `transactions_page_test` | Semantik etiket `AppCard`'tan okunuyor, `İptal edildi` rozeti duruyor |

## Cihaz turu düzeltmeleri — kart sayısı, satır eylemi, rol tonu (20 Ağustos 2026)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Menü tek kart | `more_page_test` | Yedi kapı için bir `AppCard`, aralarında ayrıcı; ikinci kart yalnız çıkış için |
| Menü sırası korunuyor | `more_page_test` | Sıra ve adlar `AppListRow`'lardan okunuyor |
| Taksit eylemi çerçeveli | `finance_feature_test` | `AppRowAction('Gerçekleştir')`; zemini `secondaryContainer`, birincil dolgu değil |
| Borç eylemi çerçeveli | `debts_page_test` | `AppRowAction('Tahsil et')` |
| Plan kartı tek satır | `planning_feature_test` | `SwitchListTile` ve tam genişlikteki `Sil` şeridi kalktı; `AppRowAction('Sil')` + tek `Switch` |
| Kart borcu gider tonunda | `planning_feature_test` | Kart dağılımı `expense`, hesap dağılımı **rolsuz** (`null`) — `neutral` maviyi getiriyor |

**Kapı kod bozularak sınandı:** `AppRowAction` yerine düz `TextButton`
konduğunda üç ekranın testi de kırmızıya düştü.

## Tekrarlayanlar sekmesinin yeniden tasarımı (20 Ağustos 2026)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Plan satırı denetimsiz | `planning_feature_test` | Satırda `Switch`, `Sil`, `Duraklat` yok; tutar sağ blokta |
| Panel eylemleri taşıyor | `planning_feature_test` | Satıra dokununca `Duraklat` ve `Sil` çıkıyor |
| Silme onay istiyor | `planning_feature_test` | Panel → `Sil` → onay diyaloğu; `Vazgeç` hiçbir şey silmiyor |
| Onay kaydı tek yerde | `planning_feature_test` | `Planlanan kayıtlar` bölümü yok; onay Yaklaşanlar satırında |
| Onay yalnız onaylanabilirde | `planning_feature_test` | Kart ekstresi satırında `Onayla` yok; `canRealize` kimlikten eşleşiyor |
| Üretme sonucun yanında | `planning_feature_test` | `Bugüne kadar üret` Yaklaşanlar sekmesinde |

## Tekrarlayan gerçekleştirme kendi kaydını üretiyor (20 Ağustos 2026)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Üretilmemiş tarih tek çağrıda | `RecurringUseCaseTests.RealizeDue_UngeneratedDate_GeneratesThenRealizes` | Occurrence yokken çağrı hem üretiyor hem gerçekleştiriyor |
| Aynı çağrı iki kez, tek hareket | `RecurringUseCaseTests.RealizeDue_Twice_ProducesOneMovement` | Dönem anahtarı ve gerçekleşmiş kısa devresi birlikte |
| İleri tarih reddediliyor | `RecurringUseCaseTests.RealizeDue_FutureDate_IsRefused` | `recurring.not_due_yet`; ne hareket ne occurrence yazılıyor |
| Pasif plan üretmeden reddediliyor | `RecurringUseCaseTests.RealizeDue_InactiveSchedule_IsRefusedBeforeGenerating` | `recurring.schedule_inactive`; geriye satır kalmıyor |
| HTTP sözleşmesi ve izolasyon | `RecurringEndpointTests.RealizeDue_UngeneratedDate_RealizesOnceAndRefusesTheFuture` | İki çağrı tek hareket, ileri tarih 400, başkasının planı 404 |
| Üretilmemiş satır iç durumunu yazmıyor | `planned_activity_test` | "Henüz oluşturulmadı" yok; buton açık |
| Vakti gelmemiş satırda eylem yok | `planned_activity_test` | `Gerçekleştir` hiç çizilmiyor (gri değil) |
| Yaklaşanlar doğru ucu seçiyor | `planning_feature_test` | Üretilmiş occurrence ucu, üretilmemiş plan + tarih ucu |
| Üretme düğmesi yok | `planning_feature_test` | `Bugüne kadar üret` hiçbir sekmede çizilmiyor |
| Uçtan uca tek adım | `stage11_planning_acceptance_test` | Plan açıldıktan sonra occurrence yok; iki `realizeDue` çağrısı tek hareket yazıyor |
| Onaysız para hareketi yok | `planning_feature_test` | Her iki yolda da `Gerçekleştirilsin mi?` açılıyor; onaylanmadan repository çağrılmıyor |

**Kapı kod bozularak sınandı:** `ActionTargetId` yeniden `null` yapıldığında
planlanan ekranının iki testi de kırmızıya düştü.

## Panel katmanı ve onay penceresi (20 Ağustos 2026)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Panel kök Navigator'da | `app_adaptive_sheet_test` | İç Navigator'ın altında **değil**; FAB panelin üstünde kalmıyor |
| Transfer ayrıntısı panelde | `finance_feature_test` | `Durum: Aktif` metni yok, rozet var; iki uç (`Çıkan hesap`/`Giren hesap`) ve rapor kuralı yazılı |
| Vurgu satırı ayrı duruyor | `app_confirm_dialog_test` | `highlight` ve `message` ayrı ayrı görünüyor |
| Yıkıcı karar hata renginde | `app_confirm_dialog_test` | `destructive` onayı `colorScheme.error`; ilerleten karar varsayılanı kullanıyor |
| Bakiye cümlesi ekranda bir kez | `planned_activity_test` | Satırda görünmez, ekran başlığında ve satır semantiğinde durur |

## Vergi takvimi ve dönemin tutarı (26 Ağustos 2026, Aşama 05 Grup 4)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Çeyreklik üçer ay ilerliyor | `QuarterlyRecurrenceTests.QuarterlySchedule_StepsThreeMonthsAtATime` | 17 Şub → 17 May → 17 Ağu |
| Kısa ayda son güne çekiliyor | `QuarterlyRecurrenceTests.QuarterlySchedule_ClampsToTheLastDayOfAShortMonth` | 30 Kas → 28 Şub |
| Bekleyen tutar düzeltilebiliyor | `QuarterlyRecurrenceTests.PlannedOccurrence_CanBeCorrectedToTheAmountTheUserActuallyOwes` | Occurrence değişiyor, plan değişmiyor |
| Gerçekleşmiş tutar yeniden yazılamıyor | `QuarterlyRecurrenceTests.RealizedOccurrence_CannotHaveItsAmountRewritten` | Geçmişin üstüne yazılmıyor |
| Öneriler tutarsız | `TaxEndpointTests.Suggestions_OfferRhythmAndDayButNoAmount` | Grup 3'ten beri sekiz tür; cevapta `amount` geçmiyor |
| Öneriler oturum istiyor | `TaxEndpointTests.Suggestions_RequireAuthentication` | 401 |
| Kalem yaklaşanlara düşüyor ve silinebiliyor | `TaxEndpointTests.AnOrdinaryPlan_LandsInTheUpcomingListAndCanBeDeleted` | Çeyreklik plan, `recurring-occurrence` satırı, silince liste boş |
| Gerçek tutar kayda geçiyor | `TaxEndpointTests.Realizing_WritesTheAmountTheUserActuallyOwes_WithoutChangingThePlan` | Hareket ₺2.450,75; plan ₺1.000,00 |
| Okunamayan tutar uydurulmuyor | `TaxEndpointTests.Realizing_WithAnUnreadableAmount_IsRefused` | `recurring.invalid_amount` |

## Karşılık olarak hedefler (26 Ağustos 2026, Aşama 05 Grup 6)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Kapsam isteğe bağlı | `SavingsGoalTests.Goal_CarriesAnOptionalScope` | Etiketli ve etiketsiz hedef; tanınmayan değer reddediliyor |
| Kırılım sunucudan | `SavingsGoalEndpointTests.Goals_CarryScope_AndAreReportedSeparately` | Üç kova; işletme karşılığı ₺2.500 ayrılmış, ₺7.500 kalmış |
| Filtre kapsamsızı da eliyor | aynı test | `scope=business` yalnız bir hedef; kırılım dönmüyor |
| Tanınmayan kapsam reddediliyor | `SavingsGoalEndpointTests.Goals_WithAnUnknownScope_AreRefused` | Hem yazmada hem okumada 400 |

## Vergi takibinin istemcisi (30 Eylül 2026, Aşama 06.3 Grup 3)

Aşama 05'in `Vergi takvimi` ekranı ve testleri (`tax_screens_test`) kalktı;
yerini Vergi takibi aldı.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| İlk kullanımda ana eylem tek tutarla ödeme | `tax_tracking_page_test` | Tanım yokken "Vergi ödemesi ekle" altta, "Vergilerimi tanımla" ikincil; gider formundan girilen vergi Ödenenler'de |
| Bekleyenlerin toplamı sunucudan | `tax_tracking_page_test` | "Gecikenler ve 30 gün", "N gecikti", "Ödenecek" ve "Tutarı belli olmayan · N ödeme"; tutarsız kalem "Tutar ödemede girilecek" |
| Şahsi ve duraklatılmış etiket | `tax_tracking_page_test` | Kapsamı gören kullanıcıda `Şahsi`, pasif tanımda `Duraklatıldı` |
| "Ödedim" gövdesi | `tax_tracking_page_test` | Tutar, ödeme günü, hesap; tanımdan gelen kaynak "Tanımdan geldi."; gecikmişte tutar boş gelir ve istenir; sunucu hatası panelde kalır |
| Toplu ödemede vadesi gelenler seçili | `tax_tracking_page_test` | Yalnız gecikmiş kalem `closes`'ta; istek kimliği paneli başına bir |
| Durum hâlleri | `tax_tracking_page_test` | Yetkisiz, okuma hatası ve 2.0× yazıda taşma yok |
| Değişiklik bildirimi | `tax_tracking_page_test` | Ödeme geri alma `planning` ve `accounts`'u yükseltir, ekran yeniden okur |
| Ritim metni ve başlangıç seçenekleri | `tax_schedule_test` | Türkçe gün eki, iki ay tam/fazlası kısa, ay sonu kısa ayda son gün, sıradaki iki vade, göreli vade |
| "Tutarı gir" kaleme geri döner | `tax_tracking_page_test` | Tutar kaydedilince kalemin paneli yeni tutarla yeniden açılır; "Ödedim" elinin altında |
| Başlıksız onay diyaloğu | `app_confirm_dialog_test` | `title` verilmezse vurgu büyük satırdır (22), eylemin adı yalnız butonda, `Vazgeç` tonlu dolgulu; 2.0× yazıda taşma yok |
| Tasarımla yan yana karşılaştırma | `test/screenshots/taxes_screenshot_test` | Yalnız `SCREENSHOT_DIR` ile çalışır: dolu hâl, "Ödedim" (iki hâl), tutar alanı (boş ve üç tutar), ödeme ekle, bekleyen, ödenmiş, geri alma onayı, toplu ödeme, Duraklat/Sil |
| Tutarsız planlanan kalem | `planned_activity_test` | Boş tutar okunur, `isDirectlyRealizable` yanlış; satır "Tutar ödemede girilecek" ve "Ödedim →" |
| Özet'te gecikenler satırı | `dashboard_sections_test` | Sunucunun gecikmiş toplamı kartın başında; şerit ve satır aynı sayıyı söyler; tutarsız kalem cümleyle |
| Kategorinin vergi işareti | `category_feature_test` | Anahtar gider kategorisinde görünür ve `isTax` gönderir; güncellemede verilmezse gönderilmez |

## Yedek v10 (26 Ağustos 2026, Aşama 05 Grup 8)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Hedef kapsamı kayıpsız dönüyor | `DataPortabilityTests.BackupV11_CarriesNoVatOrDeductibilityAndRoundTripsGoalScope` | v11'de: hedef kapsamı dönüyor, dosyada KDV ve indirilebilirlik yok (Aşama 06.3 Grup 2) |
| v10 reddediliyor | `DataPortabilityTests.BackupV10_IsRejectedAndWritesNothing` | `restore.unsupported_version`; hedefe hiçbir şey yazılmıyor (Aşama 06.3 Grup 2'den beri) |
| Sürüm sözleşmede | `DataPortabilityEndpointTests.ExportValidateRestore_RoundTripsThroughProtectedHttpContract` | HTTP cevabında `schemaVersion` 11 |
| Hedef kapsamı gerçek SQL'de | `SqlServerPersistenceIntegrationTests.DataPortability_RoundTripAndFailedRestoreAreAtomic` | Geri yüklenen iki hedeften biri işletme karşılığı |

## Cihaz kabulünde bulunanlar (26 Ağustos 2026, Aşama 05)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Rota kabuğu controller'ı bir kez kuruyor | cihaz kabulü | Üstteki sayfadan dönünce takvim boş kalmıyor |
| Menünün son satırı FAB'ın altında kalmıyor | cihaz kabulü | `Diğer` listesi `fabClearance` payı taşıyor |

## Hesap ve güvenlik ekranının sunucu tarafı (27 Ağustos 2026, Aşama 06 Grup 1)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Hesap okuma kendi satırını dönüyor | `UserAccountEndpointTests.GetAccount_ReturnsTheCallersOwnEmail` | E-posta, kullanıcı kimliği ve açık oturum sayısı |
| Oturum satırı sır taşımıyor | `UserAccountEndpointTests.ListSessions_ReturnsOnlyTheCallersSessionsAndNoSecret` | Cevap gövdesinde token ve `hash` kelimesi geçmiyor; yabancının oturumu listede yok |
| Başkasının oturumu kapatılamıyor | `UserAccountEndpointTests.RevokeSession_WithAnotherUsersSession_ReturnsNotFoundAndLeavesItUsable` | 404 `account.session_not_found`; o oturum sonrasında hâlâ yenileyebiliyor |
| Kapatılan oturumun token'ı ölüyor | `UserAccountEndpointTests.RevokeSession_ClosesTheSessionAndItsRefreshTokenStopsWorking` | 204, ardından `refresh` 401 |
| Parola değişimi bütün oturumları kapıyor | `UserAccountEndpointTests.ChangePassword_ClosesEverySessionAndKeepsTheCallingDeviceSignedIn` | Eski iki refresh token 401; cevapla gelen taze çift çalışıyor |
| Yanlış/zayıf parola reddediliyor | `UserAccountEndpointTests.ChangePassword_With*` | `account.invalid_password` ve `authentication.password_policy` |
| Silme iki kapı istiyor | `UserAccountEndpointTests.DeleteAccount_Without*` / `_WithWrongPassword_IsRejected` | Onaysız istek 400, yanlış parola 401; hesap ayakta kalıyor |
| Silme sırası doğru | `UserAccountUseCaseTests.DeleteAccount_ErasesTheDataBeforeTheIdentity` | Önce finansal veri, sonra kimlik |
| Gerçek silme gerçek SQL'de | `SqlServerPersistenceIntegrationTests.UserAccountEraser_RemovesEveryRowTheUserOwnsAndLeavesOtherUsersUntouched` | 28 tabloda sıfır satır, ikinci kullanıcının defteri yerinde, ek dosyasının silinmesi istendi |

## Hesabım sayfası (27 Ağustos 2026, Aşama 06 Grup 1)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Sayfa hesabı ve oturumları gösteriyor | `account_page_test` | E-posta, `Bu cihaz` ve `Başka bir cihaz` satırları |
| Kendi oturumu listeden kapatılmıyor | aynı dosya | Yalnız bir kapatma düğmesi var; kendi satırında yok |
| Başka cihaz onaydan sonra kapanıyor | aynı dosya | Onaysız istek gitmiyor; kapanan satır listeden düşüyor |
| Zayıf parola istek üretmiyor | aynı dosya | Kural istemcide, sunucuya sorulmadan söyleniyor |
| Taze token benimseniyor | aynı dosya | Değişimden sonra saklanan oturum yeni refresh token ve oturum kimliğini taşıyor |
| Yanlış parola paneli kapatmıyor | aynı dosya | Hata alanın altında; kullanıcı yazdığını düzeltebiliyor |
| Silme iki kapıdan geçiyor | aynı dosya | Onay + parola; ikisi tamamlanmadan istek yok |
| İşletme cevabı yeni yerinde | `business_answer_test` | Cevap `Hesabım` sayfasından değişiyor; kapsam boyutu ona uyuyor |
| Menüde tek kart kaldı | `more_page_test` | Hesap parçaları taşındıktan sonra `Diğer` tek kart, sonuncu satır `Hesabım` |

## E-posta doğrulama ve parola sıfırlama (27 Ağustos 2026, Aşama 06 Grup 2)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Kodun üç sınırı | `VerificationCodeTests` | Süre, tek kullanım (idempotent) ve beşinci yanlışta ölüm |
| Kod hash olarak saklanıyor | `VerificationUseCaseTests.SendVerification_SendsACodeToTheUsersOwnAddress` | Kolondaki değer gönderilen kodun hash'i |
| Yeni kod eskisini öldürüyor | `...SendVerification_AfterTheInterval_IssuesAFreshCodeAndKillsTheOldOne` | İkinci kod üretilince ilki çalışmıyor |
| Gönderim aralığı | `...SendVerification_TwiceWithinTheInterval_IsRejectedWithoutASecondMail` | 60 sn içinde ikinci posta yok, `account.verification_code_too_soon` |
| Beş yanlış denemeden sonra doğru kod da geçmiyor | `...ConfirmEmail_AfterFiveWrongGuesses_KillsTheCode` | Tahmin kapısı kapanıyor |
| Enumeration yok (istek) | `...RequestPasswordReset_ForAnUnknownAddress_LooksExactlyLikeAKnownOne` | İki adres aynı cevap; fark yalnız giden postada |
| Enumeration yok (bekleme) | `...RequestPasswordReset_WithinTheInterval_StaysSilentInsteadOfSayingWait` | "Bekleyin" demek adresi ele verirdi |
| Sıfırlama oturumları kapatıyor | `...ResetPassword_WithTheEmailedCode_SetsThePasswordAndClosesEverySession` | Yeni parola yazılıyor, açık oturumlar iptal |
| Kayıt kodu gönderiyor, hesabı kilitlemiyor | `EmailVerificationEndpointTests.Register_SendsAVerificationCode...` | Kod gitti, giriş çalışıyor, `emailConfirmed` false |
| Doğrulama HTTP'de uçtan uca | `...ConfirmEmail_WithTheEmailedCode_MarksTheAddressConfirmed` | 204, ardından `GET /api/v1/account` doğrulanmış diyor |
| Sıfırlama HTTP'de uçtan uca | `...ResetPassword_WithTheEmailedCode_...` | Eski refresh token 401, eski parola 401, yeni parola giriyor |
| Kod iki kez kullanılamıyor | `...ResetPassword_WithTheSameCodeTwice_FailsTheSecondTime` | İkinci istek `authentication.invalid_reset_code` |
| Sıfırlama yolu hız sınırında | `...PasswordReset_WhenTheRateLimitIsExceeded_ReturnsTooManyRequests` | 11. istek `rate_limit.exceeded` |
| Anahtarsız kurulum patlamıyor | `BrevoLiveContractTests.SendCode_WithoutCredentials_...` | `NotConfigured`; hiçbir HTTP çağrısı yok |
| Gerçek sağlayıcı sözleşmesi | `BrevoLiveContractTests.SendCode_WithRealCredentials_...` | Ortam değişkeni yokken **skip**; koşu ağa çıkmıyor |
| Yeni tablo boş doğuyor | `MigrationHistoryTests.AddVerificationCodes_CreatesOneEmptyTableThatStoresOnlyTheHash` | Kolon/backfill yok, `Code` kolonu yok, dört CHECK yerinde |
| Silinen hesabın kodları da gidiyor | `SqlServerPersistenceIntegrationTests.UserAccountEraser_...` | `VerificationCodes` tablosunda sıfır satır |

## Doğrulama ve sıfırlamanın istemcisi (27 Ağustos 2026, Aşama 06 Grup 2)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Doğrulanmış adreste uyarı yok | `account_page_test` | Kart hiç çizilmiyor |
| Uyarı bir engel değil | aynı dosya | Kart varken sayfanın geri kalanı çalışıyor |
| Panel açılınca kod isteniyor | aynı dosya | Kullanıcı ikinci bir düğmeye basmıyor |
| Eksik/yanlış kod | aynı dosya | Altı haneden kısa kod istek üretmiyor; yanlış kod son rakamda kendiliğinden deneniyor ve `Kod yanlış ya da süresi dolmuş.` panelde kalıyor |
| Doğru kod uyarıyı kaldırıyor | aynı dosya | Altıncı rakamla doğrulanıyor; kart kayboluyor, onay mesajı çıkıyor |
| Yeniden gönderme sayaçla açılıyor | aynı dosya | 60 sn dolmadan `Kodu yeniden gönder` yok; dolunca ikinci istek gidiyor |
| "Az önce gönderildi" hata değil | aynı dosya | `Kod az önce gönderildi.` yazıyor; `Kod gönderiliyor…` ve kırmızı uyarı yok |
| Yanlış parola silme sayfasında | aynı dosya | Ayrı son onay yok; hata hemen alanın altında, hesap silinmiyor (10 Kasım 2026) |
| Sıfırlama iki adımlı | `password_reset_panel_test` | Kod istenmeden yeni parola alanı yok |
| Sıfırlama enumeration sızdırmıyor | aynı dosya | Kayıtsız adres de "adres kayıtlıysa kod gönderildi" diyor |
| İstemci doğrulaması | aynı dosya | Geçersiz adres, kısa kod ve zayıf parola istek üretmiyor |
| Sıfırlama erişilebilir | aynı dosya | 2.0× ölçekte taşma yok, semantik kapı geçiliyor |

## Açılış perdesi (10 Kasım 2026, Aşama 06.4)

`test/app/launch_curtain_test.dart`. Perdenin beklemeleri zamanlayıcıdır;
testler zamanı yarım saniyelik adımlarla ilerletir (`pumpAndSettle` onları
ilerletmez) ve oturum kontrolünü testin sahte zamanında başlatır.

| Kapı | Neyi tutuyor |
|---|---|
| Oturum açık, Özet hazır | Perde ancak `contentReady` gelince kalkıyor; giriş ekranına devir yok |
| Özet gecikiyor | Perde 1,5 sn sonra yine kalkıyor |
| Oturum kapalı | İşaret giriş ekranına bir kez devrediliyor; perde çekilince `curtainLifted` tamamlanıyor |
| En az süre | İşaret 300 ms'de hâlâ ekranda |
| Girişten sonra | Zemin rengi örtü Özet hazır olana kadar duruyor, sonra kalkıyor |

Cihazda (emülatör, release, ekran kaydı) doğrulananlar: telefonun ekranından
perdeye geçişte işaret kararmıyor; oturum kapalıyken işaret yerinden kalkıyor;
Google ile girişte düğmede bekleme halkası, daire düğmeden yayılıyor, Özet
yükleme ekranı olmadan beliriyor.

## Giriş akışı (7 Kasım 2026, Aşama 06.4)

`test/features/auth/presentation/auth_flow_test.dart`; alanlar etiketlerini
taşıyan `AuthField` içinden bulunur (`test/helpers/auth_flow.dart`).

| Kapı | Neyi tutuyor |
|---|---|
| Erişilebilirlik, açık ve koyu | 2.0× yazıda taşma yok; dokunma hedefi, adlandırma ve kontrast kapıları geçiliyor |
| İstemci doğrulaması | Boş alanla istek gitmiyor |
| Tek istek | Bekleme sürerken ikinci basış istek üretmiyor; gösterge görünüyor |
| Sunucunun reddi | Uyarı formun içinde; düğme geri açılıyor |
| Geçiş oturumdan önce | `onVerified` geçiş bitmeden tamamlanmıyor |
| Bağlantının yanı boş | Telefon genişliğinde yazının yanına dokunmak bağlantı değil |
| Açılış | Sürerken form dokunulmaz; dokunmak açılışı bitirir; hareketi azaltan kullanıcı açılışı izlemez |
| Hesap iki adımda | Parola kuralı tutmadan ikinci adım yok; hesap ilk adımda açılmıyor, `Devam et` kayıt + girişi yapıyor |
| Kaydın reddi | Kişi yazdıklarıyla forma dönüyor, uyarı orada |
| Geri hareketi | Önceki panele dönüyor, uygulamadan çıkmıyor |
| Sıfırlamaya taşınan adres | `Parolamı unuttum` yazılan adresle kod istiyor |
| Oranlı yerleşim, iki telefon | 412 × 915 ve 393 × 852'de alan genişliği ekran − 2 × 24 × katsayı, alan 46 ×, düğme 50 ×, başlık 23 × katsayı (8 Kasım 2026) |
| Tablet ve telefon yatay | Tablette form en büyük telefonun genişliğini geçmiyor; yatayda taşma yok, form kayıyor |
| Google ve Apple | Google bağlı değilse "henüz hazır değil" der; Apple yalnız iPhone'da |
| Google ile giriş | Pencere kapatılırsa hiçbir şey söylenmez ve sunucuya gidilmez; hesabı olan girişte oturum geçiş bitince açılır; hesap yoksa "Bir adım kaldı" önerilen adla açılır, ilk istek hesap açmaz, `Devam et` adı ve işletme cevabını gönderir; alınmış ad alanın altında, kişi panelde kalır; `Vazgeç` girişe döner; pencere açılamazsa formda söylenir |
| Kullanıcı adı | Girişte kullanıcı adı gönderiliyor; kayıtta kural tutmadan ikinci adım yok; alınmış ad alandan çıkınca (yazarken değil) söyleniyor, ad değişince kalkıyor; basınca yeniden soruluyor ve alınmışsa ikinci adım yok; kayıt adı gönderiyor |
| Panelden ayrılınca | Hata yazıları ve sunucunun uyarısı temizleniyor, yazılan e-posta kalıyor |
| Hata zamanlaması | Hata yazarken başka hataya dönmüyor, düzelince kalkıyor; boş alandan geçmek hata yazdırmıyor, dolu alandan çıkınca denetleniyor; gönderim reddedilince imleç ilk hatalı alanda |

**Parolasız hesapta Hesabım** (9 Kasım 2026): `PasswordlessAccountEndpointTests`
— hesap bilgisi `hasPassword: false` döner; silme Google belirteci olmadan ve
başka Google hesabının belirteciyle reddedilir, bağlı hesabın belirteciyle
geçer (veri silici bellek içi veritabanında sahtedir, silmenin kendisi SQL
testlerinde); yanlış kodla parola konmaz, `password/code` postanın gittiğini söyler ve
e-postaya giden kodla parola konur, bu
cihazın yeni oturumu yenilenir ve kullanıcı adı + yeni parolayla giriş
yapılır. Uygulamada `account_page_test`: parolasız hesapta `Parola belirle`
görünür, pencere açılınca kod istenir, posta gitmezse "e-posta servisi
yapılandırılmamış" der ("gönderdik" demez), kod yazılmadan istek gitmez, kod ve
parola gider (mevcut parola gitmez); silme parola alanı açmadan Google
belirteciyle yapılır; Google penceresi kapatılırsa silinmez.

**Parolası da olan hesapta kimlik doğrulama** (10 Kasım 2026, aynı API test
sınıfı): hesap bilgisi Google bağını söyler (`hasGoogle`; Google ile açılmış
hesapta `true`, e-postayla açılmışta `false`); Google'a bağlı ve parolası
olan hesap bağlı Google hesabının belirteciyle silinir, başka hesabınkiyle
reddedilir; Google'a bağlı olmayan hesap Google belirteciyle silinemez;
`Parolamı unuttum`: parolası olan hesaba sıfırlama postası gider (belirleme
postası değil), kodla parola değişir, e-posta doğrulanmış olur ve yeni
parolayla girilir. Uygulamada `account_page_test`: yalnız parolası olan
hesapta `Google ile doğrula` yok; parolasız hesapta kırmızı düğme Google ile
doğrulanmadan kapalı, Google penceresi silmez (`Google ile doğrulandı` ve
seçilen adres yazar), silme ancak kırmızı düğmeyle; pencere kapatılırsa
doğrulama olmaz; iki yöntemli hesapta parola, `ya da` ve Google birlikte,
doğrulanınca parola alanı çekilir, `Vazgeç` geri getirir, silme Google
belirteciyle gider; başka Google hesabı seçildiyse sunucunun cümlesi yazar ve
doğrulama düşer; `Parolamı unuttum` mevcut parola alanını kod kutularıyla
değiştirir ve kod + yeni parola gider.
`Parola belirle` kodu sıfırlamanın kodudur ama postası ayrıdır: API testi
belirleme postasının gittiğini, `BrevoMessageWordingTests` üç postanın
konusunu ve metnini denetler (belirleme postasında "sıfırla" geçmez; ağa
çıkmaz, istek sahte işleyicide yakalanır).
**Hesabım düzeni** (9 Kasım 2026): `account_page_test` başlıkta kullanıcı adı,
e-posta ve doğrulama işaretini; `Çıkış yap`ın `Hesabımı sil`in altında
durduğunu; parola kurallarının yazdıkça işaretlendiğini denetler. Sunucuda
`UserAccountEndpointTests` seçilen kullanıcı adının döndüğünü, kullanıcı adı
olmayan hesapta alanın boş geldiğini denetler. Kareler
`hesabim_screenshot_test` 19–21.

**Google ile giriş, sunucu** (9 Kasım 2026): `GoogleSignInEndpointTests`
(sahte belirteç doğrulayıcıyla, uçtan uca): ilk giriş hiçbir şey yazmaz ve
alınmış adın yerine sayılı öneri döner (`ali` → `ali2`); `Devam et` parolasız
hesabı açar, sonraki giriş doğrudandır, hesap parolayla girilemez ve adı
alınmıştır; alınmış adla `authentication.username_taken`; doğrulanmış e-postalı
hesap bağlanır ve parolası durur; doğrulanmamış hesap Google sahibine geçer,
parola ve eski oturum düşer, yeni oturum yenilenir; Google'ın doğrulamadığı
e-posta var olan hesaba bağlanmaz; geçersiz belirteç 401.
`UsernameSuggestionTests`: önerinin kuralı migration'la aynı (Türkçe harf ve
`+` atılır, kısa ada `kullanici`, 30 karakter, sayı eklenince taban kısalır).
Uygulamada `auth_service_test` iki cevabın (`signed-in`, `signup-required`)
okunmasını ve gönderilen gövdeyi doğrular.

**Kullanıcı adı, sunucu** (8 Kasım 2026): `RegisterUserUseCaseTests`
(normalize, kural dışı ad hiçbir şey yazmadan reddedilir, alınmış ad,
uygunluk sorgusu), `IdentityAccountServiceTests` (ad `UserName`'e yazılır,
alınmış ad e-postadan ayrı raporlanır, e-posta ya da ad — büyük-küçük harf
farksız — ile giriş, bilinmeyen ad ile yanlış parola aynı), `AuthenticationEndpointTests`
(adla kayıt ve giriş, `username_taken`, `invalid_username`, uygunluk ucu ve
kendi oran sınırı), `MigrationHistoryTests.BackfillUsernamesFromEmail_OnlyWritesData`
ve gerçek SQL'de `BackfillUsernamesFromEmail_DerivesAValidUniqueNameForEveryAccount`.

`test/core/routing/page_transition_test.dart`: iPhone'da üstüne açılan sayfa
sağdan kayarak gelir ve soldan kenarından çekince kapanır (geçişsiz eski
hâlde iki test de düşüyordu).

`test/screenshots/giris_akisi_screenshot_test.dart` akışı iPhone 15 (393 ×
852, üstte 59) ve Pixel 8 (412 × 915, üstte 24) çerçevesinde açık ve koyu,
ayrıca telefon yatay (915 × 412) ve tablet (800 × 1280) çerçevesinde çizer;
`SCREENSHOT_DIR` verilince çalışır. Karşılaştırma kaynağı
`design/nomiva-handoff/ekranlar/` kareleridir; kareler **genişlikle** ölçeklenip yan yana
konur. Not: teslim kareleri 340 × 720'lik çerçeveden 1080 × 2220'ye
çevrildiği için dikeyde ~%3 basıktır; dikey konumlar prototipin CSS'iyle
doğrulanır.

## Cihaz üstü hatırlatma (27 Ağustos 2026, Aşama 06 Grup 3)

Hiçbiri platform kanalına dokunmaz: zamanlayıcı bir port arkasındadır ve
planlayıcı saf bir sınıftır.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Aynı günün kalemleri tek bildirim | `reminder_planner_test` | Üç kalem → bir bildirim, gövde `2 ödenecek yükümlülük, 1 kart ekstresi` |
| Gövde finansal veri taşımıyor | aynı dosya | Başlık ve gövdede tutar da karşı taraf adı da yok |
| Taksitin üç türü tek kovada | aynı dosya | Kart, borç ve alacak taksidi → `3 taksit` |
| Seçilmemiş tür planlanmıyor | aynı dosya | Kova kapalıyken o günün bildirimi hiç kurulmuyor |
| Geçmişe bildirim kurulmuyor | aynı dosya | Geçmiş gün ve bugünün geçmiş saati atlanıyor |
| Bozuk tarih listeyi düşürmüyor | aynı dosya | Ayrıştırılamayan satır eleniyor, kalan planlanıyor |
| İzin istenmeden bildirim yok | `reminder_controller_test` | Kapalıyken izin sorulmuyor, planlanan liste bile okunmuyor |
| İzin reddi sessiz | aynı dosya + `reminder_settings_page_test` | Anahtar kapalı kalıyor, ekran söylüyor, uygulama çalışmaya devam ediyor |
| Veri değişince bildirim düşüyor | `reminder_controller_test` | Kalem listeden düşünce kurulu bildirim de düşüyor |
| Okunamayan liste kurulu bildirimi silmiyor | aynı dosya | Hata sonrası zamanlayıcı olduğu gibi kalıyor |
| Oturum kapanınca unutuluyor | aynı dosya | Ayar siliniyor, bütün bildirimler iptal ediliyor |
| Saat ve tür değişimi listeyi taşıyor | aynı dosya | Yeni saat/kova hemen yeniden kuruluyor |
| Ekran kapalıyken sade | `reminder_settings_page_test` | Yalnız ana anahtar; tür ve saat bölümleri yok |
| Hiç tür seçili değilken | aynı dosya | "Hatırlatma kurulmadı" yazıyor |
| Gizlilik notu her hâlde duruyor | aynı dosya | Kilit ekranı uyarısı ekranda |
| Menüdeki yeri | `more_page_test` | `Hatırlatmalar` satırı `Raporlar` ile `Veri ve yedek` arasında |

## Varsayılan kapsamın uygulamadan ayarlanması (27 Ağustos 2026, Aşama 06 Grup 4)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Kapsamı görmeyende alan yok | `default_scope_form_test`, `finance_feature_test` | Hesap, kategori ve kart formunda alan hiç çizilmiyor |
| Üç konum çiziliyor | `default_scope_form_test` | `Belirtilmedi · İşletme · Şahsi` |
| Seçilen kapsam gidiyor | aynı dosya + `finance_feature_test` | Hesap, kategori ve kartta seçim isteğe geçiyor |
| Düzenleme kapsamı düşürmüyor | `default_scope_form_test` | Ad değiştirilirken mevcut etiket olduğu gibi geri gidiyor |
| `Belirtilmedi` gerçekten boşaltıyor | aynı dosya | Dolu bir etiket kaldırılabiliyor |
| İstek gövdesi sözleşmeye uyuyor | `account_feature_test`, `category_feature_test` | `defaultScope` create ve update gövdesinde |

## Fazla ödenmiş kart bakiyesi (27 Ağustos 2026, Aşama 06 Grup 5)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Alacaklı bakiye kırpılmıyor | `SqlServerPersistenceIntegrationTests.OverpaidCard_KeepsItsCreditBalanceInDebtLimitAndNetWorth` | Gerçek SQL: borç −500, kart dağılımı −500, net varlık kart alacağını içeriyor |
| Kullanılabilir limit limitin üstüne çıkıyor | aynı test + `CreditCardTests` | Alacaklı kartta limit + alacak; limiti aşmış kartta hâlâ sıfır |
| Devir alacağı düşüyor | `CreditCardStatementTests.Create_WhenPreviousPeriodWasOverpaid_...` | Negatif devir bu dönemin ekstresinden düşüyor |
| Ekstre negatif borç istemiyor | `CreditCardStatementTests.Create_WhenTheCreditExceedsThePeriod_...` | Devir dönemi aşsa bile ödenecek tutar sıfır, durum `Paid` |
| İstemci cümleyi çeviriyor | `finance_feature_test` | Liste `alacağınız var` diyor, ayrıntı `Kart alacağınız` yazıyor, `Borç -` hiç geçmiyor |
| Özet satırı ad ve yön değiştiriyor | `dashboard_sections_test` | `Kart alacağı`, gelir tonu, ekran okuyucuya `net varlığa eklenir` |
| İşaret yardımcıları | `card_credit_balance_test` | `isNegative` ve `unsigned` tutarı bozmadan işareti okuyor/atıyor |

## Fiş/dekont kabul turunun getirdiği testler (27 Ağustos 2026, Aşama 06 Grup 6)

Turda bulunan iki kusur, bir daha sessizce dönmesin diye kendi kapılarını
getirdi. İkisi de **JSON'dan** kuruluyor: eski testler nesneleri elle inşa
ettiği için ayrıştırma hatası hiç görünmüyordu.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Eşleşen iade gövdeden okunuyor | `receipt_repository_test` | `refundMatch` iç nesneden ayrıştırılıyor; kimlik ve tutar yerinde |
| Kısmi iadede kalan tutar | aynı dosya | `remainingAmount` sunucudan geliyor, `isPartial` doğru |
| Borç formunda kapsam alanı | `debt_scope_test` | Kapsamı gören kullanıcıda çiziliyor, görmeyende hiç yok |
| Seçilen kapsam istekle gidiyor | aynı dosya | `scope: business` gövdede |
| Zincir çözülemezse istek gitmiyor | aynı dosya | Alanın yanında söyleniyor; sunucunun reddi ekrana düşmüyor |
| Kaynağın varsayılanı forma doluyor | aynı dosya | Hesabın etiketi alana geliyor ve gönderiliyor |


## Bütçe ekranı iyileştirmeleri (27 Ağustos 2026, Aşama 06 Grup 7)

Grubun sekiz maddesi de kendi kapısını getirdi. Backend'de tek yeni uç var
(silme) ve sahiplik kanıtı pozitif **ve** negatif senaryoyla yazılı.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Silme sahiplik sınırı | `FinancialQueryEndpointTests.DeleteBudget_RemovesOwnLimitAndReopensTheCategoryForThatMonth` | Başkasının bütçesi 404; sahibin bütçesi 204; ikinci silme yine 404 |
| Silme kategoriyi ay boyunca geri açıyor | aynı test | Silinen kategoriye aynı ay yeni bütçe kurulabiliyor (tekil indeks) |
| Silme istemcide | `budgets_controller_test`, `budgets_page_test` | Onay reddedilirse istek gitmiyor; hata satırı listede kalıyor |
| Silme rotası | `budget_repository_test` | `DELETE /api/v1/budgets/{id}` |
| Geçen aydan kopyalama | `budgets_controller_test` | Önceki ay okunuyor, bu ayda karşılığı olan kategori atlanıyor, limiti ezilmiyor |
| Kopyalanacak bir şey yoksa | aynı dosya | Sessiz kalmıyor, tek cümleyle söylüyor |
| Boyutu görmeyende `scope` gitmiyor | aynı dosya | Kopyalama isteğinde alan hiç yok |
| Uzak aya tek okumayla gitme | aynı dosya + `budgets_page_test` | Dönem seçici; sekiz ay = tek istek, aynı ay yeniden okunmuyor |
| Bütçe kapsam taşıyor | `budget_repository_test` | `scope` gövdeden okunuyor; create'te seçim gidiyor, boşsa alan hiç gitmiyor |
| Kategorinin varsayılanı okunuyor | aynı dosya | `defaultScope` dolu ve boş iki kategori |
| Satır hangi tarafı sınırladığını yazıyor | `budgets_page_test` | Boyut görünürken kapsam etiketi var, görünmezken hiç yok |
| Formda zincir önizlemesi | aynı dosya | `Kapsam` alanı ve kategori varsayılanı cümlesi |
| Aşımdan önce uyarı | aynı dosya | %85'te uyarı rozeti, `aşıldı` metni yok |
| Eşik altında sessizlik | aynı dosya | %40'ta yalnız `Kalan:` satırı |
| Özet kartı da eşiği bildiriyor | `dashboard_sections_test` | `1 bütçe limitine yaklaştı` ayrı sayılıyor, `limit içinde`ye karışmıyor |
| Bütçeli kategori listeden düşüyor | `budgets_page_test` | Sunucunun `duplicate_period` cevabına hiç gidilmiyor |
| Düzenleme alanı ham dört ondalık göstermiyor | aynı dosya | Alanda `100`, `100.0000` değil |
| Harcama dökümü | aynı dosya | Kanonik feed okunuyor; satır, tarih ve kaynak adı yerinde |
| Döküm boşsa | aynı dosya | Boş liste yerine cümle |


## Kabul turu bulgularının kapanması (28 Ağustos 2026, Aşama 06 Grup 8)

27 Ağustos cihaz kabul turunda bulunan üç kusur (`docs/backlog.md` 6, 7 ve 8).
Üçünün de kapısı ayrı, çünkü üçü ayrı sınıftan: biri istemcinin hata sözlüğü,
biri boş durumun ölçüsü, biri fiş sözleşmesi.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Hiçbir kod İngilizce cümleye dönmüyor | `api_error_messages_test` | Backend'in ürettiği kod kesiti; `The `, `is required`, `scope` gibi sızıntı işaretleri aranıyor |
| Tam kod katmanı kalıbı eziyor | aynı dosya | `accounts.in_use` pasife alma yolunu da söylüyor |
| Kalıp katmanı alan adıyla kuruluyor | aynı dosya | `transactions.not_found` → "İşlem bulunamadı…" |
| Kabul turunda görülen cümle | aynı dosya | Dört `*.scope_unresolved` kodu Türkçe; `scope` kelimesi geçmiyor |
| Bilinmeyen alan da cümle alıyor | aynı dosya | Sözlükte olmayan alan, sebebi biliniyorsa nötre düşmüyor |
| Karşılıksız kod nötre düşüyor | aynı dosya + `api_client_test` | Sunucunun `detail`'i ekrana hiç çıkmıyor; biçimsiz kod da nötr |
| UTF-8 gövde hâlâ ayrıştırılıyor | `api_client_test` | Ölçülen şey artık kodun okunması, sunucunun cümlesi değil |
| Kartsız kullanıcı boş durumu görüyor | `finance_feature_test` | Fişten gelen yönlendirme kutusu VE `Henüz kredi kartı yok` birlikte |

## Secret taraması (28 Ağustos 2026, Aşama 06.1 Grup 1)

Tarama üç ayaklıdır ve iki yerde yaşar. Çalışma ağacı bir **test**tir: her
`dotnet test` koşusunda ve CI'ın her push'unda çalışır, ayrı araç kurulumu
istemez. Repo geçmişi ve üretilen APK bir teste sığmaz; onlar
`scripts/Invoke-SecretScan.ps1` içindedir ve CI'da kendi işinde koşar.

Aranan şey **değerin biçimidir**, anahtarın adı değil: bir sağlayıcı anahtarı
hangi değişkene atanırsa atansın aynı şekle sahiptir. Bulgu raporlanırken
eşleşen değer hiçbir koşulda basılmaz — rapor türü ve yeri taşır.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Çalışma ağacında secret yok | `SecretScanTests` | Sağlayıcı anahtarı, özel anahtar bloğu, kodlanmış JWT ve parolalı connection string biçimleri |
| Tarama gerçekten okuyor | aynı dosya | Kaynak ağacında bu dosyanın kendisi, `appsettings.json` ve `compose.yaml` gezilenler arasında |
| Tarama gerçekten buluyor | aynı dosya | Sentetik bir anahtar geçici dizine yazılıyor ve tarama onu buluyor; hiçbir dosyayı okumayan tarama da yeşil görünürdü |
| Yapılandırma secret taşımıyor | `ConfigurationSecurityTests` | `appsettings.json` **ve** `appsettings.Development.json`; `ConnectionStrings`, `Jwt:SigningKey`, `Gemini:ApiKey`, `Brevo:ApiKey` |
| Kapı boşalmıyor | aynı dosya | Taranan dosya kümesi doğrulanıyor; bir yeniden adlandırma kapıyı sessizce boşaltamaz |
| Repo geçmişi temiz | `Invoke-SecretScan.ps1` (CI işi) | Bütün commit'lerin ağacı; `fetch-depth: 0` zorunlu, sığ klonda tarama hiçbir şey görmez |
| APK temiz | aynı betik | `--dart-define` değerleri, gömülü yapılandırma ve asset'ler; APK CI'da üretilmediği için ayak yerelde koşar |

Kapının kırıldığı denendi: sentetik bir anahtar taşıyan paket taratıldığında
betik bulguyu türüyle raporladı ve **1** ile çıktı.

## Yerel web CORS kapısı (2 Eylül 2026, Aşama 06.2)

`CorsPolicyTests`, gerçek API pipeline'ına preflight isteği gönderir. İzinli
`http://localhost:65087` origin'i `Access-Control-Allow-Origin` başlığını ve
204 cevabını alır; yapılandırılmamış origin aynı başlığı alamaz. Politika yalnız
Development ortamında bağlanır ve authentication/authorization yerine geçmez.

## Bağımlılık zafiyet taraması (28 Ağustos 2026, Aşama 06.1 Grup 2)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Zafiyetli paket yok | CI `backend` işi | `dotnet list package --vulnerable --include-transitive`; komut bulgu bulduğunda sıfırdan farklı dönmediği için çıktı okunup iş elle kırılıyor |
| Duyurulu pub paketi yok | CI `flutter` işi | `scripts/Invoke-PubAdvisoryScan.ps1`; `pub outdated --json --show-all` çıktısındaki `isCurrentAffectedByAdvisory` ve `isCurrentRetracted` bayrakları. `--show-all` zorunlu: varsayılan JSON yalnız yeni sürümü olan paketi listeler ve en güncel sürümdeki bir paketin duyurusu görünmezdi |
| Flutter testleri yükseltmeden sonra geçiyor | `flutter test` | Kısıt içi 14 paket yükseltildi; 873 testin hepsi geçti |
| Temiz derleme kuruluyor | `flutter build apk --debug` | Önbelleksiz kurulum; AGP 9 altında `share_plus` derlenmiyordu ve kırılma yalnız temiz ağaçta görünüyordu |

Test projelerinin bağımlılıkları ürüne girmez ve bu iddia ölçüldü: Android
`releaseRuntimeClasspath` içinde `junit`, `espresso` veya eski `guava` yok;
üçü de yalnız `integration_test` projesinde.

## Yetkilendirme kapsamı denetimi (28 Ağustos 2026, Aşama 06.1 Grup 3)

Denetim `OwnershipIsolationTests` içinde tek yerde toplandı; gerekçesi
`documentation/permissions.md` içindedir.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Başkasının kaydı = olmayan kayıt | `AnotherUsersRecord_AnswersExactlyLikeAMissingOne` | Kimlik taşıyan 46 uç; her biri sahibin kimliğiyle ve hayalet kimlikle çağrılıyor, iki statü aynı ve 404 olmak zorunda |
| Liste sahibin kaydını göstermiyor | `ReadEndpoints_ShowNothingThatBelongsToAnotherUser` | Kimlik taşımayan 31 okuma ucu; sahibin hiçbir kimliği saldırganın gövdesinde geçmiyor |
| Ölçüm boş değil | aynı test | Sahibin 24 kimliğinin hepsi aynı uçlarda **kendisine** görünüyor; görünmeyen kayıt için "saldırgan görmüyor" demek bir şey söylemez |
| Liste eskimiyor | `EveryOwnerScopedRoute_IsProbed` | Prob tablosu uygulamanın gerçek route tablosuyla karşılaştırılıyor; kimlik taşıyan yeni uç yazılmazsa takım kırmızı |
| Muafiyet listesi de eskimiyor | aynı test | Artık var olmayan bir uç için yazılmış gerekçe, denetimi olduğundan geniş gösterirdi |
| Taksit planı yoksa 404 | aynı denetim + `installments.not_found` | Denetimin bulduğu tek kusur: gerçekleştirme ucu bulunamayan plan için 400 dönüyordu |
| Yeni kod Türkçe konuşuyor | `api_error_messages_test` | `installments.not_found` → "Taksit planı bulunamadı…" |

## Log ve hata cevabı sızıntısı (28 Ağustos 2026, Aşama 06.1 Grup 4)

Elle bakmak bir kereliktir; denetim testtir. Gerçek bir oturum koşturuluyor
(kayıt, giriş, hesap/kategori/işlem/cari yazma, doğrulama kodu, bozuk gövde,
yanlış parola, sorgu dizeli okuma) ve üretilen log gövdesi taranıyor.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Ürünün yapılandırmasıyla log temiz | `NothingSensitive_ReachesTheLog` | E-posta, parola, tutar, açıklama, karşı taraf adı, access/refresh token ve doğrulama kodu log gövdesinde hiç geçmiyor |
| Seviye yükselince de temiz | `OurOwnLogStatements_CarryNothingSensitive` | Bütün süzgeçler kalkıp `Trace`'e inildiğinde `BusinessFinance.*` satırlarında aynı sekiz değerin hiçbiri yok |
| Tarama boş değil | her ikisi | Hiçbir satır okumayan bir tarama da yeşil görünürdü |
| İstek logu `Warning`'de kalıyor | `RequestLogging_StaysAtWarning` | ASP.NET Core istek satırını sorgu dizesiyle birlikte loglar; kategori seviyesi sınırın kendisi |
| Hata cevabı iç yapı anlatmıyor | `ErrorResponse_TellsNothingAboutTheServer` | Ele geçmemiş istisnada gövdede yığın izi, istisna türü/mesajı, SQL metni, iç dosya yolu yok — **Development ve Production ayrı ayrı** |
| Ekrana çıkan cümlenin kaynağı belli | `error_surface_test` | `lib/` taranıyor: `$error` ve `error.toString()` yasak, `error.message` (sözlük cümlesi) serbest |
| Kaynak taraması gerçekten okuyor | aynı dosya | 100'den fazla dosya ve `api_error_messages.dart` gezilenler arasında |

## Tarama kapılarının kendisi (31 Ağustos 2026, Aşama 06.1 Grup 5)

Dört taramanın hepsi CI'da koşar. Üçü `dotnet test` adımının içindedir, çünkü
ölçtükleri şey uygulamanın kendi davranışıdır ve test koşusundan ayırmak aynı
şeyi iki kez kurmak olurdu; ikisi ayrı iş ister, çünkü ayrı araç zinciriyle
çalışır.

| Tarama | CI'daki yeri |
|---|---|
| Secret — çalışma ağacı | `backend` işi, `dotnet test` (`SecretScanTests`) |
| Secret — repo geçmişi | `secret-scan` işi, `Invoke-SecretScan.ps1` (`fetch-depth: 0`) |
| Bağımlılık — backend | `backend` işi, `dotnet list package --vulnerable` |
| Bağımlılık — pub | `flutter` işi, `Invoke-PubAdvisoryScan.ps1` |
| Yetkilendirme kapsamı | `backend` işi, `dotnet test` (`OwnershipIsolationTests`) |
| Log ve hata cevabı | `backend` işi, `dotnet test` (`LeakageTests`) |

**Kapının kırıldığı denendi.** Yeşil bir kapı, çalıştığını değil yalnız bugün
bir şey bulmadığını söyler; ikisini ayırmanın tek yolu bir bulgu enjekte
etmektir. Dört tarama için de ayrı ayrı yapıldı:

| Enjekte edilen bulgu | Nerede görüldü |
|---|---|
| Sentetik anahtar taşıyan bir paket | `Invoke-SecretScan.ps1` bulguyu türüyle raporladı ve **1** ile çıktı |
| Sentetik duyuru raporu (`-ReportPath`) | `Invoke-PubAdvisoryScan.ps1` bulguyu raporladı ve **1** ile çıktı |
| Tek hesap okumasından sahiplik yüklemi düşürüldü | `AnotherUsersRecord_AnswersExactlyLikeAMissingOne` kırmızı |
| Hata gövdesine istisna mesajı bırakıldı | `ErrorResponse_TellsNothingAboutTheServer` iki ortamda da kırmızı |

Enjeksiyonlar yalnız yerelde yapıldı ve hiçbiri commit edilmedi. Sahiplik
yüklemini düşürmek yan etki olarak beş testi daha kırdı; kapının kırıldığını
söyleyen test yine de doğru testtir, çünkü ötekiler bir davranışı, o denetim
sınırın kendisini ölçer.

## Kabul turunun bulduğu iki kusur (31 Ağustos 2026)

Aşama 06.1'in Pixel 8 turu iki kusur buldu; ikisi de düzeltildi ve teste
bağlandı. İkisi de aynı türden: sunucu doğru davranıyordu, arayüz onu ya
söylemiyor ya taşımıyordu.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Kart detayı yazma sonucunu söylüyor | `finance_feature_test.dart` → `kart detayı yazma sonucunu kendi ekranında söyler` | Reddedilen yazmada hata, başarılı yazmada onay **bu** ekranda görünüyor; kapatılabiliyor. Kusurdan önce mesaj yalnız kart listesinde çiziliyordu ve reddedilen ödeme sessizce kayboluyordu |

Fikstür ve belge üreticisi turun kendi araçlarıdır, kapı değildir:
`scripts/New-AcceptanceFixture.ps1` hesabı API üzerinden dolduruyor,
`scripts/new-sample-documents.py` fiş/fatura/dekont örneklerini üretiyor.
İkisi de `documentation/local-setup-and-acceptance.md` içinde anlatılıyor.

## Aşama 06.3 Grup 1 — kesin hatalar (29 Eylül 2026)

28 Eylül denetiminin kesin hataları. Kontroller: backend SQL dahil geçti
(Domain 313, Application 325, Api 237, Infrastructure 203 + 2 canlı test
atlandı), format temiz; Flutter analyze temiz, 907 test geçti (19 ekran
görüntüsü testi atlandı), format temiz.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| U11 — bakiyeyi değiştiren her olay Kasa'yı yeniler | `financial_data_changes_test.dart` → `every event that can move an account balance refreshes Kasa`, `a card charge leaves Kasa alone` | Hesapları yükselten on üç olayın hepsi `cash` hedefini de yükseltiyor; kart harcaması yükseltmiyor |
| U11 — Kasa sinyali dinliyor | `cash_pos_feature_test.dart` → `başka ekrandaki nakit hareket Kasa ve POS listesini yeniler`, `Kasa kendi sayımından sonra kendini bir kez yükler` | Kusur yalnız sinyalde değildi: Kasa ve POS controller'ları `cash` hedefini hiç dinlemiyordu. Artık yeniden yükleniyorlar, kasa listesini de tazeliyorlar, kendi değişikliklerinde iki kez yüklenmiyorlar, kapandıktan sonra dinlemiyorlar |
| U12 — geçişin geri alınması (Domain) — **2 Ekim 2026'da yatışa taşındı** (aşağıda "Aşama 06.3 Grup 5"); bu satırdaki testler ve `/transfer` uçları kalktı | `PosSettlementTests.RevertTransfer_PutsTheMoneyBackOnTheRoadWithoutTouchingTheSale`, `RevertTransfer_IsRefusedOnACancelledSettlement` | Geri alma yalnız hesaptaki net tutarı geri çekiyor; satış ve komisyon kalıyor; idempotent; iptal edilmiş kayıtta reddediliyor |
| U12 — geri alma ve iptal uçları | `PosSettlementEndpointTests.WrongTransferCanBeReverted_AndAWrongSaleCanBeCancelled` | Bakiye, aylık rapor ve yoldaki para üzerinden: geri alma → para yeniden yolda, satış kalıyor; iptal → satış, komisyon ve yoldaki tutar düşüyor; ikisi de idempotent; iptal edilmişin geçişi `409`; yabancı kullanıcı `404` |
| U12 — sahiplik | `OwnershipIsolationTests` | İki yeni uç prob listesinde; route tablosu karşılaştırması onları da istiyor |
| U12 — istemci | `cash_pos_feature_test.dart` → `geçiş geri alınır ve kayıt iptal edilir…`, `POS deposu geri almayı ve iptali DELETE ile gönderir`, `POS ayrıntısı geçişi geri alır ve kaydı onayla iptal eder` | Geri alma bütçeyi yükseltmiyor, iptal yükseltiyor; iki eylem de onaysız çalışmıyor; yoldaki kayıtta "geri al" yok |
| U10 — sayımdan sonra değişim | `CashCountEndpointTests.MovementAfterACount_IsReportedAsAChangeSinceTheCount` ve düzeltme senaryosundaki `ChangeSinceCount = 0` | T1b: tutan sayımdan sonra dün tarihli gider girilince `changeSinceCount = -25`; düzeltmeden sonra sıfır; sayım yoksa boş |
| U10 — ekran | `cash_pos_feature_test.dart` → `sayımdan sonra değişen kasa "oturdu" demez`, `sayımdan sonra girilen kayıt iki ihtimali de söyler`, `Son sayımlar bugünün sayımını da gösterir` | Durum `Sonradan kayıt girildi`; değişim ayrı satır değil, `Uygulamaya göre`nin altında kısa açıklama; tek cümlelik yönlendirme; "oturdu" metni yok. Bugünkü sayım `Son sayımlar`da da görünüyor (29 Eylül emülatör denemesinden sonra kullanıcının seçimi) |
| U8 — içe aktarımda atla | `data_tools_feature_test.dart` → `atlanan hazır satır içe aktarmaya gönderilmez`, `parayı yalnız taşıyan satır açıklamasından tanınır, ipucu temkinlidir` | Atlanan satır onay isteğine girmiyor, geri alınabiliyor; ipucu Türkçe harflerle eşleşiyor, "EFT", "havale" ve "posta" yakalanmıyor |
| V-U6 — tarih alanı etiketi | `app_date_field_test.dart` → `boş alanda etiket yer tutucunun üstünde durur` | Etiket ile "Seçilmedi" üst üste binmiyor |
| V-U8, V-U9 — plan satırı | `planning_feature_test.dart` → `plan satırı en erken bekleyen kalemi ve sıklığı Türkçe yazar` | Üç aylık plan "Üç ayda bir" yazıyor; bekleyen kalem varken satır onun tarihini gösteriyor ("Sıradaki 17 Ağustos"), üretilecek bir sonrakini değil |

## Aşama 06.3 Grup 2 — KDV, indirilebilirlik ve muhasebeci paketi kalktı (29 Eylül 2026)

ADR 0018 İ2. Aşama 05'in KDV, indirilebilirlik ve muhasebeci paketi testleri
(`VatDetailsTests`, `VatCarryingRecordsTests`, `TaxDeductibilityTests`,
`TaxDeductibilityResolutionTests`, `VatContractEndpointTests`,
`TaxDeductibilityEndpointTests`, `AccountantPackageEndpointTests`, ilgili SQL,
fiş ve Flutter testleri) davranışla birlikte silindi. Yerlerine yokluğu ve
yükseltmeyi tutan kapılar geldi.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Migration sırası ve kapsamı | `MigrationHistoryTests.RemoveVatAndTaxDeductibility_DropsChecksBeforeColumnsAndTouchesNothingElse` | Yalnız CHECK ve kolon düşürülüyor; on beş kolonun tam listesi; kısıtlar kolonlardan önce; geri dönüşte kolonlar nullable ve varsayılansız, kısıtlardan önce |
| Dolu veritabanında yükseltme | `SqlServerPersistenceIntegrationTests.RemoveVatAndTaxDeductibility_DropsTheColumnsAndKeepsTheRecords` | `AddCashCountExpectedSnapshot` adımında KDV'si ve indirilebilirliği dolu satır yazılıyor; yükseltmeden sonra kayıt ve tutarı yerinde, kolonlar ve `CK_*` kısıtları yok |
| Yedek v11 | `DataPortabilityTests.BackupV11_CarriesNoVatOrDeductibilityAndRoundTripsGoalScope`, `BackupV10_IsRejectedAndWritesNothing` | Dosyada `vat…` ve `…TaxDeductible` anahtarı yok; v10 reddediliyor |
| Paket uçları yok | `OwnershipIsolationTests.AccountantPackageRoutes_AreGone` | Route tablosunda `accountant` geçen uç kalmadı |
| Fiş KDV'yi forma taşımıyor | `ReceiptDraftValidatorTests.Validate_ReceiptPrintsVat_LeavesTheTotalAloneAndWarnsNothing` | Okunan KDV toplamı değiştirmiyor, uyarı üretmiyor; taslakta KDV alanı yok (derleme düzeyinde) |
| Formlarda vergi alanı yok | `quick_add_tax_test.dart`, `obligation_form_page_test.dart` → `has no VAT section and sends no VAT` | İşletmesi olan kullanıcının gider, gelir ve yükümlülük formunda `KDV` metni ve `Vergiden düşülebilir` yok; hesap ve kart isteğinde `vat…`/`…TaxDeductible` anahtarı gitmiyor |
| Menüde paket yok | `more_page_test.dart` | `Vergi` grubunda yalnız `Vergi takibi`; `Muhasebeci paketi` yok |

## Aşama 06.3 Grup 3 — vergi bir nakit planıdır: backend (30 Eylül 2026)

ADR 0018 İ1–İ9. Tanımlı vergi `taxKind` dolu bir tekrarlayan plandır, ödenen
vergi vergi işaretli kategorideki bir giderdir. Flutter tarafı bu tabloya ekranla
birlikte girecek.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| "Seçilen aylarda" ritmi | `TaxPlanTests.SelectedMonths_*` | Mayıs–Kasım ay sonu (31 May → 30 Kas → 31 May); Şub/May/Ağu/Kas 17'si yıl dönümünü aşıyor; "atla" kısa ayı geçiyor |
| "Ay sonu" | `TaxPlanTests.MonthEnd_IsTheLastDayEvenWhenTheStartMonthIsShort` | 30 Eyl → 31 Eki → 30 Kas → 28 Şub |
| Ritme uymayan başlangıç | `TaxPlanTests.AStartOffTheRhythm_IsRejected`, `SelectedMonths_RequireAtLeastOneMonth_AndBelongOnlyToThatRhythm` | Seçilmemiş ay ya da yanlış gün reddediliyor; ay kümesi yalnız o ritimde |
| Tutarsız/kaynaksız yalnız vergi | `TaxPlanTests.OnlyATaxPlan_MayLackAnAmount`, `ATaxPlan_NeedsAName_AndMustBeAnExpense`, `TaxEndpointTests.AnOrdinaryPlanWithoutSource_IsRefused` | Sıradan planda tutar ve kaynak zorunlu (ADR 0005); vergi planı ad ister ve gider olmalı |
| Vergi işareti | `TaxPlanTests.OnlyAnExpenseCategory_CanBeMarkedAsTax`, `TaxEndpointTests.TheTaxMark_BelongsToExpenseCategoriesAndSurvivesARename` | Gelir kategorisi işaretlenemiyor; alanı göndermeyen güncelleme işareti değiştirmiyor |
| Tek sonuç (İ7) | `TaxPlanTests.AClosedItem_HasNoResultOfItsOwn_AndTakesNoSecondOne`, `TaxEndpointTests.AClosedItem_CannotBePaidAgain` | Kapatılmış kalem ikinci ödeme almıyor (`recurring.already_settled`, `tax_payments.item_not_pending`) |
| Tutar bilinmeden ödeme yok | `TaxPlanTests.AnItemWithoutAmount_CannotBeRealizedUntilTheAmountIsKnown`, `TaxEndpointTests.PayingAnItemWithoutAmount_RequiresTheAmount`, `PayingAnUnsourcedItem_RequiresAnAccountOrCard` | `recurring.amount_required`, `recurring.source_required` |
| "Ödedim" ödeme gününe | `TaxEndpointTests.PayingAnItem_WritesOnThePaymentDay_AndUndoReturnsItToPending`, `TaxUseCaseTests.PayingWithACard_WritesACardChargeOnThePaymentDay` | Kayıt ödeme gününe ve seçilen kaynaktan; vadesi gelmemiş kalem ödenebiliyor; kartla ödeme kart harcaması |
| Geri alma | aynı test, `TaxPlanTests.Reopen_ReturnsASettledItemToPending`, `TaxUseCaseTests.UndoingAClosedItem_PointsAtItsPayment` | Gider iptal, kalem bekleyene döner ve tutarı kalır; kapatılmış kalem kendi ekranından geri alınmaz |
| Tanımsız toplu ödeme ve tekrar gönderim | `TaxEndpointTests.ATaxPaymentWithoutDefinitions_IsOneExpense_AndARetryWritesNothingNew`, `TaxUseCaseTests.ATaxPaymentSentTwice_IsWrittenOnce`, `TheSameRequestIdOfTwoUsers_GivesTwoPaymentIds` | Tek gider; aynı istek ikinci gider yazmıyor; iki kullanıcı aynı istek kimliğiyle çarpışmıyor |
| Kapatma ve iptalle açılma | `TaxEndpointTests.ATaxPayment_ClosesItems_AndCancellingItAnywhereReopensThem`, `TaxUseCaseTests.ATaxPayment_ClosesTheChosenItems` | Seçilen (üretilmemiş olanlar dahil) kalemler kapanıyor; İşlemler'den iptal onları açıyor |
| Yalnız vergi kalemi, yalnız vergi kategorisi | `TaxEndpointTests.ATaxPayment_CannotCloseAnOrdinaryPlan`, `ATaxPayment_ToACategoryNotMarkedAsTax_IsRefused`, `ATaxPlan_OnACategoryNotMarkedAsTax_IsRefused` | `tax_payments.item_not_tax`, `*.category_not_tax` |
| Tutarsız kalem tahmin edilmiyor (İ5) | `TaxEndpointTests.ATaxWithoutAmountOrSource_IsPendingButCountedNeverEstimated` | Planlanan satırda `amount = null`, `upcomingOutgoingTotal` 0, `unknownAmountCount` 1 |
| "Tutar belli oldu" | `TaxEndpointTests.KnowingTheAmountEarly_WritesTheItemNotThePlan` | İleri bir kaleme yazılıyor, plan boş kalıyor |
| Ritim değişikliği | `TaxEndpointTests.ChangingTheRhythm_RestartsThePlanAfterItsHistory`, `TaxUseCaseTests.ChangingTheRhythm_RebuildsPendingItemsAndKeepsPaidOnes`, `TaxPlanTests.Reschedule_MustStartAfterTheLastSettledItem` | Bekleyenler yeniden kuruluyor, ödenen kalıyor; yeni başlangıç son ödenenden önceyse `recurring.reschedule_before_history` |
| Düzenlemede o dönemin tutarı | `TaxPlanTests.FollowPlan_KeepsAnAmountWrittenForThatPeriod` | Plandan gelen tutar planı izliyor, yazılmış tutar korunuyor |
| Vergide kapsam (İ9, 30 Eylül güncellemesi) | `TransactionScopeResolutionTests.ResolveTax_TakesTheChoiceOrTheProfileSide`, `TaxUseCaseTests.ATaxPaymentFromAPersonalAccount_StaysOnTheProfileSide`, `ATaxPlanOnAPersonalCard_TakesTheChoiceOrTheProfileSide`, `TaxEndpointTests.TaxScope_FollowsTheProfileUnlessChosenExplicitly`, `ATaxPaymentFromAPersonalAccount_StaysBusiness` | Açık seçim → profil; şahsi etiketli hesap ya da kart vergiyi şahsi yapmıyor |
| Bekleyenlerin toplamı gecikeni sayar | `TaxUseCaseTests.TheTaxOverview_TotalsPendingItemsIncludingOverdue`, `TaxEndpointTests.OverdueTaxItems_CountInTheTaxTotal_AndInTheirOwnPlannedTotal` | `pendingTotal` gecikenler dahil, tutarsız kalem sayıya giriyor; planlanan görünümde `overdueOutgoingTotal` ayrı, "7 günde çıkacak"a eklenmiyor |
| Gecikmiş yükümlülük toplamı | `PlannedActivityUseCaseTests.Execute_SumsOverdueObligationsSeparately` | Gecikmiş gider toplanıyor, tutarsız gecikmiş sayılıyor, gecikmiş gelir girmiyor |
| Tanım ayrıntısında sıradaki 3 | `TaxUseCaseTests.ThePlanDetail_ShowsOverdueAndTheNextThree`, `TaxEndpointTests.ThePlanDetail_ShowsTheNextThreeEvenForASparseRhythm` | Gecikmişlerin hepsi + vadesi gelmemiş ilk üç; yılda iki kez ödenen verginin üç kalemi görünüyor |
| Toplu vergi tanımlama | `TaxUseCaseTests.CreatingSeveralTaxPlans_WritesThemTogether`, `CreatingSeveralTaxPlans_WithOneInvalid_WritesNone`, `CreatingSeveralTaxPlans_RefusesAnOrdinaryPlan`, `TaxEndpointTests.SeveralTaxes_AreDefinedTogether_OrNotAtAll`, `DefiningTaxesTogether_RefusesAnOrdinaryPlan` | Tek yazma; biri geçersizse (başkasının kategorisi dahil) hiçbiri yazılmıyor; vergi türü boş öğe `taxes.plan_not_tax` |
| Sahiplik | `OwnershipIsolationTests` | Beş yeni kimlikli uç (düzenleme, tutar, geri alma, vergi ayrıntısı, ödeme geri alma) başkasının kaydında ve olmayan kayıtta aynı 404; vergi ekranı ve Ödenenler başkasının kimliğini göstermiyor |
| Migration sırası | `MigrationHistoryTests.AddTaxPlans_LoosensBeforeItConstrainsAndLosesNothing` | Kolon düşmüyor; kısıtlar önce düşüp en son kuruluyor; backfill `IsTax`'tan sonra, kısıtlardan önce; yeni kolonlar nullable ve varsayılansız |
| Dolu veritabanında yükseltme | `SqlServerPersistenceIntegrationTests.AddTaxPlans_UpgradesAPopulatedDatabaseWithoutLosingAnything` | Eski plan ve kalemi yerinde; iki varsayılan vergi kategorisi işaretli, gelir kategorisi değil; tutarsız, kaynaksız ve ay kümesiz sıradan plan SQL'de reddediliyor (NULL "bilinmiyor" diye geçmiyor); kalıcı DEFAULT yok |
| Gerçek SQL'de vergi planı | `SqlServerPersistenceIntegrationTests.TaxPlans_PersistClosedItemsAndReadAsPaymentsAndPendingItems` | Kaynaksız, tutarsız plan kalıcı; kapatılmış kalem ödemesini taşıyor; kısıtlar tutarsız durumu reddediyor; Ödenenler gider ve kart harcamasını tek sorguda birleştiriyor; projection tutarsız kalemi taşıyor |
| Yedek v11 | `DataPortabilityTests.BackupV11_RoundTripsTaxPlansWithTheirHistory` | Vergi türü, ay kümesi, ay sonu, ödenmiş/kapatılmış/bekleyen kalemler, ritmi değişmiş geçmiş ve yazılmış tutar kayıpsız dönüyor; kapatan ödeme yeni kimliğine bağlanıyor |
| Sorgu bütçesi | `SqlServerPersistenceIntegrationTests.AdvancedReport_LargeFixtureStaysWithinQueryCountAndTimeBudget` | Vergi türü kalemin sorgusuna join ile geldi; projection'ın sorgu sayısı değişmedi |

## Aşama 06.3 Grup 4 — POS tanımı (1 Ekim 2026)

ADR 0019 T4: POS bir kez tanımlanır, tahsilat ondan dolar. Tanım para hareketi
üretmez; oran tanımda saklanır, tahsilatta saklanmaz.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Beklenen gün iş günüyle sayılır | `PosDefinitionTests` | Takvim günüyle cuma + 1 cumartesi, iş günüyle pazartesi; cumartesi satışı pazartesi; 0 gün hafta sonunda hafta içine taşınır; birkaç iş günü hafta sonunu atlar |
| Oran ve kategori birlikte | `PosDefinitionTests` | Oran sıfırdan büyükse gider kategorisi zorunlu; sıfır oranlı tanım kategorisiz olabilir; oran 0–1 arası ve en çok dört basamak |
| Tanımın sınırları | `PosDefinitionTests` | Kasa hedef olamaz, satış gelir kategorisine, komisyon gider kategorisine; ad boş ya da uzun olamaz; başka kullanıcının hesabı/kategorisi reddedilir |
| Tahsilat tanımını hatırlar | `PosDefinitionTests` | `PosDefinitionId` dolu ya da boş; başka kullanıcının tanımına bağlanamaz |
| Tutar + gün yeter | `PosDefinitionEndpointTests` | Tanımla yazılan tahsilat yalnız brüt ve gün gönderir; hesap, kategori, komisyon ve beklenen gün tanımdan; önizleme ile yazılan kayıt aynı sayıları söyler |
| Açık alan tanımı ezer | `PosDefinitionEndpointTests` | Açıkça gönderilen komisyon tutarı ve beklenen gün geçerli; komisyonsuz girilen tahsilat kategori taşımaz |
| Tanımsız tahsilat kendi alanlarını taşır | `PosDefinitionEndpointTests` | Hesap/kategori/beklenen gün yoksa `pos_settlements.details_required`; sunucu uydurmaz |
| Silme yerine pasifleştirme | `PosDefinitionEndpointTests` | Tahsilatı olan tanım `409 pos_definitions.has_settlements`; kullanılmamış tanım silinir; pasif tanımla tahsilat `409 pos_definitions.inactive` |
| Düzenleme geçmişe dokunmaz | `PosDefinitionEndpointTests` | Oran değişince yazılmış tahsilatın komisyonu değişmez, adı yeni adla görünür |
| Sahiplik | `PosDefinitionEndpointTests`, `OwnershipIsolationTests` | Yabancı kullanıcı listede görmez; güncelleme, silme, önizleme ve tanımla tahsilat var olmayan kayıtla aynı cevabı alır; dört yeni uç prob tablosunda |
| Ana POS | `PosDefinitionTests`, `PosDefinitionEndpointTests`, `pos_definition_test` | İlk eklenen kendiliğinden ana POS; başkası seçilince öncekinin işareti kalkar ve liste onunla başlar; pasife alınan işaretini kaybeder, pasif POS seçilemez; yabancı kullanıcı seçemez; form ana POS seçili açılır; yıldız seçimi değiştirir |
| En uzun ad | `pos_definition_test` | 80 karakterlik POS adı listede (2.0× yazıda) ve tahsilat formunda taşma üretmez |
| Seçenekler tazedir | `pos_definition_test` | Hesap ve kategori seçenekleri her form açılışında yeniden okunur |
| Ana POS migration'ı | `MigrationHistoryTests` | `AddPosDefinitionDefault`: kolon önce nullable, sonra backfill (`0`), en son zorunlu; kalıcı DEFAULT yok |
| Migration | `MigrationHistoryTests` | `AddPosDefinitions` zincirde; yeni boş tablo, tahsilata nullable ve varsayılansız bağ, sahiplik kapsamlı yabancı anahtarlar, hiçbir silme ya da veri taşıma yok |
| Yedek | `DataPortabilityTests` | İki tanım (biri pasif) gidiş-dönüşte aynen döner; tahsilat hedef kullanıcının yeni tanımına bağlanır, tanımsız tahsilat tanımsız kalır |
| Oran çevirisi ve özet | `pos_definition_test` | `0.0179` ↔ `1,79`; boş alan sıfır oran; özet `hesap · %oran · süre` |
| Tahsilat formu | `pos_definition_test` | Tanım varken yalnız tutar ve gün sorulur, özet sunucunun önizlemesinden; tanım yokken form her şeyi sorar ve tanımlamayı önerir; "Tanımsız" elle girişi açar |
| POS'larım | `pos_definition_test` | Liste, pasif etiketi, boş durum, okuma hatası, form hazır kategorileri seçili açar, doğrulama düşerse istek gitmez, 2.0× yazıda taşma yok |
| Değişiklik bildirimi | `pos_definition_test` | Tanım kaydı hiçbir finansal hedefi yükseltmez; silme hatası tanım sayfasında kalır |
| Ekran görüntüsü | `test/screenshots/pos_screenshot_test` | Yalnız `SCREENSHOT_DIR` ile: POS'larım, tanım formu, tanımdan dolan tahsilat formu |

## Aşama 06.3 Grup 5 — POS yatışı (2 Ekim 2026)

ADR 0019 T5: para hesaba yalnız bir yatışla geçer. Yatış bir ya da birkaç
yoldaki tahsilatı bankanın gerçekten yatırdığı tutarla kapatır; eksik yatan
kısım kesinti gideridir, fazlası reddedilir. Kontroller: backend SQL dahil
geçti (Domain 329, Application 329, Api 254, Infrastructure 214 + 2 canlı test
atlandı), build 0 uyarı, format temiz; Flutter analyze temiz, 972 test geçti
(39 ekran görüntüsü testi atlandı), format temiz, debug APK derlendi.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Kesinti = beklenen − yatan | `PosDepositTests` | Birkaç tahsilat tek hareketle kapanır; eksik yatan kısım kesinti olur ve bir gider kaydıyla taşınır; kesinti ile gider birlikte bulunur ve hesap, gün, tutar olarak tutmak zorundadır |
| Fazla yatan reddedilir | `PosDepositTests`, `PosDepositEndpointTests` | Beklenen netin bir kuruş üstü `pos_deposits.amount_exceeds_expected`; hiçbir şey yazılmaz |
| Tek hesap, yoldakiler, geçerli gün | `PosDepositTests`, `PosDepositEndpointTests` | Farklı hesapların tahsilatı (`mixed_accounts`), hesaba geçmiş ya da iptal edilmiş tahsilat (`settlement_not_in_transit`), satıştan önceki ya da gelecekteki gün (`invalid_deposit_date`), boş ve yinelenen seçim reddedilir; kasa yatış alamaz |
| Geri alma | `PosDepositTests`, `PosDepositEndpointTests` | Kapatılan bütün tahsilatlar yola döner, kesinti gideri iptal olur, yatış kaydı kalır; idempotent; eksik tahsilat listesiyle geri alınamaz; yola dönen tahsilat yeniden kapatılabilir |
| Yatışa bağlı tahsilat iptal edilemez | `PosDepositTests`, `PosSettlementEndpointTests` | `409 pos_settlements.deposit_locked`, bakiye değişmez; yatış geri alındıktan sonra iptal çalışır |
| Yatış gelir yazmaz, hesaba tam yatan girer | `PosDepositEndpointTests`, `PosSettlementEndpointTests` | Bakiye yatan tutar kadar artar; aylık gelir değişmez, gider yalnız kesinti kadar artar; yoldaki para ve net varlık; önizleme ile kayıt aynı sayıları söyler ve önizleme hiçbir şey yazmaz |
| Kesinti kategorisi ve kapsamı | `PosDepositEndpointTests` | POS'un komisyon kategorisi dolu gelir; adayı olmayan seçimde `deduction_category_required`, gelir kategorisi `deduction_category_unavailable`; kesinti kapattığı satışın kapsamını alır |
| İdempotent istek | `PosDepositEndpointTests` | Aynı `clientRequestId` ikinci yatış ya da kesinti gideri yazmaz |
| Birleşik akış | `FinancialActivityEndpointTests`, `PosDepositEndpointTests`, `FinancialActivityCapabilityTests` | Yatış tek satır (`pos-deposit`, yatışın kimliği, gerçekten yatan tutar, kapsamsız, `canCancel:false`); kesinti ayrı satır değil, yatışın `feeAmount`'ı (aşağıda "İşlemler: sıra, ad ve bakiye"); kesinti giderinin doğrudan iptali `409 transactions.cancel_origin_locked`; geri alınmış yatış `cancelled` |
| Sahiplik | `OwnershipIsolationTests`, `PosDepositEndpointTests` | Okuma, geri alma ve önizleme prob tablosunda; gövdeyle çalışan `POST` başkasının tahsilatıyla olmayan tahsilata aynı `404`'ü verir; yabancı kullanıcının akışında yatış görünmez |
| Migration biçimi | `MigrationHistoryTests.AddPosDeposits_BackfillsBeforeItConstrainsAndLosesNothing` | Zincirde; tablo → kolonlar → backfill → kısıtlar ve bağ; hiçbir kolon düşmez, kalıcı DEFAULT yok; tahsilat yatışa günüyle birlikte bağlanır |
| Dolu veritabanında yükseltme | `SqlServerPersistenceIntegrationTests.AddPosDeposits_UpgradesAPopulatedDatabaseAndTurnsEveryTransferIntoADeposit` | Geçmiş tahsilat kesintisiz bir yatışa, geçip iptal edilmiş tahsilat iptal edilmiş bir yatışa dönüşür; yoldaki ve yoldayken iptal edilmiş tahsilat değişmez; bakiye, yoldaki para ve aylık rapor aynı kalır; taşınan yatış geri alınabilir |
| SQL kapıları ve yarış | `SqlServerPersistenceIntegrationTests.PosDeposit_MovesExactlyTheDepositedAmountAndSqlGuardsTheLink` | Geçiş günü yatışın gününden ayrışamaz (üçlü FK), yatışa bağlı tahsilat SQL'de de iptal edilemez, kesinti ile gider birlikte bulunur; aynı tahsilat için yarışan yatış ile iptalden ikincisi `DbUpdateConcurrencyException` alır; günlük akış ve aylık rapor |
| Yedek | `DataPortabilityTests` | Kesintili yatış ve geri alınmış yatış gidiş-dönüşte kayıpsız; kimlikler yenilenir; kesintisi ya da yatan tutarı tahsilatlarla tutmayan dosya reddedilir ve hiçbir şey yazılmaz |
| Depo ve modeller (Flutter) | `pos_deposit_test` → `depo` | Önizleme seçimi sorgu dizesiyle, tutarı metin olarak gönderir; yatış gövdeyle yazılır, `DELETE` ile geri alınır; para JSON sayısı olarak gelirse reddedilir |
| Değişiklik bildirimi | `pos_deposit_test` → `controller`, `financial_data_changes_test` | Yatış ve geri alması akışı, özeti, hesapları ve kasayı yeniler; bütçe **yalnız kesinti varsa** yenilenir; hata hiçbir hedefi yükseltmez; yoldaki tahsilatın iptali hesapları yükseltmez |
| Yatış formu | `pos_deposit_test` → `yatış formu` | Günü gelmiş tahsilatlar seçili gelir, beklenen tutar sunucudan yazılır; başka hesabın tahsilatı seçilemez; eksik tutarda kesinti ve dolu kategori görünür ve öyle gönderilir; fazla tutar ve boş seçim kaydedilmez; sunucu hatası panelde kalır; 2.0× yazıda taşma yok, erişilebilirlik kapısı |
| Yatış ayrıntısı | `pos_deposit_test` → `yatış ayrıntısı` | Kesinti, kategori ve kapattığı tahsilatlar; geri alma onaysız çalışmaz; geri alınmış yatış eylem sunmaz; okuma hatası yeniden denenir, geri alma hatası panelde görünür; 2.0× yazı ve erişilebilirlik |
| Kasa'daki kapı | `pos_deposit_test` → `POS tahsilatları bölümü`, `cash_pos_feature_test` | "Hesaba geçenleri işaretle" yalnız yolda tahsilat varken; ayrıntıdaki "Hesaba geçti" paneli o tahsilatla açar; hesaba geçmiş tahsilat Kasa'da listelenmez, `Son yatış` yatışın ayrıntısını açar; tahsilatın kendisi `Tüm tahsilatlar`dan yatışına götürür ve iptal sunmaz |
| İşlemler | `activity_feed_page_test`, `activity_models_test` | Yatış satırı yatış ayrıntısını açar; `pos-deposit` türü ve kökeni okunur |
| Ekran görüntüsü | `test/screenshots/pos_screenshot_test` | Yalnız `SCREENSHOT_DIR` ile: yatış formu (kesintili) ve yatış ayrıntısı |

## Aşama 06.3 Grup 5 — İşlemler: sıra, ad ve bakiye (2 Ekim 2026)

Yatışın emülatör turunda çıkan dört iş: gün içi sıra, komisyon ve kesintinin
ayrı satır olmaktan çıkması, başlık kuralı ve ayrıntıdaki işlem sonrası bakiye;
yatış ayrıntısının "yükleniyor" perdesi. Kontroller: backend SQL dahil geçti
(Domain 329, Application 329, Api 258, Infrastructure 218 + 2 canlı test
atlandı), build 0 uyarı, format temiz; Flutter analyze temiz, 1000 test geçti
(48 ekran görüntüsü testi atlandı), format temiz, debug APK derlendi.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Gün içi sıra | `FinancialActivityEndpointTests.Feed_OrdersADayByEntryTimeAcrossKinds_NewestFirst`, `SqlServerPersistenceIntegrationTests.ActivityFeed_OrdersADayByEntryTimeAndReadsTheBalanceAfterEachMovement` | Aynı günün kayıtları türe göre değil giriş anına göre, en yeni üstte; giriş anı bilinmeyen kayıt günün sonunda; dün için bugün girilen kayıt kendi gününde. Gerçek SQL'de de aynı sıra (tek `UNION ALL` sorgusu korunur) |
| Komisyon ve kesinti satır değil | `FinancialActivityEndpointTests.Feed_ProjectsAPosSettlementAsSaleWithItsCommissionAndADeposit`, `PosDepositEndpointTests`, SQL testi | Satış satırı `feeAmount`, `netAmount`, `channelName`, beklenen ve geçiş gününü; yatış satırı `feeAmount`, `settlementCount`, `channelName`'i taşır; akışta gider satırı yoktur; kesinti yine bir `BudgetTransaction`'dır ve kapsamını korur; `pos-commission` süzgeç değeri `400` |
| Başlık hesap adına düşmez | `FinancialActivityEndpointTests.Feed_DoesNotNameAMoneyMovementAfterAnAccountOrCard`, SQL testi | Açıklamasız transfer, kart ödemesi ve yatışta `title` boş; açıklama varsa o |
| Cari, kalan borç, kalan limit | `FinancialActivityEndpointTests.Balances_ReportTheCounterpartyTheDebtAndTheCardLimit`, `SqlServerPersistenceIntegrationTests.ActivityBalances_ReadTheCounterpartyTheDebtAndTheCardLimitAfterEachMovement`, `activity_pos_rows_test` | Veresiye yalnız cariyi döner; tahsilat hesap + cari; fazla tahsilat tarafı çevirir, tutar artı kalır; kişili ya da kişisiz yükümlülük boş liste, kapanışı yalnız hesabı döner ve kişinin carisi olduğu gibi kalır (9 Ekim 2026; eskiden cariye yazılıyordu); borç açılışında bütün taksitler, taksitten sonra kalanı, son taksitte `settled`; kartta borcun yanında kalan limit. **Son hareketin sonrası güncel değere eşit** (kişinin `Net`'i, borcun `RemainingAmount`'ı). Giriş anı bilinmeyen veresiye günün en eskisi sayılır ama kendi bakiyesi dönmez. Sahiplik: başkasının cari, yükümlülük ve borç kaydı `null`. İstemcide satırlar yerinde bekler ve panel boyut değiştirmez; `Kapandı`; 2.0× yazıda taşma yok; bilinmeyen `side` reddedilir |
| Cari satırının okunuşu ve yön | `Balances_ReportTheCounterpartyTheDebtAndTheCardLimit`, `activity_pos_rows_test` → `cari kayıt…`, `tahsilat ile ödeme adını ve yönünü yönden alır` | Cari bakiye önceki tarafı taşır: ilk kayıtta `settled`, tarafı değiştirmeyen tahsilatta aynı, fazla tahsilatta `receivable → payable`. Akış satırı `direction` taşır; iki kapanış türünde kaynak hep hesap, hedef hep karşı taraf. İstemcide etiket `Alacağın` / `Borcun` / `Cari — Kapandı`; taraf çevrilince açıklama, ilk kayıtta ve kapanışta yok; `Alacak tahsilatı` / `Borç ödemesi` / `Cari tahsilat` / `Cari ödeme`; listede tahsilat `kişi → hesap` |
| Bakiyenin yönü | `Balances_FollowEachMovementInFeedOrder`, `PosDepositEndpointTests`, SQL testi, `activity_pos_rows_test` → `bakiyenin rengi paranın yönünü söyler` | Gider ve transfer kaynağı `decreased`, gelir, transfer hedefi ve yatış `increased`; kart harcaması borcu artırır, ödeme azaltır; POS satışı hesabını `unchanged` ile ve o anki bakiyeyle döner. İstemcide giren yeşil, çıkan kırmızı, değişmeyen mavi; bilinmeyen `change` değeri reddedilir |
| İşlem sonrası bakiye | `FinancialActivityEndpointTests.Balances_FollowEachMovementInFeedOrder`, SQL testi | Her hareketin sonrası akış sırasına göre; sonradan girilen kayıt öncekinin sonrasını değiştirmez; transfer iki hesap, kart ödemesi hesap + kart borcu döner; son hareketin sonrası güncel bakiyeye eşit; yatışın sonrası kesintiyi içerir; iptal edilmiş, para taşımayan ve giriş anı bilinmeyen hareket boş liste; bilinmeyen tür `400` |
| Sahiplik | `OwnershipIsolationTests`, `Balances_FollowEachMovementInFeedOrder`, SQL testi | Başkasının hareketi, olmayan hareket ve türü tutmayan kimlik aynı `404`; uç prob tablosunda |
| Bakiyenin tek kaynağı | SQL testi, mevcut bakiye testleri | `CalculateBalanceAsync` ve işlem sonrası bakiye aynı hareket listesini (`AccountMovements`, `CardDebt`) okur; mevcut bakiye, günlük akış ve rapor testleri değişmeden geçer |
| Migration | `MigrationHistoryTests.AddEntryTimestamps_AddsNullableColumnsAndInventsNoHistory` | Zincirde; yedi tabloya nullable, varsayılansız kolon; backfill yok |
| Yedek | `DataPortabilityTests.BackupV11_CarriesEntryTimesAndDoesNotInventThemOnRestore` | Giriş anı gidiş-dönüşte korunur; dosyada yoksa geri yüklenen kayıt boş kalır (geri yükleme saati yazılmaz); geri yüklemeden sonra yeni kayıt yine damgalanır |
| Eski şemada tohumlama | `RemoveVatAndTaxDeductibility_DropsTheColumnsAndKeepsTheRecords` | İşlem artık ham SQL ile yazılır: o adımda giriş anı kolonu yoktu |
| Satır (Flutter) | `activity_pos_rows_test` → `satır` | Komisyon ve kesinti tutarın altında; sol alt satır `kategori • POS`; yatış türünün adıyla ve `N tahsilat`la; açıklamasız transfer ve kart ödemesi türünün adıyla; en uzun ad ve 2.0× yazıda taşma yok |
| Ayrıntı (Flutter) | `activity_pos_rows_test` → `ayrıntı`, `activity_feed_page_test` | POS satışı komisyonu, neti ve günü tek panelde; `Köken` satırı yok; `Bakiye` satırı yerinde bekler ve panel boyut değiştirmez; transferde iki hesap adıyla; kart ödemesinde `Bakiye` + `Kart borcu`; bilinmeyen bakiye ve okuma hatası satır bırakmaz; bakiye panel açılırken bir kez istenir; 2.0× yazı ve erişilebilirlik |
| Yatış ayrıntısının açılışı | `pos_deposit_test` → `yatış ayrıntısı`, `activity_feed_page_test` | Özetle açılınca "yükleniyor" yok, panel hemen ve son boyutunda; `Yatışı geri al` yüklenene kadar kapalı; özetsiz açılışta bekleme kutusu ekranı kaplamaz; okuma hatası panelde yeniden denenir |
| Depo ve model (Flutter) | `activity_pos_rows_test` → `depo ve model` | Yeni satır alanları okunur, yoksa boş; bakiye `tür/kimlik` yoluyla istenir ve para metin olarak kalır |
| Ekran görüntüsü | `test/screenshots/islemler_pos_screenshot_test` | Yalnız `SCREENSHOT_DIR` ile: 1–2 Ekim listesi, satış ayrıntısı (geçmiş ve yolda), yatış ayrıntısı |

## Aşama 06.3 Grup 5 — Gün sonu: backend (4 Ekim 2026)

ADR 0019 T1–T2: gün sonu yeni bir kayıt türü değildir; nakit satış kasaya bir
gelir, kartlı satış bir POS tahsilatı olur ve o gün zaten girilmiş kayıtlar
düşülür. Gün sonunun kimliği (`DayClose`) tutar taşımaz. Kontroller: backend SQL
dahil geçti (Domain 339, Application 331, Api 266, Infrastructure 222 + 2 canlı
test atlandı), build 0 uyarı, format temiz. Flutter bu notta yok; ekranı ayrı
yazılır.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Kimlik tutar taşımaz, kayıtlar sıradan | `DayCloseTests`, `MigrationHistoryTests.AddDayCloses_*` | Gün sonu gelir ve tahsilatı kimliğiyle bağlar; kendi tablosunda `decimal` kolon yoktur; hiç kayıt üretmeyen gün sonu günü kapatır; gider bir gün sonuna bağlanamaz |
| Yalnız kendi kayıtları | `DayCloseTests` | Başka gün sonunun, elle girilmiş, başka günün ya da iptal edilmiş kaydı reddedilir; gelecek gün, ters aralık ve sıfır Z no reddedilir |
| Zaten girilmiş kayıtlar düşülür | `DayCloseEndpointTests.DayClose_WritesTheRemainder_*` | Nakit 3.350 − girilmiş 1.250 = 2.100 gelir; kart 2.680 − girilmiş 800 = 1.880 tahsilat (komisyon POS'un oranıyla); günün geliri tam olarak Z'nin toplamı; satış ve POS işaretli, nakit cari tahsilat işaretsiz gelir; önizleme ile kayıt aynı sayıları söyler ve önizleme hiçbir şey yazmaz |
| Her taraf kendi tutarından | `DayCloseEndpointTests.EachSideIsWrittenOnlyFromItsOwnAmount_AndTheTotalOnlyShowsTheDifference` | Toplamdan nakit ya da kart hesaplanmaz (10 Ekim 2026'da "üç alandan ikisi" kalktı); yalnız nakitte kart tarafına dokunulmaz; yalnız toplam `amounts_required`; toplam parçadan küçükse `total_below_parts`; toplam tutmuyorsa fark döner ve kayıt yazılır |
| Her şeyi girilmiş gün ve ek gün sonu | `DayCloseEndpointTests.ADayWithEverythingAlreadyEntered_*` | Yazılacak tutar sıfırken gün kayıt üretmeden kapanır; aynı güne ikinci gün sonu `409 already_closed`; `isAdditional` ile yazılır ve kayıtlar işaretsiz gelir; kapatılmamış güne ek gün sonu `not_closed_yet` |
| İşaretli kayıtlar tutarı aşamaz | `DayCloseEndpointTests.RecordsExceedingTheDayClose_*` | `existing_exceeds_cash` ve `existing_exceeds_card`; reddedilen istek hiçbir şey yazmaz; işaret kaldırılınca (ve cari tahsilat işaretlenince) yazılır |
| Geri alma bir bütündür | `DayCloseTests`, `DayCloseEndpointTests.RevertedDayClose_*` | Gelir ve tahsilat birlikte iptal olur, gün yeniden açılır, kayıt ne yazdığını hatırlar; idempotent; ürettiği tahsilat yatışa bağlıysa `409 day_closes.deposit_locked` ve hiçbir şey değişmez; yatış geri alınınca çalışır |
| Köken kilidi | `DayCloseEndpointTests`, `FinancialActivityCapabilityTests` | Akışta iki satırın kökeni `day-close`, `canCancel:false`; gün sonunun ayrı satırı yok; gelirin doğrudan iptali `409 transactions.cancel_origin_locked`, tahsilatın `409 pos_settlements.day_close_locked` |
| İdempotent istek | `DayCloseEndpointTests.DayClose_IsIdempotentPerClientRequest` | Aynı `clientRequestId` ikinci gün sonu ya da kayıt yazmaz; kimliksiz kayıt reddedilir |
| Z no ve aralık | `DayCloseEndpointTests.ZNumberAndRange_*` | Aralığın ortasındaki gün kapalıdır; aynı Z no ikinci kez `409 z_number_exists`; toplam aralığın son gününe yazılır; geçersiz gün, Z no ve eksi tutar reddedilir |
| Sahiplik | `OwnershipIsolationTests`, `DayCloseEndpointTests.AnotherUsersDayCloses_*` | Okuma ve geri alma prob tablosunda, liste okuma yollarında; başkasının POS'u ve kasası olmayanla aynı `404`'ü verir; yabancı sahibin gününü kapalı görmez, kayıtlarını listede görmez |
| Migration biçimi | `MigrationHistoryTests.AddDayCloses_LinksExistingTablesWithNullableColumnsAndCarriesNoAmount` | Zincirde; iki tabloya nullable, varsayılansız kolon; backfill yok; hiçbir kolon ya da tablo düşmez; bağ kolonlardan ve tablodan sonra |
| SQL kapıları | `SqlServerPersistenceIntegrationTests.DayClose_LinksItsRecordsAndSqlAllowsOneClosePerDayAndZNumber` | Aynı güne ikinci gün sonu ve aynı Z no SQL'de reddedilir; "ek" gün sonu ve başka kullanıcının aynı günü yazılır; var olmayan gün sonuna bağlı kayıt yazılamaz; "zaten girilmiş" okuması SQL'de çalışır ve şahsi nakit geliri, banka gelirini ve gün sonunun kendi kayıtlarını dışarıda bırakır; akış kökeni; geri alınca gün ve Z no yeniden açılır; hesap silme gün sonlarını götürür |
| Yedek | `DataPortabilityTests.BackupV11_RoundTripsDayClosesWithTheirRecords`, `Backup_TamperedDayCloseIsRejectedAndWritesNothing` | Kayıt üretmiş, geri alınmış ve kayıtsız (aralıklı, Z no'lu) gün sonu gidiş-dönüşte kayıpsız; kimlikler yenilenir; elle girilmiş gelir bağlanmaz; var olmayan gün sonuna bağlı kayıt ve kayıtları canlı kalmış geri alınmış gün sonu reddedilir, hiçbir şey yazılmaz |
## Aşama 06.3 Grup 5 — Gün sonu: Flutter (4 Ekim 2026)

Panel, gün sonu ayrıntısı, Kasa kartı ve iki kapı. Kontroller: analyze temiz,
format temiz, 1028 test geçti (52 ekran görüntüsü testi atlandı), debug APK
derlendi.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Depo ve modeller | `day_close_test` → `depo` | Önizleme gövdeyle gider, yalnız yazılan alanları ve değişen işaretleri taşır, istek kimliği taşımaz; kayıt istek kimliğiyle yazılır; liste ve geri alma; para JSON sayısı olarak gelirse reddedilir |
| Değişiklik bildirimi | `day_close_test` → `controller`, `financial_data_changes_test` | Kayıt ve geri alma akışı, özeti, bütçeyi, hesapları ve kasayı yeniler, kartları yenilemez; reddedilen kayıt hiçbir hedefi yükseltmez ve hata kodunu taşır; başka ekrandan gelen değişiklik "bugün"ü yeniden okutur |
| Panel | `day_close_test` → `gün sonu paneli` | POS alanları ve kayıtlar sunucudan gelir; tutar yazılınca `Yazılacak` görünür; işaret değişince yalnız değişen kayıt gönderilir, varsayılana dönen gönderilmez; kaydet girdiyi gönderir ve kapanır; tutarsız kaydetme eksiği söyler; aşan kayıt alanın yanında söylenir ve yazılmaz; toplam kart tutarını hesaplamaz, yalnız farkı gösterir; kapalı günde alanlar kilitli, `Ek gün sonu` açar; kasa seçilemediyse alanlar açılır; sunucu hatası panelde kalır; 2.0× yazıda taşma yok, erişilebilirlik kapısı |
| Ayrıntı ve geri alma | `day_close_test` → `gün sonu ayrıntısı` | Tutarlar ve yazdığı kayıtlar; geri alma onaysız çalışmaz; hesaba geçmiş tahsilatta "Önce yatışı geri alın."; geri alınmış gün sonu eylem sunmaz; 2.0× yazı ve erişilebilirlik |
| Kasa kartı ve kapılar | `day_close_test` → `Kasa kartı`, `cash_pos_feature_test` | Gün açıkken `Gün sonunu gir`, kapalıyken yazdığı ve `Ek gün sonu gir`; Kasa kartı paneli açar; menüden gelen panel vazgeçince geldiği ekrana döner; Kasa'da "Gün sonu sayımı" metni kalmadı |
| "+" menüsü | `quick_add_test` | İşletme profilinde `POS tahsilatı`nın yerinde `Gün sonu`; kişisel profilde `Gün sonu` yok |
| İşlemler | `activity_models_test`, `activity_detail_sheet_test` | `day-close` kökeni okunur (bilinmeyen köken reddedilir); gün sonundan gelen kayıt iptal sunmaz, nedenini söyler ve `Gün sonunu gör`e götürür |
| Ekran görüntüsü | `test/screenshots/gun_sonu_screenshot_test` | Yalnız `SCREENSHOT_DIR` ile: teslimin sekiz gerçek panel hâli (G1, G2, G3, G4, G5, G4b, G4c, G6), kapalı gün, ayrıntı ve Kasa kartı; `gunsonu-04-toplamdan` kaldırıldı |

### Panel teslimi (10 Ekim 2026)

`day_close_test.dart` içindeki `gün sonu paneli` grubu teslimin yerleşimine
uyar; model ve `DayCloseAnswers` güvence testleri korunur. Örnekler
`test/helpers/day_close_handoff.dart` içinde sabit sunucu cevaplarıdır;
panel hiçbir sonucu hesaplamaz. Gerçek kareler `SCREENSHOT_DIR` ile çizilir,
Git'e alınmaz. Karşılaştırma raporu
`research/DIS-GOZ-2026-10-10-gun-sonu-panel-teslim-karsilastirmasi.md`.

| Kapı | Doğrulama |
|---|---|
| Toplu cevap ve üç hâl | Ray ilk başta ve karışık cevapta seçimsiz; hepsi/hiçbiri tüm sorulan kayıtları cevaplar; satır cevapsız → içinde → değil → içinde; cevapsız semantiği `CheckedState.mixed` |
| Görünürlük | Nakit boşken nakit satırları ve soru gizli, kartlı satır görünür; yalnız yazılan alanın kartı var; görünür kayıt yoksa bölüm yok |
| Sorunun yeri ve cevapları | Çift kendi bloğunun üstünde; ayrı `0.0000`, içinde `maximumOverlap`, kısmi girilen tutar; kısmi sonuç önizlemeden; boş kısmi cevap kaydı açmaz |
| Seçenek adı | Satış ve fatura için tahsilatın daha büyük olduğu ve olmadığı dört ad; iki kişi kendi sorusuyla bağımsız cevaplanır |
| Yeniden sorma | Satır seçimi değişince soru ve cevabı unutulur; çift yeniden dahil olunca cevapsız; aynı kişinin dışarıda kalan başka satışı dahil çiftin sorusunu gizlemez; listeden kayıt düşünce duran cevaplar kalır, eski radyo ve kısmi alan temizlenir |
| Yazılacak | Cevapsızken sayı yerine seçim cümlesi, kaydet kapalı, uyarı kutusu yok; nakit/POS dökümü ve toplam farkının tam cümlesi; faturanın dökümü fatura adını kullanır |
| Erişilebilirlik | 375 dp genişlikte uzun kişi adı, ortak soru ve kısmi alan 2.0× yazıda açık/koyu temada taşmaz; hedef boyutu, adlandırma ve kontrast kapıları geçer |
| Girdi ve eski önizleme | Türkçe binlik girişi ve 19 haneli tutarın dört ondalığı kayıpsız; önizleme beklenirken kaydet kapalı |

## Aşama 06.3 Grup 5 — Gün sonu: sayılan kayıtların bağı ve günün ayrıntısı (4 Ekim 2026)

Emülatör turunda çıkan iki sorunun düzeltmesi: düşülen kayıt ek gün sonunda
yeniden düşülebiliyordu; ekran günü değil tek gün sonunu gösteriyordu.
Kontroller: backend SQL dahil geçti (Domain 340, Application 331, Api 267,
Infrastructure 223 + 2 canlı test atlandı), build 0 uyarı, format temiz;
Flutter analyze ve format temiz, 1033 test geçti (55 ekran görüntüsü testi
atlandı), debug APK derlendi.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Bağ tutar taşımaz | `DayCloseTests.CountedRecord_*`, `MigrationHistoryTests.AddDayCloseCountedRecords_*` | Bağ yalnız gün sonu, tür ve kayıt kimliği taşır; geri alınmış gün sonu kayıt sayamaz; migration yalnız yeni tablo ve indeks kurar, `decimal` kolon yok, tekil indeks `UserId, Kind, RecordId` |
| Sayılan kayıt sahiplenilir | `DayCloseEndpointTests.DayClose_WritesTheRemainder_*`, `CountedRecords_AreOwnedUntilTheDayCloseIsReverted` | Düşülen satış ve POS tahsilatı gün sonunun `countedRecords`'unda; işaretsiz cari tahsilat sayılmaz; kullanıcı işaretlerse sayılır; ek gün sonunda sayılmış kayıt listede yok ve override ile de yeniden sayılamaz |
| Sayılan kayıt iptal edilemez | Aynı testler | Gelir `409 transactions.day_close_counted`, POS tahsilatı `409 pos_settlements.day_close_counted`, cari tahsilat `409 counterparty_payments.day_close_counted`; gün sonu geri alınınca üçü de serbest kalır ve iptal çalışır |
| Ana/ek kuralı | `CountedRecords_AreOwnedUntilTheDayCloseIsReverted` | Ek dururken ana gün sonu `409 day_closes.additional_exists`; ek geri alınınca ana geri alınır |
| Günün okuması | Aynı testler, `OwnershipIsolationTests` | `GET /day-closes/day`: ana önce, ek sonra; günün toplamı yazılan + sayılan (kullanıcının yazdığı tutar); sayılmayan kayıt `outsideRecords`'ta; yabancı kullanıcı sahibin kimliklerini görmez |
| Akış satırı | `DayCloseEndpointTests`, SQL testi | Yazılan ve sayılan kayıtta `dayCloseId`; sayılan kayıt kökeni `manual` ama `canCancel:false`; bağsız kayıt `dayCloseId:null` ve iptal edilebilir |
| SQL kapıları | `SqlServerPersistenceIntegrationTests.DayClose_LinksItsRecordsAndSqlAllowsOneClosePerDayAndZNumber` | Aynı kaydı ikinci gün sonu sayamaz (tekil indeks); "sayıldı mı" okuması owner-scoped; sayılan kayıt listeden düşer ve gün sonunun okumasına girer; akış alt sorgusu SQL'e çevrilir; hesap silme bağları götürür |
| Yedek | `DataPortabilityTests.BackupV11_RoundTripsDayClosesWithTheirRecords`, `Backup_TamperedDayCloseIsRejectedAndWritesNothing` | Sayılan kaydın bağı yeni kimliklerle döner; aynı kaydı iki gün sonunun saydığı dosya reddedilir |
| Gün ayrıntısı (Flutter) | `day_close_test` → `gün ayrıntısı` | Günün toplamı, yazılan (`Yazıldı · …`) ve sayılan (`Sayıldı · …`) kayıtlar, dışarıda kalanlar; ana ve ek birlikte, eki olan anada düğme yerine yönlendirme; geri alma onaylı, günde gün sonu kalmayınca panel kapanır; hesaba geçmiş tahsilatta ne yapılacağı; girilmemiş gün; okuma hatası yeniden denenir; 2.0× yazı ve erişilebilirlik |
| Kasa kartı (Flutter) | `day_close_test` → `Kasa kartı` | Kapalı günde günün toplamı tek satırda ve günün ayrıntısını açar; `Ek gün sonu gir` |
| İşlemler (Flutter) | `activity_models_test`, `activity_detail_sheet_test` | `dayCloseId` okunur; yazılan ve sayılan kayıt ayrılır; sayılan kayıt iptal sunmaz, "Gün sonunda sayıldı" der ve güne götürür |
| POS tahsilatı listesi | `DayCloseEndpointTests.DayClose_WritesTheRemainder_*`, `cash_pos_feature_test` | `GET /pos-settlements` sayılan tahsilatta `countedInDayCloseId` taşır, gün sonunun yazdığında boştur (o `dayCloseId` taşır); Kasa'daki ayrıntı sayılan tahsilatta `Kaydı iptal et` sunmaz, "Gün sonunda sayıldı" der (5 Ekim 2026) |
| Panel (Flutter) | `day_close_test` → `gün sonu paneli` | Ana POS görünür, diğer POS'lar `Diğer POS'lar (n)` ile açılır |
| Ekran görüntüsü | `test/screenshots/gun_sonu_screenshot_test` | Gün ayrıntısı (tek gün sonu; ana ve ek) eklendi |

## Aşama 06.3 Grup 5 — Yolda satırı, kaydedilmemiş fark ve şahsi cüzdan (5 Ekim 2026)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Önceki sayımın farkı (K6) | `CashCountEndpointTests.UnrecordedDifferenceOfThePreviousCount_IsCarriedAsInformation` | Sayım yokken boş; dünkü kaydedilmemiş fark `previousUnrecordedDifference` ile taşınır; aynı fark yeniden sayılınca `differenceSameAsPrevious`; arada gider girilince bugünkü fark değişir, taşınan bilgi aynı kalır ve "aynı" denmez; dünkü fark kaydedilince bilgi kalkar |
| Fark yalnız güncel sayıma (KS1, 8 Ekim 2026) | `CashCountEndpointTests.DifferenceAfterALaterEntry_IsRefusedUntilTheCashIsCountedAgain`, `EntriesThatLeaveTheBalanceUnchanged_StillRequireARecount`, `CancellingAnEntryAfterACount_RequiresARecount_AndAClosedDifferenceDoesNot`, `UnrecordedDifferenceOfThePreviousCount_IsCarriedAsInformation`; `CashCountTests.RequiresRecount_*`; `CashCount_SeesEntriesAndNewerCountsOfItsOwnAccountOnly` (gerçek SQL); `cash_pos_feature_test` (üç durum), `cash_count_today_test` | Doğrulanan hata: 900 sayılıp 1.000 beklenirken sonradan girilen 200 liralık satış 300 liralık gider yazdırıyordu. Artık istek `cash_counts.recount_required` döner, hiçbir kayıt yazılmaz; yeniden sayım 100 liralık doğru farkı yazar ve ikinci istek ikinci kayıt üretmez. Bakiyeyi değiştirmeyen giriş+çıkış, geçmişe tarihli kayıt, iptal ve daha yeni sayım da yeniden sayım ister; başka kasanın kaydı istemez. Kart `Fark` satırını ve `Farkı kaydet`i kaldırır, `Yeniden say` dolu düğmedir; fark kapandıysa "Kasa yine uygulamayla aynı." |
| Sayım kartı (K6, KS4) | `cash_pos_feature_test` | Önceki sayımın farkı geçmiş olarak yazar (`24 Eylül sayımında eksik çıkmıştı`; kaydı iptal edildiyse `Fark kaydı iptal edildi`), `Kaydedilmemiş fark` denmez; fark aynıysa `Fark son sayımdakiyle aynı.` ve `Farkı kaydet` çerçeveli düğme |
| `Kendime aldım` sayımın açıklaması (KS2, 8 Ekim 2026) | `CashCountEndpointTests.TookForMyself_ToAPersonalAccount_MovesTheShortageAndExplainsTheCount`, `TookForMyself_AsAnExpense_IsPersonalAndRefusesABusinessCategory`, `TookForMyself_RefusesAnIncompleteOrMisdirectedRequest`; `CashCountTests.TransferAdjustment_IsIdempotentAndExcludesASecondExplanation`; `cash_pos_feature_test` (dört durum) | Eksik para şahsi hesaba geçer (gider yok) ya da şahsi gider yazılır; tutar farkın tamamı, gün sayımın günü; sayım `recorded` olur ve ertesi gün bilgi satırı çıkmaz. İstek tekrar edilirse para ikinci kez çıkmaz. İşletmeye özel kategori `scope_conflict`; hedefsiz, iki hedefli, "bilmiyorum"la birlikte ya da fazla çıkan kasada istek `withdrawal_not_applicable`; işletme hesabı, kasanın kendisi ya da yabancı hesap `personal_account_unavailable` — hiçbiri kayıt yazmaz. Panel tutar ve gün sormaz, ne yazılacağını söyler; ayrı bir `Kendime aldım` kaydı yazılmaz |
| Bağlı kaydın iptali (KS3) | `CashCountEndpointTests.CancellingTheRecordOfADifference_DoesNotReopenTheCount` (gider ve aktarım); `CashCount_CarriesOneExplanationAndReadsItsCancellation` (gerçek SQL); `cash_pos_feature_test`, `cash_count_today_test` | İptalden sonra durum `cancelled`, bağ durur, bakiye sayım anındakine döner, kart yeniden sayım ister ve aynı sayıma yeni fark kaydı reddedilir; yeniden sayımdan sonra fark yeniden yazılır. Aynı sayıma ikinci bir açıklama veritabanında da reddedilir |
| Önceki sayımın farkı (KS4) | `CashCountEndpointTests.PreviousDifference_IsHistoryWithItsStatusAndGivesWayToABalancedCount` | Kayıt yoksa `none`, kayıt iptal edildiyse `cancelled` durumuyla taşınır; bugün kasa tam sayıldıysa taşınmaz |
| Aktarım bağı: şema ve yedek | `MigrationHistoryTests.AddCashCountTransferAdjustment_AddsANullableLinkBeforeItsConstraint`; `DataPortabilityTests.Backup_RoundTripsACashCountExplainedByATransfer` | Kolon boş bırakılabilir gelir ve kısıttan önce eklenir, doldurma yok; yedekten dönen sayım aktarımına yeni kimliğiyle bağlanır |
| Şahsi cüzdan (K8) | `cash_pos_feature_test` → `şahsi etiketli nakit hesap` | İşletme profilinde `Şahsi` etiketli nakit hesap listede yok, kişisel profilde var; hepsi gizliyse `İşletme kasası yok.` |
| Yolda satırı (K5) | `dashboard_sections_test` | Alt yazı `Kartla gelecek`; beklenen gün bugünse yalnız gün; geçmişse `gün · Gecikti` ve uyarı ikonu |
| Fark sebebi (K7) | `CashCountEndpointTests.Confirm_WritesTheGivenDescription_OtherwiseTheCountNote`, `cash_pos_feature_test` → `fark kaydında sebep` | Verilen açıklama fark kaydının adı olur; boş ya da yalnız boşluksa sayımın notu kalır. Fazlada sebep sorulmaz; `Bilmiyorum` `Kasa farkı` gönderir; `Kendime aldım` fark kaydı yazmaz ve paneli tutarla açar |
| Kendime aldım (K9) | `cash_pos_feature_test` → `Kendime aldım` | Şahsi hesap varsa aktarım seçili ve transfer yazılır (bütçe yenilenmez; kasa, hesaplar ve akış yenilenir); şahsi hesap yoksa ray yok, kategori zorunlu ve `Şahsi` gider yazılır (bütçe yenilenir) |
| Kasa'nın kaydırılmış açılışı | `cash_pos_feature_test` | `tab=transit` ile açılan Kasa'da `POS tahsilatları` başlığı ekranın üstünde; panel açılmaz |
| Ekran görüntüsü | `test/screenshots/yolda_screenshot_test`, `kasa_screenshot_test` (16–18) | Net varlık kartı: gün gelmemiş ve geçmiş; `Kendime aldım` paneli (şahsi hesap var / yok); `Eksiği kaydet` sebep rayı |

## Aşama 06.3 Grup 5 — Kartla tahsil (5 Ekim 2026)

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Model | `PosSettlementTests.Collection_SharesTheRoadButRecognizesNoIncome`, `CardCollectedPayment_LeavesTheAccountToTheDeposit` | Tahsil türü kategori taşımaz, kapsamı yalnız komisyonun; yatışla hesaba net girer; bağlı cari tahsilatın hesap etkisi 0; yalnız tahsilat yönünde, aynı tutar, gün ve hesapla kurulur |
| Uçtan uca | `CardCollectionEndpointTests.CardCollection_ClosesTheReceivable_*` | Cari brüt kapanır; hesap kıpırdamaz, para yolda (net); gelir yalnız veresiye, komisyon gider; İ6 (likit + yolda = net varlık); İşlemler tek satır, `pos-sale` yok; `/balances` hesap `unchanged`; Kasa'dan iptal `collection_locked`; yatış `collectionAmount`'u ayırır; yatışa bağlıyken iptal `deposit_locked`, yatış geri alınınca iptal cariyi açar ve komisyonu düşürür |
| Kurallar | `CardCollection_RejectsPayments_*`, `ReceivableObligation_CanBeSettledByCard_*`, `CardCollection_CannotUseAnotherUsersPos` | Ödemede kart reddedilir; POS'suz girişte hesap + beklenen gün zorunlu, komisyonsuz tahsilin kapsamı yok; alacak kartla kapanır, ödenecek fatura kapanmaz; başkasının POS'u 404 ve hiçbir şey yazılmaz |
| Gün sonu | `DayCloseEndpointTests.CardCollection_IsDeductedFromTheCardSide_*` | Kartla tahsil kart tarafında `isCardCollection` ile listelenir ve varsayılan düşülür; sayılınca cari tahsilat iptal edilemez, akış satırı `dayCloseId` taşır |
| Migration | `MigrationHistoryTests.AddCardCollections_BackfillsTheKindBeforeItConstrainsAndLosesNothing` | Tür nullable → backfill → zorunlu, DEFAULT yok; CHECK'ler en sonda; hiçbir kolon düşmez |
| Flutter | `card_collection_test`, `counterparties_page_test` | Kategorisiz tahsil okunur ve kişiyle adlanır; eski sunucu satış sayılır; yatış satış/tahsil ayrımı; `cardCollectionChanged` Kasa'yı yeniler, hesapları değil; satır `Ahmet → Garanti POS` + komisyon; ayrıntı POS, net, beklenen; yatışa bağlıyken yönlendirme; tahsilat formunda `Kartla (POS)` → istek `card` bloğunu taşır, hesap gitmez; ödemede seçenek yok |

**Doğrulanmadı (bulut oturumu):** `[SqlServerFact]` testleri ve migration'ın
gerçek SQL Server'da koşumu. LINQ'in SQL'e çevrilmesi (POS listesindeki
`UNION ALL` alt sorgusu, akışın yeni join'leri) `ToQueryString` ile kontrol
edildi; yerelde SQL dahil koşu gerekir.

## Aşama 06.3 Grup 8 zemini — para tarafının güvence senaryosu (6 Ekim 2026)

Tek veri kümesi: her kayıt türünden iki kapsamda birer örnek (hesaptan
gelir/gider, kart harcaması ve ödemesi, cari borçlandırma ve tahsilat, tek
seferlik alacak/borç ve kapaması, üç kaynaklı borç açılışı ve faizli taksit,
POS satışı, yatış ve kesinti, kartla tahsil, transfer, dört bütçe). Testler tek
tek okumaların doğruluğunu değil, **aynı sayıyı hesaplayan yolların birbirini
tuttuğunu** doğrular; bir kaynak bir yola eklenip ötekinde unutulduğunda
kırılan kapı budur.

| Kapı | Nerede | Neyi tutuyor |
|---|---|---|
| Gelir ve gider | `SqlServerPersistenceIntegrationTests.MoneyFoundation_IncomeAndExpenseAgreeAcrossEveryRead` | Üç kapsam okumasında (hepsi, işletme, şahsi) aylık raporun toplamı = kategori dağılımının toplamı = dönem karşılaştırmasının ayı = eğilimin ayı; iki taraf filtresiz okumayı tam böler ve kırılım aynısını söyler; kategori dağılımı kurgunun kalemleriyle birebir (komisyon + kesinti + kartla tahsil komisyonu, faiz kendi kovasında). Eğilim önceden borç açılışını ve faizi kapsamla süzmüyordu |
| Bütçe | `MoneyFoundation_BudgetSpendingIsTheCategoryExpenseOfItsScope` | Her bütçenin harcaması, raporda o kategorinin o kapsamdaki giderine eşit; Bütçeler listesi ile gelişmiş rapordaki bütçe sapması aynı sayıyı gösterir. Tek seferlik borç, POS komisyonu ve borç faizi dahil |
| Bakiye, borç, yoldaki para | `MoneyFoundation_BalancesDebtsAndTransitAgreeAcrossEveryRead` | Hesabın bakiyesi = aylık rapordaki = tarihli rapordaki = açılış + günlerin giren/çıkan toplamı; kart borcu kartın okumasında ve raporda aynı; kişi listesindeki açık alacak/borç + borç anlaşmalarının kalan anaparası = net varlıktaki alacak/borç; POS listesindeki yoldaki toplam = net varlıktaki |
| Sorgu bütçesi | `AdvancedReport_LargeFixtureStaysWithinQueryCountAndTimeBudget` (güncellendi) | 70 → 72: bütçe sapması faizi kapsam başına tek gruplu sorguyla ve kategorisini tek sorguyla okur; borç ya da taksit adediyle büyümez. **72 → 37** gelir/gider kalemleri tek listeye (`RecognizedItems`) alınınca: iki dönem toplamı, eğilim ve bütçe sapması kaynak başına sorgu yerine gruplu tek `UNION ALL` sorgusu okur |

**Tek liste (6 Ekim 2026).** Gelir/gider kalemleri `RecognizedItems`'a alındı;
davranış değişmedi ve bunu yukarıdaki üç güvence testi ile raporun sayıları
elle sabitleyen mevcut testleri (`ScopeFilter_Splits…`, `DebtInterest_Counts…`,
`PosSettlementAndCashCount_…`, `PosDeposit_Moves…`, `AdvancedReport_Calculates…`)
doğruluyor. Gruplama (kapsam, kategori, yıl ve ay) `UNION ALL` üstünde
veritabanında yapılır; gerçek SQL Server'da koşuldu. Kaldırılan:
`MonthlyBudgetTests` içindeki altı `CalculateProgress_*` testi ve
`TransactionScopeTests.MonthlyBudget_Progress_CountsOnlyItsOwnScope` — bellek
içi hesap uygulamada çağrılmıyordu; kapsam duyarlılığını artık bütçe güvence
testi tutuyor (aynı kategoride işletme ve şahsi komisyon, işletme bütçesi yalnız
kendi tarafını sayar).

**Hesap hareketleri de tek listede (6 Ekim 2026).** Dokuz para yolu
`AccountMovements` içinde bir kez tanımlı; hesabın bakiyesi, işlem sonrası
bakiye, iki rapordaki hesap bakiyeleri ve Kasa'nın günlük giren/çıkanı onu
okur. Davranış değişmedi: bakiye güvence testi ile bakiyeyi elle sabitleyen
mevcut testler (`PosSettlementAndCashCount_…`, `PosDeposit_Moves…`,
`ActivityFeed_OrdersADayByEntryTime…`, `ActivityBalances_Read…`,
`CardCollectionEndpointTests`) aynı sonucu veriyor. Sorgu bütçesi 37 → 29.

## Aşama 06.3 Grup 8 — taraf kuralı, çekirdeğin ilk adımı (8 Ekim 2026)

ADR 0020'nin sunucu kuralı ve formların ortak önizlemesi. Eski kural açık
seçimin şahsi bir kategoriyi ezmesine izin veriyordu ve API testlerinin çoğu
buna yaslanıyordu (kişisel varsayılan set + `business` seçimi); 77 test bu
yüzden kırıldı. Testler artık **işletmesi olan kullanıcı** ve **işletme
kategorisi** ile kurulur: davranışları değişmedi, verileri kurala uydu.

| Kural | Test | Ne gösterir |
|---|---|---|
| Durum tablosu | `TransactionScopeResolutionTests.Resolve_FollowsTheStateTable` | On bir satır: tek taraflı kategori hesabın etiketini ve seçimi yener, çelişen seçim reddedilir, iki tarafa açıkta seçim → kaynak, hiçbiri yoksa çözülmez |
| Bağlamı olan giriş | `...ResolveInContext_WritesTheContextOrRejects` | İşletme bağlamı: şahsi kategori ve şahsi istek reddedilir, kaynak sayılmaz |
| İşletmesi olmayan kullanıcı | `...ResolveAsync_WithNothingToGoOn_AsksTheProfile`, `...OnAConflict_DoesNotFallBackToTheProfile` | Hiçbir işaret yoksa şahsi; çelişki profile bakılmadan reddedilir |
| Kasadan market | `...CreateTransaction_WithoutScope_TakesTheCategorySideOverTheAccountLabel` ve API'deki eşi | İşletme etiketli kasa + şahsi kategori → şahsi gider |
| Çelişen seçim | `TransactionScopeEndpointTests.CreateTransaction_WithAScopeTheCategoryForbids_IsRejectedAndNothingIsWritten` | `transactions.scope_conflict`, hareket oluşmaz |
| Kendi kategorisiyle giriş | `...CreateTransaction_WithNothingToGoOn_IsPersonalForAUserWithoutABusiness` | 8 Ekim'de cihazda görülen hata: işletmesi olmayan kullanıcı kendi açtığı kategoriyle kayıt giremiyordu |
| Bütçe | `...CreateBudget_TakesTheCategorySideOrNeedsAChoice`, `FinancialQueryEndpointTests.DeleteBudget_…` | Kategori tarafı söyler; öbür tarafı isteyen bütçe reddedilir |
| POS işletmedir | `PosDepositEndpointTests.Deduction_NeedsACategory_WhenTheSettlementsOfferNone` | Şahsi isteyen POS satışı `pos_settlements.scope_conflict`; kesinti hesabın etiketine bakmadan işletme yazılır |
| Cari işletmeye özel | `CounterpartyEndpointTests.Charge_IsAlwaysBusiness_AndRejectsAPersonalCategoryOrChoice` | Taraf gönderilmeden işletme; şahsi kategori ve şahsi istek `counterparties.scope_conflict`, bakiye değişmez |
| İstemci önizlemesi | `transaction_scope_test` (Flutter, yeni) | `previewResolvedScope` sunucunun durum tablosuyla aynı sırayı verir; çipin altındaki satır tarafın nereden geldiğini söyler |
| Form | `quick_add_scope_test` | Tek taraflı kategoride çipe dokunmak tarafı değiştirmez ve form sunucunun reddedeceği tarafı göndermez; kartın etiketi işletme, kategori şahsi → harcama şahsi |
| Reddi gösteren panel | `cash_pos_feature_test` "sunucu reddederse neden reddettiği panelde yazar" | `Kendime aldım` ve fark kaydı panelleri sunucunun reddini yazıyor; önce `Kaydet` hiçbir şey yapmamış gibi görünüyordu (8 Ekim, cihazda) |

Kontroller: backend (gerçek SQL) Domain 335, Application 349, Api 277,
Infrastructure 227 (+2 canlı test atlanır); Flutter 1066 (102 atlanır).

## Aşama 06.3 Grup 8 — kategori seti ve kategorinin tarafı, çekirdeğin ikinci adımı (8 Ekim 2026)

| Kural | Test | Ne gösterir |
|---|---|---|
| Üç kalem iki tarafa açık | `DefaultCategorySetTests.BusinessSet_LeavesTheSharedItemsOpenToBothSides`, `CategorySideEndpointTests.TradeSet_OpensTheSharedItemsToBothSidesAndNamesThePairs` | Vergi, faiz ve sigorta işletme setinde etiketsiz kurulur |
| Ad tarafı söyler | `DefaultCategorySetTests.BusinessSet_NamesSayWhichSideTheCategoryBelongsTo` | Beş kalemin adı ve tarafı; `Konut` ve `Faturalar` işletme setinde yok |
| Taraf ya tanımlı ya boş | `DefaultCategorySetTests.EverySet_GivesEveryCategoryAKnownSideOrLeavesItOpen` | Kişisel set yine bütünüyle şahsi (`PersonalSet_IsEntirelyPersonal`) |
| Yeni kategorinin tarafı | `CategorySideEndpointTests.ANewCategoryWithoutASide_IsPersonalOnlyForAUserWithoutABusiness` | İşletmesi olmayan kullanıcıda `personal`, olanda boş |
| Genişleme serbest | `...ACategory_CanAlwaysBeOpenedToBothSides` | Kaydı olan şahsi kategori iki tarafa açılır; sonraki kayıt işletme yazılabilir |
| Daraltma ve çevirme | `...ACategory_CannotBeNarrowedOrFlippedAwayFromItsRecords` | Öbür tarafta kayıt varken `categories.scope_in_use` (409); kayıtların tarafına daraltmak serbest |
| İptal edilmiş kayıt | `...ACancelledRecord_DoesNotHoldTheCategoryOpen` | Yanlış taraftaki kayıt iptal edilince kategori daraltılabilir |

Kontroller: backend (gerçek SQL) Domain 335, Application 349, Api 283,
Infrastructure 232 (+2 canlı test atlanır); Flutter 1066 (102 atlanır).

## Aşama 06.3 Grup 8 — formlar, çekirdeğin üçüncü adımı (8 Ekim 2026)

| Kural | Test | Ne gösterir |
|---|---|---|
| Bilgi satırı | `app_scope_section_test` (yeni) | Tek taraflı kategoride çip çizilmez, `Şahsi · kategoriden` çizilir ve ekran okuyucu tek cümle okur; iki tarafa açıkta çip kaynağın etiketiyle açılır; hiçbir işaret yoksa hata alanın yanındadır |
| Gider formu | `quick_add_scope_test` | Kategori seçilince çip kalkar; kayıt kategorinin tarafına yazılır |
| Süzme yardımcı | `transaction_scope_test` `categoryAllowsSide` | Kategori kendi tarafında ve iki tarafa açıkken kullanılabilir |
| `Kendime aldım` | `cash_pos_feature_test` "işletmeye özel kategori listelenmez" | İşletmeye özel kategori listede yok |
| Kategori reddi | `category_feature_test` "reddedilen kayıt formda nedenini yazar" | Form kapanmaz, sunucunun cümlesini gösterir |
| Ekran görüntüleri | `taraf_formu_screenshot_test` (`SCREENSHOT_DIR` ile) | Bilgi satırı, çip ve kategori formundaki `İkisi de` |

Kart harcaması, taksit planı ve tekrarlayan plan formlarındaki taraf bölümü
ile POS, gün sonu ve cari listelerinin süzülmesi için ayrı widget testi
yazılmadı; ortak bölümün ve yardımcı fonksiyonun testlerine dayanıyorlar.

Kullanıcının cihaz turundan sonra (8 Ekim): taraf bölümü **kategori seçilmeden
çizilmez** (`quick_add_scope_test`, `budgets_page_test`); tekrarlayan plan
formu kategorinin tarafını okumuyordu, çünkü `PlanningChoice.categoryFromJson`
alanı atlıyordu (`planning_choice_test`, yeni).

**Canlı API denemesi (8 Ekim, yerel API, atılabilir sentetik kullanıcı):** kart
harcaması, taksit planı ve tekrarlayan plan için on yedi durum; hepsi beklenen
sonucu verdi. Tek taraflı kategori kartın etiketini yener (işletme kartı + `Ev
faturaları` → şahsi), çelişen istek `*.scope_conflict`, iki tarafa açık
kategoride kartın etiketi ya da açık seçim, etiketsiz kaynakta
`*.scope_unresolved`; gerçekleşen taksit planın tarafını taşır.

Kontroller: Flutter 1072 (105 atlanır); backend değişmedi.

## Aşama 06.3 Grup 8 — cari adımı: kişiye bağlı fatura cari bakiyenin dışında (9 Ekim 2026)

| Kural | Test | Ne gösterir |
|---|---|---|
| C3–C4: fatura cari bakiyeye girmez | `CounterpartyEndpointTests.InvoiceTiedToAPerson_StaysOutOfTheLedgerBalance_AndClosesOnlyOnItsOwn` (yeni) | 1.000 liralık fatura + 500 liralık veresiye alım → `payable` 500, `openPayableObligations` 1.000; vadesi geçmiş fatura cariyi gecikmiş yapmaz; yalnız faturası olan kişi `balance=open` süzgecinde çıkmaz; cari ödeme cariyi kapatır ve fatura açık kalır; `Öde ve kapat` parayı bir kez çıkarır; net varlık açık faturayı sayar; fatura kişinin hareketlerinde durur |
| C4: ayrıntı cari bakiye dönmez | `FinancialActivityEndpointTests.Balances_ReportTheCounterpartyTheDebtAndTheCardLimit`, `SqlServerPersistenceIntegrationTests.ActivityBalances_ReadTheCounterpartyTheDebtAndTheCardLimitAfterEachMovement` (güncellendi) | Yükümlülük boş liste, kapanışı yalnız hesap; aradaki fatura sonraki cari hareketin sonrasını değiştirmez; son cari hareketin sonrası kişinin güncel bakiyesine eşit |
| İki okuma ayrışmaz | `MoneyFoundation_BalancesDebtsAndTransitAgreeAcrossEveryRead` (güncellendi) | Kişi listesi cariyi ve açık yükümlülükleri ayrı toplar; net varlık borç planı + cari + yükümlülüğün toplamıdır |
| C6: kapının işareti | `CounterpartyEndpointTests.Profile_TellsWhetherTheUserHasALedger_WhateverTheBusinessAnswerIs` (yeni) | Kişi açmak işaret değildir; borçlandırmadan sonra `hasCounterpartyLedger` doğru; cevap "işletmem yok" olunca işaret ve cari okuma yerinde; tek hareket iptal edilince işaret kalkar |
| Kapı (istemci) | `scope_controller_test` (4 yeni), `more_page_test` "cari hesap kapısı…" | İşletmesi olana her zaman açık ve cari hareket sorulmaz; olmayana yalnız işaretle; okunamazsa son bilinen hâl; oturum kapanınca unutulur. Kişisel profilin menüsünde `Cari hesap` yok, `Borç ve alacaklar` ve `Yükümlülükler` yerinde |
| C5: blok | `counterparties_page_test` "bekleyen fatura ayrı blokta durur, ödeme formu onu önermez", "bekleyen faturası olmayan kişide blok çizilmez" | `Bekleyen faturalar`, satır (ad, vade, `Gecikmiş`), `Ödenecek toplam`; `Ödeme` formu 500 önerir, 1.500 değil |

C1'in sunucu testi zaten vardı (`Charge_IsAlwaysBusiness_AndRejectsAPersonalCategoryOrChoice`).

**Canlı API denemesi (9 Ekim, yeni derlemeyle açılan geçici yerel API ve gerçek
SQL; atılabilir üç sentetik kullanıcı):** on sekiz denetim, hepsi beklenen
sonucu verdi.

| # | Senaryo | Sonuç |
|---|---|---|
| a | Kişili 1.000 liralık fatura | Cari bakiye 0 ve kapalı, bekleyen fatura 1.000; önerilecek ödeme tutarı 0; `Öde ve kapat` bankayı 5.000 → 4.000 yaptı, tekrar istek aynı kapanışı döndü, kişi fazla ödenmiş görünmedi |
| b | Aynı kişiye 1.000 fatura + 500 veresiye alım | Cari bakiye 500; `Açık hesap` süzgeci yalnız bu kişiyi gösterdi; cari ödeme cariyi kapattı, fatura açık kaldı |
| c | Eski kayıtlar | Kural okuma kuralıdır (tarih koşulu yok); geri yüklenen kayıtla doğrulandı (i). Gerçek eski hesapla API'den denenemedi: parolası yalnız kullanıcıda |
| d | Ayrıntı ile toplamın tutarlılığı | Fatura ayrıntısı boş, kapanışı yalnız hesap; cari hareketin ayrıntısı kişinin bakiyesiyle aynı (500, `payable`); fatura kişinin hareketlerinde duruyor |
| e | Net varlık ve Planlananlar | Net varlıktaki borç 1.500 (fatura 1.000 + cari 500); fatura Planlananlar'da ve yaklaşan ödemelerde |
| f | Fiş okuma "ödemedim" + kişi | İstemci aynı `POST /api/v1/obligations` isteğini gönderir (a ile aynı yol); belge okuma canlı sağlayıcı istediği için ayrıca koşulmadı |
| g | Cari borçlandırmada şahsi kategori ve şahsi seçim | İkisi de `400 counterparties.scope_conflict`; hiçbir şey yazılmadı |
| h | Menü işareti | İşletmesi olmayan yeni kullanıcıda `hasCounterpartyLedger` yanlış; cari hareketi olan kullanıcı cevabını "işletmem yok" yapınca işaret doğru kaldı ve cari listesi okundu |
| i | Yedek ve geri yükleme | Yedek indirildi, başka hesaba geri yüklendi; geri yüklenen kişide cari 0, bekleyen fatura 1.000 |

Kontroller: backend gerçek SQL ile Domain 356, Application 389, Api 300,
Infrastructure 241 (+2 canlı test atlanır); Flutter 1091 (110 atlanır);
`flutter analyze`, `dart format` ve `dotnet format` temiz.

## Aşama 06.3 — fatura tekrar uyarısı yükümlülükleri de arar; cari birleşimleri (9 Ekim 2026)

Kullanıcı aynı örnek faturayı "henüz ödemedim" yolundan iki kez okuttu ve iki
yükümlülük uyarısız yazıldı: tekrar uyarısı (`receipt.possible_duplicate`)
yalnız gelir/gider hareketlerine bakıyordu.

| Kural | Test | Ne gösterir |
|---|---|---|
| Ödenmemiş fatura da aranır | `SqlServerPersistenceIntegrationTests.ReceiptDuplicateLookup_FindsAnUnpaidInvoiceWrittenAsAnObligation` (yeni, gerçek SQL) | Aynı gün, tutar ve adla yazılmış yükümlülük bulunur ve türü `Obligation`'dır; açıklaması değişmiş kayıt bağlı kişinin adıyla (harf büyüklüğü farkıyla) bulunur; ödenmiş kayıt sayılır, iptal edilmiş sayılmaz; gider belgesi alacakla, gelir belgesi borçla eşleşmez; başka gün, tutar, ad ya da kullanıcı eşleşmez; dekont bu rafa bakmaz |

Uyarı engel değildir (kural değişmedi); yükümlülük formu uyarıyı zaten
gösteriyordu (`ObligationPrefill.warnings`).

**14 Ekim 2026 — cari borçlandırma da aranır (dış göz B1):**
`SqlServerPersistenceIntegrationTests.ReceiptDuplicateLookup_FindsAPurchaseAlreadyOnTheCounterpartyLedger`
(yeni, gerçek SQL). Cariye "Vadeli alım" diye yazılmış 2.500, belgedeki
`TEST TOPTANCI LTD. ŞTİ.` adıyla bulunur ve türü `CounterpartyCharge`'dır;
veresiye satış yalnız gelir belgesiyle eşleşir; iptal edilmiş ve başka kişinin
kaydı eşleşmez; başka gün, tutar ya da kullanıcı eşleşmez. Test düzeltme
olmadan çalıştırıldı ve kırıldı (`Assert.NotNull() Failure`). Belge okuma canlı sağlayıcı
istediği için uçtan uca (fotoğraf → uyarı) koşulmadı.

**Canlı API denemesi — cari kategori ve hesap birleşimleri (kullanıcının
sorusu; yeni derlemeyle geçici yerel API, gerçek SQL, sentetik kullanıcı):** on
iki denetim, hepsi beklenen sonucu verdi.

| # | Senaryo | Sonuç |
|---|---|---|
| S1 | `Satış geliri` ile 1.000 liralık veresiye satış, tahsilat bankaya | Gelir satış günü bir kez yazıldı (1.000), hesaplar değişmedi; tahsilatta banka 20.000 → 21.000, kasa değişmedi, gelir yine 1.000, cari kapandı |
| S2 | `Hizmet geliri` ile 800 liralık veresiye satış, tahsilat kasaya | Kasa 1.000 → 1.800, ay geliri 1.800; kasa sayımı 1.800 bekledi (`bugün giren` 800) ve 1.800 sayınca tuttu |
| S2c | Sayımdan sonra bankaya cari tahsilat | Kasanın sayımı güncel kaldı |
| S2d | Sayımdan sonra kasaya 100 liralık cari tahsilat | Beklenen 1.900, kasa yeniden sayım istedi, fark kaydı `409 recount_required` |
| S3 | 2.200 liralık satış, 2.500 liralık tahsilat | Gelir 2.200, banka +2.500; kişide `receivable` −300, `net` −300, kapalı değil; işlem ayrıntısı `300 payable`, önceki taraf `receivable`; net varlıkta cari −300 |
| S4 | Gün sonu önizlemesi (nakit 1.500), o gün kasaya 900 liralık cari tahsilat girilmişken | İki tahsilat nakit tarafta listelendi ve **işaretsiz** geldi (yazılacak satış 1.500); işaretlenince 600; bankaya yapılan tahsilat nakit tarafta yok |

Raporlar gelir için kategori kırılımı vermez (yalnız gider kategorileri
kırılır); veresiye satışın kategorisi kayıtta ve akış satırında durur, toplamı
değiştirmez.

Kontroller (bu düzeltmeden sonra): build 0 uyarı, `dotnet format` temiz;
Application 389; `ReceiptDuplicateLookup_*` üç test gerçek SQL ile geçti. Tam
backend koşusu günün sonunda yinelendi (aşağıdaki bölüm).

## Aşama 06.3 — yükümlülük iptali ve cari kartında fazla tahsilat (9 Ekim 2026)

| Kural | Test | Ne gösterir |
|---|---|---|
| İptal bir bütündür | `ObligationEndpointTests.CancellingAnObligation_UndoesItsRecognitionAndItsSettlementTogether` (yeni) | İki kez yazılan faturanın biri iptal edilir: gider, kişinin bekleyen faturası, net varlık ve planlanan görünüm yalnız duran kaydı sayar; akış satırı `cancelled` ve `canCancel` yanlış; istek tekrarlanınca aynı sonuç; başka kullanıcı `404`; iptal edilmiş kayıt kapatılamaz. Ödenmiş faturada para hesaba döner, gider düşer, kapanış satırı da iptal olur; kapanış satırı tek başına iptal edilemez |
| Kartla tahsil ve yatış kilidi | `CardCollectionEndpointTests.ReceivableCollectedByCard_IsCancelledWithItsPosRecord_UnlessADepositHoldsIt` (yeni) | Yoldayken iptal POS kaydını ve komisyonu da kaldırır; yatıştan sonra `409 obligations.deposit_locked` ve hiçbir şey değişmez; yatış geri alınınca iptal edilir |
| Sahiplik | `OwnershipIsolationTests` (yeni yol eklendi) | `DELETE /api/v1/obligations/{id}` başkasının kaydında ve olmayan kayıtta aynı cevabı verir; `EveryOwnerScopedRoute_IsProbed` yeni ucu eksik bulup kırılmıştı |
| Ekran: iptal | `obligations_page_test` (6 yeni) | Açık kayıtta düğme kapanış panelinde ve onay ister; vazgeçince kayıt kalır; ödenmiş kayıtta onay "ödemesi de iptal edilir" der; sunucu reddederse sebep yazar ve kayıt kalır; iptal edilmiş kayıt bir şey açmaz; panel 2.0× yazıda taşmaz |
| Ekran: fazla tahsilat | `counterparties_page_test` "fazla tahsilat borcumuz satırında yazar, eksi alacak diye değil", "fazla ödeme size borcu satırında yazar", "kapanmış caride net yalnız Net diye yazar" | İki satır eski adlarıyla; 300 lira `Sizin borcunuz`da ve `Net - Borcunuz`da, eksi işaretsiz; tersinde `Net - Alacağınız` |
| Ekrandaki iki tutar | `CounterpartyDisplayTests` (yeni, 9 durum), `FinancialActivityEndpointTests` (ek doğrulama) | `owedToYou` ve `owedByYou` eksiye düşmez, farkları her zaman nete eşittir; fazla tahsilat + vadeli alım birlikteyken borç toplanır (−300 ve 200 → 500) |
| Ekran görüntüleri | `cari_yukumluluk_screenshot_test` (`SCREENSHOT_DIR` ile) | Cari kartı (fazla tahsilat, bekleyen faturalar), kapanış paneli, iki onay, `Kapanan` sekmesi |

**Canlı API denemesi — yükümlülük iptali (yeni derlemeyle geçici yerel API,
gerçek SQL, iki sentetik kullanıcı):** on iki denetim, hepsi beklenen sonucu
verdi.

| # | Senaryo | Sonuç |
|---|---|---|
| I1 | Aynı fatura iki kez yazıldı (412,60 × 2), biri iptal edildi | Gider 825,20 → 412,60; kişinin bekleyen faturası 412,60; iptal edilen Planlananlar'dan düştü, listede `cancelled`; tekrar istek aynı sonuç; başka kullanıcı `404`; iptal edilmiş kayıt ödenemedi (`409`) |
| I2 | Bankadan ödenmiş fatura iptal edildi | Banka 9.587,40 → 10.000; gider 0; kapanış satırı da `cancelled`; net varlıkta borç 0. Kapanış satırı tek başına iptal edilemiyor |
| I3 | Kartla tahsil edilmiş 500 liralık alacak | Yoldayken iptal: yolda 492,50 → 0, gelir ve komisyon gideri düştü. Yatıştan sonra `409 obligations.deposit_locked`, banka ve toplamlar değişmedi; yatış geri alınınca iptal edildi |
| I4 | Kasaya tahsil edilmiş alacak gün sonunda sayıldı | `409 obligations.day_close_counted`, kasa değişmedi; gün sonu geri alınınca iptal edildi, kasa başlangıcına döndü |
| I5 | Kasadan ödenmiş fatura, kasa sayıldıktan sonra iptal edildi | Beklenen 800 → 1.000; kasa yeniden sayım istedi, eski sayıma fark kaydı `409` |

Kontroller (9 Ekim, günün sonunda): backend gerçek SQL ile Domain 356,
Application 389, Api 302, Infrastructure 242 (+2 canlı test atlanır); build 0
uyarı, `dotnet format` temiz; Flutter 1099 (116 atlanır), `flutter analyze` ve
`dart format` temiz. Cari kartının son hâlinden sonra (iki ekran tutarı):
Application 398 ve Api 302 gerçek SQL ile, Flutter 1100 yeniden koşuldu;
Domain ve Infrastructure bu son değişiklikten sonra yinelenmedi.

## Aşama 06.3 — gece yarısından sonra bugünün kaydı, iptal onayı ve akıştaki kilit (9 Ekim 2026)

> **12 Ekim 2026'da değişti.** Bu bölümdeki "bir günlük pay" kalktı: gün artık
> Türkiye saatiyle hesaplanır ve yarının tarihi reddedilir. Güncel kural ve
> testleri belgenin sonundaki "kayıt ileri güne yazılmaz" bölümündedir.

Üç hata önce **kod değiştirilmeden** gerçek API'de yeniden üretildi, sonra
düzeltildi ve aynı betik yeniden koşuldu (geçici yerel API, gerçek SQL,
sentetik kullanıcı). Sunucunun saati değiştirilemediği için gece durumu,
istemcinin o saatlerde göndereceği tarihle üretildi: `UTC günü + 1`.

| İstek (tarih = UTC günü + 1) | Önce | Sonra |
|---|---|---|
| Kasa sayımı | `400 cash_counts.validation` | `201`; kasa kartı (cihazın günüyle) sayımı buluyor; `Son sayımlar`da görünüyor |
| Gün sonu önizlemesi ve kaydı | `400 day_closes.invalid_date` | `200` / `201` |
| POS tahsilatı | `400 pos_settlements.validation` | `201`; varsayılan listede görünüyor |
| Yükümlülük (fatura) | `400 obligations.validation` | `201` |
| Yükümlülüğün ödenmesi | `400 obligations.validation` | `200` |
| POS yatışı | `400 pos_deposits.invalid_deposit_date` | `201` |
| Tasarruf hedefine katkı | (ilk koşuda yanlış yol, denenmedi) | `200` |
| Gider, veresiye satış (karşılaştırma) | `201` | `201` |
| Aynı kayıtlar, tarih = UTC günü + 2 | `400` | `400` (değişmedi) |
| Yatışa bağlı alacak: akıştaki `canCancel` / iptal | `true` / `409 obligations.deposit_locked` | `false` / `409` |
| Gün sonunda sayılmış alacak: `canCancel` / iptal | `true` / `409 obligations.day_close_counted` | `false` / `409` |
| Kilitsiz açık ve ödenmiş fatura: `canCancel` | `true` | `true` (değişmedi) |

| Kural | Test | Ne gösterir |
|---|---|---|
| Bir günlük pay | `LocalDayTests` (yeni, 4 durum) | Türkiye'de 9 Ekim 01:30 (UTC 8 Ekim 22:30) için en ileri gün 9 Ekim; ay ve yıl sınırı; saatin ofseti sonucu değiştirmez |
| Yedi denetim | `CashCountTests`, `DayCloseTests`, `ObligationTests` (2), `PosDepositTests` (güncellendi) | Bir gün ilerisi kabul, iki gün ilerisi ret. Beşi eski kuralı sabitliyordu ve değişiklikle kırıldı |
| Uçtan uca | `LocalDayEndpointTests.RecordsDatedTheUsersTodayAfterMidnight_AreAccepted_AndTwoDaysAheadIsNot` (yeni) | Yedi yazma `UTC günü + 1` ile kabul; kasa kartı `date` ile sayımı okur, tarihsiz okumada sunucunun günü sorulur, bozuk tarih `400`, uzak tarih sunucunun gününe döner; iki liste kaydı içerir; `UTC günü + 2` beş uçta ret |
| Eski kuralı sabitleyen iki uç testi | `PosDepositEndpointTests`, `DayCloseEndpointTests` (güncellendi) | Ret artık iki gün sonrasında başlar |
| Akıştaki kilit | `CardCollectionEndpointTests.ReceivableCollectedByCard_…` (ek doğrulama) | Yatıştan önce `canCancel` doğru, yatıştan sonra yanlış, yatış geri alınınca yeniden doğru |
| Kasa kartı | `cash_pos_feature_test` "Kasa kartı bugünü cihazın takvim günüyle sorar" | Saat 01:30'da istek `date=2026-10-10` taşır |
| İptal onayı | `activity_detail_sheet_test` "yükümlülük iptalinde onay ödemenin de iptal olacağını söyler" | Borçta "Ödendiyse ödemesi de iptal edilir.", alacakta "Tahsil edildiyse tahsilatı da iptal edilir." |

Gün sonunda sayılmış alacağın akıştaki kilidi yalnız canlı denemede doğrulandı;
kalıcı testi yatış kilidi içindir (ikisi aynı ifadenin iki kolu).

Kontroller (hepsinden sonra): backend gerçek SQL ile Domain 360, Application
398, Api 303, Infrastructure 242 (+2 canlı test atlanır); build 0 uyarı,
`dotnet format` temiz; Flutter 1102 (116 atlanır), `flutter analyze` ve
`dart format` temiz.

## Aşama 06.3 — ad tekliği tek kural: kişi, hesap, kart, kategori ve POS (9 Ekim 2026)

Kullanıcı kararı (üç satırda da öneri): noktalama sayılmaz, Türkçe harf başka
harftir, POS adları da tektir. Kural `NameKeys` içindedir: anahtarda yalnız
harfler ve rakamlar kalır, dört i harfi tek harftir.

Gerçek API + gerçek SQL, sentetik işletme kullanıcısı (`canli_ad.py`, geçici
API 5291; 22 denetim, hepsi beklendiği gibi):

| Deneme | Sonuç |
|---|---|
| Hesap `İş Bankası` varken `İŞ BANKASI`, `iş  bankası` | `409 accounts.duplicate_name` |
| `işbankası` (boşluksuz; yeni) | `409` |
| `İş-Bankası`, `İş Bankası.` (noktalama; karar 1) | `409` |
| `Is Bankasi` (Türkçe harfsiz; karar 2) | `201` |
| `İş Bankası 2`, `İş Bankası Şahsi`, `İş Bankası 4512` | `201` |
| Başka kullanıcı `İŞ BANKASI` | `201` |
| Hesabın adını `İŞ BANKASI` diye düzeltmek (yalnız yazım) | `200` |
| Başka hesabı `iş-bankası` yapmak | `409 accounts.duplicate_name` |
| Pasife alınan `Garanti` varken yeni `GARANTİ` hesabı | `409` (pasif kayıt adını tutar) |
| `Garanti` hesabı varken `Garanti` kartı | `201` (ayrı listeler) |
| Kart `GARANTİ`, `garanti.`, `Ga ranti` | `409 credit_cards.duplicate_name` |
| Kart `Garanti Bonus`; adı değişmeden limit düzenleme | `201`; `200` |
| Gider `Sentetik Kalem` varken aynı adla gelir | `201` (teklik türle birlikte) |
| Gider `sentetik kalem`, `SentetikKalem`, `Sentetik-Kalem` | `409 categories.duplicate_name` |
| Kişi `Ali Can` varken `Alican`, `ALİ CAN`, `Ali-Can` | `409 counterparties.duplicate_name` |
| Kişi `A 101` varken `A101`; `Ali Can Yılmaz` | `409`; `201` |
| POS `Garanti POS` varken `Garanti POS`, `garanti pos`, `GarantiPOS`, `Garanti-POS` (karar 3) | `409 pos_definitions.duplicate_name` |
| POS `Garanti POS 2`; adını `GARANTİ POS` diye düzeltmek | `201`; `200` |
| Reddedilen isteklerden sonra kayıt sayıları | 6 hesap, 3 kişi, 2 POS: hiçbiri kayıt açmadı |

| Kural | Test | Ne gösterir |
|---|---|---|
| Anahtar | `NameKeysTests` (Domain, yeni) | Büyüklük, boşluk ve noktalama farkı aynı anahtar; Türkçe harf ve ayırt edici ek başka anahtar; dört i harfi tek; hiç harf ya da rakam yoksa ad kendi karakterleriyle; `AfterRename` yalnız yazım değişince anahtarı korur; `Apart` kimlikle ayırır |
| Kişilerde yeni kural | `CounterpartyTests.NameKey_*` (güncellendi) | `A101` / `A 101` artık aynı ad; `Örnek` / `Ornek`, `Ahmet` / `Ahmed` ayrı |
| Uçtan uca | `NameUniquenessEndpointTests` (Api, yeni, 2) | Hesap, kart, kategori ve POS'ta başka yazımla aynı ad `409`; yazım düzeltmek, başka tür ve başka kullanıcı serbest |
| Veritabanında teklik | `Names_AreUniquePerUserWhateverTheCasingSpacingOrPunctuation` (gerçek SQL, yeni) | Uygulamadaki denetimi atlayan yazma da aynı adı açamaz |
| Model | `FinancialEntityMappingTests` (güncellendi) | Teklik indeksleri `NameKey` üzerinde; POS'unki dahil |
| Yükseltme yolu | `AddNameKeys_BackfillsEveryTableAndKeepsOldDuplicatesApart` (gerçek SQL, yeni), `MigrationHistoryTests.AddNameKeys_*` | Dolu eski şemada beş tablo doldurulur; eski aynı adlı kayıtlar durur, biri adı tutar, öteki kimliğiyle ayrılır; satır kaybı yok; sıra: kolon → doldurma → ayırma → zorunlu → indeks |
| Geri yükleme | `DataPortabilityTests.Backup_WithSameNamedAccountsCardsCategoriesAndPosRestoresAllAndKeepsThemApart` (yeni) | Eski yedekteki aynı adlı hesap, kart, kategori ve POS birleştirilmeden geri gelir |
| Geri yüklemenin bütünlüğü | `DataPortability_RoundTripAndFailedRestoreAreAtomic` (güncellendi) | Aynı adlı iki kategori artık geri yüklemeyi kesmediği için yarıda kesen örnek aynı kategori ve aya iki bütçe oldu; hiçbir satır kalmaz |
| Eski yükseltme testleri | `AddTaxPlans_*`, `AddRecurringOccurrenceLimit_*`, `AddPosDeposits_*`, `RemoveVatAndTaxDeductibility_*` (güncellendi) | Eski şemaya hesap ve kategoriyi ham SQL ile yazarlar (`SeedLegacyAccountAsync`); bugünkü model o şemada olmayan `NameKey` kolonunu yazmak ister |
| İstemci cümlesi | `api_error_messages_test` "aynı ad reddi her kayıt türünde Türkçe konuşur" (yeni) | `pos_definitions.duplicate_name` → "Bu adı taşıyan bir POS kaydı zaten var. Farklı bir ad seçin." |

Yerel veritabanına uygulandı (`AddNameKeys`): 73 hesap, 12 kart, 1.199
kategori, 7 POS ve 49 kişi yerinde; bir kart ve iki kişi (eski aynı adlılar)
kimliğiyle ayrılan anahtar aldı; boş anahtar yok. Gerçek SQL ile çalışan API
testlerinin kalıcı veritabanı (`BusinessFinanceApiSqlTests`) şemayı kendisi
yükseltmez: yeni migration'dan sonra `dotnet ef database update` o veritabanına
da uygulanır (bu koşuda ilk tam turda iki API testi bu yüzden 500 aldı).

Kontroller (hepsinden sonra): backend gerçek SQL ile Domain 393, Application
398, Api 305, Infrastructure 246 (+2 canlı test atlanır); build 0 uyarı,
`dotnet format` temiz; Flutter 1103 (116 atlanır), `flutter analyze` ve
`dart format` temiz.

**10 Ekim 2026 — cihaz turu: reddedilen ad formda görünmüyordu.** Kullanıcı
`Ziraat vadesiz` varken `ziraatvadesiz` hesabını denedi: sunucu doğru reddetti
(`409 accounts.duplicate_name`), ama hesap formu cümleyi yazmadı ve geri
dönünce hesap listesi hata ekranına dönmüştü. Kategoride 8 Ekim'de düzeltilen
hatanın aynısı hesapta kalmıştı. Sunucu değişmedi.

| Kural | Test | Ne gösterir |
|---|---|---|
| Reddedilen kayıt listeyi bozmaz | `account_feature_test` "reddedilen kayıt hesap listesini hata ekranına çevirmez" (yeni) | Reddedilen kayıt ve silmeden sonra yüklenmiş hesaplar yerinde, durum `ready`, cümle okunur |
| Oturum düşerse ekran değişir | `account_feature_test` "kayıt sırasında oturum düşerse ekran oturum durumuna geçer" (yeni) | `401` yine oturum ekranına götürür |
| Form cümleyi yazar | `account_feature_test` "reddedilen kayıt formda nedenini yazar ve liste yerinde kalır" (yeni) | Form açık kalır ve cümleyi gösterir; geri dönünce liste durur, `Tekrar dene` yok |
| Kişi formu rette kapanmaz | `counterparties_page_test` "reddedilen kişi formu kapatmaz ve listeyi eskitmez" (yeni) | Form açık, yazılan ad yerinde, cümle formda (`AppFormError`); vazgeçince listede eski ret durmaz; `Son bilinen bakiye` rozeti yalnız düşen okumada çıkar |
| Kart formu rette kapanmaz | `finance_feature_test` "reddedilen kart formu kapatmaz ve nedenini formda yazar" (yeni) | Form açık, yazılan ad yerinde, cümle formda; vazgeçince sayfanın şeridinde eski ret durmaz |
| Ret görünümü | `test/screenshots/ad_reddi_screenshot_test.dart` (yeni, 3; `SCREENSHOT_DIR` ile) | Hesap formu, kart paneli ve kişi panelinde simgeli hata kutusu; çıktı `tasarim-onizleme/ad-reddi/` |

Ad tekliği kullanıcının çalışan API'sinde (5284, yeni derleme) sentetik
kullanıcıyla yeniden denendi: önceki 22 denetim ve yedi yenisi, 29'u da geçti.

| Yeni denetim | Sonuç |
|---|---|
| `Ziraat vadesiz` varken `ziraatvadesiz` | `409 accounts.duplicate_name`; gövde `code` taşır |
| `Ziraat-Vadesiz`; `Ziraat Vadesiz 2` | `409`; `201` |
| `Ziraat POS` varken `ziraatpos`, `Ziraat-POS` | `409 pos_definitions.duplicate_name` |
| Retten sonra hesap listesi | `200`, 8 hesap: API ayakta, ret kayıt açmadı |
| Kişiyi düzenlerken `ali-can` (başka kişinin adı) | `409 counterparties.duplicate_name` |
| Kategoriyi düzenlerken `sentetik-kalem` (aynı türde başka kategori) | `409 categories.duplicate_name` |

Aynı gün kullanıcı kart ve kişi formunu da cihazda denedi: form kapanıp cümle
arkadaki sayfanın üstünde çıkıyordu ("dikkat etmezse işlem başarılı oldu
sanabilir"). Beş form da (hesap, kategori, POS, kart, kişi) artık rette açık
kalır ve cümleyi `AppFormError` ile kendi içinde yazar.

Kontroller: Flutter 1108 (119 atlanır), `flutter analyze` ve `dart format`
temiz. Backend kodu değişmedi; backend testleri yeniden koşulmadı.

**10 Ekim 2026 — gün sonunda vadeli satış ve tahsilat (G1–G4, G6; sunucu).**
Kabul testleri koddan önce yazıldı; kaynağı aşama belgesindeki Tablo 1–8.

| Kural | Test | Ne gösterir |
|---|---|---|
| Tablo 1–8 | `DayCloseDeferredSalesEndpointTests.Table1_*` … `Table8_*` (Api, yeni, 8) | Her satır: girilen → düşülen → yeni satış (önizleme); tablonun doğru satırı gerçek kayıtla (kasa bakiyesi, ayın geliri). Tablo 3–6 ortak tutarı, Tablo 7–8 toplamdan türetmenin kalktığını kapsar |
| Sayılan fatura kilidi | `CountedInvoice_IsLockedEvenWhenItsSettlementIsNotCounted` (Api, yeni) | Yalnız faturası sayılan alacak `obligations.day_close_counted` ile iptal edilemez; geri almada serbest kalır |
| Cevap görülen kayıt içindir | `Answers_CoverOnlyTheRecordsTheUserSaw` (Api, yeni) | Sonradan gelen kayıt `records_unanswered`; listede olmayan kayıt için cevap `records_changed`; ek gün sonunda yeniden sorulur |
| Eski testler | `DayCloseEndpointTests` (güncellendi, 3) | Tahsilat cevap ister; "ikisi yeter" testi "her taraf kendi tutarından yazılır" oldu; sayılmış kayıt için cevap taşıyan istek artık reddedilir |
| Yükseltme yolu | `MigrationHistoryTests.AddDayCloseOverlaps_OnlyAddsAnEmptyTableAndWidensTheKindConstraint` (yeni) | Yalnız boş bir tablo eklenir ve tür kısıtı genişler; kolon, satır ve doldurma yok |
| Yedek | `DataPortabilityTests.Backup_RoundTripsCountedDeferredSalesWithTheirSharedAmount` (yeni) | Sayılan veresiye satış, tahsilat ve ortak tutar yeni kimliklerle döner; tahsilattan büyük ortak tutar taşıyan dosya reddedilir ve hiçbir şey yazmaz |
| G5 çizimi | `test/screenshots/gun_sonu_g5_tasarim_test.dart` (yeni, 5; `SCREENSHOT_DIR` ile) | Panelin önerilen metni ve yerleşimi; uygulama değil, karar çizimi |

Kontroller: backend SQL'siz Domain 393, Application 398, Infrastructure 180
(+70 SQL testi atlanır), Api 313 (+2 atlanır); build 0 uyarı, `dotnet format`
temiz. Gerçek SQL koşusunun sonucu `docs/project-status.md` içinde. Flutter
kodu değişmedi (yalnız çizim testi eklendi); `flutter analyze` ve `dart format`
temiz. **Panel yeni sözleşmeye geçmedi**: G5 onayından sonra yazılacak.

**10 Ekim 2026 (ikinci oturum) — panelin okuyacağı sayılar ve Flutter modeli.**
Panelin yerleşimi Claude Design teslimini bekliyor; tasarıma bağlı olmayan
kısım yazıldı.

| Kural | Test | Ne gösterir |
|---|---|---|
| Düşülenin dökümü | `DayCloseDeferredSalesEndpointTests.Preview_BreaksDownWhatIsAlreadyRecorded` (Api, yeni) | 1.670 − 670 = 1.000 (250 satış + 420 tahsilat); yalnız biri içindeyken 550; veresiye satış kendi alanında; nakit boşken döküm sıfırdır ve kartlı kayıt kendi POS'undan düşer (1.300 − 800 = 500) |
| Üç cevabın sonucu | `DayCloseDeferredSalesEndpointTests.OverlapGroup_CarriesTheResultOfEachAnswer` (Api, yeni) | 500 satış + 300 tahsilat: ayrı ayrı 800, içinde 500, 200 ortakla 600; tahsilat büyükse `largerSide: collections`; eşitse `sales`; fatura grubu `kind: obligation`; döküm 700 + 400 + 1.050 − 800 = 1.350; günün ekranı saklanan grupları aynı alanlarla verir |
| Model | `day_close_test` → `depo` (3; 2 yeni) | İstek `overlaps` taşır; cevap isteyen kayıt `included` boş gelir; grup ve döküm okunur; adsız fatura ve hesabı olmayan veresiye satış (boş `title`, boş `accountName`) okunur |
| Cevaplar | `day_close_test` → `cevaplar` (yeni, 6) | Satır cevapsız → içinde → değil → içinde; toplu cevap karışıkken ve cevapsızken boştur; seçimi değişen grubun ortak tutarı düşer, öbürününki kalır; liste yenilenince duran kayıtların cevabı kalır, düşen kaydın cevabı ve grubunun ortak tutarı düşer, yeni gelen kayıt cevapsızdır; nakit boşken ortak tutar bekler |
| Panel (geçici, eski yerleşim) | `day_close_test` → `gün sonu paneli` (3 yeni, 4 güncellendi) | Cevaplanmamış tahsilatla kaydedilmez; yalnız kart yazılınca sorulmaz; listeden düşen kaydın cevabı gönderilmez; cevap isteyen kaydın cevabı hep gönderilir |
| Gün ekranı | `day_close_test` → `gün ayrıntısı` (1 yeni) | Sayılan satırı türü ayırır (`Sayıldı · veresiye satış`, `Sayıldı · tahsilat`); ortak tutar `İkisinde de var · bir kez sayıldı` satırında eksiyle yazar |
| Ekran görüntüsü | `gun_sonu_screenshot_test` → `gunsonu-09-ayrinti-ikisinde-de` (yeni; `SCREENSHOT_DIR` ile) | Gün ekranında ortak tutar satırı |

## Aşama 06.3 — kayıt ileri güne yazılmaz; sunucunun günü Türkiye günü (12 Ekim 2026)

Bulgu önce **kod değiştirilmeden** gerçek API'de üretildi (sentetik kullanıcı,
gerçek SQL): 20 Ekim ve 20 Kasım tarihli gider, ileri tarihli kart harcaması
ve vadeli alım `201` döndü; hesap bakiyesi bugün 10.000 yerine 9.795,50
okundu. Kural ve kararlar: `stages/06.3-butunsel-duzenleme.md` İT1–İT9.

Saat sabitlenir (`FixedClockApi`, `TestClock`): testler koştukları saatten
bağımsızdır. Erişim belirtecinin süresi gerçek saatle doğrulandığı için süre
doğrulaması yalnız bu fabrikada kapalıdır.

| Kural | Test | Ne gösterir |
|---|---|---|
| Gün Türkiye günüdür | `LocalDayTests` (yeniden yazıldı; 5 durum + ofset) | UTC 20:59 hâlâ dün, 21:00 bugün; gündüz bugün bugündür ve **en ileri gün de bugündür**; ay ve yıl sınırı; aynı an üç ofsetle aynı günü verir |
| Aggregate denetimleri | `CashCountTests`, `DayCloseTests`, `ObligationTests` (2; güncellendi) | Bugün kabul, yarın ret; UTC 22:30'da (Türkiye'de ertesi gün 01:30) o günün tarihi kabul |
| Gece yarısı, uçtan uca | `LocalDayEndpointTests.RecordsDatedTheUsersTodayAfterMidnight_AreAccepted_AndTomorrowIsNot` (yeniden yazıldı; saat UTC 8 Ekim 22:30) | Kasa sayımı, POS tahsilatı, yükümlülük ve ödenmesi, POS yatışı, hedefe katkı, gün sonu 9 Ekim tarihiyle kabul; 10 Ekim hepsinde ret. Kasa kartı tarihsiz, uzak ve ilerideki `date` ile sunucunun gününü okur |
| Elle yazılan yedi yol | `RecordDateEndpointTests.ARecordDatedTomorrow_IsRejectedOnEveryManualPath_AndLeavesNoTrace` (yeni) | Gider, transfer, kart harcaması, kart ödemesi, veresiye satış, cari tahsilat ve borç başlangıcı yarın tarihiyle `400 *.date_in_future`; akış boş, iki hesabın bakiyesi ve kart borcu değişmedi; aynı kayıtlar bugünle yazılır |
| Vade ödeme günü değildir | `…ADebtInstallmentDueLater_IsPaidToday_ButNotWithAFuturePaymentDate` (yeni) | Vadesi bir ay sonraki taksit bugün ödenir; ödeme günü yarın olursa `debt.date_in_future` ve bakiye değişmez |
| Tekrarlayanın iki ucu | `…ARecurringItemDueLater_IsRealizedOnThePaymentDay_ThroughBothEndpoints` (yeni) | Gün verilmeyince iki uç da `recurring.not_due_yet` (kalem kimliğiyle gelen uçta denetim yoktu); yarın `paid_on_in_future`; dünkü günle kayıt düne yazılır; ikinci istek aynı kaydı döner; üretilmemiş sonraki kalem plan ve tarihle bugüne yazılır; akışta iki kayıt |
| Sıra atlama onayı | `…SkippingAnEarlierPendingItem_NeedsAnExplicitConfirmation` (yeni); `planned_activity_test` ve `planning_feature_test` "önceki kalem bekliyorsa onay sorar, onayla yineler" (yeni, 2) | Ekim ve Kasım beklerken Aralık onaysız `409 recurring.earlier_item_pending`, bakiye değişmez; onayla bugüne yazılır ve yalnız Aralık kapanır; Kasım yine onay ister, sıradaki Ekim istemez. Ekranda onay isteği hata olarak görünmez; `Vazgeç` hiçbir şey yazmaz, `Yine de gerçekleştir` aynı günle ve onayla yineler |
| Biten planın son kalemi | `…TheLastItemOfAPlanThatRanOut_StaysListed_AndIsRealized` (yeni); `RecurringUseCaseTests.RealizeDue_TheLastItemOfALimitedPlan_IsRealized` (yeni); `RecurringTransactionTests.IsPaused_TellsAStoppedPlanApartFromOneThatRanOut` (yeni); `planning_feature_test` "a plan that ran out is not shown as paused" (yeni) | Tekrar sınırı 1 olan planın vadesi gelmemiş kalemi bugün ödenir; bitiş tarihli planın iki bekleyen kalemi plan aktif değilken kalem listesinde ve planlanan görünümde durur, ikisi de gerçekleşir; biten planın takviminde olmayan gün `404`; duraklatılan plan `recurring.schedule_inactive` ve bakiye değişmez. Ekranda son kalemi bekleyen plan açıkta durur, biten plan `Duraklatıldı` rozeti ve `Sürdür` taşımaz |
| Onay cevabı bekleyeni söyler | `…SkippingAnEarlierPendingItem_NeedsAnExplicitConfirmation` (genişledi); `planned_activity_test` ve `planning_feature_test` onay testleri (genişledi) | `409` cevabında `pendingScheduledDate` = `2026-10-20`, `pendingCount` = `2`; kutu tek kalemde vadesini, birden çok kalemde sayısını ve ilkinin vadesini yazar |
| Kasa, POS ve yükümlülüğün kendi kodu | `…ARecordDatedTomorrow_IsRejectedOnEveryManualPath_AndLeavesNoTrace` (genişledi); `api_error_messages_test` (genişledi) | Yarın tarihli yükümlülük, POS tahsilatı ve kasa sayımı `obligations.` / `pos_settlements.` / `cash_counts.date_in_future`; yükümlülüğün ödeme günü yarınsa `obligations.date_in_future`; üç kod da Türkçe cümleye çıkar |
| Ödeme günü onaydan önce | `…SkippingAnEarlierPendingItem_NeedsAnExplicitConfirmation` (genişledi) | Önceki kalem beklerken ödeme günü yarın: `recurring.paid_on_in_future`, onay istenmez |
| Kart taksidi | `…AnInstallmentDueLater_IsNotRealized` (yeni) | Günü gelmiş taksit kendi gününe yazılır; sonraki `installments.not_due_yet`; kart borcu yalnız ilk taksit |
| Banka ekstresi | `…AStatementRowDatedTomorrow_IsInvalid_AndCannotBeCorrectedToTheFuture` (yeni); `ImportConfirmationUseCaseTests.Confirm_RejectsARowDatedInTheFuture_AndAcceptsItOnceTheDayArrives` (yeni) | Yarın tarihli satır hatalı gelir; ileri tarihe düzeltme `imports.date_in_future`; onay son kapıdır ve hiçbir kayıt yazmaz; UTC 22:30'da aynı satır o günündür ve yazılır |
| Yeni denetimlerde gece yarısı | `…AfterMidnightInTurkey_TodayIsAccepted_AndTomorrowIsNot` (yeni; saat UTC 12 Ekim 22:30) | 13 Ekim tarihli gider kabul, 14 Ekim ret |
| Eski kayıt ve yedek | `…ARecordAlreadyDatedInTheFuture_StaysReachable_AndSurvivesBackupAndRestore` (yeni) | İleri tarihli kayıt akışta görünür ve bakiyededir (kabul edilen geçiş etkisi); yedeği başka kullanıcıya geri yüklenir ve günüyle gelir |
| Tarih alanı | `app_date_field_test` "en ileri günden sonrası seçilemez" (yeni) | Değer sınırın ötesindeyken takvim hatasız açılır; sınırdan sonraki güne dokunmak seçimi değiştirmez |
| `Gerçekleştir` paneli | `planned_activity_test` (1 yeni, 2 güncellendi); `planning_feature_test` (2 güncellendi) | Vadesi gelmemiş tekrarlayan satırda eylem çıkar; panel kaynağı gösterir ve bugünle açılır; onaylanınca istek günü taşır; günü gelmemiş kart taksidinde eylem yoktur; `Onay bekliyor` yalnız vadesi bugün olan satırdadır |
| İstek gövdesi | `planning_feature_test` "gerçekleştirme isteği seçilen günü taşır" (yeni) | İki uç da `paidOn` gönderir; gün verilmezse gövde eskisi gibidir; `allowEarlierPending` yalnız verildiğinde gövdeye girer |
| Kart sayfası | `finance_feature_test` "taksit satırları…" (güncellendi) | Günü gelmemiş taksit `Planlandı` yazar, eylemi yoktur |
| Hata cümleleri | `api_error_messages_test` "ileri tarihli kaydın reddi her yolda Türkçe söylenir" (yeni) | Altı `*.date_in_future` kodu ve `installments.not_due_yet` |

Var olan dört Application test sınıfı yeni saat bağımlılığını `TimeProvider.System`
ile alır; tarihleri geçmiştedir. Kontrollerin sayıları `docs/project-status.md`
içindedir.

## Kategori ve hesap sayfalarının sunucusu — 13 Ekim 2026

- `CategoryRoleTests`: dört rolün yeniden adlandırılması ve daraltılamaması,
  yanlış kategori yönünün reddi, transferin masrafla birlikte idempotent iptali.
- `SqlServerPersistenceIntegrationTests.FinancePages`: dolu şemada role
  backfill ve CHECK/teklik sırası; paralel ilk rol açılışı; kategori/hesap
  satırları ve menülerinin toplamlara eşitliği; kartla tahsil komisyonunun
  bağlı satırı; sahiplik; SQL sayfalaması ve sorgu bütçesi; pasif hesap bakiyesi.
- `DataPortabilityTests`: v11'de eksik rolü adla yükseltme; v12'de sıradan
  aynı adlı kategoriyle yeniden adlandırılmış rolün ayrımını koruma;
  masraflı transferin gidiş-dönüşü (masraf yeni kimliğine bağlanır, iptal
  edilmiş transferin masrafı iptal kalır) ve masrafı transferinden ayrışan
  dosyanın reddi (transfer dururken iptal edilmiş masraf, iki transfere bağlı
  masraf).
- `TransferFeeEndpointTests`: hesap etiketi boşken işletmede kapsam sorusu,
  dört ondalıklı önizleme, ileri gün reddi, masrafın bağımsız iptal kilidi ve
  transferle birlikte iptali. Sahiplik probu beş yeni kimlikli ucu içerir.
- `scripts/test-category-account-pages.py`: 5284'ü reddeden ayrı loopback
  Release API denemesi. Brif 5/6'nın aynı tutarları Eylül'e taşınır; menü ve
  satır eşitlikleri, rol, kapsam, yıl seçici ve iptal gerçek HTTP ile sınanır.

Sayısal sonuçlar ve son tam kontrol kaydı teslim raporundadır:
`research/TESLIM-2026-10-13-kategori-hesap-sayfalari.md`.

## Kategori ve hesap sayfaları: Flutter ve yerel hata doğrulaması — 13 Ekim 2026

- `finance_pages_test.dart`: istek nesli/dispose yarışı, revision yenileme,
  kapsam ve kaynak/kişi kesişimi, bayat veri/401, sayfa toplamı, ortak ayrıntı,
  pasif bakiye, ileri ay seçimi, transferin dört ondalıklı tutar/masraf isteği,
  önizleme/kapsam kapısı ve nötr hesap hareketinin işareti. 375 dp ve 2.0×
  metin, açık/koyu tema; Hesaplar/Transfer için de ayrı büyük yazı kapıları.
- `finance_page_contract_test.dart`: sentetik gerçek API JSON'u açık Dart
  modellere ayrıştırılır; gider/gelir, hesap/nakit/yolda ve parça tutarları
  gerçek sözleşmeyle korunur. Örnek dosya
  `test/fixtures/category-account-contract.json`; token/parola içermez.
- `finance_pages_screenshot_test.dart`: A8c/A8d hariç **51 teslim hâli** etkin
  koşuda çizilir. Normal suite bu görsel testleri ortam değişkeni olmadan
  atlar. Filtreli özetler ve tür seçimleri gerçek HTTP cevaplarına bağlıdır;
  eski kategorisiz geçmiş, çok uzun menü ve büyük tutar ayrı tutarlı fakes'tir.
- Ortak satır, parça ayrıntısı, POS panelindeki satış tutarı/tarihi, More menüsü
  ve yeni transfer rotasına göre mevcut testler güncellendi. Kaldırılmış
  hesap/transfer sekmesinin ve eski transfer döneminin testlerinin yerini yeni
  sayfa testleri aldı; kartlara ait test kapsamı korundu.
- Görsel harness gölgeleri render sırasında açıp test gövdesi bitmeden geri
  yükler. İlk teslim altı küçültülmüş karşılaştırma sayfasında tarandı; bu yöntem
  açık tasarım ve gezinme hatalarını kaçırdı. Ekran çizimi testi referansla
  piksel farkı ölçmez. Kullanıcı geri bildirimiyle teslim denetimi yeniden açıldı.

Kullanıcının 5284 API'sinde aynı sentetik yetkili kategoriler isteği bekleyen
migration öncesi `500 server.unexpected_error`, sonrasında `200` döndü.
Hesaplar, kategori özeti, hesap toplamları ve birleşik işlemler de aynı API'de
`200` ile yeniden okundu. Yalnız incelenmiş
`AddCategoryRolesAndTransferFees` uygulandı; tablo/veri sıfırlanmadı.
Bağımsız 5291 Release API denemesi **78 kontrol** geçti. Sayısal sonuçlar ve
son tüm build/test kayıtları teslim raporundadır. ADB bağlı cihaz göstermediği
için emülatör, gerçek cihaz ve canlı ekran okuyucu kabulü yapılmadı.

## Kategori ve hesap teslimi düzeltmesi — 13 Ekim 2026

- Gerçek router üzerinden hesap ayarları açılışı/kaydetme/dönüş, bekleme, sunucu hatası ve tekrar deneme. Bu testler Navigator üstündeki context hatasını yakaladı.
- Pasif kartın açılması ve bakiye toplamının korunması; kaydetme sırasında transfer input/preview değişimi, tek istek ve masraf için bütçe yenilemesi.
- Gerçek SQL: 1.270 mal alımının 200 hesap + 300 kart + 770 vadeli kırılımı, kişi/kaynak kesişimi ve ödeme durumu; 4.975 giren, 2.620 çıkan, 12.355 bakiye ve toplam dışında 294 yolda para; boş ay bakiyesi ve ay sonu zinciri.
- 51 çizim, 412×892 referansla aynı mantıksal boyutta karşılaştırılır. Rakam/senaryo ve onaylı kapsam farkları ayrı kaydedilir; otomatik tasarım uygunluğu sonucu değildir.

Bulgular ve canlı kontrol kaydı: `research/DIS-GOZ-2026-10-13-kategori-hesap-teslim-denetimi.md`.

Ortak ayrıntı regresyonu, masraflı transfer ve faizli nötr ödemenin rapora etkisinin yanlış “etkilemez” cümlesiyle gösterilmesini de engeller. Hesap ekle gerçek Hesaplar rotasında ayrıca doğrulanır. Formdaki `Hesap ekle` (28 Ekim 2026) transferde gerçek rotayla (`finance_page_router_test.dart`: ekleme formu doğrudan açılır, kayıttan sonra liste yeniden okunur ve yeni hesap seçili; vazgeçince hiçbir şey yazılmaz) ve Gelir ekle'de (`quick_add_account_add_test.dart`: rota yeniden çizilince form denetleyicisini ve yazılan tutarı kaybetmez) doğrulanır.

## Dalga 0 — cari ödemede istek kimliği ve iade fişinde yarıda kalma (16 Ekim 2026)

ADR 0021 T10'un dalga 0'ı; ADR'ye bağlı değildir.

| Kural | Test | Ne gösterir |
|---|---|---|
| Aynı istek kimliği tek tahsilat yazar | `CounterpartyEndpointTests.Payment_RetriedWithTheSameRequestId_MovesCashOnce` (API) | Aynı `clientRequestId` ile iki gönderim aynı kimliği döner; cari alacak 500 → 300, kasa 1.000 → 1.200 (bir kez). Kimlik başka kişiye kullanılırsa 400. Kimliksiz iki istek iki tahsilattır (eski istemci) |
| Eşzamanlı iki istek tek kayıt | `SqlServerPersistenceIntegrationTests.CounterpartyPayment_SameIdFromTwoRequestsAtOnce_IsWrittenOnce` (yeni, gerçek SQL) | İki bağlam aynı kimlikle aynı anda yazar; biri `true`, öbürü `false` döner, tabloda tek satır kalır |
| Form hata durumunda açık kalır, yeniden gönderim aynı kimliği taşır | `counterparties_page_test` — `ulaşamayan tahsilatta form açık kalır, …` (Flutter) | İlk gönderim ağ hatasıyla düşer, cümle formda görünür; ikinci `Kaydet` aynı `clientRequestId`'yi gönderir ve form kapanır. Başarılı tahsilat isteği de kimlik taşır |
| Kısmi iadede eski harcama kayıtta iptal edilir | `quick_add_test` — `kısmi iade` grubu (Flutter, 3 test) | Form açılınca iptal yok, uyarı var; kayıtta önce iptal sonra gider. İptal reddedilirse hiçbir gider yazılmaz ve form açık kalır. Gider yazılamazsa "Eski harcama iptal edildi …" cümlesi; ikinci `Kaydet` işi bitirir |

## Dalga 1 — yükümlülük ve borç planı tek borç modelinde (16 Ekim 2026)

ADR 0021 T10'un dalga 1'i. Davranış değişmediği için kanıt "önce/sonra"dır.

| Kural | Test | Ne gösterir |
|---|---|---|
| Birleşme hiçbir okumayı değiştirmez | `DebtMergeBaselineTests.EveryDebtAndObligationRead_MatchesTheBaseline` (API, gerçek SQL) | Sabit saatle kurulan senaryo (7 yükümlülük, 5 borç planı, cari, POS yatışı, gün sonu) ~50 okuma ucunda birleşmeden **önce** üretilmiş `Golden/debt-merge-baseline.json` ile alan alan aynıdır. Referans birleşmede yeniden üretilmez |
| Eski yedek yeni modele kayıpsız döner | `DebtMergeBaselineTests.BackupTakenBeforeTheMerge_RestoresIntoTheSameReads` (API, gerçek SQL) | Birleşmeden önceki kodla alınmış v12 yedek (`Golden/debt-merge-backup-v12.json`) yeni kullanıcıya geri yüklenir; kimlikten bağımsız 20 okuma, aynı senaryoyu yeni kodla kuran kullanıcınınkiyle aynıdır |
| Migration her kaydı kimliğiyle taşır | `SqlServerPersistenceIntegrationTests.MergeObligationsAndDebtAgreements_MovesEveryRecordWithItsIdentity` (gerçek SQL) | Birleşmeden önceki şemaya ham SQL ile açık, ödenmiş, kartla (POS bağlı) ve iptal edilmiş yükümlülük; ödenmiş/ödenmemiş taksit; açılışı bilinmeyen borç ve gün sonu bağları yazılır. Yükseltmeden sonra kimlikler, ödeme–kalem tahsisleri, POS bağı, iptal anları, giriş anları ve gün sonu bağları birebir durur; uyum görünümleri eski sayıları verir |
| Eşleme ve kalem başına tek ödeme | `FinancialEntityMappingTests.DebtMapping_UsesOwnerScopedRelationshipsAndOnePaymentPerItem`, `SingleDebtRoundTrip_MaterializesItsSettlementFromThePayments` | Dört tablo, sahiplik kapsamlı FK'ler, `decimal(19,4)`, tahsisin kalem başına tekliği; tek ödemeli borcun kalemi borcun kimliğini taşır |
| Eşzamanlı ikinci taksit ödemesi reddedilir | `SqlServerPersistenceIntegrationTests.DebtPayment_ConcurrentWritersAllowOnlyOneAndChangeBalanceOnce` (güncellendi) | İkinci yazar ödemenin birincil anahtarına (taksidin kimliği) çarpar; bakiye bir kez değişir |
| Zincir | `MigrationHistoryTests` | `MergeObligationsAndDebtAgreements` zincirin sonundadır ve model ile eşleşir |

Domain, Application, Infrastructure ve API testlerindeki eski `Obligation`,
`ObligationSettlement`, `DebtAgreement`, `DebtInstallment` kullanımları
`Debt.CreateSingle`, `Debt.CreateInstallments`, `Debt.PayInstallment` ve
`DebtPayment`'a çevrildi; doğrulamalar aynı kaldı.

## Dalga 2a — kısmi ödeme, sıra, kartla ödeme, indirim, plan değişikliği (16 Ekim 2026)

Domain ve şema; uçlar dalga 2c'de. Eski uçların davranışı golden testle korunur.

| Kural | Test | Ne gösterir |
|---|---|---|
| Kısmi ödeme kalanı açık bırakır, ikincisi kapatır | `DebtPaymentTests.PartialPayment_LeavesTheRestOpen_AndTheSecondClosesTheDebt` | 10.000'e 3.000 ödeme: kalan 7.000, durum açık; 7.000 daha: kapandı |
| Kalan aşılmaz | `Payment_CannotExceedTheRemaining` | 450,0001 reddedilir, kalan değişmez |
| En eski açık taksitten başlar | `InstallmentPayment_StartsFromTheOldestOpenItem` | 1.500: birinci taksit kapanır, ikincinin 500'ü ödenir |
| Faizli borç tam taksitle ödenir, planı değişmez | `InterestBearingDebt_IsPaidInWholeInstallmentsOnly` | 300 reddedilir, 550 (tam taksit) kabul |
| Kartla ödeme hesabı oynatmaz, yalnız borçta | `CardPayment_MovesNoAccount_AndOnlyPaysADebt` | Hesap etkisi 0; alacakta kart ve iki yer reddedilir |
| İndirim kalanı düşürür, para yok | `Discount_LowersTheRemainingWithoutMovingMoney`, `Discount_IsOnlyForARecordedPurchaseOrSale` | 10.000 − 3.000 ödeme − 1.000 indirim = 6.000; borç parada indirim yok |
| Geri alma yalnız kendi kapattığını açar | `ReversingAPayment_ReopensOnlyWhatItClosed` | Birinci ödeme geri alınınca yalnız birinci taksit açılır; ikinci kez geri alma aynı kaydı döner |
| Plan değişikliği kalanı böler; eski plan ödemesi yeni ilk açık taksite döner | `ChangingThePlan_SplitsTheRemaining_AndKeepsThePaymentsAndTheExpense` | 7.000 → 2 × 3.500; peşin 3.000 geri alınınca 6.500 + 3.500 |
| Plan yok | `NoPlan_HasNoDueDateAndIsNeverOverdue` | Vade boş, gecikmez; kapanmış borcun planı değişmez |
| Her değişiklik sürümü artırır | `EveryChange_AdvancesTheRevision` | Kalanı aşan eşzamanlı yazmayı durduran belirteç |
| Eşleme | `FinancialEntityMappingTests.DebtMapping_UsesOwnerScopedRelationshipsAndGuardsTheRemainingWithARevision` | Tahsiste teklik yok, `Revision` eşzamanlılık belirteci, kart FK'si |
| Şema yükseltmesi | `MigrationHistoryTests`, SQL test hedefine uygulama | Eski 250 ödeme `Kind = 1`; kalıcı DEFAULT yok |

## Dalga 2b — okumalar kapanışlardan (16 Ekim 2026)

| Kural | Test | Ne gösterir |
|---|---|---|
| Okumalar eski kayıtlarda aynı cevabı verir | `DebtMergeBaselineTests` (iki test, gerçek SQL) | Yeni görünümlerle ~50 okuma birleşmeden önceki referansla ve eski yedeğin geri yüklenişiyle birebir |
| Kısmi ödeme, indirim ve kartla ödeme okumalara doğru yansır | `SqlServerPersistenceIntegrationTests.DebtReads_FollowPartialPaymentsDiscountsAndCardPayments` (gerçek SQL) | Hesap 9.500 (10.000 + 4.000 borç − 1.500 taksit − 3.000 peşin); ekim gideri 9.950 (indirimli raf 9.000 + nakliye 950, kartla ödeme ikinci gider değil); kart borcu 950; kısmen ödenmiş fatura açık, kartla ödenen kapalı ve hesapsız; planlananlarda 500 · 1.000 · 1.000 ve fatura kalanı 6.000; net varlıkta borç 8.500 |
| Görünüm adları | `SqlServerPersistenceIntegrationTests` (eşzamanlı taksit ödemesi, kullanıcı silme), `…DebtMerge` | Eski taksit görünümü yerine ödeme satırları ve açık kalemler |

## Dalga 2c — uçlar, liste, cari, akış ve yedek v13 (16 Ekim 2026)

| Kural | Test | Ne gösterir |
|---|---|---|
| Borç kendi uçlarıyla kapanır | `DebtClosingEndpointTests` (InMemory + iki gerçek SQL varyantı) | Kısmi ödeme, indirim, geri alma ve plan değişikliği; kartla ödeme kart borcunu 950 yapar, hesap ve gider değişmez; alacak kartla ödenmez; devreden ve planı olmayan borç para yazmaz; faizli borç tam taksitle ödenir; başkasının borcu olmayan gibi cevaplanır |
| Akış kartla ödemeyi ve kişisiz borcu gösterir | `DebtClosingEndpointTests` (kart ve devir senaryoları) | Kapanış satırı `obligation-settlement`, kaynağı kart; işlem sonrası bakiye kart borcu (hesap satırı yok); kişisiz borcun açılış ve ödeme satırı görünür; devreden borcun açılış satırı yok |
| Liste bölümleri ve toplamları sunucudandır | `DebtBookEndpointTests.Book_*` (InMemory + gerçek SQL) | Brif 7 alacak örneği: toplam 16.000, sıra gecikmiş · yaklaşan (yakın vade, büyük kalan önce) · vadesiz; FIFO: vadesiz eski alıma giden ödeme vadeli alımın 500 gecikmesini silmez; kişinin sayfası aynı gecikmeyi söyler; kapanan fatura kapananlarda |
| Cari indirim ve devreden bakiye | `DebtBookEndpointTests.LedgerDiscountAndOpeningBalance_*` (InMemory + gerçek SQL) | İndirim gideri 1.000 → 800 yapar, aynı istek ikinci indirim yazmaz, alımı aşan indirim reddedilir; devreden 300 borç bakiyeye girer, gider yazmaz; 300 ödeme önce devri kapatır, gecikmiş alım 800 kalır; indirimi geri almak gideri 1.000'e döndürür |
| Kişi sayfasının açık kalemleri, yürüyen bakiye, satışın durumu (27 Kasım 2026) | `DebtBookEndpointTests.Book_*` | Açık kalemler gecikmiş → vadeli sırasıyla, ödemeler en eskiden düşülerek (`openLines`); toptancıda 1.000 ödeme vadesiz eski alımı kapatır, açık 500 kalır; `counterparty-charges/{id}/status` vade, bedel, alınan, kalan; `running-balances` her hareketten sonraki bakiye (2.000 → 6.500 → 8.000; borçta eksi) |
| Kaydın adı değişir (27 Kasım 2026) | `DebtPaymentTests.Renaming_ChangesOnlyTheName_AndKeepsAPersonlessDebtNamed` (Domain), `DebtClosingEndpointTests` (InMemory + SQL) | Ad kırpılır, kalan ve plan değişmez; kişili kayıtta boş ad silinir; kişisiz kayıtta boş ad reddedilir; iptal edilmiş kayıt `409` |
| Yeni uçlar başkasının kaydını görmez | `OwnershipIsolationTests` | `counterparties/{id}/running-balances`, `counterparty-charges/{id}/status`, `debts/{id}/name` listede: başkasının kaydı `404` |
| Kaydı düzenle yalnız değişeni yazar (Flutter, 27 Kasım 2026) | `debt_book_test.dart` · `Kaydı düzenle` (3 test), `DebtRecordController` | Yalnız ad değişince plan yeniden kurulmaz; kişisiz kayıtta boş ad `Kaydın adını yazın.`; kişili kayıtta boş ad kişinin adına döner; hesap adları eklenen kopya kaydın adını korur (Ad alanı boş açılıyordu) |
| Yedek v13 her borç durumunu taşır | `DebtBackupV13Tests` (InMemory + gerçek SQL) | Kısmi ödeme, geri alınmış ödeme, indirim, kartla ödeme, POS'la tahsil (yolda duran ve geri alınmış), plan değişikliği, devir, kişisiz/plansız ve iptal edilmiş borç ile cari indirim ve devir yedekten dönünce 16 okuma (POS tahsilatları dahil) kimlikler dışında birebir aynı |
| Geri yükleme tutmayan borcu kurmaz | `DebtPaymentTests.Restore_RebuildsAChangedPlanAndRejectsAnOverClosedItem` | Değişmiş plan aynı kalan ve aynı eski kalemlerle kurulur; kalemi tutarından fazla kapatan, dağılımı tutarına eşit olmayan ve nakit borçta indirim taşıyan dosya reddedilir |
| Migration biçimi | `MigrationHistoryTests.AddCounterpartyDiscountsAndOpeningBalances_*` | Devir kolonları önce boş eklenir, doldurulur, sonra zorunlu olur, kısıt en son; DEFAULT kalmaz; Down veri varsa `THROW 50022` |
| Sahiplik | `OwnershipIsolationTests` | Dokuz yeni uç yoklanır; `debt-book` okumaları sızıntı ölçüsünde |
| Cari bakiye sorgu sayısı | `SqlServerPersistenceIntegrationTests.CounterpartyBalances_ComeFromOneQueryAndStayInsideTheOwner` | Elli üç kişi iki sorguda: bakiye tek ifade, gecikme tek okuma (1'den 2'ye; kişi başına sorgu yok) |

## Kategori seçici — 28 Ekim 2026

- Sunucu: `RecentCategoryEndpointTests` (çift ve sıra, dörtte kesme, öbür tür
  yok; transfer masrafı, iptal edilmiş kayıt ve pasif kategori sayılmaz;
  sahiplik; tür zorunlu; kimlik zorunlu) ve gerçek SQL'de
  `RecentCategories_GroupEveryRecognizingSourceInSql` (bütün tanıma
  kaynaklarının birleşimi SQL'de gruplanır; başka kullanıcı boş).
- Flutter: `test/core/widgets/app_category_field_test.dart` (arama ve son
  kullanılanlar eşiği, son kullanılan satırın çifti seçmesi, iki kapsama açık
  kategorinin açılması, Türkçe arama ve `+ ekle`, sabit kapsam, düz liste, geri
  tuşu, boş liste, simge eşlemesi); `quick_add_scope_test.dart` yeni kurala
  göre yeniden yazıldı (kapsamı görmeyen kullanıcıda kapsam gitmez; tek
  kapsamlı kategori hesabın etiketini ezer; kapsam menüde seçilir; hesabın
  kapsamı ön değer olmaz ve kapsamsız kayıt yazılmaz; kart harcaması; gelir).
  Yardımcı: `test/support/category_field_helpers.dart`. Form adının bütün
  alan türlerinde aynı boyda (boş 16, kenarda 12) çizildiği
  `test/core/theme/form_label_consistency_test.dart` ile ölçülür.
- Kareler: `kategori_secici_screenshot_test.dart` (teslimin 06–16 kareleri) ve
  `pos_screenshot_test.dart` `pos-05`/`pos-06` (`Elle gir`), panelin boylanması
  `kategori_panel_screenshot_test.dart` (4, 7, 18 kategori); teslim kareleriyle
  yan yana karşılaştırıldı. Panelin alan + menü kadar boylanıp kapanınca
  döndüğü `app_category_field_test.dart` içinde ölçülür. Emülatörde kullanıcı kabulü bekleniyor.

Kategori seçicinin ikinci parçası (28 Ekim 2026): kart harcaması/taksit testi
(`finance_feature_test.dart`) yeni alanla seçer; bütçe, plan, borç, vergi,
kasa, POS, gün sonu ve cari testleri değişmeden geçti. Görüntü testlerinin
tamamı `SCREENSHOT_DIR` ile koşuldu; vergi ödemesi karesi 27 Ekim'deki hesap
seçici geçişinden beri eski anahtarı arıyordu, düzeltildi.

## Kredi kartları sayfası, ilk kullanım ve taşma düzeltmeleri — 11 Kasım 2026

| Kanıt | Test | Ne doğrular |
|---|---|---|
| Kart sayfasının bölümleri | `finance_feature_test` | Beş işlem kutusu dönem borcunun üstünde; günler kartın yüzünde (`Hesap kesimi`, `Ayın 10'u`); ekstre adı ve asgari tek satırda; alacaklı kart `Kart alacağınız` der ve eksi yazmaz; en büyük yazıda taşma yok |
| Hareketler ayrı sayfada | `finance_feature_test` | `Tümü` `Kart hareketleri`ni açar; kırpma uyarısı ve dönem oradadır; filtre taslaktır, `Uygula`dan önce dönem değişmez |
| Taksit paneli | `finance_feature_test` | Plan satırına dokununca panel açılır; günü gelmiş taksitte durumun yerinde `Gerçekleştir` (`AppRowAction`) |
| Gecikmiş ödeme bandı dar ekranda | `dashboard_sections_test` | İki parça sığmayınca yalnız tarih yazılır, ikisi de tek satır kalır |
| Alt satır ayraçtan bölünür | `activity_pos_rows_test` | Sığmayan alt satırda parça bütün olarak ikinci satıra iner, satır sonunda ayraç kalmaz |
| Yedek kartının adı | `account_page_test` | Silme sayfasında `Verilerinizi yedekleyin` |

Görüntü testleri (`SCREENSHOT_DIR` ile): `kredi_kartlarim_screenshot_test`
(gerçek sayfa: üst, alt, ekstre, taksit, hareketler, filtre, boş),
`bos_durum_screenshot_test` (ilk kullanımın kart ve halka çizimi). Çerçeveye
iki anahtar eklendi: `SCREENSHOT_DARK=1` karanlık tema, `SCREENSHOT_WIDTH=360`
verilen genişlik. Önceki tablolardaki `Taksit planları` başlığı, `Harcamalar` /
`Ödemeler` grupları ve listedeki `alacağınız var` cümlesi bu tarihte kalktı.

## İlk kullanım boş durumu kalan sayfalarda — 11 Kasım 2026

| Kanıt | Test | Ne doğrular |
|---|---|---|
| Boş ayın tek düğmesi | `budgets_controller_test`, `budgets_page_test` | Geçen ayda bütçe varsa `canCopyPreviousMonth` doğrudur, düğme `Geçen ayı kopyala`dır ve başlıktaki `+` durur; geçen ay da boşsa düğme `Bütçe ekle`dir ve `+` gizlenir; dolu ayda ek okuma yapılmaz |
| İşlemler'de ilk kullanım | `activity_feed_page_test` | Süzgeçsiz boş liste `Henüz işlem yok` der; süzgeç açıkken ilk kullanım çizilmez; 360×640'ta düğme alt çubuğun üstünde kalır |
| Cari hesap'ta ilk kullanım | `counterparties_page_test` | Tek `Karşı taraf ekle` düğmesi; süzgeç şeridi çizilmez |
| POS'larım'da ilk kullanım | `pos_definition_test` | `Henüz POS yok`, tek `POS ekle`; başlıktaki `+` gizli |

Görüntü testi: `bos_durum_screenshot_test` kalan sayfaların metinlerini ve kısa
telefon (360×640, alt çubuklu) karesini de çizer.

## Sonuç yok boş durumu — 12 Kasım 2026

| Kanıt | Test | Ne doğrular |
|---|---|---|
| Filtre cümlesi | `app_no_results_view_test` | En çok iki ad yazılır, fazlası `+2` diye sayılır; düğmesiz hâl; 360×640 ve en büyük yazıda taşma yok |
| İşlemler'de arama | `activity_feed_page_test` | Başlık aranan kelimeyi yazar; `Aramayı temizle` alanı boşaltır ve liste geri gelir |
| İşlemler'de filtre | `activity_feed_page_test` | `Bu filtreye uyan işlem yok`, `Filtre: Transferler`, tek `Filtreyi temizle`; ilk kullanım çizilmez |

Tasarım turunun geçici kareleri (`sonuc_yok_*_tasarim_test`) ve
`AppEmptyView`'daki geçici anahtar karar verilince kaldırıldı; kareler
`tasarim-onizleme/bos-durum-2026-11-11/sonuc-yok-tur-1` ve `-tur-2` altında
durur.

Kalan yerler (aynı gün): `cash_pos_feature_test` Kasa'nın boş cümlesini yeni
tek cümlelik hâliyle arar. POS tahsilatları, Ödenenler, Yolda, kişinin sayfası,
Veri araçları ve Özet'teki hata ekranı için yeni test yazılmadı; var olan
testleri değişmeden geçti.

## Kredi kartı teslimleri ve ortak seçim alanları — 12–13 Kasım 2026

| Kanıt | Test | Ne doğrular |
|---|---|---|
| Kart sayfası ucu | `CardPageEndpointTests` (API, gerçek SQL) | Harcama ve ödeme toplamları; tür, kategori ve dönem süzgeci; geçersiz seçimlerin 400'ü; taksit önizlemesinin planla aynı bölmesi |
| Kart sayfasının sahipliği | `OwnershipIsolationTests` (`kart sayfası` probu) | Başka sahibin kartı 404 |
| Kart sayfası, filtre, çipler | `finance_feature_test` | Özetin durumu adla aynı satırda; filtre + çip; dönem borcu durumları (`Tamamı ödendi`, asgari `Ödendi`); 320–800 dp ve 1.0–2.0 yazı ölçeğinde taşma yok |
| Tarih aralığı penceresi | `card_statement_range_dialog_test` | Özel aralıkta oklar seçimi silmez, 10 Ekim – 10 Kasım seçilir; `Ekstre` görünen ekstreyi seçer; `Özel aralık` boş başlar (`Seç` pasif); ekstre modunda ok ekstreyi seçer |
| Hareketli menü | `app_animated_menu_test` | Açılır, seçince kapanır ve seçimi bildirir; dışarıya dokununca kapanır; altında yer yoksa yukarı açılır |
| Varsayılan kapsam | `default_scope_form_test` | Yeni hesapta alan boş; açılınca üç seçenek ve kuralları; `Yok` seçilince alan `Yok` yazar; seçim kaydetmeyle gider |
| Kategori seçici | `app_category_field_test` | Açılış/kapanış hareketi eklendikten sonra arama, gruplar ve ekleme önerisi değişmedi |

Görüntü testi: `kredi_kartlarim_screenshot_test` 22 kare (`kart-01…19`,
`kart-13b` özel aralık); 15, 16 ve 17 yeniden üretiliyor. Codex'in
`integration_test/credit_card_design_test.dart` dosyası silindi (kullanıcı
izniyle; aynı ekranları görüntü testi kapsıyor).

Önceden kırık, bu işten bağımsız: `InstallmentEndpointTests.PlanAndRealization…`
(Ağustos tarihli harcama 3 aylık varsayılan pencerenin dışında kalıyor; tarihe
bağlı test). Tam `dotnet test` ve `dotnet format` bu turda koşulmadı.

## Kart limiti, kesim günü ve seçim menüleri — 15 Kasım 2026

| Kanıt | Test | Not |
|---|---|---|
| Yansımamış taksit limiti tutar | `CreditCardTests.CalculateAvailableLimit_HoldsInstallmentsThatHaveNotReachedTheCardYet` | Borç 1.000 + bekleyen 3.000 → 10.000 limitte 6.000 |
| Bekleyen taksit yüzünden limit yetmeyen harcama reddedilir | `CardActivityUseCaseTests.Charge_ThatFitsTheDebtButNotThePendingInstallments_IsRejected` | Yalnız borca bakılsa geçerdi |
| Ekstre kesim gününün sonunda kesilir | `CreditCardStatementTests.Create_OnTheClosingDayItself_IsRejectedBecauseThePeriodIsStillOpen` | Kesim günü hesaplanmaz, ertesi gün hesaplanır |
| Filtrede dönem değişince kategoriler yenilenir | `finance_feature_test` "filtrede dönem değişince kategoriler yeni döneme göre gelir" | `Tüm zamanlar` seçilince yalnız o dönemde olan kategori menüde |
| Kategori menüsünde gruplar kaydırarak okunur | `app_category_field_test` "kalabalık listede arama…" | Menünün boyundan bağımsız |
| Ödeme borcu aşabilir, bekleyen taksitleri aşamaz | `CardActivityUseCaseTests.Payment_AboveTheDebt_IsAcceptedUpToThePendingInstallments` | Borç 100 + bekleyen 200: 300 kabul, 300,01 ret |

Düzeltilen iki tarihe bağlı test: `CardActivityEndpointTests.ChargeAndPayment…`
ve `InstallmentEndpointTests.PlanAndRealization…` kart hareketlerini
`?all=true` ile okur (Ağustos tarihli kayıt varsayılan pencerenin dışına
çıkmıştı). Bu turda tam `dotnet test`, `dotnet format --verify-no-changes`,
`flutter analyze` ve tam `flutter test` (1308) koşuldu ve geçti. Yeni taksit
planının limit denetimi için API seviyesindeki test 16 Kasım'da eklendi (aşağıda).

**15 Kasım 2026 (akşam) ekleri.**

| Kanıt | Test | Not |
|---|---|---|
| Gruplu tutar sunucu biçimine çevrilir | `money_text_test` "gruplu Türkçe tutar…", "gönderilen tutar…", "önceden dolu tutar…" | `1.250,75` → `1250.75`; bozuk gruplama reddedilir |
| Biçimlendirici önceden dolu alanı bozmaz, noktayı virgül yapar | `money_math_test` "sona yazılan nokta…" | `3500` + `0` → `35.000` |
| Paneldeki hesap menüsü eylem satırına taşmaz | `app_account_field_sheet_test` (412 ve 360 dp) | Menü en az üç hesap gösterir |
| Düğmeli panel başlığı düğmesiz başlıkla aynı yükseklikte | `app_account_field_sheet_test` | `AppSheetHeaderSlot` |
| Panel başlığı gövde payının içine konmaz | `design_tokens_test` | Kaynak taraması |
| Ödeme borcu aşabilir, bekleyen taksitleri aşamaz | `CardActivityUseCaseTests.Payment_AboveTheDebt_…` | |

Kalkan testler: `transactions_page_test`, `transactions_controller_test` (eski
işlem formuyla birlikte). Uçtan uca deneme (emülatör + gerçek API + SQL):
`Gider ekle`ye `1250,75` yazıldı, alan `1.250,75` gösterdi, veritabanına
`1250.7500` yazıldı. Kapanış koşusu: `flutter test` 1310 geçti.

## Kapanıştan sonra kapatılan açıklar — 16 Kasım 2026

| Kanıt | Test | Not |
|---|---|---|
| Bekleyen taksit yeni planı ve yeni harcamayı API'de de reddeder | `InstallmentEndpointTests.PendingInstallments_HoldTheLimitForNewPlansAndCharges` | Limit 1.000, plan 700: 300,0001'lik plan ve harcama `409 credit_cards.limit_exceeded`, 300'lük plan kabul; borç sıfır kalır |
| Dönem borcu son ödemeye kalan günü yazar | `finance_feature_test` "dönem borcu … yazar" | `12 gün kaldı`, `Yarın son gün`, `Bugün son gün` |
| Geciken dönem borcu | `finance_feature_test` "geciken dönem borcu kalan asgariyi ister" | `Ödeme tarihi geçti`, `Kalan asgari ödeme` |
| Kısmen ödenen dönem borcu | `finance_feature_test` "kısmen ödenen dönem borcu ödeneni ve ekstreyi yazar" | Asgari `Ödendi`, ekstre açık |
| Borç oluşmayan dönem | `finance_feature_test` "borç oluşmayan dönemde ödeme istenmez" | `Ödeme yap` çizilmez |

Dönem borcu testlerinin her biri 412 ve 360 dp'de, açık ve karanlık temada
koşar; taşma testi düşürür. CI'da 16 Kasım'da kırılan iki test
(`CardActivityEndpointTests.ChargeAndPayment…`,
`InstallmentEndpointTests.PlanAndRealization…`) yukarıdaki `?all=true`
düzeltmesinden önceki commit'te koşmuştu: Ağustos tarihli kayıt, varsayılan üç
aylık pencerenin dışına 10 Kasım'dan sonra çıktı. Gerçek SQL'le tam koşu
(`BUSINESS_FINANCE_SQL_TEST_CONNECTION` verilerek): 1488 geçti, 2 atlandı
(canlı Gemini ve Brevo sözleşmesi).

## Kişinin hesabında borç para ve kişinin türü — 17 Kasım 2026

ADR 0022, `stages/06.3-borc-alacak/` Faz 2'nin ilk yarısı.

| Kanıt | Test | Not |
|---|---|---|
| Verilen borç para alacağı artırır, hesaptan çıkar, gelir/gider yazmaz; geri ödeme sıradan tahsilattır (senaryo 3) | `CounterpartyLoanEndpointTests.MoneyLent_RaisesTheReceivableAndMovesCash_WithoutIncomeOrExpense` | Aylık rapor geliri ve gideri 0 |
| Alınan borç para borcu artırır, hesaba girer | `…MoneyBorrowed_RaisesThePayableAndEntersTheAccount` | |
| Vadeli borç para gecikir; iptal her şeyi geri alır, idempotenttir | `…LoanWithADueDate_FallsOverdue_AndCancellationRestoresEverything` | `asOfDate` vadenin iki yanında |
| Aynı istek kimliği tek kayıt yazar; başka kişide reddedilir (senaryo 10) | `…LoanAndCharge_RetriedWithTheSameRequestId_AreWrittenOnce` | Borç para ve borçlandırma |
| Avans tahsilattır ve sonraki satıştan düşer (senaryo 22) | `…AdvanceFromACustomer_IsACollection_AndIsNettedAgainstTheLaterSale` | 2.000 avans, 5.000 satış → alacak 3.000 |
| Kapsamı kategori sınırlar, kişinin türü yalnız iki kapsama açıkta karar verir; tür değişince tutar değişmez (senaryo 13, 25, 26) | `…ChargeScope_ComesFromTheCategory_AndThePersonsKindOnlyBreaksTheTie`, `CounterpartyEndpointTests.Charge_TakesItsScopeFromTheCategory_AndRejectsAConflictingChoice` | Eski "her zaman işletme" testi yeniden yazıldı |
| İşletmesi olmayanın kişisi şahsi; olanda tür uydurulmaz | `…NewPerson_IsPersonalWithoutABusiness_AndUnknownWithOneUnlessTold` | |
| Sahiplik, pasif kişi, ileri gün, geçersiz istek; borç parası olan kişi silinmez (senaryo 16, 17) | `…Loan_IsOwnerScoped_AndRejectsInactivePeopleFutureDaysAndBadInput` | |
| Yeni uçlar sahiplik probunda, borç para kimliği sızıntı ölçüsünde | `OwnershipIsolationTests` | |
| Migration: nullable tür, boş tablo, CHECK kolondan sonra; `Down` veri varsa durur | `MigrationHistoryTests.AddCounterpartyScopeAndLoans_AddsANullableKindAndAnEmptyTable` | Zincir listesi güncellendi |
| Yedek v14 türü ve borç parayı (iptal edilmiş, pasif kişi dahil) taşır; v13 boş türle okunur; listesi eksik v14 reddedilir | `DataPortabilityTests.BackupV14_CarriesThePersonsKindAndLoans`, `…BackupV13WithoutLoans_RestoresAnUnknownKind_AndV14RequiresTheLoanList` | |
| Satış + avans tek istekte: gelir 10.000, hesap +4.000, alacak 6.000; vade geçince 6.000 gecikir; tekrar tek kez yazar | `CounterpartyLoanEndpointTests.SaleWithAnAdvance_WritesBothOnce_AndLeavesTheRestDue` | Kullanıcının örneği (17 Kasım) |
| Alım + peşin ödeme (senaryo 19); satışı aşan tutar ve başkasının hesabı reddedilir, hiçbir şey yazılmaz | `…PurchaseWithAPartPaidNow_KeepsTheRestOwed_AndRejectsBadPaidNow` | |
| Satış iptalinde avans kalır; `withPaidNow=true` ikisini birlikte iptal eder | `…CancellingTheSale_KeepsTheAdvanceUnlessAskedToCancelItToo` | |
| Bağ migration'ı nullable, backfill yok; `Down` bağ varsa durur | `MigrationHistoryTests.AddCounterpartyPaidNow_AddsANullableLinkWithoutBackfill` | |
| Yedek v14 avansın satışa bağını taşır | `DataPortabilityTests.BackupV14_CarriesThePersonsKindAndLoans` | |
| Vadeli alım kişiye kartla ödenir (senaryo 6): gider bir kez, kart borcu +950, hesap yalnız kart ödemesinde −950; akışta kartın adı, bakiyede kart borcu; iptal geri alır | `CounterpartyLoanEndpointTests.PurchasePaidByCreditCard_RaisesTheCardDebt_AndCountsTheExpenseOnce` | |
| Kart yalnız ödemede ve tek başına; limit kuralı; başkasının kartı reddedilir | `…CardPayment_IsPayableOnly_RespectsTheLimit_AndIsOwnerScoped` | Limit tam dolunca kabul |
| Kartla ödeme migration'ı: hesap boş olabilir, kart eklenir, CHECK sonra; `Down` durur ve uydurma varsayılan yazmaz | `MigrationHistoryTests.AddCounterpartyCardPayments_RelaxesTheAccountBeforeItConstrains` | Dolu SQL test veritabanında ileri-geri-ileri denendi |
| Yedek v14 kişiye kartla ödemeyi kartıyla, hesapsız taşır | `DataPortabilityTests.BackupV14_CarriesThePersonsKindAndLoans` | |
| Senaryo 4: borç alındı, kısmen ödendi, kalanı bağışlandı → borç 0, vazgeçme günü gelir; kalanı aşan reddedilir; iptal geri getirir, idempotent | `CounterpartyLoanEndpointTests.ForgivenDebt_ClosesTheRest_AndWritesIncomeOnThatDay` | Akışta `counterparty-write-off` |
| Alınmayacak alacak gider olur; yanlış kategori türü ve başkasının kişisi reddedilir | `…ReceivableWrittenOff_IsAnExpense_AndIsOwnerScoped` | |
| Senaryo 20: 4.200 borca 4.000 + `Kalanı indirim say` → borç 0, gider 4.000; indirim ödemeye bağlı, tek başına geri alınamaz, ödeme iptali onu da geri alır; borç paradan gelen kalan indirimle kapanmaz | `…PaymentClosingTheRemainderAsDiscount_LowersTheExpense_AndUndoesTogether` | |
| Kalan ödemelerin sırasıyla bulunur: borç para alımdan sonraysa kalan ona aittir ve indirim reddedilir; önceyse indirim yazılır | `CounterpartyLoanEndpointTests.RemainderDiscount_FollowsThePaymentOrder` | İki durumlu teori |
| Vazgeçme uçları sahiplik probunda | `OwnershipIsolationTests` | |
| Vazgeçme migration'ı: boş tablo, nullable indirim bağı; `Down` durur | `MigrationHistoryTests.AddCounterpartyWriteOffsAndRemainderDiscounts_AddsAnEmptyTableAndANullableLink` | Dolu SQL test veritabanında ileri-geri-ileri |
| Yedek v14 vazgeçmeyi ve indirimin ödeme bağını (yeni ödeme kimliğine) taşır | `DataPortabilityTests.BackupV14_CarriesThePersonsKindAndLoans` | |
| Kişi listesi borç parayla da iki sorguda kalır | `SqlServerPersistenceIntegrationTests.CounterpartyBalances_ComeFromOneQueryAndStayInsideTheOwner` | Gecikme alımları ve borç parayı tek `UNION ALL` ile okur; ilk denemede 3 sorguya çıkmıştı |

Gerçek SQL'le tam koşu (`BusinessFinanceApiSqlTests` yeni migration'la
yükseltildi): sonuç `stages/06.3-borc-alacak/README.md` günlüğünde.

## Borç ve alacak okumaları (Faz 3) — 17 Kasım 2026

| Kanıt | Test | Not |
|---|---|---|
| Liste kapsamı izler (senaryo 24), türü bilinmeyen eski kişi, `Yaklaşan` 30 gün, `other` bölümü, gecikmiş toplam, alınan avans, Kişiler'de bakiyesiz ve pasif kişi | `CounterpartyLoanEndpointTests.Book_FollowsTheScope_SectionsAndShowsAdvancesAndEveryPerson` | |
| Liste sabit sayıda sorguyla (53 kişi) | `SqlServerPersistenceIntegrationTests.DebtBook_ReadsWithAFixedNumberOfQueries` | Gerçek SQL |
| Kişi sayfası (senaryo 23): toplam hesap + taksitli kayıt, kısayollar yalnız hesabın, en yakın vade; akışta yön süzgeci; olmayan kişi 404 | `DebtBookEndpointTests.Book_ListsDebtsAndLedgersBySection_WithServerTotals` | InMemory ve SQL |
| Kişi sayfası sahiplik probunda | `OwnershipIsolationTests` | |
| Kişinin vadeleri planlananlara yalnız istenince girer; kısmi tahsilattan sonra kalan; gecikmiş borç vadesi; şahsi görünümde işletme kişisi yok | `CounterpartyLoanEndpointTests.OpenDuesOnAPersonsAccount_AppearInThePlannedView_OnlyWhenAsked` | |

## Borç ve alacak listesi (Faz 5) — 23 Kasım 2026

| Kanıt | Test | Not |
|---|---|---|
| Liste cevabının okunması; tanınmayan bölüm `Diğer`; tek ödemeli kayıt taksitli sayılmaz; avans satırı | `test/features/debt_book/debt_book_test.dart` `DebtBook.fromJson` | |
| Kapsam anahtardan okunur, değişince yeniden okunur; yenileme düşerse eski liste kalır | aynı dosya `DebtBookController` | |
| Sekme, `Yalnız gecikenler`, pasif kişi yalnız aramada, ilk kullanımda başlıkta `+` yok | aynı dosya `DebtBookView` | |
| 320–800 dp ve 1.0 / 1.3 / 2.0 yazıda liste, Kişiler, kişi sayfası ve kayıt sayfası taşmaz | aynı dosya `taşma yok: …` (15 test) | Büyük yazıda tutar başlığın altına iner |
| Menüde `Borç ve alacak` yeni rotayı açar | `test/features/more/more_page_test.dart` | |
| Kalan anapara açık taksitin planlı anapara payıdır | `DebtPaymentTests.InterestBearingDebt_IsPaidInWholeInstallmentsOnly`, `DebtClosingEndpointTests.InterestBearingDebt_IsPaidInWholeInstallmentsAndKeepsItsPlan` | |
| Faz 4 kareleri (20 ekran; 412, 360, karanlık) | `test/screenshots/borc_alacak_tasarim_test.dart` | `SCREENSHOT_DIR` ile |

## Kişi sayfası, tahsilat ve ödeme (Faz 6) — 23 Kasım 2026

| Kanıt | Test | Not |
|---|---|---|
| Borç para ve vazgeçme akış türleri tanınır ve yönle adlanır | `test/features/debt_book/debt_book_test.dart` `akış türleri` | Önceden bilinmeyen tür bütün akışı bozuyordu |
| Kişi sayfası cevabı sunucunun gerçek cevabıyla okunur | aynı dosya `DebtBook.fromJson` | Kısayol nesneleri |
| Özet + sayfalı hareketler; süzgeç sunucuya gider | aynı dosya `CounterpartyPageController` | |
| Tahsilat/ödeme isteği yere göre kurulur (hesap, POS, kredi kartı, `Kalanı indirim say`, istek kimliği); ret panelde cümle döner | aynı dosya | |
| İndirim satışın kimliğiyle yazılır | aynı dosya | |
| Emülatör (gerçek API): kişi sayfası, 100 TL tahsilat (alacak 2.950 → 2.850), ayrıntıdan iptal (2.950'ye döndü), tür süzgeci | Elle, 23 Kasım 2026 | Kullanıcının verisi eski hâline döndü |

## Yeni kayıt ve kayıt sayfası (Faz 7) — 23 Kasım 2026

| Kanıt | Test | Not |
|---|---|---|
| Taksit tutarından toplam; önizleme borç açılışıyla aynı planı kurar; çelişen alanlar ve boş önizleme reddedilir | `DebtEndpointTests.InstallmentAmount_BuildsTheTotal_AndThePreviewUsesTheSamePlan` | |
| Kaydın nereye gittiği: kişili satış borçlandırma (peşin tek yazmada), borç para, avans tahsilat, taksitli ve kişisiz ayrı kayıt, yeni kişi önce kurulur, kişili uygulamadan önce açılış bakiyesi | `test/features/debt_book/debt_book_test.dart` `DebtEntrySubmitter` | |
| Kredi formu (30 Kasım 2026): taksit toplamı çekilenden az olamaz (istek gitmez); tür adı doldurur, kapsamı yalnız İşletme ve Konut söyler, yazılan ad ezilmez; taslak kredi işaretli, ilk taksit bir ay sonra, önizleme çekilen tutarı gönderir; banka alanı öbür alanlarla aynı boyda (`AppSizes.fieldHeight`) | `debt_book_test.dart` `Kredi formu` (4 test) | Önceden genel "eksik veya hatalı alan" hatası çıkıyordu |
| Kişi seçici (30 Kasım 2026): kredide bankalarınız ve bilinen bankalar önce, kişiler yalnız aranınca, katalogdaki banka İşletme kapsamlı yeni kişi; yeni kişi panelinde ad ve kapsam | `debt_book_test.dart` `Kişi seçici` (2 test) | |
| Önizleme çekilen tutar ve masrafla hesaba geçeni ve faiz ve masrafları döner; taksit toplamı anaparadan azsa `debt.repayment_below_principal`; eski liste ucu kişisiz kayıtta düşmez | `DebtEndpointTests` `InstallmentAmount_BuildsTheTotal_AndThePreviewUsesTheSamePlan`, `DebtList_IncludesARecordWithoutAPerson` | Liste ucu kişisiz kayıtta 500 veriyordu |
| Kayıt sayfası kredi işaretini korur (`DebtRecordController` kopyası `isCredit`i düşürüyordu) | `debt_book_test.dart` `DebtRecordController` | |
| `Kimden?`: borcu olanlar büyükten küçüğe, aranınca öbür kişiler | `debt_book_test.dart` `Kişi seçici` | Panelde arama yoktu |
| Planlananlar'da kredinin taksidi `Kredi taksidi` (istemci) ve planlanan satırda `isCredit` (sunucu) | `planned_activity_test.dart` `kredinin taksidi Kredi taksidi yazar`; `DebtClosingEndpointTests.Credit_TakesItsOpeningFee_*` | |
| Yedek v17 kredi ve avans işaretini taşır (geri yüklenen hesapta açılış kredi, masrafıyla; ödeme avans) | `DebtClosingEndpointTests.Credit_TakesItsOpeningFee_*` | |
| `AddCreditAndAdvanceMarks`: dört kolon boş olabilir ve varsayılansız, kısıtlar kolonlardan sonra, geri dönüş işaretli kayıtta durur (`THROW 50028`) | `MigrationHistoryTests.AddCreditAndAdvanceMarks_AddsNullableColumnsBeforeConstraints` | Zincir listesi de güncellendi |
| `MarkAsCredit` yalnız alınan nakit borçta; masraf sınırları ve kategorisi | `DebtPaymentTests.MarkAsCredit_AcceptsOnlyBorrowedCash_AndBoundsTheFee` | |
| Kredi masrafı her okumada aynı sayı (rapor, kapsam, bütçe, bakiye) | `MoneyFoundation_*` (iş kredisinde 50 masraf) | SQL |
| Aboneliğin gerçekleşen ödemesi akışta `serviceKey` taşır | `RecurringEndpointTests.RealizedSubscription_CarriesItsServiceKeyInTheFeed` | |
| Banka adı eşleşir, kişi adı (`Deniz`, `Ingrid`) eşleşmez; her bankanın logo dosyası var | `bank_catalog_test.dart` | 30 Kasım 2026 |
| `İşlem ekle → Kart ödemesi`: tek kartta ödeme paneli; birden çok kartta önce kart sorulur, bir kez çalışır (karta dokunmak paneli yeniden açmaz) | `finance_feature_test.dart` `işlem ekleden gelen kart ödemesi …` (2 test) | |
| Formlar F1: satışta soru isteğe bağlı, taksitlide zorunlu ve kaydın adı olur, başlık `Taksitli satış`; taksitli satışta kişi zorunlu; borç verdimde soru ve `Paranın çıktığı hesap` | `debt_book_test.dart` `Kayıt formu (F1, §6.49)` (4 test) | |
| Akış ve hesap sayfasının sorgu sayısı: sayfa + sayaç + satırları zenginleştiren sabit sayıda okuma (kişi, taksit, abonelik, avans); geçmiş büyüdükçe artmaz | `FinancialActivityFeed_MergesAndPagesInsideSqlAsHistoryGrows` (2–8), `FinancePages_UseTheCanonicalSourcesAndKeepEveryTotalExplainable` (1–25) | 28 Kasım'daki zenginleştirme sınırları aşmıştı; Infrastructure testleri o tur koşulmamıştı |
| Kayıt sayfasında ödeme yere göre, iptal sayfayı kapatır | aynı dosya `DebtRecordController` | |
| Emülatör (gerçek API): kayıt sayfası, `Tamamı` ile ödeme (kayıt kapandı) ve geri alma (eski hâline döndü); `+` → `Veresiye sattım` → kişi seçici → 100 TL satış (alacak 6.850 → 6.950) ve kişi sayfasından iptali | Elle, 23 Kasım 2026 | Kullanıcının verisi eski hâline döndü |

## Eski yolların kalkması, istemci (Faz 8) — 23 Kasım 2026

Silinen Flutter testleri ekranlarıyla birlikte gitti: `counterparties_page_test`,
`debts_page_test`, `debt_scope_test`, `obligations_page_test`,
`obligation_form_page_test`, `cari_yukumluluk_screenshot_test`; kare
testlerinden eski yükümlülük formu ve eski kişi listesi kareleri çıktı.
`scope_controller_test`in cari kapısı testleri `hasCounterpartyLedger` ile
birlikte kalktı.

| Kanıt | Test | Not |
|---|---|---|
| Kişinin menüsü: düzenle (etkinlik değişmez, tür boşsa gönderilmez), pasife al (ad ve not korunur), açılış bakiyesi, sil; sunucunun reddi cümlesiyle döner | `debt_book_test.dart` `CounterpartyPageController` "kişinin kendisi…" | |
| `Kapananlar` yalnız seçili tarafı listeler, kayıt sayfasını açar | aynı dosya `DebtClosedPage` | |
| Fiş "henüz ödemedim": eşleşen kişi kişiye, eşleşmeyen ad açıklamaya; belge ve vade günleri ayrı | `invoice_decision_page_test` | K10 |
| Fiş "henüz ödemedim" kaydı kişisiz borç yazar ve soru sayfasını kapatır; form önerisiz de açılır | `bank_document_router_test` | |
| Dekont "borç verdim": ücret taşınır (kapatılabilir), kişi uydurulmaz | `receipt_scan_page_test` "the lending path…" | |
| Planlananlarda kişinin vadesi kişi sayfasına götürür; adresi yoksa bilgi satırı | `planned_activity_test` | |
| Hatırlatmada `ödenecek borç` adı | `reminder_planner_test` | |
| Akıştaki yeni tür adları (`Tahsilat`, `Ödeme`, `Taksit ödemesi`, `Satış / alım`) | `activity_pos_rows_test` | |
| `Diğer` menüsünde `Borç ve alacak` tek giriş, `Cari hesap` ve `Yükümlülükler` yok | `more_page_test` | |
| Aşama 02 kabul testi yeni depoyla (kişi oluştur, satış, tahsilat, iptal; gerçek API) | `integration_test/stage02_counterparty_acceptance_test.dart` | Yalnız gerçek API ile koşar; bu oturumda koşulmadı |

## Eski yolların kalkması, sunucu (Faz 8, S9) — 23 Kasım 2026

`ObligationEndpointTests` uçlarla birlikte silindi. Eski uçları düzenek olarak
kullanan dokuz API test dosyası `SingleDebts` düzeneğine taşındı (tek ödemeli
kaydı `POST /api/v1/debts` ile açar, kalanın tamamını `/payments` ile kapatır,
`DELETE /api/v1/debts/{id}` ile iptal eder); beklenen hata kodları
`obligations.*` yerine `debt.*`.

| Kanıt | Test | Not |
|---|---|---|
| Tek ödemeli kayıtta vade belge gününden önce olamaz; ödenmiş kaydın iptali ödemeyi ve gideri geri alır | `DebtClosingEndpointTests.SingleDebt_RejectsADueBeforeIssue_AndItsCancelUndoesThePayment` | Silinen yükümlülük testlerinin kuralları |
| Birleşme altın testi eski verinin biçimiyle kurulur | `DebtMergeBaselineTests` | Taksit ödemeleri alan modelinin `PayInstallment`ıyla doğrudan yazılır (akış kimlikleri taksitindir); altın dosyadan yalnız kalkan yükümlülük listesi, kişideki iki alan ve profildeki işaret çıktı; v12 yedeği değişmedi |
| Profil yalnız `hasBusiness` döner | `CounterpartyEndpointTests` (cari kapısı testi silindi) | |
| Kişiye bağlı fatura cari bakiyeye girmez, kendi ödemesiyle kapanır | `CounterpartyEndpointTests.InvoiceTiedToAPerson_…` | Açık yükümlülük alanı assert'leri çıktı |
| Kart (POS) yalnız alacağı kapatır | `CardCollectionEndpointTests` | Kod `debt.payment_source_invalid` |

| Kanıt | Test | Not |
|---|---|---|
| Net varlık kişinin hesabını kişi listesiyle aynı sayar: borç para ve vazgeçme dahil | `MoneyFoundation_BalancesDebtsAndTransitAgreeAcrossEveryRead` (tohum genişledi: arkadaşa borç para 400, toptancıya kartla ödeme 30, müşteriden vazgeçme 20) | **Bulunan hata:** net varlık borç parayı ve vazgeçmeyi saymıyordu (`EfFinancialReportRepository`); düzeltildi |
| Kartla ödeme kart borcunda var, giderde yok; vazgeçme giderde bir kez | aynı dosya, üç `MoneyFoundation_*` testi | Banka sayfasının sayıları (`FinancePages_*`) borç parayla güncellendi |
| Akış satırı satışa bağlı peşin tutarı taşır; ödeme satırı taşımaz | `CounterpartyLoanEndpointTests.CancellingTheSale_KeepsTheAdvanceUnlessAskedToCancelItToo` | SQL çevirisini `DebtMergeBaselineTests` akış okumaları sınar |
| İptalde peşin sorusu: `Yalnız satışı` bırakır, `İkisini de iptal et` birlikte iptal eder | `activity_detail_sheet_test` "a sale with an advance…" | |

## Tekrarlayanlar ve abonelik · 24–25 Kasım 2026

| Kanıt | Test | Not |
|---|---|---|
| Abonelik oluşturma, kategori rolüyle bulunur ya da açılır; iptal edilecek deneme tutarsız ve kaynaksız, vade üretmez; ücretliye geçiş; abonelik iptali gelecek vadeleri siler; aylık pay | `SubscriptionUseCaseTests` (8) | Application |
| Geçmişi olan plan yumuşak silinir, bekleyenleri silinir | `RecurringUseCaseTests` (silme testi) | Eski `has_realized_history` reddi kalktı |
| Silinmiş planın ödemesi İşlemler'de kalır, kökeni `manual`, iptal edilebilir | `FinancialActivityEndpointTests.DeletePlan_WithHistory_KeepsItsPaymentAndUnlocksItsCancel` | Gerçek SQL |
| Göç: kolonlar nullable ve backfill'siz, CHECK'ler kolonlardan sonra, geri dönüş veri varken durur; benimseme yalnız rolsüz gider kategorisi | `MigrationHistoryTests.AddSubscriptionsAndPlanRetirement_*`, `AdoptSubscriptionCategories_*` | Zincir testi iki göçle güncellendi |
| Yedek v15 abonelik, deneme ve silinmiş planı taşır; v14'te rolsüz "Abonelikler" role bağlanır | `DataPortabilityTests.BackupV15_*`, `BackupV14_AdoptsTheUnroledSubscriptionsCategory` | |
| Liste, ayrıntı, formlar, vade paneli | `test/features/planning/planning_feature_test.dart` | Flutter |
| Deneme bitişi yalnız istenirse döner, tutarsızdır, hiçbir toplama ve sayaca girmez; `type=recurring` onu kapsar; abonelik iptalinde kalkar | `FinancialActivityEndpointTests.PlannedView_ShowsATrialEndOnlyWhenAsked_AndNeverCountsIt` | Gerçek SQL |
| Deneme hatırlatması bitişten seçilen gün önce, niyete göre metinle; günlük bildirime sayılmaz | `reminder_planner_test` "deneme hatırlatması" | Flutter |
| Planlananlar'da deneme bitişi satırı tutarsız, `Deneme` etiketli, eylemsiz | `planned_activity_test` "deneme bitişi tutarsız satırdır…" | Flutter |
| Devam niyetli denemede ilk ödeme tek satır (`Deneme bitiyor · ilk ödeme`) | `planned_activity_test` "devam edilecek denemede ilk ödeme tek satırdır" | Flutter |
| Raporlar sayfası yalnız raporları gösterir; Tekrarlayanlar testleri `RecurringPlansPage` üzerinden | `planning_feature_test` | Eski sayfanın Yaklaşanlar sekmesine ait üç test silindi (davranış `planned_activity_test`te) |
| Menü: `Raporlar` girişi `/more/reports` | `more_page_test` | |
| Plan formunda vade kutucuktan, bitiş `Belirli bir vadede bitsin` + `3. ödeme` ile; düzenlemede son vade kutucuktan | `planning_feature_test` "plan formu bitiş tarihini ve vadeyi gönderiyor", "planı vadeden itibaren düzenler ve sona erdirir" | Flutter |

## Satır kuralı, kredi ve avans · 28 Kasım 2026

- `test/features/activities/activity_row_rule_test.dart` (10): ödemenin
  başlığı kişi ve açıklaması satırda yok; taksitli satışın başlığı kaydın adı,
  halka; silmenin `Ne oldu?` adı; tek taksidi kapatan ödemenin sırası ve
  halkanın dolu payı; borç paranın ₺ işareti; kapsam simgesi (var / kapsamsız
  ödemede yok); üç bilgili satırda tür ayrı satırda; iki bilgili satır sığınca
  tek satır; dar ekranda bilgi kaybolmaz.
- Güncellenen: `activity_pos_rows_test.dart` (satırda ok yok, tür ve hesap),
  `card_collection_test.dart` (tür • POS), `debt_book_test.dart` (silme adları).
- API: `DebtClosingEndpointTests.Feed_NamesTheOpening_AndCountsTheInstallmentsAPaymentClosed`
  (açılışın adı, kişisi, yönü, taksit sayısı; ödemenin sırası ve kapanan
  taksitleri), `Credit_TakesItsOpeningFee_AndAPaymentCarriesTheAdvanceMark`
  (+ `_OnSqlServer`): masrafın sınırı, hesaba net tutar, gider, akıştaki
  masraf, avans işareti, iptalde para ve giderin geri alınması.
- Referans: `Golden/debt-merge-baseline.json` açılış başlığı ve yönü için
  güncellendi.
- Yedek sürümü beklentileri 16 → 17 (`DataPortabilityTests`,
  `DataPortabilityEndpointTests`).
- Eksik (sıradaki tur): yedek v17'nin kredi/avans gidiş-dönüş testi, migration
  testi, `MoneyFoundation_*`'a kredi masrafı, Domain `MarkAsCredit` red
  durumları, abonelik logosu (`serviceKey`) API testi.
