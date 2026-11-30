# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Oturum başlangıcı

Kod veya dosya değişikliğinden önce **sırasıyla** oku:

1. **`AGENTS.md` — zorunlu, ilk sırada.** Reponun kalıcı çalışma kuralları
   (iletişim, git, mimari, Flutter, güvenlik, belge sorumluluğu, kalite kapıları)
   oradadır. Bu dosyayı okumadan kod veya belge değiştirme.
2. `docs/project-status.md` — gerçekte nerede kalındığı (en güncel gerçek kaynak)
3. `stages/README.md` — aşama zinciri; hangi belgenin **Aktif** olduğu
4. O aktif `stages/<numara>-*.md` belgesi — aşamanın ayrıntılı planı
5. `git status --short --branch` ve `git log -3 --oneline` ile Git gerçeğini doğrula

Ürün kapsamı veya aşama sırası tartışma konusuysa `PRD-BusinessFinance.md`
ve `PROJECT-ROADMAP.md` de okunur. Kullanıcının mevcut değişikliklerini silme,
taşıma veya üzerine yazma.

**Aktif aşama yoksa kod değişmez.** Zincirdeki bütün belgeler yazılı; belgenin
var olması onu başlatma izni değildir.

Çelişen bilgi görülürse `AGENTS.md` içindeki **"Çelişen bilgi: iki ayrı eksen"**
bölümü uygulanır. Kısaca: "kod ne durumda?" sorusunda Git gerçeği en üsttedir
ve hiçbir belge onu ezemez; "ne yapılmalı?" sorusunda PRD ve ADR'ler en
üsttedir. İkisi tek listede sıralanmaz.

Bu dosya `AGENTS.md` kurallarının bir **özetini** taşır, çünkü her oturumda
yüklenir; ayrıntı ve gerekçe `AGENTS.md` içindedir ve ikisi çeliştiğinde
`AGENTS.md` geçerlidir.

**Görseller proje içinde durur** (10 Kasım 2026): ekran kareleri ve panolar
`tasarim-onizleme/<konu>-<YYYY-AA-GG>/` altına kaydedilir ve kullanıcıya bu
yol verilir; geçici klasördeki (scratchpad, `Temp`) bir yol kullanıcıya
bakması için gösterilmez.

**Dış göz raporları:** yalnız kullanıcı açıkça dış göz değerlendirmesi istediğinde
hazırlanır ve `research/DIS-GOZ-YYYY-MM-DD-<konu>.md` olarak kaydedilir.
Olağan tasarım görüşmesi için yeni dış göz raporu açılmaz; aynı konunun kararları
mevcut ortak çalışma belgesinde güncellenir. Kullanıcının açık devir notu isteği
ayrıdır; ayrıntı `AGENTS.md` içindeki iletişim kurallarındadır (27 Ekim düzeltmesi).

**Codex yalnız `design/` altında çalışır** (28 Ekim 2026). Kod ve `design/`
dışındaki belgeler bu oturumlarda değişir; Codex'in tasarım kararları buraya
işlenirken kaynak `design/borc-ve-alacaklar/README.md` gibi çalışma belgeleridir.

## Proje modeli

**13 Ekim 2026, kategori/hesap teslimi:** kategori rolü (dört rol, açık
kapsam, kullanıcı/rol tekliği), masraflı transfer ve önizlemesi, SQL'de
sayfalı kategori ve hesap okumaları `FinancePages` altında. İki kanonik liste
`RecognizedItems` / `AccountMovements` genişledi; hesapta yatış net ve transfer
çıkışı masraf dahil tek harekettir. Yedek v18 yazar (1 Aralık 2026, kasa işareti ve POS'un bankasıyla), v11–v17 de okur; sürümün
tek kaynağı `documentation/restore-runbook.md`. Sözleşme
`documentation/category-account-pages-api-contract.md`; yol günlüğü/teslim
`research/TESLIM-2026-10-13-kategori-hesap-sayfalari.md`. Flutter tarafında kategori özeti/kategori/hesap/Yolda,
Hesaplar ve ayrı transfer sayfası bağlandı; ortak satır/ay seçici/ayrıntı
kullanılır. Geliştirme veritabanının bekleyen migration'ı uygulanıp 5284'teki
sunucu hatası giderildi. Son kontroller ve cihazda denenmeyenler teslim
raporundadır. Cihaz kabulü 17 Ekim 2026'da yapıldı (kullanıcı, emülatör; sorun
görülmedi). Kategori özetinin yeni tek sayfalık tasarımı ADR 0021 dalga 2'nin
Flutter adımıyla birlikte uygulanır.

**15 Kasım 2026:** Aşama 06.4 (giriş ve kimlik; 7 Kasım'da açılmıştı) kapandı,
belgesi `docs/archive/stages/06.4-giris-ve-kimlik.md`. **Aşama 06.3 yeniden
Aktif**; sıradaki iş cari, borç ve alacak. Güncel durum için her zaman
`stages/README.md` tablosu geçerlidir.

**16 Kasım 2026:** cari, borç ve alacak yeniden tasarlandı; **ADR 0022** kabul
edildi (kişiyle olan her şey kişinin hesabında, kaydın nereye yazılacağını
uygulama bilir; cari = `İşletme` kişilerinin hesabı). Bu konuda oturum
`stages/06.3-borc-alacak/README.md`den başlar (durum, günlük, sıradaki görev).
Aşağıdaki cari ve yükümlülük kuralları **bugünkü kodu** anlatır.
**30 Kasım 2026:** borç-alacak işi (Faz 0–9) kapandı; kabul senaryoları gerçek
API'de geçti, kullanıcı ekranları emülatörde onayladı. Açık kalanlar
`stages/06.3-borc-alacak/README.md` `Sonra` listesinde; Aşama 06.3'te sıradaki
iş Kasa (`stages/06.3-kasa/`).

Flutter istemcisi ve ASP.NET Core backend'iyle çalışan, çok kullanıcılı bir
işletme finansı uygulaması. Hedef kitle şahıs şirketleri ve esnaf: şirketin
kasası ile sahibinin cebi hukuken ayrılmadığı için gündelik gider takibi ile
işletme takibi aynı üründe yaşar. Backend ve Flutter tarafı aynı şekilde
geliştirilir; katmanlar arasında farklı bir çalışma biçimi yoktur.

Kurucu karar: **işletme ve şahsi para tek havuzda yaşar**, ayrım bir raporlama
boyutudur (ADR 0013). Ürün bir **işletme bütçe uygulamasıdır, ön muhasebe
değildir**: muhasebeciye veri paketi, KDV takibi veya fatura kesme eklenmez.
Geliştirme zincirinin sırası ve gerekçesi `PROJECT-ROADMAP.md` içinde.

## Build, test ve çalıştırma komutları

### Backend (.NET, kök dizinden)

```bash
dotnet build BusinessFinance.slnx --configuration Release --no-restore
dotnet format BusinessFinance.slnx --verify-no-changes --no-restore
dotnet test BusinessFinance.slnx --configuration Release --no-restore
# Tek katman testi:
dotnet test src/BusinessFinance.Domain.Tests --configuration Release
# Tek test:
dotnet test src/BusinessFinance.Domain.Tests --filter "FullyQualifiedName~Money"
```

Gerçek SQL bağımlı testler `[SqlServerFact]` ile işaretlidir ve
`BUSINESS_FINANCE_SQL_TEST_CONNECTION` ortam değişkeni yoksa otomatik skip
olur (sessizce başarısız değil — skip). Yerel SQL Server çalışıyorsa:

```bash
docker compose up -d          # sqlserver container'ını başlatır (127.0.0.1:14334)
docker compose ps             # healthy durumunu kontrol et
```

EF Core migration (design-time context, `ConnectionStrings__BusinessFinance`
environment değişkeninden bağlanır — secret kaynak kodda tutulmaz):

```bash
dotnet ef migrations add <Name> --project src/BusinessFinance.Infrastructure --startup-project src/BusinessFinance.Api
dotnet ef database update --project src/BusinessFinance.Infrastructure --startup-project src/BusinessFinance.Api
```

Şema `InitialCreate` ile kuruldu; devralınan yükseltme zinciri taşınmadı
(ADR 0012). **Zincirin güncel hâli migration klasörüdür**, bu dosya sayı tutmaz.
Bundan sonra eklenen her migration gerçek bir yükseltme yoludur ve `AGENTS.md`
içindeki migration kurallarına uyar (backfill CHECK'ten önce, kolonlar kısıttan
önce, geçmişi bilinmeyen bilgi nullable; tek istisna gerçekten boş tablodur).

### Flutter (`mobile/business_finance_mobile/` içinden)

```bash
flutter analyze
flutter test
flutter test test/features/accounts/account_controller_test.dart   # tek dosya
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5284
dart format --set-exit-if-changed lib test
```

`dart format .` kullanılmaz: `build/` altındaki APK artefaktlarını da tarar,
uzun Gradle yollarında `PathNotFoundException` ile yarıda kalır ve yine de
exit 0 döner. Kaynak dizinleri açıkça verilir.

`API_BASE_URL` build-time `--dart-define`'dır, secret değildir. Android
emulator'den Windows host API'sine ulaşmak için `10.0.2.2` kullanılır (Pixel 8
AVD ana geliştirme/kabul cihazıdır).

### Yerel ortam ilkeleri

- **Uygulamanın henüz gerçek kullanıcısı ve gerçek verisi yok**; yerel
  veritabanındaki her kayıt sentetiktir ve gerektiğinde sıfırlanabilir. Ancak
  ürün ticari olarak sunulabilir: veri kaybettiren veya geri döndürülemeyen bir
  şema kararı artık varsayılan olarak kabul edilmez, gerekçesiyle kullanıcıya
  sorulur ve `docs/project-status.md` içine yazılır. Ayrıntı ve migration
  yükseltme kuralları `AGENTS.md` içindedir. Davranış kurallarını hiç
  gevşetmez — silme yerine iptal, çifte sayım yasağı ve sahiplik izolasyonu
  ürün kurallarıdır.
- Gerçek SA parolası ve connection string **yalnız** Git dışı `.env` /
  local user-secrets'ta tutulur; terminale veya belgeye asla yazılmaz.
  `scripts/New-LocalSqlEnvironment.ps1` değeri ekrana basmadan üretir.
- Geliştirme/test verisi daima sentetik veridir; gerçek finansal veri
  güvenlik ve geri yükleme kapısı tamamlanmadan kullanılmaz.
- Ürün Aşama 07 tamamlanmadan internete açılmaz; API ve SQL yalnız
  loopback'e bind'lıdır. Tek istisna iPhone cihaz testi için ev ağıdır (API
  `lan` profili + `scripts/Set-LanApiFirewall.ps1`; 6 Kasım 2026); tünel ve
  port yönlendirme yoktur. Kurulum `documentation/local-setup-and-acceptance.md`
  §4.2.

## Mimari — katmanlı monolit (mikroservis yok)

```
Flutter uygulaması
      │
      ▼
ASP.NET Core API (composition root, ProblemDetails, JWT bearer, rate limit)
      │
      ├── Application  (use case'ler, port'lar: I*Repository, ICurrentUser,
      │                 IIdentityAccountService, ISecurityTokenService)
      ├── Domain        (framework bağımsız: Money, Account, Category,
      │                 BudgetTransaction, MonthlyBudget, Transfer,
      │                 CreditCard/Charge/Payment, InstallmentPlan,
      │                 RecurringTransaction/Occurrence (+RecurringSourceType),
      │                 Debt + DebtScheduleItem/DebtPayment (tek borç:
      │                 yükümlülük ve borç planı), Counterparty +
      │                 CounterpartyCharge/Payment, CashCount,
      │                 PosSettlement, PosDefinition, PosDeposit,
      │                 RefreshSession)
      └── Infrastructure (EF Core SQL Server, ASP.NET Core Identity,
                          `BusinessFinanceDbContext`, Ef*Repository adapter'ları)
              │
              ▼
          SQL Server (Docker named volume, 127.0.0.1:14334)
```

**Bağımlılık yönü katıdır:** Domain hiçbir framework/EF Core/HTTP/Flutter
bağımlılığı taşımaz (mimari testle korunur). Application yalnız Domain'e
referans verir ve DI framework'ü içermez. Infrastructure Application'a
bağımlıdır; port implementasyonları (Ef*Repository, Identity adapter, JWT
servisleri) burada yaşar. API, Application + Infrastructure'ı composition
root'ta birleştirir.

Genel repository, MediatR/CQRS gibi soyutlamalar somut ihtiyaç olmadan
eklenmez — bu proje kuralı `AGENTS.md`'de sabittir, "gelecekte lazım olur"
gerekçesiyle bozulmaz.

### Kullanıcı izolasyonu / yetkilendirme deseni

- Kullanıcı kimliği **asla** request body/query string'den alınmaz; her
  use case `ICurrentUser` (JWT `sub` claim'inden türetilir) üzerinden alır.
- Tek kayıt okuma/güncelleme repository çağrıları `(UserId, kayıt ID)`
  composite anahtar/foreign key ile sahiplik kapsamı taşır. Başka kullanıcıya
  ait veya var olmayan kayıt aynı `NotFound` sonucuna gider — admin/rol bypass
  yolu yoktur.
- Bu izolasyon hem Application seviyesinde (owner predicate) hem SQL
  seviyesinde (composite FK, unique index) iki bağımsız kapıyla doğrulanır.

### Finansal domain kuralları (sık karışan noktalar)

- **Bakiye kalıcı kolon değildir.** `Account.OpeningBalance` + owner-scoped
  iptal edilmemiş hareketlerden her sorguda hesaplanır. Bunu ikinci bir
  "current balance" alanı olarak eklemeyin.
- **Transfer, kredi kartı ödemesi ve taksit gerçekleşmesi normal
  gelir/gider değildir** — raporları bozmadan ayrı modellenir:
  - `Transfer`: kaynak −tutar, hedef +tutar, gelir/gider raporuna 0 etki.
  - `CreditCardCharge`: kart borcu +tutar VE aylık gider +tutar (gider budur).
  - `CreditCardPayment`: hesap bakiyesi −tutar, kart borcu −tutar, gider 0
    (aynı harcamanın iki kez sayılmasını önler).
  - `InstallmentPlan`: yalnız niyettir; yalnız `realize()` edilen item gerçek
    `CreditCardCharge` ve gider üretir.
- **Silme yerine pasifleştirme/iptal.** Account/Category/BudgetTransaction
  fiziksel silinmez (finansal geçmişi bozar); pasifleştirilir veya UTC
  zaman damgalı idempotent iptal edilir. Düzeltme = eski hareketi iptal et +
  yeni doğru hareket oluştur. İstisna: hiçbir finansal kayıt tarafından
  referans edilmeyen boş hesap `DELETE` edilebilir (409 conflict + pasife
  alma yönlendirmesi diğer durumda).
- **Para her yerde `decimal(19,4)`** (backend) / dört ondalıklı **string**
  (API sözleşmesi, JSON number değil — hassasiyet kaybını önler). Flutter
  tarafı finansal toplamı ikinci kez hesaplamaz; backend cevabını gösterir.
  **Ekranda iki basamak gösterilir** (`MoneyText`); yuvarlama yalnız
  gösterimdedir, saklanan ve gönderilen değer hep dört basamaktır.
- **Recurring/planning**: tanım (`RecurringTransaction`) bakiye/rapor etkisi
  üretmez; `generate(throughDate)` owner+dönem anahtarıyla idempotenttir
  (retry ikinci kayıt oluşturmaz); yalnız açık onayla `BudgetTransaction`
  olur (`RecurringTransactionOccurrence` → realize).
- Ekstre (statement) kalıcı tablo değildir — kesim/ödeme tarihlerinden asOf
  anında hesaplanan projection'dır.
- **Kart limitini karta yansımamış taksitler de tutar** (kullanıcı kararı,
  15 Kasım 2026). Kullanılabilir limit `limit − güncel borç − bekleyen
  taksitler`dir (`CreditCard.CalculateAvailableLimit`,
  `CardDebt.PendingInstallmentsAsync`); yeni harcama ve yeni taksit planı ona
  göre denetlenir. Bekleyen taksit **borç değildir**: borca, gidere ve net
  varlığa karta yansıdığı gün girer. Kart ödemesi borcu aşabilir, `borç +
  bekleyen taksitler`i aşamaz; fazlası kartta alacak olarak kalır
  (`Karttaki fazla ödeme`) ve taksitler yansıdıkça erir.
- **Ekstre kesim gününün sonunda kesilir**: kesim günü hâlâ açık dönemdir,
  o günün ekstresi ertesi gün çıkar (`CreditCardStatement.Create`, güncel
  ekstre, kart sayfası ve planlanan görünüm aynı sınırı kullanır). Kesim günü
  kesilmiş sayılsaydı aynı gün yapılan ödeme ekstre borcunu baştan düşürür ve
  ödenen ekstre "borç oluşmadı" görünürdü.
- **Tutar alanı yazarken binlik ayırır ve tek yerden okunur**
  (`TurkishAmountInputFormatter`, `MoneyText.normalizeInput`,
  `MoneyText.field`). Yeni bir tutar alanı metni elle çevirmez.
- **Tekrarlayan planın kaynağı hesap veya kredi karttır** (`RecurringSourceType`,
  tam olarak biri dolu; hem Domain invariant'ı hem SQL check constraint'i).
  Gelir yalnız hesaba bağlanır. Gerçekleşme kaynağa göre dallanır: hesap →
  `BudgetTransaction`, kart → `CreditCardCharge`; occurrence tam olarak tek
  sonuç kimliği taşır ve tek `SaveChanges` sınırında yazılır.
- **Pasif plan para üretmez.** Bekleyen (gerçekleşmemiş) occurrence, planı
  pasifse listelerden ve planlanan görünümden düşer; gerçekleştirme
  `409 recurring.schedule_inactive` ile reddedilir. Gerçekleşmiş occurrence
  geçmiştir, kalır. **Biten plan pasif plan değildir**: sınırına ya da bitiş
  tarihine ulaşan plan da `IsActive` değerini kaybeder ama sıradaki günü
  yoktur; son kalemi listelerde kalır ve gerçekleşir. Kural yalnız kullanıcının
  duraklattığı plana uygulanır (`RecurringTransaction.IsPaused`); bekleyen
  kalemi plana göre süzen yeni bir okuma `IsActive`'e değil buna bakar.
- **Plan silme** (kullanıcı kararı, 24 Kasım 2026): hiç gerçekleşmiş
  occurrence yoksa plan ve bekleyenleri fiziksel silinir; varsa plan **yumuşak
  silinir** (`DeletedAtUtc`, EF sorgu süzgeci), bekleyenleri silinir, ödenmiş
  kayıtları İşlemler'de kalır ve kökeni `recurring` olmadığı için sıradan kayıt
  gibi iptal edilir. Yedek ve hesap/kullanıcı silme süzgeci açıkça kaldırır.
- **Abonelik planın alanıdır** (24 Kasım 2026): `ServiceKey`, deneme bitişi,
  niyet ve hatırlatma; ayrı kayıt yoktur. Kategori rolle bulunur
  (`CategoryRole.Subscriptions`, iki kapsama açık). İptal edilecek deneme
  tutarsız ve kaynaksızdır, vade üretmez. Aylık abonelik payı sunucudadır.
- **Kayıt adı kategoriden değil kullanıcının yazdığından gelir**: `title =
  açıklama ?? kategori adı`. Kategori paylaşılan bir raporlama kovasıdır;
  kimlik taşımaz (aynı kategorideki üç abonelik aksi halde ayırt edilemez).
- **Kapsam (`TransactionScope`) ayrı bir boyuttur**, kategoriyle temsil
  edilmez. `Business = 1`, `Personal = 2`; üçüncü bir "bilinmiyor" değeri
  yoktur. Gelir/gider raporunu etkileyen kayıt kapsamı **zorunlu** taşır
  (`BudgetTransaction`, `CreditCardCharge`, `MonthlyBudget`, `InstallmentPlan`,
  `RecurringTransaction` + occurrence'ı, `DebtAgreement`). `Transfer` ve
  `CreditCardPayment` **taşımaz** — gelir/gider raporuna sıfır etki ederler,
  kapsam sormak cevabı hiçbir yerde kullanılmayan bir soru olurdu.
  `Account`, `Category` ve `CreditCard` **nullable** bir varsayılan kapsam
  (`DefaultScope`) taşır; boş olması meşrudur, eksik veri değildir.
- **Kapsam raporu böler, parayı bölmez** (ADR 0013): bakiye, kart borcu ve net
  varlık kapsam filtresinden etkilenmez. Bölünen tek şey gelir/gider
  toplamlarıdır. Bütçe ilerlemesi kapsama duyarlıdır: harcama kategoriyle
  değil, **kategori + kapsam çiftiyle** toplanır.
- **Bütçenin harcaması, raporda o kategorinin o kapsamdaki gideridir**
  (kullanıcı kararı, 6 Ekim 2026): tek seferlik borç, POS komisyonu ve ödenen
  borç faizi dahil. Bütçeler listesi, bütçe sapması ve kategori dağılımı aynı
  kategoriye aynı sayıyı verir; `MoneyFoundation_*` testleri para tarafında
  aynı sayıyı hesaplayan yolların birbirini tuttuğunu korur.
- **Gelir/gider yazan kayıtların listesi tek yerdedir** (`RecognizedItems`):
  sekiz tanıma kaynağı `UNION ALL` ile bir kez tanımlıdır; rapor toplamı,
  kapsam kırılımı, kategori dağılımı, dönem karşılaştırması, eğilim ve iki
  bütçe okuması onu okur. Yeni bir tanıma yolu **oraya** eklenir; bir okumaya
  kendi kaynak listesini yazmayın — bütçe ve eğilim tam böyle ayrışmıştı.
- **Plan kapsamı gerçekleşmede yeniden türetilmez.** Tekrarlayan plan ve taksit
  planının ürettiği kayıt kapsamı plandan alır; aksi hâlde aynı plan farklı
  aylarda farklı kapsam üretebilirdi.
- **Cari hesap ADR 0014'ü uygular.** `CounterpartyCharge` **tanır**: veresiye
  satış geliri, vadeli alım gideri o gün yazılır, hesap bakiyesi kıpırdamaz.
  `CounterpartyPayment` **taşır**: hesap bakiyesini değiştirir, gelir/gider
  üretmez ve bu yüzden **ne kategori ne kapsam** alanı taşır. Yön
  (`DebtDirection`) borçlandırmada kategorinin türünü belirler: alacak → gelir,
  borç → gider. Cari bakiye kalıcı kolon değil, `CounterpartyBalance` ile
  hareketlerden hesaplanan projection'dır; fazla tahsilat **kırpılmaz**.
  Pasif karşı tarafa yeni borçlandırma yazılamaz, tahsilat yazılabilir — aksi
  hâlde açık bakiye kapatılamazdı.
- **Kişinin hesabı borç parayı da tutar** (ADR 0022 İ3; 17 Kasım 2026).
  `CounterpartyLoan` **taşır**: hesap bakiyesini değiştirir, kişinin bakiyesini
  artırır, gelir/gider yazmaz, kategori ve kapsam taşımaz; borçlandırma
  tablosunda durmaz (onu okuyan her yol gelir/gider sayar). Bakiye, gecikme,
  `CounterpartyNet`, `AccountMovements`, net varlık, akış (`counterparty-loan`)
  ve yedek onu okur; `RecognizedItems` okumaz. **Avans ayrı kayıt değildir**: tahsilat
  ya da ödemedir ve sonraki satıştan düşer (`02-TASARIM.md` §7a). Kişinin bir
  türü vardır (`Counterparty.Scope`, nullable, eski kişide uydurulmaz); listeyi
  böler, kaydın kapsamı değildir. Borçlandırmanın kapsamı kategoriden, iki
  kapsama açıkta seçimden, o da yoksa kişinin türünden gelir; gün sonu yalnız
  `İşletme` kapsamlı veresiye satışı sayar. Satışla birlikte peşin/avans
  tutarı (`paidNow`) tek yazmada tahsilat olarak yazılır ve satışa bağlanır;
  satış iptali onu varsayılan olarak bırakır. Akışta türü `Tahsilat` /
  `Ödeme` kalır; bağlı satış ayrıntıda yazar (`paidWithTitle`), satış iptal
  edildiyse yazmaz (kullanıcı kararı, 30 Kasım 2026). Kişiye kredi kartıyla ödeme
  (`CounterpartyPayment.CreditCardId`) kart borcudur, gider değildir; `CardDebt`
  okur. **Vazgeçme** (`CounterpartyWriteOff`) tanır — alacaktan vazgeçmek
  gider, bağışlanan borç gelir — ve `RecognizedItems`e girer; bakiyeyi ödeme
  gibi düşer. `Kalanı indirim say` var olan alım indirimidir, ödemeye bağlıdır
  ve onunla birlikte geri alınır.
- **Cari bakiye yalnız cari hareketlerden oluşur; bir borç tek yoldan kapanır**
  (ADR 0020, Aşama 06.3 C3–C6). Kişiye bağlı yükümlülük (ödenmemiş fatura, tek
  seferlik alacak) o kişinin **bilgisidir**: cari bakiyeye, gecikmiş tutara,
  işlem sonrası açık bakiyeye (`CounterpartyNet`) ve `Açık hesap` süzgecine
  girmez, yalnız kendi kapanışıyla kapanır. Bakiyeye girseydi aynı borç hem
  cari `Ödeme` ile hem kapanışla iki kez ödenebilirdi. Bu bir **okuma
  kuralıdır**; yazılmış kayıt ve yedek değişmez. Kişi sayfası bu kayıtları
  kendi satırlarında gösterir. Net varlık ve planlanan görünüm yükümlülüğü
  kendi tablosundan okur. **`Cari hesap` menüsü yoktur** (ADR 0022 K5; 23
  Kasım 2026): cari, `Borç ve alacak`ın `İşletme` görünümüdür;
  `hasCounterpartyLedger` ve kişideki açık yükümlülük alanları kalktı.
- **Yükümlülük (tek ödemeli borç) bir bütün olarak iptal edilir** (`DELETE
  /api/v1/debts/{id}`; `/api/v1/obligations` uçları 23 Kasım 2026'da kalktı).
  Kapanmışsa kapanışı da, kartla tahsil edildiyse yoldaki POS kaydı da aynı
  yazmada iptal olur; **kapanışın tek başına geri alınması yoktur** (düzeltme
  = iptal + doğrusunu yeniden yaz). Kart parası yatışla hesaba geçtiyse
  `debt.deposit_locked`, kapanış gün sonunda sayıldıysa
  `debt.day_close_counted` ile reddedilir. Akışta yükümlülük
  satırı `canCancel` taşır, kapanış satırı taşımaz.
- **Fatura tekrar uyarısı yükümlülükleri ve cari borçlandırmaları da arar**
  (`EfReceiptDuplicateLookup`): "henüz ödemedim" yolu yükümlülük yazar; cariye
  yazılmış alımın faturası sonradan gelebilir (14 Ekim 2026, dış göz B1). Cari
  rafında gün ve tutar birebir, ad `CounterpartyNameMatcher` ile hoşgörülü
  okunur. Uyarı engel değildir. Belge yazan yeni bir kayıt türü eklenirse
  **oraya** da eklenir.
- **Kişinin kartında hiçbir tutar eksi işaretle yazılmaz.** Sunucu fazla
  tahsilatı kırpmaz (`receivable` eksiye düşer) ama ekran için iki tutar daha
  gönderir: `owedToYou` ve `owedByYou` sıfır ya da artıdır, farkları `net`tir;
  fazla alınan para bizim borcumuza eklenmiş gelir. Kart `Size borcu` ve
  `Sizin borcunuz` satırlarını bunlarla, `Net - Borcunuz` / `Net - Alacağınız`
  satırını işaretsiz `net` ile çizer. Etiketler kısa kalır (kullanıcı kararı,
  9 Ekim 2026); istemci toplama yapmaz.
- **Sunucunun günü Türkiye günüdür** (`LocalDay.Today`, sabit UTC+3; kullanıcı
  kararı, 12 Ekim 2026). Gece yarısından 03:00'e kadar Türkiye'de "bugün" UTC
  gününün bir ilerisidir; gün UTC'den okunursa o saatlerde bugünün kaydı
  reddedilir. 9 Ekim'deki "UTC gününe bir gün pay" çözümü kalktı: günün her
  saatinde yarını da kabul ediyordu. Sunucuda "bugün" **yalnız `LocalDay` ile**
  okunur, `DateOnly.FromDateTime(utcNow)` ile değil; kayıt anları, oturum
  süreleri ve giriş sırası UTC kalır. Kasa kartı cihazın gününü yalnız
  sunucunun gününden gerideyse kabul eder
  (`GET /api/v1/cash-counts/today?date=`).
- **Kayıt ileri güne yazılmaz** (kullanıcı kararı, 12 Ekim 2026): olmuş olan
  kayıt, olacak olan plandır. Kayıt üreten her yol günü bugünden ileri olan
  isteği reddeder (`*.date_in_future`): gelir/gider, kart harcaması ve
  ödemesi, transfer, cari borçlandırma ve tahsilat/ödeme, borç başlangıcı ve
  taksit ödemesi, banka ekstresi. Denetim **kullanım durumundadır, aggregate'te
  değil**: eski yedekteki ileri tarihli kayıt geri yüklenebilmelidir. Yeni bir
  kayıt yolu eklenirse aynı denetimi alır. Vade, plan başlangıcı, ilk taksit
  tarihi ve hedef tarihi ileride olabilir. Eski ileri tarihli kayıtlar değişmez
  ve günü gelene kadar bakiyeye girer; bu yüzden kaydı olan ileri ay
  seçilebilir kalır. İleri tarihli transferin yerine plan yolu yoktur (bilerek
  kabul edilen sınır).
- **Vade ile ödeme günü ayrı şeylerdir.** Tekrarlayan kalem (`Gerçekleştir`),
  vergi (`Ödedim`) ve borç taksidi vadesinden önce ödenebilir; kayıt **ödeme
  gününe** yazılır ve o gün ileride olamaz. `Gerçekleştir` günü sorar, ön değer
  bugündür. Gün verilmeyen çağrıda vadesi gelmemiş kalem iki uçta da
  `recurring.not_due_yet` ile reddedilir. **Sıra atlama yasak değil, onaydır**:
  vadesi gelmemiş kalem, planın daha önceki bir kalemi beklerken yazılırsa
  sunucu `409 recurring.earlier_item_pending` döner; ekran sorar ve
  `allowEarlierPending` ile yineler. Bekleyeni sunucu bilir, ekrandaki liste
  değil; vadesi gelmiş kalemde ve vergide sorulmaz. **Kart taksidi istisnadır**: kendi
  gününe yazılır, günü gelmeden gerçekleşmez (`installments.not_due_yet`) ve
  bugüne taşınmaz; kart borcunu erken ödemek ayrı bir kayıttır.
- **Kasada her kayıt sayımı eskitir, günü ne olursa olsun** (kullanıcı kararı,
  9 Ekim 2026): "günü sayımdan önce olan kayıt sayımı eskitmez" önerisi
  reddedildi; kural kaydın gününe bağlanmaz.

- **Vergi bir nakit planıdır** (ADR 0018, kabul edildi; Aşama 06.3 Grup 2–3,
  ikisi de uygulandı). **KDV alanları, indirilebilirlik ve muhasebeci paketi
  kalktı** (`VatDetails`, `TaxDeductibility`, `/api/v1/accountant-package`
  kodda yok); geri eklenmez. Uygulama hiçbir vergi tutarını türetmez (ADR 0016
  §1 ve bu ilke yürürlükte).

- **Vergi ilkeleri** (ADR 0018 "İlkeler", bağlayıcı): vergi bir nakit
  çıkışıdır, ödendiği gün etkiler; ödenmemiş vergi hiçbir toplamı etkilemez;
  kullanıcı vergiyi **tanımlamadan da** tek tutarla toplu ödeme yazabilir;
  tutarı bilinmeyen vergi meşrudur ve tahminle toplama katılmaz; vergi ayrı bir
  kayıt türü değildir (tanımlı vergi bir tekrarlayan plandır, ödenen vergi bir
  giderdir); ödeme silme yerine iptalle düzeltilir; bir kalem tam olarak tek
  sonuç taşır; kimlik bir ada bağlanmaz. **Başlangıç tasarımı** (ADR 0018
  §T1–T7, değişebilir): planda vergi türü alanı, nullable tutar, "Ödedim"de
  tutar + gün + hesap/kart, toplu ödemenin bekleyenleri "kapatıldı" yapması,
  kategoride "vergi" işareti. **Uygulandı (Aşama 06.3 Grup 3):** tekrarlayan
  plan `TaxKind`, ayın günü ve "seçilen aylarda" ritmi taşır; vergi planında
  tutar ve kaynak boş olabilir; kalem `Closed` durumunu ve kapatan ödemeyi
  taşır; "Ödedim" kaydı **ödeme gününe** yazar. Ekranı `Vergi takibi`
  (`lib/features/taxes/`); vergi planı Tekrarlayanlar'da görünmez.

- **Gün sonu ilkeleri** (ADR 0019 "İlkeler", bağlayıcı; Aşama 06.3 Grup 4–7):
  gün sonu yeni bir kayıt türü değildir, var olan kayıtları (gelir, POS
  tahsilatı) üretir; aynı satış iki kez gelir sayılmaz — gün sonu o gün zaten
  girilmiş kayıtları hesaba katar; POS yatışı ve kartla tahsil **taşır**, gelir
  yazmaz; **yoldaki para bir projection'dır ve iki kaynaklıdır** (POS satışı +
  kartla tahsil), kullanılabilir bakiye ile net varlığın farkı tam olarak
  yoldaki tutardır; kasada tek gerçek hesap bakiyesidir; belge okuma bir
  öneridir. **Başlangıç tasarımı** (ADR 0019 §T1–T7, değişebilir): Z'den
  okunacak alanlar, "zaten girilmiş" varsayılanları, POS tanımı alanları, yatış
  ve kesinti biçimi.

- **POS bir kez eklenir, tahsilat ondan dolar** (ADR 0019 T4; Aşama 06.3
  Grup 4, uygulandı). `PosDefinition` ad, banka hesabı, satış kategorisi,
  varsayılan komisyon oranı, komisyon kategorisi (oran varsa zorunlu), geçiş
  günü ve iş günü seçeneği taşır; **para hareketi üretmez**. Tahsilat isteği
  `posDefinitionId` taşırsa boş alanlar ondan dolar, açıkça gönderilen alan
  onu ezer. **Oran POS'ta saklanır, tahsilatta saklanmaz** (tahsilat tutarı
  taşır, ADR 0009); POS'u düzenlemek yazılmış tahsilatı değiştirmez. İş günü
  seçeneğiyle beklenen gün hafta sonuna düşmez. Komisyon, net ve beklenen gün
  önizlemesi sunucudandır (`GET /api/v1/pos-definitions/{id}/preview`);
  istemci hesaplamaz. Kullanıcı başına en çok bir **ana POS** (`IsDefault`)
  vardır ve formda seçili gelir. Tahsilatı olan POS silinemez, pasife alınır.
  **Arayüzde "tanım" kelimesi geçmez; "POS" denir** (kullanıcı kararı); kod
  ve belgelerde `PosDefinition` adı kalır.

- **Para hesaba yalnız bir yatışla geçer** (ADR 0019 T5; Aşama 06.3 Grup 5,
  ilk teslim). `PosDeposit` aynı hesaba geçen bir ya da birkaç yoldaki
  tahsilatı **bankanın gerçekten yatırdığı tutarla** kapatır; yatış **taşır**,
  gelir yazmaz. Eksik yatan kısım **kesintidir** ve sıradan bir giderdir
  (`BudgetTransaction`, POS'un komisyon kategorisi, kökeni `pos-deposit`);
  fazla yatan tutar reddedilir. Beklenen tutar kolon değildir (yatan +
  kesinti). `PosSettlement.TransferredOn` yatışın gününün **kopyasıdır**
  (üçlü foreign key ayrışmasına izin vermez); bakiye ve rapor sorguları onu
  okur. Yatış geri alınır (tahsilatlar yola döner, kesinti iptal olur, kayıt
  kalır); yatışa bağlı tahsilat ve kesinti gideri tek başına iptal edilemez
  (`pos_settlements.deposit_locked`, `transactions.cancel_origin_locked`).
  Tahsilatı yatışsız "hesaba geçti" yapan bir yol **yoktur**; `/transfer`
  uçları ve `pos-transfer` akış türü kalktı. Önizleme (beklenen, kesinti,
  dolu gelecek kategori) sunucudandır: `GET /api/v1/pos-deposits/preview`.

- **Gün sonu var olan kayıtları üretir; kimliği tutar taşımaz** (ADR 0019 T1–T2;
  Aşama 06.3 Grup 5, ikinci teslim). Nakit satış kasaya bir `BudgetTransaction`,
  her POS'un kartlı satışı bir `PosSettlement` olur; ikisi `DayClose`'a nullable
  `DayCloseId` ile bağlanır. `DayClose` **tutar, not ve durum taşımaz** (gün,
  isteğe bağlı aralık ve Z no, "ek" işareti, geri alma damgası); rapor, net,
  bütçe, bakiye ve akış onu okumaz — ADR 0019'un reddettiği `DailyClose` bir
  ikinci kaynaktı, bu değil (kullanıcı kararı, 4 Ekim 2026). Hesap tek yerdedir
  (`DayClosePlan`): önizleme (`POST /api/v1/day-closes/preview`) ve kayıt aynı
  planı kurar; istemci hiçbir tutarı hesaplamaz. Yazılan = girilen − işaretli
  "zaten girilmiş" kayıtlar; istek **değişen** işaretleri ve cevap isteyen her
  kaydın cevabını taşır. Nakit tarafına nakit hesaba yazılmış **İşletme**
  gelirleri, nakit tahsilatlar ve o günün vadeli satışları (veresiye satış,
  alacak faturası) girer. **Bir taraf yalnız kendi tutarı yazıldıysa kayıt
  üretir; toplamdan eksik taraf hesaplanmaz** (kullanıcı kararı, 10 Ekim 2026:
  raporun toplamı kredili satış ya da yemek kartı içerebilir). Toplam yalnız
  farkı gösterir. **Vadeli satış ve nakit tahsilat hazır cevapla gelmez**
  (`requiresAnswer`): yazılan nakdin içinde olup olmadıklarını uygulama
  bilemez; nakit yazıldıysa cevaplanmadan gün sonu yazılmaz
  (`day_closes.records_unanswered`). Bir kişinin (ya da bir faturanın) satışı
  da tahsilatı da dahil edilirse **ortak tutar** sorulur
  (`overlapGroups` → `overlaps`; düşülen = satışlar + tahsilatlar − ortak
  tutar) ve saklanır (`DayCloseCountedOverlap`). Ortak tutar tahsilatın hangi
  satışa ait olduğunu değil, yazılan toplamda ikisinin nasıl sayıldığını
  söyler; bir ödeme dağılımı değildir ve onu yalnız günün ekranı ile geri alma
  okur. Düşülenin dökümü (`cash.deductions`) ve üç cevabın sonucu önizlemeden
  gelir; panelde kişi adı ve saat yazılmaz.
  Hiç kayıt üretmeyen gün sonu meşrudur ve günü kapatır. Gün başına tek gün
  sonu; ikincisi yalnız açıkça `isAdditional`. Geri alma bir bütündür; ürettiği
  kayıt tek başına iptal edilemez (`origin: day-close`,
  `pos_settlements.day_close_locked`), tahsilatı yatışa bağlıysa önce yatış
  geri alınır (`day_closes.deposit_locked`). **Gün sonu düştüğü kayıtları
  sahiplenir** (`DayCloseCountedRecords`; tutarsız bağ): sayılan kayıt yeniden
  listelenmez ve tek başına iptal edilemez (`*.day_close_counted`), geri almada
  serbest kalır. Ana gün sonu, eki dururken geri alınamaz. **Ekran günü
  gösterir, tek gün sonunu değil** (`GET /api/v1/day-closes/day?date=`): ana
  ve ekler, yazdıkları, saydıkları, dışarıda kalanlar ve günün toplamı
  (yazılan + sayılan; sunucudan). Akış satırı `dayCloseId` taşır ve bağlı
  kayıtta `canCancel` `false`'tur. **Akışta gün sonunun satırı yoktur.**
  Arayüzde `Gün sonu` satış girişidir; çekmecenin sayılması `Kasa sayımı`dır.
  Ekranı `lib/features/day_close/`.

- **İşlemler'de bir kaydın parçası ayrı satır olmaz** (kullanıcı kararı,
  2 Ekim 2026). POS komisyonu satışın, kesinti yatışın **parçasıdır**: gider
  olarak tanınır ve raporda sayılır, ama akışta bağlı olduğu satırın alanıdır
  (`feeAmount`) ve tutarın altında yazılır. `pos-commission` akış türü
  **kalktı**; geri eklenmez. Borç taksidindeki faizle aynı desen.
- **Akış gün içinde giriş sırasına göre dizilir** (en yeni üstte), türe göre
  değil. Giriş anını **sunucu yazar** (`EntryTimestamp`: yedi tabloda gölge
  `CreatedAtUtc`, `SaveChanges`'te); kullanıcıdan istenmez, Domain bilmez.
  Eski kayıtlarda boştur ve **uydurulmaz**; yedek onu taşır, geri yükleme
  anı yazılmaz.
- **Satırın başlığı hesap ya da kart adı olmaz.** Açıklama → gelir/giderde
  kategori, kişiyle ilgili kayıtta kişi; para taşıyan kayıtta (transfer, kart
  ödemesi, yatış) sunucu **boş başlık** gönderir ve türün adını istemci yazar.
- **İşlem sonrası bakiye bir projection'dır**
  (`GET /api/v1/financial-activities/{kind}/{id}/balances`): akışın sırasıyla
  kesilir, kalıcı kolon değildir. Hesap hareketlerinin listesi tek yerdedir
  (`AccountMovements`, kart için `CardDebt`); güncel bakiye, raporlardaki
  hesap bakiyeleri ve Kasa'nın günlük giren/çıkanı da onu okur. Yeni bir para
  yolu **oraya** eklenir. Giriş anı bilinmeyen, iptal edilmiş ve
  hesabı olmayan harekette bakiye dönmez. Her bakiye yönünü de taşır
  (`change`); istemci onu türden türetmez, yalnız renge çevirir (giren yeşil,
  çıkan kırmızı). **POS satışı hesabını "değişmedi" ile döner ve bakiyesi
  mavidir**: satış gelir yazar, para yatışla geçer. Ayrıntıda `Köken` satırı
  yoktur.
- **Aynı okuma hareketin değiştirdiği diğer sayıları da döner**: cari kayıtta
  karşı tarafın açık bakiyesi (`CounterpartyNet`; tutar artı, tarafı `side`
  söyler, fazla tahsilat kırpılmaz), borç kaydında anlaşmanın kalanı, kartta
  kalan limit. Kalan limit kartın **bugünkü** limitiyle hesaplanır — limitin
  geçmişi tutulmaz (kullanıcı kabul etti). Bu üç satır düz yazılır; renk
  yalnız hesap bakiyesinde ve kart borcundadır.
- **Kasa farkı yalnız güncel sayıma yazılır** (kullanıcı kararı, 8 Ekim 2026;
  `CashCount.RequiresRecount`). Sayımdan sonra o kasaya kayıt girildiyse
  (giriş anına bakılır), bakiye sayım anındakinden farklıysa ya da daha yeni
  bir sayım varsa fark kaydı `cash_counts.recount_required` ile reddedilir ve
  ekran yalnız `Yeniden say` gösterir: uygulama kaydın ne zaman **olduğunu**
  bilemez. Yazılan tutar sayım anındaki farktır, onay anındaki bakiyeye göre
  yeniden hesaplanmaz.
- **Bir sayımın farkı tek kayıtla açıklanır**: ya bir gelir/gider ya bir
  aktarım (`AdjustmentTransferId`; fark panelindeki `Kendime aldım`, şahsi
  hesaba). Üç cevap da (`Gider`, `Kendime aldım`, `Bilmiyorum`) aynı uçtan
  geçer, tutar farkın tamamı ve gün sayımın günüdür; başka gün ya da tutar
  ayrı bir kayıtla yazılır ve kasa yeniden sayılır. Açıklamanın durumu
  (`none` / `recorded` / `cancelled`) kalıcı alan değildir, bağlı kayıttan
  okunur; **iptal edilen kayıt sayımı yeniden açmaz**, bağ durur. Önceki
  sayımın farkı ekranda geçmiş olarak yazar ("… sayımında eksik çıkmıştı"),
  "kaydedilmemiş fark" denmez.
- **Ad tekliği tek kuraldır ve uygulamanın hesapladığı anahtardadır**
  (`NameKeys`, kolon `NameKey`; kullanıcı kararı, 9 Ekim 2026). Kişi, hesap,
  kredi kartı, kategori ve POS aynı kuralı kullanır: anahtarda **yalnız harfler
  ve rakamlar** kalır; harf büyüklüğü, boşluk ve noktalama ad farkı değildir,
  dört i harfi tek harftir (`İş Bankası` = `İŞ BANKASI` = `işbankası` =
  `İş-Bankası.`). **Türkçe harf başka harftir** (`Is Bankasi`, `Koc` ayrı
  addır) ve ayırt edici ek başka addır (`İş Bankası Şahsi`). Kategoride teklik
  türle birliktedir; hesap ile kart ayrı listelerdir; pasif kayıt adını tutar;
  yalnız yazımı düzeltmek serbesttir. Eski aynı adlı kayıtlar birleştirilmez,
  ikincisi kimliğiyle ayrılan anahtar taşır (`KeepApartFromSameName`). "Bu ad
  zaten var" denetimi ve veritabanındaki teklik aynı kolonu okur; yeni bir adlı
  kayıt türü de **`NameKeys` ile** kurulur. Veritabanının harf kuralına
  bırakmayın — Türkçe İ/i ve I/ı çiftlerini ayrı sayıyor. Belgeden okunan adın
  kişilerle eşleşmesi ayrı, daha hoşgörülü ve yalnız **öneri** üreten bir
  kuraldır (`CounterpartyNameMatcher`); teklik onu kullanmaz.
- **Nakit hesap eksiye düşebilir** ve bunun için ne engel ne uyarı vardır
  (kullanıcı kararı, 2 Ekim 2026): bakiye hareketlerden hesaplanır, giriş
  sırası olay sırası değildir ve yarım çalışan bir yasak daha kötüdür.

- **Tarafı kategori sınırlar** (ADR 0020; `TransactionScopeResolution`, tek
  yerde). Kategori tek taraflıysa kaydın tarafı odur; iki tarafa açıksa (etiketi
  boş) girişin bağlamı, yoksa kullanıcının açık seçimi, o da yoksa hesabın ya
  da kartın etiketi belirler. **Hesabın etiketi paranın tarafıdır, kategoriyi
  ezmez**: kasadan market şahsi giderdir. Bağlamı olan giriş (POS satışı, gün
  sonu, komisyon, yatış kesintisi) her zaman `İşletme` yazılır; cari
  borçlandırma 17 Kasım 2026'dan beri bu listede değildir (ADR 0022 İ5). Kategoriyle ya da bağlamla çelişen açık seçim `*.scope_conflict` ile
  **reddedilir**, sessizce düzeltilmez. Hiçbir işaret yoksa işletmesi olmayan
  kullanıcıda kayıt `Şahsi` yazılır, işletmesi olanda istek
  `*.scope_unresolved` ile reddedilir; sunucu kapsam **uydurmaz**.
  **Uygulanan: çekirdeğin ilk üç adımı** (sunucu kuralı; kategori seti ve
  kategorinin tarafı; formlar) **ve cari adımı**. Kasa adımı sırada
  (`stages/06.3-butunsel-duzenleme.md` Grup 8 "Z6 · yön"ün sonu).
  İstemcinin kapsam göndermesi zorunlu değildir. **Vergide zincir yoktur**
  (ADR 0018 İ9, 30 Eylül 2026): açık seçim → profilin tarafı; ödeme kaynağının
  etiketine bakılmaz (işletme vergisi şahsi kartla ödenebilir).

- **İki varsayılan kategori seti var**, kaydolurken sorulan tek soruya göre
  seçilir (`UserProfile.HasBusiness`). Kişisel setin tamamı `Şahsi`; işletme
  seti işletme kalemleri (`İşletme`), patronun gündelik hayatı için şahsi bir
  alt küme **ve** iki tarafa açık üç kalem (vergi, faiz, sigorta) taşır. **Ad
  tarafı söyler**: `İşyeri faturaları` / `Ev faturaları`, `İşyeri kirası` / `Ev
  kirası ve aidat`. Set yalnız hiç kategorisi olmayan kullanıcıya bir kez
  uygulanır; cevabı sonradan değiştirmek kategorileri değiştirmez.
- **Kategorinin tarafı yalnız genişler** (ADR 0020 İ6): iki tarafa her zaman
  açılır; daraltmak ya da çevirmek öbür tarafta iptal edilmemiş kayıt, plan ya
  da bütçe varsa `categories.scope_in_use` ile reddedilir
  (`ICategoryUsageReader`; kategori taşıyan yeni kayıt türü oraya eklenir).
  İşletmesi olmayan kullanıcının açtığı kategori `Şahsi` yazılır.
- Cevap **hiçbir özelliği kapatmaz**: yalnız hangi setin kurulacağını ve kapsam
  boyutunun arayüzde görünüp görünmeyeceğini belirler.

- **Kapsam filtresi kapsamsız satırları da eler.** Feed ve planlanan görünümde
  transfer, kart ödemesi ve kart ekstresi kapsam taşımaz; filtreli okumada
  düşerler. İkisini birden iki tarafta göstermek aynı para hareketini iki kez
  saydırırdı. `GET /api/v1/upcoming-payments` kapsam parametresi almaz.

- **İstemcide kapsam denetimi tektir** (`ScopeController`): anahtarın konumu ve
  onboarding cevabı. Anahtar Özet ekranındadır ve kaydırılan gövdenin dışında
  durur; bölünen diğer ekranlar aktif kapsamı **başlıklarında yazar**,
  denetimi kopyalamaz. Bölünmeyen bölümler toplam gösterdiklerini yazar.
  Kapsam `FinancialDataChanges`'e bağlanmaz — veriyi değiştirmez, aynı veriye
  başka bir soru sorar. Formdaki çip kuralın **önizlemesidir**
  (`previewResolvedScope`, `AppScopeSection`): kategori seçilmeden bölüm hiç
  çizilmez; tek taraflı kategoride çip çizilmez, bilgi satırı çizilir (`Şahsi ·
  kategoriden`); iki tarafa açık kategoride çip çıkar ve ön değeri kaynağın
  etiketidir; taraf bulunamazsa
  istek gitmeden alanın yanında söylenir. **Tarafı sabit olan ekran taraf
  sormaz ve yalnız kullanabileceği kategorileri listeler** (POS, gün sonu, cari:
  işletmeye özel ve iki tarafa açık; `Kendime aldım`: şahsiye özel ve iki
  tarafa açık). Bu süzme ekranın anlamına bağlıdır, kapsam anahtarının
  konumuna değil. Kategori formunda boş taraf `İkisi de` diye yazar.
  Cevabı görünmeyen kullanıcıda hiçbir istekte `scope` gitmez.

- **Aylık rapor filtresiz okunduğunda ayın iki tarafını ayrı ayrı toplayan bir
  kırılım da döner** (`scopeBreakdown`). Özet ekranının hero'su üç sayıyı ondan
  kurar: `İşletme neti`, `Şahsi net` ve `Bu ayın neti`. Üçü de sunucudan
  gelir; istemci aralarında çıkarma yapmaz. Filtreli okumada kırılım yoktur.
  Üçüncü sayı **kasa değişimi değildir** — kart harcaması harcandığı gün gider
  yazılır, ödendiği gün değil.

- **Dışa aktarma ile yedek ayrı şeylerdir.** İşlem CSV'si kaydın kapsamını
  `type`'ın yanındaki bir kolonda taşır ama **geri yüklenemez**; okumak ve
  arşivlemek içindir. İçe aktarma banka ekstresi ayrıştırıcısıdır, kapsam
  kolonunu okumaz ve zinciri kullanır. İstemci kendi dışa aktarımını tanıyıp
  reddeder; tanıma tam başlık dizesine değil, yalnız bu dosyada bulunan
  kolonlara bakar. Veri taşımanın tek yolu yedek/geri yüklemedir.

### Birleşik okuma modelleri

Gerçekleşmiş bütün ekonomik olaylar tek bir okuma projection'ında birleşir;
**kalıcı `FinancialActivity` tablosu yoktur.**

```text
GET /api/v1/financial-activities          gerçekleşmiş geçmiş
GET /api/v1/financial-activities/planned  henüz gerçekleşmemişler (7/30/90 gün)
```

- Gerçekleşmiş feed altı yazma modelini EF Core `Concat` (`UNION ALL`) ile **tek
  SQL sorgusunda** birleştirir; `OrderBy`/`Skip`/`Take`/`Count` veritabanına
  iner. Bellekte birleştirme yasaktır: bounded query-count ölçüsünü geçerken
  her sayfada tüm geçmişi okur.
- Hareket beş bağımsız boyutla sınıflanır: `activityKind`, `effect`,
  `sourceGroup`, `origin`, `status`. Tek enum'a indirgenmez.
- `canCancel` yalnız `activityKind + origin + status`'tan hesaplanır ve hem
  feed'de raporlanır hem iptal endpoint'lerinde uygulanır: recurring/installment
  kaynaklı hareket `409 *.cancel_origin_locked` döner.
- Planlanan projection kanonik kaynaktır; `IUpcomingPaymentRepository` ikinci
  bir sorgu tutmaz, aynı projection'ın **daraltılmış görünümünü** okur.
  `readiness`/`attentionCode` kalıcı değil, kaynağın güncel durumundan türetilir.
- Backup şemasının **güncel sürümü ve hangi sürümleri okuduğu tek yerde**
  tutulur: `documentation/restore-runbook.md`. Buraya kopyalanmaz — aşama
  zinciri boyunca her aşama sürümü ilerletiyor ve iki yerde tutulan sürüm
  numarası kaçınılmaz olarak ayrışır.

### Auth

Access token: HS256 JWT, 15 dk, yalnız `sub`/`email`/`jti`. Refresh token:
64 rastgele byte, sunucuda yalnız SHA-256 hash'i saklanır, rotation + reuse
tespiti var (reuse → kullanıcının tüm aktif sessionları kapatılır). Bilinmeyen
e-posta/yanlış parola/pasif kullanıcı aynı genel `authentication.invalid_credentials`
sonucuna döner (enumeration önleme). Auth endpoint'leri IP başına dakikada 10
istekle sınırlıdır.

### Flutter katmanları

```
XxxPage → XxxController (state/loading/error/unauthorized/stale) → XxxRepository → authenticated ApiClient
```

`lib/features/activities/` birleşik feed, planlanan görünüm, ayrıntı bottom
sheet'i ve ortak `İşlem ekle` launcher'ını barındırır. Ekranda gösterilen tür
etiketleri (`Kart harcaması`, `Tekrarlayan plan`) **Flutter'da** üretilir; API
kararlı makine değerleri gönderir, kullanıcı cümlesi göndermez.

`FinancialDataChanges` sekiz hedef taşır (`activityFeed`, `dashboard`, `budgets`,
`accounts`, `cards`, `planning`, `counterparties`, `cash`); her mutation yalnız
etkileyebileceğini yükseltir (ör. kart ödemesi bütçeyi yükseltmez — aynı
harcama iki kez sayılırdı).

`AppDependencies` composition root'unda kurulur (provider ile). Her feature
API DTO'larını açık Dart sınıflarıyla temsil eder — ham `Map`/JSON geçirilmez.
Loading/empty/error/unauthorized/stale-cache durumları her ekranda görünür ele
alınmalıdır (proje genelinde tekrarlayan kabul kriteri). Token/oturum bilgisi
yalnız `flutter_secure_storage`'da tutulur; connection string veya sunucu
secret'ı uygulamaya konmaz.

## Belge haritası

- `documentation/architecture.md` — doğrulanmış mimari, güven sınırları, ADR'ler
- `documentation/flows.md`, `permissions.md`, `variables.md`, `tests.md` —
  akışlar, izin/izolasyon kanıtı, secret envanteri, test kapsam haritası
- `documentation/local-setup-and-acceptance.md` — Windows/SQL/API/emulator
  kurulumu ve manuel kabul adımları
- `documentation/restore-runbook.md` — backup/restore prosedürü
- `documentation/financial-activity-api-contract.md` — birleşik feed, planlanan
  görünüm ve recurring source sözleşmeleri, örnek JSON, hata kodları
- `documentation/debt-api-contract.md` — borç uçları (ödeme, kartla ödeme,
  indirim, geri alma, plan, iptal), borç ve alacak listesi, cari indirim ve
  devreden bakiye, akıştaki karşılıkları ve hata kodları (ADR 0021 dalga 2)
- `documentation/design-system.md` — token'lar, pencere sınıfları, bileşen
  kataloğu, erişilebilirlik kuralları ve yeni ekran kontrol listesi
- `design/` — Claude Design teslimleri (`claude-design-handoff/` Özet ve ortak
  dil, `vergiler-handoff/` vergi ekranı, `gun-sonu-handoff/` gün sonu paneli,
  `nomiva-handoff/` ad, logo ve giriş akışı, kareleri `ekranlar/` altında)
  ve verilen brifler (`brifler/`).
  Teslimdeki ekran görüntüleri kıyaslamanın referansıdır;
  `test/screenshots/*_screenshot_test.dart` ekranları aynı çerçevede çizer
  (`SCREENSHOT_DIR` verilince çalışır). Yeni ekranların tasarımı Kasa
  bittikten sonra yapılır; o zamana kadar ekranlar mevcut dille kurulur
- `documentation/adr/0008-two-tone-financial-roles.md` — finansal rol başına
  metin ve dolgu tonu ayrımı, nötr rolün maviye dönmesi
- `documentation/adr/0011-receipt-reading-is-a-suggestion-layer.md` — fiş
  okumada modelin sınırları: öneri katmanıdır, yönü ve ödeme kaynağını seçmez
- `documentation/adr/0012-single-initial-migration.md` — zincirin neden
  taşınmadığı ve bu serbestliğin bir daha kullanılmayacağı
- `documentation/adr/0013-business-and-personal-are-one-pool.md` — **zincirin
  kurucu kararı**: işletme ve şahsi tek havuzda bir boyuttur; mod seçimi ve
  iki veri alanı reddedildi
- `documentation/adr/0014-economic-event-recognizes-payment-carries.md` —
  **Aşama 02'nin karar kapısı**: bir kayıt ya ekonomik olayı tanır (gelir/gider
  yazar, bakiyeye dokunmaz) ya ödemeyi taşır (bakiyeyi değiştirir, gelir/gider
  üretmez). Kart, borç ve cari modellerinin ortak kuralı; aynı paranın iki kez
  sayılmasını önleyen yapı. Fiş okumanın "ödemedim" yolundaki tutarsızlık
  burada kayda geçti ve Aşama 03'e devredildi
- `documentation/adr/0015-card-debt-and-card-collection-are-two-things.md` —
  **Aşama 04'ün karar kapısı**: "kart" iki ayrı şeydir. Borç tarafı
  `Kredi kartlarım` adını korur, tahsilat tarafı `POS tahsilatları` olur ve
  orada `kart` kelimesi geçmez; yoldaki para `AccountType` değil bir
  projection'dır; kullanılabilir bakiye ile net varlığın farkı tam olarak
  yoldaki tutardır; üçüncü ana sekme onboarding ön ayarına göre değişir ve
  yerini veren sekme `Diğer` altına iner
- `documentation/adr/0016-tax-fields-carry-they-do-not-calculate.md` —
  **Aşama 05'in karar kapısı**: vergiye dair her alan taşıyan ve raporlayan
  alandır. Oran ve tarih koda gömülmez, kullanıcınındır; uygulama hiçbir vergi
  tutarını hesaplamaz veya türetmez; indirilebilirlik kapsamdan ayrı, iki
  durumlu bir alandır ve işletme netini değiştirmez; muhasebeci paketi ikinci
  bir hesaplama yolu değil, aynı ayın işletme raporunun okumasıdır. **KDV,
  indirilebilirlik ve paket bölümleri ADR 0018 ile yerini ona bıraktı**;
  oran/tarih kullanıcınındır ve "vergi tutarı türetilmez" ilkesi kalır
- `documentation/adr/0018-tax-is-a-cash-plan.md` — **Aşama 06.3'ün vergi karar
  kapısı (kabul edildi 29 Eylül 2026; ilk iki katmanlı ADR)**: ilkeler — vergi
  tutarı türetilmez, ön muhasebe yükü (KDV, indirilebilirlik, muhasebeci
  paketi) kalkar, vergi bir nakit çıkışıdır, tanımlamadan toplu ödenebilir,
  tutarsız vergi meşrudur, ayrı kayıt türü yoktur, ödeme düzeltilebilir. Başlangıç tasarımı: vergi ekranı,
  vergi türü, "Ödedim", toplu ödeme, "vergi" işareti; ADR 0005'in kaynak
  kuralına dokunabilir
- `documentation/adr/0020-category-bounds-the-side-of-a-record.md` — **Aşama
  06.3 Grup 8 "Zemin"in karar kapısı (kabul edildi 8 Ekim 2026; iki katmanlı;
  çekirdeğin ilk adımı uygulandı)**: ADR 0013 §2'nin yerini alır. İlkeler — kategori
  tarafı sınırlar, iki tarafa açıkta bağlam ya da kullanıcının seçimi, hesap
  etiketi paranın tarafıdır, çelişen seçim reddedilir, taraf kayıtta saklanır,
  kategorinin tarafı yalnız genişler, kayıt bir kez sayılır, ad tarafı söyler,
  cari işletmeye özeldir, bir borç tek yoldan kapanır, "işletmem var" cevabı
  ön ayardır. Başlangıç tasarımı: formlar, bağlam listesi, kategori seti, cari
  ve yükümlülük, uygulama sırası (çekirdek / sonrası / en son)
- `documentation/adr/0021-a-debt-closes-with-its-own-payments.md` — **Aşama
  06.3 Grup 8 "Cari, borç ve alacak"ın karar kapısı (kabul edildi 16 Ekim 2026;
  iki katmanlı; dalga 0–1 ve dalga 2'nin sunucu kolu uygulandı)**: ADR 0020 İ10 ve T6'yı genişletir.
  İlkeler — yükümlülük ve borç planı tek borçtur ve plan borcun ayarıdır, borç
  kendi ödemeleriyle kapanır (kısmi ödeme, dağıtım yok), cari ayrı kalır ve bir
  takip biçimidir, bedel düzeltmesi / alınmayacak para / para hareketi ayrı
  olaylardır, uygulamadan önceki borç açılış yazmaz, bir istek bir etki, bağlı
  etkiler birlikte geri alınır, kişi tek kayıttır, vergi girmez. Başlangıç
  tasarımı: model, ödeme sırası, düzeltmeler, kartla ödeme, devir, mahsup,
  giriş akışları, okumalar, migration, dalgalar (0 hemen · 1 birleşme ·
  2 çekirdek · 3 tamamlama)
- `documentation/adr/0022-a-person-has-one-account-the-app-decides-where-a-record-goes.md`
  — **Aşama 06.3 Grup 8'in ikinci karar kapısı (kabul edildi 16 Kasım 2026;
  iki katmanlı)**: ADR 0020 İ9–İ10 ile ADR 0021 İ3, İ8, T7, T8'i değiştirir.
  İlkeler — kaydın nereye yazılacağını uygulama bilir (taksitli ya da kişisiz
  ise ayrı kayıt, diğer her şey kişinin hesabı), kişinin hesabı yürüyen
  bakiyedir ve ödeme hedef sormaz, hesap borç parayı da tutar, fazla ödeme
  kırpılmaz, kapsamı listede kişi raporda kategori taşır, tek sayfa ve tek
  kişi sayfası, taksitli kaydın ödemesi kendi sayfasından, uygulama faiz
  hesaplamaz. Çalışma klasörü `stages/06.3-borc-alacak/`
- `documentation/adr/0019-day-close-produces-existing-records.md` — **Aşama
  06.3'ün kasa/POS karar kapısı (kabul edildi 29 Eylül 2026; iki katmanlı)**:
  ilkeler — tanır / taşır, aynı satış iki kez sayılmaz, gün sonu yeni kayıt
  türü değildir, hiçbir akış fotoğrafa ya da POS'a bağlı değildir, yoldaki para
  iki kaynaklı projection'dır (ADR 0015'i genişletir), kasada tek gerçek hesap bakiyesidir.
  Başlangıç tasarımı: gün sonu paneli, Z okuma, POS tanımı, yatış, kartla tahsil
- `research/` — karar gerekçeleri: `YOL-HARITASI.md` (bütünsel düzenlemenin iş
  paketleri), `kasa-pos-gun-sonu/KAPANIS.md` (KP1–KP22), `vergi/YENI-YAKLASIM.md`
  §6.6, `DENETIM-2026-09-29.md`, `fikir-kaydi.md`. Bağlayıcı olan ADR ve aşama
  belgesidir; `research/` gerekçe ve geçmiştir
- `documentation/receipt-analysis-api-contract.md`,
  `documentation/receipt-measurement.md` — fiş analizi sözleşmesi ve ölçüm yöntemi
- `PROJECT-ROADMAP.md` — aşama zinciri, bağımlılık kuralları, kapsam
  dışı bırakılanlar ve gerekçeleri, yedek şeması sürüm politikası
- `stages/README.md` — aşama zinciri, hangi belge aktif, yeni aşama açma ve
  biten aşamayı kapatma adımları; **aktif aşama kullanıcı onayı olmadan
  değişmez**
- `stages/06.2-*.md`, `stages/06.3-*.md`, `stages/07-*.md` — kalan aşamaların
  çalışma grupları, testleri ve çıkış koşulları. **06 bir aşama kümesidir**:
  ayrı ayrı kapanabilen aşamalar, ihtiyaç oldukça 06.x eklenir. Tamamlanan
  aşamalar `docs/archive/stages/` altındadır (01–06 ve 06.1 orada). 29 Eylül
  2026'dan beri **06.3 Aktif, 06.2 Beklemede**; güncel durum için
  `stages/README.md` tablosu geçerlidir
- `docs/backlog.md` — aşamaya bağlanmamış açık işler
- `templates/STAGE-TEMPLATE.md` — yeni aşama belgesi iskeleti

Hangi değişiklikte hangi belgenin güncelleneceği `AGENTS.md` içindeki **belge
güncelleme haritası** tablosundadır; kod ve belge aynı commit'te güncellenir.

## Kritik kısıtlar (ihlal etmeyin)

- **Aşama belgesinin var olması onu başlatma izni değildir.** Kod yalnız durumu
  `Aktif` olan aşamada değişir; aktif aşama kullanıcı onayı olmadan değişmez.
- **Bazı aşamalar bir ADR ile açılır** (`PROJECT-ROADMAP.md` tablosu). O ADR
  yazılıp kabul edilmeden ilgili aşamanın koduna başlanmaz.
- **Bağlayıcı olan ilkelerdir, ayrıntı başlangıç tasarımıdır** (`AGENTS.md`
  "Kararlardan sapma"). ADR 0018'den itibaren ADR'lerin "İlkeler" bölümü
  bağlayıcı, "Başlangıç tasarımı" bölümü değişebilir; aşama belgesi ayrıntıları
  da öyle. Sapma aşama belgesinin "Sapmalar" tablosuna yazılır ve kullanıcıya
  söylenir; kullanıcının gördüğü davranışı değiştiren sapma önce sorulur. Bir
  ilke kodda somut zarar doğuruyorsa körü körüne uygulanmaz, kullanıcıya
  getirilir.
- **Uygulama vergi hesaplamaz, beyanname üretmez ve "kâr" demez.** Vergi bir
  nakit planıdır (ADR 0018): tutarı kullanıcı girer, uygulama türetmez.
  Hesaplanan şey nakit esaslı **işletme netidir**.
- **Ürün bütçe uygulamasıdır, ön muhasebe değildir.** Muhasebeciye veri paketi,
  KDV takibi, fatura kesme, satış satış kayıt eklenmez.
- **İşletme/şahsi havuzu bölünmez** (ADR 0013): mod seçimi, ayrı veri alanı ve
  kapsamın kategoriyle temsili reddedildi. Bakiye, kart borcu ve net varlık
  kapsam filtresinden etkilenmez.
- **Ölçüler ortak kuraldan gelir** (kullanıcı kararı, 10 Kasım 2026): boşluk,
  yazı boyu, köşe, düğme boyu ve başlık/panel iskeleti tek yerde tanımlıdır
  (`app_spacing.dart`, `app_typography.dart`, `app_radius.dart` ve ortak
  bileşenler). Yeni tasarım teslimi uygulanırken görsel dil teslimden, ölçü ve
  bileşen kuraldan alınır; ekrana özel sayı yazılmaz. Kural tasarımı bozuyorsa
  kural değişir ya da yeni ad eklenir, kullanıcıya söylenir. Ayrıntı
  `AGENTS.md` "Flutter kuralları" ve `documentation/design-system.md`.
- Yeni aşamanın paket/servis/altyapısını erkenden ekleme (bulut ve offline
  cache bağımlılıkları kendi aşamaları gelmeden kurulmaz).
- **Banka bağlantısı / açık bankacılık kapsam dışıdır**; sağlayıcı SDK'sı,
  adapter veya sandbox eklenmez, ödeme başlatma hiçbir koşulda eklenmez.
- Migration ve API sözleşme değişikliklerini incelemeden uygulamayın.
- **Kullanıcı istemedikçe yeni branch açmayın.** Çalışma, kullanıcının o an
  bulunduğu branch üzerinde yapılır; branch/worktree oluşturma, branch değiştirme
  ve silme yalnız kullanıcı açıkça istediğinde yapılır.
- **Commit mesajları İngilizce, tipi dürüst.** Özellik eklenmediyse `feat`
  yazılmaz — taşıma/yeniden adlandırma/altyapı `chore`, davranış değiştirmeyen
  düzenleme `refactor`, düzeltme `fix`.
- **Tek başına belge commit'i atmayın.** Commit yalnız uygulamada gerçek bir
  geliştirme veya düzeltme olduğunda atılır; belge güncellemesi o kod
  değişikliğiyle aynı commit'e girer. **İstisna: karar belgeleri**
  (`PRD-BusinessFinance.md`, `PROJECT-ROADMAP.md`, `stages/`,
  `documentation/adr/`, `AGENTS.md`, `CLAUDE.md`) kendi başlarına commit
  edilebilir — kodun kaydı değil, kodun kararıdırlar. `documentation/`
  altındaki diğer belgeler girmez. Ayrıntı `AGENTS.md` "Git sorumluluğu".
- **Yapay zekâ imzası bırakmayın.** Commit mesajı, commit gövdesi, branch adı,
  tag, PR başlığı/gövdesi, issue veya kod yorumu — hiçbirinde `Claude`,
  `Claude Code`, `Anthropic`, `AI`/`agent` imzası, `Co-Authored-By:` satırı ya
  da "Generated with …" ibaresi yer almaz. Bu kural, aracın kendi varsayılan
  commit/PR şablonlarını (`Co-Authored-By: Claude …`, `🤖 Generated with
  Claude Code`) **geçersiz kılar**: o satırlar hiçbir koşulda eklenmez.
  Commit yazarı daima kullanıcıdır; depo GitHub'da tamamen insan katkısı
  olarak görünür. `Co-authored-by` yalnız gerçek bir insan katkıda bulunduysa
  kullanılır. `CLAUDE.md` dosya adı bu kuralın istisnasıdır (dosyanın kendi
  adıdır); yine de commit mesajında `docs(claude)` gibi bir kapsam yerine
  nötr bir kapsam (ör. `docs(guide)`) tercih edilir.
- Gerçek stage/test durumu için her zaman `docs/project-status.md`'nin en
  güncel bölümüne ve `git log`'a bakın — bu dosyadaki mimari özet donmuş bir
  anlık görüntüdür, canlı ilerleme kaydı değildir.
