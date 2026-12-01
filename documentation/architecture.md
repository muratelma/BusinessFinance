# Mimari Kayıt

## Ürün özeti ve temel varsayımlar

BusinessFinance; şahıs şirketi ve esnaf için işletme finansı uygulamasıdır.
Hesap, kategori, gelir/gider, kredi kartı ve taksit, tekrarlayan plan,
borç/alacak, hedef, birleşik finansal hareket akışı, CSV içe/dışa aktarma,
yedekleme ve fiş okuma akışlarını sunar. Katmanlı monolit ASP.NET Core API
finansal gerçeğin kaynağıdır; Flutter istemci sonuçları gösterir; SQL Server
kalıcı depodur. Bugün yalnız sentetik veri ve tek host varsayılır; Android
akışları Pixel 8 emulatoründe, dar web denemesi yerel Chrome/Edge üzerinde
çalışır. Ürün internete açık değildir.

```text
Pixel 8 app --HTTP debug / 10.0.2.2:5284--> Windows loopback API
Local web  --HTTP debug / localhost:5284----^ (Development CORS)
                                                   |
                                      EF Core -> SQL Server
                                                 127.0.0.1:14334
```

## Belgenin durumu

Bu belge repository'de doğrulanmış mimari yapıyı kaydeder. Planlanan fakat
henüz uygulanmayan katmanlar ayrıca belirtilir.

## Mevcut yapı

```text
BusinessFinance/
├── compose.yaml
├── mobile/
│   └── business_finance_mobile/
│       ├── lib/app/
│       ├── lib/core/{config,files,network,routing,storage,theme,widgets}/
│       └── lib/features/{auth,dashboard,accounts,categories,transactions,budgets,cards,planning,more}/
├── BusinessFinance.slnx
├── scripts/
│   └── New-LocalSqlEnvironment.ps1
└── src/
    ├── BusinessFinance.Application/
    ├── BusinessFinance.Application.Tests/
    ├── BusinessFinance.Api/
    ├── BusinessFinance.Api.Tests/
    ├── BusinessFinance.CSharpSandbox/
    ├── BusinessFinance.Domain/
    ├── BusinessFinance.Domain.Tests/
    ├── BusinessFinance.Infrastructure/
    └── BusinessFinance.Infrastructure.Tests/
```

- `BusinessFinance.slnx`, mevcut .NET projelerini bir arada düzenler.
- `BusinessFinance.CSharpSandbox`, C# öğrenme ve küçük deneyler için konsol
  uygulamasıdır.
- Sandbox production uygulama katmanı değildir ve finansal iş kurallarının
  kalıcı evi olarak kullanılmaz.
- `BusinessFinance.Domain`, framework bağımsız finansal tip ve kuralları taşır.
- `BusinessFinance.Domain.Tests`, Domain'e tek yönlü project reference veren
  xUnit test projesidir.
- `BusinessFinance.Application`, kullanıcı senaryolarını yürütecek framework
  bağımsız katmandır ve yalnız `BusinessFinance.Domain` projesine reference verir.
- `BusinessFinance.Application.Tests`, Application kaynak sınırını ve ilerleyen
  gruplarda use case davranışlarını doğrulayan xUnit projesidir.
- `BusinessFinance.Api`, Minimal API composition root'unu, HTTP pipeline'ını,
  endpoint sözleşmelerini ve current-user adapter'ını taşır.
- `BusinessFinance.Api.Tests`, ProblemDetails ve gerçek test-server HTTP
  sözleşmelerini doğrular.
- `BusinessFinance.Infrastructure`, ASP.NET Core Identity gibi framework ve dış
  sistem ayrıntılarını taşır; Application'a bağımlıdır. EF Core SQL Server
  `BusinessFinanceDbContext` ve Identity EF store burada bulunur.
- `BusinessFinance.Infrastructure.Tests`, Identity modeli ve ilerleyen güvenlik
  adaptörlerini altyapı sınırında doğrular.
- Domain'de `Money`, hesap/kategori/hareket/bütçe, transfer, kredi kartı,
  kart charge/payment, taksit, recurring tanımı ve occurrence uygulanmıştır.
- Flutter istemcisi Material 3 açık/koyu tema, `go_router` tabanlı dört dallı
  navigation shell ve ortak loading/empty/error/unauthorized bileşenlerini taşır.
  Telefon genişliğinde `NavigationBar`, 720 ve üzerindeki genişlikte
  `NavigationRail` kullanır. Network, secure authentication ve finans
  feature'ları ile planlama/rapor ekranları gerçek API sözleşmesine bağlıdır.
- Yerel SQL Server sabit CU7 image,
  loopback port, health check ve named volume ile Compose üzerinde çalışır.
  Identity, hesap, kategori, hareket, bütçe ve refresh session verileri EF Core
  adapter'larıyla SQL Server'da kalıcıdır.

## Katman ve altyapı yönü

PRD'ye göre backend küçük, katmanlı bir monolit olacaktır:

```text
Flutter uygulaması
        │
        ▼
ASP.NET Core API
        │
        ├── Application
        ├── Domain
        └── Infrastructure
                │
                ▼
            SQL Server
     (Docker named volume)
```

API, Application, Domain, Infrastructure ve yerel SQL Server bileşenleri vardır.
Identity, Account, Category, BudgetTransaction, MonthlyBudget, RefreshSession,
Transfer, CreditCard, CreditCardCharge, CreditCardPayment, InstallmentPlan,
RecurringTransaction ve RecurringTransactionOccurrence persistence akışları
scoped EF Core adapter'ları üzerinden SQL Server kullanır.
Şema tek bir `InitialCreate` migration'ıyla kurulur (27 tablo); ürünün
yayımlanmış bir sürümü olmadığı için önceki yükseltme zinciri bu repoya
taşınmadı. Ekstre ayrı tablo değildir;
kalıcı kart hareketlerinden hesaplanan projection'dır.

## Geçerli mimari sınırlar

- Domain, xUnit, EF Core, HTTP, Identity veya Flutter bağımlılığı taşımaz.
- Test bağımlılığı yalnız `BusinessFinance.Domain.Tests` →
  `BusinessFinance.Domain` yönündedir.
- Application, Infrastructure ve API katmanları uygulanmıştır. API, use case
  kayıtları ile Infrastructure adapter'larını composition root'ta birleştirir.
- Persistence ve rapor port'ları Application içinde tanımlanır;
  `EfAccountRepository`, `EfCategoryRepository`, `EfTransactionRepository`,
  `EfBudgetRepository`, `EfFinancialReportRepository` ve
  `EfRefreshSessionRepository` implementasyonları Infrastructure'da bulunur.
- İlk current-user port'u `ICurrentUser`, authentication teknolojisini
  Application'dan ayırır; ilk persistence port'u `IAccountRepository` yalnız
  hesap ekleme ihtiyacını taşır.
- `CreateAccountUseCase`, kullanıcı kimliğini komuttan değil `ICurrentUser`
  üzerinden alır ve geçerli Domain entity'sini repository port'una iletir.
- `ListAccountsUseCase`, kullanıcıya ait pagination/filtre/sıralama kriterini
  repository port'una taşır; Account entity'lerini liste DTO'larına eşler.
- Tek hesap okuma ve pasifleştirme request'leri yalnız AccountId taşır. UserId,
  `ICurrentUser` üzerinden alınır ve repository bulma/update işlemlerinde zorunlu
  sahiplik kapsamı olarak kullanılır.
- Başka kullanıcıya ait veya bulunmayan hesap aynı NotFound sonucuna gider;
  mevcut MVP'de admin/rol bypass yolu bulunmaz.
- Hesap listeleme sözleşmesinde sıralama persistence tarafında pagination'dan
  önce uygulanmalıdır; Application yalnız istenen sıralamayı belirtir.
- Application use case'leri başarı DTO'su veya kararlı kod/tür taşıyan
  `ApplicationResult<T>` döndürür; HTTP durum koduna dönüşüm API katmanının
  ilerideki sorumluluğudur.
- Current user bulunmadığında repository çağrısı yapılmaz. Duplicate hesap adı
  Application ön kontrolünde Conflict olur; owner-scoped unique database index'i
  eşzamanlı yazma yarışında kesin son kapıdır.
- Identity modeli Infrastructure içindedir. Domain ve Application Identity
  tiplerine bağımlı olmaz; kullanıcı sahipliği katmanlar arasında GUID ile
  eşlenir.
- `ApplicationUser`, `IdentityUser<Guid>` tabanında e-posta, UTC oluşturulma
  zamanı ve aktiflik taşır; düz metin parola alanı içermez.
- Application kayıt/giriş use case'leri `IIdentityAccountService` port'una
  bağımlıdır; Infrastructure implementasyonu Identity `UserManager` kullanır.
- Google ile giriş (`GoogleSignInUseCase`) iki port kullanır:
  `IGoogleIdTokenValidator` (Infrastructure'da `GoogleIdTokenValidator`;
  JWT bearer'ın getirdiği OpenID Connect kütüphanesiyle Google'ın keşif
  belgesinden anahtarları çeker, önbellekte tutar; ayrı Google paketi yok) ve
  `IExternalAccountService` (`ExternalAccountService`; Identity'nin
  `AspNetUserLogins` tablosu, şema değişmedi). Oturum parolalı girişle aynı
  yoldan açılır (`SessionIssuance`). Uygulamada `google_sign_in` paketi
  (`GoogleSignInGateway`) belirteci alır; `AuthController` onu sunucuya götürür.
- Parola politikası ve hashing Identity tarafından uygulanır. Bilinmeyen
  e-posta, yanlış parola ve pasif kullanıcı dışarıya aynı genel credential
  hatasını verir.
- `ISecurityTokenService` ve `IRefreshSessionRepository` port'ları Application
  içindedir; JWT/kriptografi ayrıntısı Infrastructure'da kalır.
- Access token HS256 imzalıdır, yalnız `sub`, `email` ve `jti` claim'lerini taşır
  ve varsayılan 15 dakika yaşar. Signing key yapılandırmadan alınır.
- Refresh token 64 kriptografik rastgele byte'tan üretilir; Domain session ham
  tokenı değil SHA-256 hash'ini, yaşam süresini ve rotation/reuse durumunu taşır.
- Login session oluşturur; refresh eski sessionı yeni sessionla değiştirir;
  logout sessionı revoke eder. Revoke edilmiş token reuse edilirse kullanıcının
  aktif refresh sessionlarını kapatma sözleşmesi uygulanır.
- Identity kullanıcı store'u, Account ve RefreshSession portları production'da
  scoped EF Core adapter'larıyla çalışır. Read-only Account liste/varlık sorguları
  `AsNoTracking`; değişiklik akışları tracking kullanır.
- `BusinessFinanceDbContext`, Identity GUID kullanıcı/rol modelini içerir ve
  production'da EF Core SQL Server provider'ını kullanır. Account, Category,
  BudgetTransaction ve MonthlyBudget mapping'leri Infrastructure configuration
  sınıflarında bulunur. Tek `InitialCreate` migration'ı Identity, finans, kart,
  planlama, borç, hedef, import ve ek şemalarını birlikte kurar. Snapshot
  sonraki model farklarının kaynağıdır; bundan sonra eklenen her migration
  gerçek bir yükseltme yoludur ve `AGENTS.md` içindeki migration kurallarına
  uyar.
- `BusinessFinanceDesignTimeDbContextFactory`, yalnız EF CLI tasarım zamanı için
  context üretir ve bağlantıyı `ConnectionStrings__BusinessFinance` environment
  değişkeninden alır. Secret kaynak kodda veya tool manifest'te tutulmaz.
- Transaction→Account/Category ve MonthlyBudget→Category ilişkileri yalnız kayıt
  ID'siyle değil `(UserId, kayıt ID)` composite foreign key'iyle modellenir.
  Database modeli böylece çapraz kullanıcı referansını reddedecek biçimdedir.
- `Money` ayrı tablo değildir; owner tablosunda `decimal(19,4)` tutar ve `tinyint`
  currency kolonlarıyla owned value object olarak saklanır.
- MonthlyBudget `PeriodStart/PeriodEnd` kolonlarını saklamaz; değerler Year/Month
  üzerinden Domain'de hesaplanır.
- JWT bearer doğrulaması issuer, audience, HS256 imza ve lifetime kontrolü yapar;
  `HttpContextCurrentUser` yalnız doğrulanmış `sub` claim'ini Application'a taşır.
- JWT signing key repoya yazılmaz; local Development değeri user-secrets
  deposundadır ve eksik/zayıf key uygulama başlangıcını durdurur.
- Auth endpoint'leri IP bölümlü sabit pencere limiter ile dakikada 10 istekle
  sınırlıdır; ret cevabı `429 ProblemDetails` olur.
- Fiş analizi endpoint'i kimlik doğrulamadan sonra JWT `sub` değerine göre
  bölümlenen sabit pencere limiter ile kullanıcı başına dakikada 5 istekle
  sınırlıdır. Bu nedenle pipeline sırası authentication → rate limiter →
  authorization biçimindedir.
- Transaction liste/detay/yazma/iptal endpoint'leri owner-scoped Application
  use case'leri ve EF adapter'ıyla uygulanmıştır. Liste sorgusu optional
  filtrelerden önce `UserId` sınırını, pagination'dan önce deterministik
  `TransactionDate DESC, Id DESC` sıralamasını uygular.
- `Account.OpeningBalance` başlangıç noktasıdır; güncel bakiye ayrı kolon olarak
  tutulmaz. EF sorgusu açılış + gelir - gider formülünü iptal edilmemiş ve aynı
  kullanıcıya ait hareketler üzerinde hesaplar.
- Account, Category ve BudgetTransaction fiziksel silinmez. Hesap/kategori
  pasifleştirilir; hareket UTC zamanıyla idempotent iptal edilir. Düzeltme eski
  hareketi iptal edip yeni doğru hareket oluşturur.
- MonthlyBudget ilerlemesi saklanmaz; seçili ayın iptal edilmemiş giderlerinden
  `spent`, `remaining` ve `exceeded` projection'ı üretilir.
- **MonthlyBudget silinebilir** (Aşama 06 Grup 7) ve bu "silme yerine iptal"
  kuralının bir istisnası değildir: o kural para hareketlerini korur, bütçe ise
  bir olay değil kullanıcının kendine koyduğu bir **sınırdır**. Hiçbir
  bakiyeyi, raporu veya net varlığı beslemez; silinmesi hiçbir tutarı
  değiştirmez. Pasifleştirme yolu bırakılmadı çünkü tekil indeks
  (`UserId, CategoryId, Year, Month`) o kategoriyi ay boyunca kapatıyor —
  yanlış kurulmuş bir sınırın doğrusu kurulamıyordu. Aylık rapor aynı
  owner-scoped hareket kaynağından gelir, gider, net ve kategori gruplarını;
  tüm zaman hareketlerinden hesap bakiyelerini üretir.
- Ortak pagination metadata API Contracts altında tutulur; para decimal string
  + currency, iş tarihi `yyyy-MM-dd` olarak taşınır.
- Mikroservis, MediatR/CQRS veya genel repository altyapısı eklenmez.
- SQL Server container yalnız `127.0.0.1:14334` üzerinden erişilir; verisi
  `business-finance-sqlserver-data` named volume'unda tutulur. Sabit
  `2025-CU7-ubuntu-24.04` image etiketi kullanılır.
- Compose health check'i kimlik doğrulamalı `SELECT 1` ile SQL motorunun hazır
  olduğunu doğrular; migration veya uygulama tablolarının hazır olduğunu
  göstermez.
- Hızlı API HTTP testleri factory-izole EF InMemory provider kullanır; bu provider
  ilişkisel constraint kanıtı sayılmaz. Ayrı SQL API testi gerçek provider ile
  register/login, hesap, kategori, gider hareketi, aylık bütçe ve rapor zincirini
  çalıştırır.
- Flutter bağımlılıkları `AppDependencies` composition root'unda kurulur.
  View → ViewModel/Controller → Repository → ApiClient yönü korunur; auth token
  yaşam döngüsü `AuthRepository` ve secure storage sınırında kalır.
- Finans para DTO'ları dört ondalıklı string olarak korunur. Dashboard toplamı,
  bakiye, kalan ve aşım istemcide ikinci kez hesaplanmaz; backend cevabı gösterilir.
- Gerçek finansal veri ve secret repository içinde tutulmaz.

## Finansal hareket mimarisi

```text
Transfer ───────────────┬─ kaynak Account bakiyesi: -tutar
                       ├─ hedef Account bakiyesi:  +tutar
                       └─ aylık gelir/gider:         0

CreditCardCharge ──────┬─ kart borcu:              +tutar
                       └─ aylık gider:              +tutar

CreditCardPayment ─────┬─ Account bakiyesi:        -tutar
                       ├─ kart borcu:               -tutar
                       └─ aylık gider:               0

InstallmentPlan ───────┬─ planlı item:               0 gerçek hareket
                       └─ realize(item) → CreditCardCharge
```

`Transfer` iki ayrı gelir/gider satırı değildir; aynı kullanıcıya ait iki hesabı
etkileyen tek iş olayıdır. Repository tek `SaveChangesAsync` çağrısıyla olayı
yazar. Bakiye sorgusu kaynak ve hedef yönünü ayrı toplar, rapor sorgusu transferi
gelir/gider toplamına katmaz. İptal fiziksel silme yapmaz ve hesaplanan etkileri
geri alır.

`CreditCard`, `Account` alt türü değildir. Kart limiti ve borcu bir yükümlülüğü,
Account bakiyesi eldeki varlığı temsil eder. Güncel kart borcu
`aktif harcamalar - aktif ödemeler`, kullanılabilir limit ise
`limit - güncel borç - karta henüz yansımamış taksitler` olarak hesaplanır
(15 Kasım 2026: banka taksitli alışverişin tamamını alışveriş günü limitten
düşer ve limit taksitler ödendikçe açılır). Yansımamış taksit **borç
değildir** — borca, gidere ve net varlığa taksit karta yansıdığı gün girer —
yalnız limiti tutar (`CardDebt.PendingInstallmentsAsync`,
`CreditCard.CalculateAvailableLimit`). Taksitsiz harcama ve yeni taksit planı
bu limite göre denetlenir (`credit_cards.limit_exceeded`); taksidin karta
yansıması yeniden limit tüketmez, payı zaten ayrılmıştır.

**Ekstre kesim gününün sonunda kesilir** (15 Kasım 2026). Kesim günü hâlâ
açık dönemdir: o gün `current` ekstre bir önceki ekstredir ve kart sayfasının
açık ekstresi o günü içerir. Kesim günü kesilmiş sayılsaydı aynı gün yapılan
ödeme "kesimden önce" düşer, ekstre borcu ve asgari kalan borçtan yeniden
hesaplanır ve tamamı ödenen ekstre "borç oluşmadı" görünürdü
(`CreditCardStatement.Create`, `GetCurrentCreditCardStatementUseCase`,
`FinancePageUseCases.CardAsync`, planlanan görünümdeki ekstre satırı). Kart ödemesinin rapora yeniden gider
yazılmaması aynı satın almanın iki kez sayılmasını önler.

**Kart borcu negatif olabilir ve kırpılmaz** (Aşama 06 Grup 5). Ödenmiş bir
harcamanın **iptali** ve borcu aşan ödeme kartı alacaklı bırakır. Ödeme
`borç + karta henüz yansımamış taksitler` toplamına kadar kabul edilir
(15 Kasım 2026: banka fazla ödemeyi alacak olarak tutar, gelecek taksitler
böyle önceden kapanır); üstü reddedilir. O tutar kullanıcının parasıdır: net varlığa girer
(`- kart borcu` teriminde negatif bir borç varlığı artırır) ve kullanılabilir
limiti limitin üstüne çıkarır. Eskiden borç kart başına `Math.Max(0, …)` ile
sıfıra çekiliyordu; bu, cari hesabın "fazla tahsilat kırpılmaz" kararıyla
doğrudan çelişen ikinci bir cevaptı.

**Taban yalnız iki yerde durur ve ikisi de ayrı bir soruyu cevaplar:**
kullanılabilir limit limiti aşmış kartta sıfırdır ("eksi harcayabilirsiniz"
diye bir şey yok), ekstre borcu da negatif olmaz — ekstre "bu ay ne kadar
ödemeliyim"in cevabıdır. Ekstrenin **devri** ise kırpılmaz: geçen dönemden
kalan alacaklı bakiye bu dönemin ekstresinden düşer, yoksa kartında parası olan
kullanıcıdan borçlu olmadığı bir tutar istenirdi.

Ekstre dönemi önceki kesim gününün ertesi ile seçilen kesim günü arasındadır.
Önceki devir, dönem harcamaları, kesime kadar ödemeler ve kesim sonrası ödemeler
owner-scoped SQL toplamlarından alınır; Domain `Open`, `Paid` veya `Overdue`
durumunu seçilen `asOf` tarihinde üretir. Kalıcı bir ekstre snapshot'ı olmadığı
için geçmiş hareket düzeltmelerinde iki veri kaynağı uzlaşmazlığı oluşmaz.

`InstallmentPlan` ile `InstallmentItem` gelecekteki niyeti saklar; rapora doğrudan
girmez. Gerçekleştirme sırasında item'ın charge bağlantısı ile yeni
`CreditCardCharge` aynı `SaveChangesAsync` transaction'ında yazılır. Owner ve
`ClientRequestId` üzerindeki unique index aynı mobil retry'ın ikinci planı kalıcı
hale getirmesini engeller. Eşzamanlı aynı istek yarışında database constraint son
kapıdır; kullanıcı dostu conflict/retry eşlemesi ileride sertleştirilebilir.

Flutter finans feature'ı aşağıdaki bağımlılık yönünü korur:

```text
FinancePage → FinanceController → FinanceRepository → authenticated ApiClient
                                      ↓
                               açık Dart DTO'ları
```

Para JSON number'a çevrilmeden string tutulur. Form kontrolleri erken kullanıcı
geri bildirimi sağlar; sahiplik, limit, borç, sınıflandırma ve taksit matematiğinde
son otorite backend'dir.

## Kapsam boyutu

Şahıs şirketinde kasa ile cep hukuken ayrılmadığı için para tek havuzda yaşar;
kapsam o havuzu bölmez, yalnız gelir/gider raporlarını böler (ADR 0013).
`TransactionScope` iki değerlidir: `Business = 1`, `Personal = 2`. Üçüncü bir
"bilinmiyor" değeri **yoktur** — boyut boş bir veritabanına eklendi, yorumlanacak
bir geçmiş olmadığı için belirsizliği temsil edecek bir değere de ihtiyaç yok.

Kapsamı **zorunlu** taşıyanlar ve ortak ölçütü — gelir/gider raporunu etkileyen
ya da etkileyecek kayıt üreten her model:

| Model | Neden taşır |
|---|---|
| `BudgetTransaction` | Gelir/gider satırının kendisi |
| `CreditCardCharge` | Kart harcaması gideri anında tanır |
| `MonthlyBudget` | Sınırın hangi tarafa konduğunu söyler |
| `InstallmentPlan` | Gerçekleşen her item bir kart harcaması üretir |
| `RecurringTransaction` | Gerçekleşen her occurrence hareket ya da harcama üretir |
| `RecurringTransactionOccurrence` | Planın kapsamının üretim anındaki kopyası |
| `DebtAgreement` | Açılışı gider ya da gelir yazar |

Kapsam **taşımayanlar**: `Transfer` ve `CreditCardPayment`. İkisi de gelir/gider
raporuna sıfır etki eder (ADR 0002, ADR 0003); kapsam sormak, cevabı hiçbir yerde
kullanılmayan bir soru sormak olurdu.

`Account`, `Category` ve `CreditCard` **nullable** bir `DefaultScope` taşır. Boş
olması meşrudur ve eksik veri değildir: tek hesabıyla her şeyi yöneten esnaf için
kapsam kategoriden türer. Boş bırakmak "kapsamı bilmiyorum" değil, "bu kaynak
kapsamı belirlemiyor" demektir.

### Taraf kuralı (ADR 0020)

Kaydın tarafı sunucuda **tek bir yerde** bulunur (`TransactionScopeResolution`)
ve kural her oluşturma yolunda aynıdır. 8 Ekim 2026'ya kadar burada bir zincir
vardı (açık seçim → hesabın/kartın etiketi → kategorinin varsayılanı); hesabın
etiketi kategoriyi eziyor, aynı olay girildiği ekrana göre farklı yazılıyordu.

```text
kategori tek taraflıysa      → o taraf (çelişen açık seçim reddedilir)
kategori iki tarafa açıksa   → girişin bağlamı
                             → yoksa kullanıcının açık seçimi
                             → yoksa hesabın/kartın etiketi
                             → yoksa: işletmesi olmayan kullanıcıda Şahsi,
                                      işletmesi olan kullanıcıda ret
```

- **Kategori kaydın alabileceği tarafları belirler.** Etiketi doluysa kaydın
  tarafı odur; boşsa kategori iki tarafa açıktır. Kategorisi olmayan kayıt
  (nakit borç) iki tarafa açık kategori gibi davranır.
- **Hesabın ve kartın etiketi paranın tarafını söyler**, kaydın tarafını
  belirlemez: yalnız iki tarafa açık kategoride, seçim gelmediğinde ön değerdir.
  Dükkân kasasından yapılan market alışverişi şahsi giderdir.
- **Bağlamı olan giriş tek bir tarafa aittir** (`ResolveInContext`): POS satışı,
  gün sonu, POS komisyonu, yatış kesintisi ve cari borçlandırma her zaman
  işletme yazılır; hesabın etiketine bakılmaz. Kasa farkının tarafını kategorisi
  söyler.
- **Çelişen açık seçim reddedilir**, sessizce düzeltilmez: istek kategorinin izin
  vermediği ya da bağlamla çelişen bir taraf taşıyorsa `*.scope_conflict` döner.
  Bağlamı olan girişte öbür tarafa özel kategori de aynı kodla reddedilir.
- **Sunucu taraf uydurmaz.** Hiçbir işaret yoksa `*.scope_unresolved` döner.
  İşletmesi olmayan kullanıcıda taraf sorulmadığı için bu durumda kayıt şahsi
  yazılır; profil yalnız bu son adımda okunur.

Hata kodları özelliğe göredir (`transactions`, `budgets`, `credit_cards`,
`recurring`, `debt`, `obligations`, `imports`, `counterparties`,
`pos_settlements`, `pos_deposits`, `day_closes`); her biri `scope_unresolved` ve
`scope_conflict` taşır. Vergi kaydı bu kuralın dışındadır (ADR 0018 İ9).

Bütçenin bir hesabı yoktur; tarafını kategori söyler, iki tarafa açıksa seçilir.
Aşama 06 Grup 7'ye kadar istemci bu halkayı hiç göstermiyordu: kategorisinin
varsayılanı olmayan işletme kullanıcısında istek `budgets.scope_unresolved` ile
reddediliyor ve ekranda sunucunun İngilizce cümlesi görünüyordu. Zincir artık
formda önizleniyor ve çözülemediğinde **istek gitmeden** söyleniyor.

Bütçe **kategori + kapsam çiftini** sınırlar ama tekil indeksi kapsam
taşımaz: bir kategorinin bir ayda tek bütçesi olur ve o bütçe tek bir tarafı
sınırlar. İkiye bölmek (indekse kapsamı eklemek) bilinçli olarak
**yapılmadı** — bunun yerine satır hangi tarafı sınırladığını yazıyor, çünkü
sessiz bir yarım toplam, olmayan bir ikinci limitten daha yanıltıcıydı. CSV
içe aktarmada ilk halka hiç dolmaz — dosyada kapsam kolonu yok — kalan iki halka
aynen işler.

### İşletme kimliği ve iki kategori seti

Kaydolurken tek bir soru sorulur: işletmeniz var mı. Cevap `UserProfile`
tablosunda, kullanıcı başına tek satırda durur — cihazda değil, çünkü uygulamayı
silip yeniden kuran ya da ikinci cihazdan giren kullanıcı işletme sahibi olmayı
kaybetmemeli. Profili olmayan kullanıcı "işletmesi yok" sayılır; bu bir varsayım
değil, sorunun sorulmadığı hâlin doğru cevabıdır.

Cevap **hiçbir özelliği kapatmaz.** Yalnız iki şeyi belirler: hangi varsayılan
kategori setiyle başlanacağı ve kapsam boyutunun arayüzde görünüp
görünmeyeceği. İşletmesi olmayan kullanıcı için kapsam gerçek bir soru
değildir — her kaydı şahsidir — ve ona bir anahtar göstermek, cevabı belli olan
bir soruyu her ekranda tekrar sormak olurdu.

Setler kalemlerin **tarafını** kurar ve taraf bağlayıcıdır (ADR 0020): tek
taraflı kategorideki kayıt o tarafa yazılır. Kişisel setin tamamı `Şahsi`.
İşletme seti üç parçalıdır: işletme kalemleri (`İşletme`), patronun gündelik
hayatı için derli toplu bir şahsi alt küme (`Şahsi`) ve **iki tarafa açık** üç
kalem (`SGK ve vergi ödemesi`, `Faiz ve finansman gideri`, `Sigorta`). Esnafın
market alışverişi de aynı uygulamaya giriyor (ADR 0013); yalnız işletme
kalemleri koymak, kullanıcıyı ilk şahsi harcamasında kategori uydurmaya zorlardı.

**Ad tarafı söyler** (ADR 0020 İ8). Çift hâlinde duran kalemlerin hangi tarafa
ait olduğu adından anlaşılır: `İşyeri kirası` / `Ev kirası ve aidat`, `İşyeri
faturaları` / `Ev faturaları`. Adı iki tarafta aynı anlama gelen kalem iki
tarafa açıktır; o üçü tek taraflı kalsaydı kural şahsi kredinin faizini ya
işletmeye yazar ya reddederdi. Personele yemek ve yol `Personel giderleri`ne
girer; `Yeme-içme` şahsi kalır.

**Kategorinin tarafı yalnız genişler** (İ6). Tek taraflı kategori her zaman iki
tarafa açılabilir. Daraltmak ya da çevirmek yalnız öbür tarafta iptal edilmemiş
kayıt, plan ve bütçe yoksa mümkündür (`ICategoryUsageReader`); aksi hâlde istek
`categories.scope_in_use` ile reddedilir. POS'un satış ya da komisyon kategorisi
olarak kullanım işletme tarafı sayılır. Kategori taşıyan yeni bir kayıt türü
`EfCategoryUsageReader`'a eklenir. Yazılmış kayıt hiçbir durumda yeniden
yorumlanmaz.

**Kullanıcının açtığı kategori**: işletmesi olan kullanıcıda taraf verilmezse
iki tarafa açıktır; işletmesi olmayan kullanıcıda `Şahsi` yazılır (İ12).

Set **yalnız hiç kategorisi olmayan kullanıcıya bir kez** uygulanır. Cevabını
sonradan değiştiren kullanıcının kategorileri değişmez: o noktada liste artık
kullanıcınındır ve sildiği bir kategoriyi geri getirmek silme eylemini anlamsız
kılardı. Bu yüzden cevap kayıt anında yazılır — ilk kategori okuması setin hangi
olacağını o satırdan öğrenir.

**Ödeme yöntemi kategori değildir**: "Satış geliri (kart)" gibi bir kalem
açılmaz, tahsilatın kartla mı nakit mi olduğu hesaptan bellidir. Bir test set
adlarında ödeme yöntemi kelimelerini arıyor.

### Bölünen ve bölünmeyen

Kapsam **raporu böler, parayı bölmez**. Hesap bakiyesi, kart borcu ve net varlık
kapsam filtresinden etkilenmez; bunlar tek havuzun tutarıdır ve kullanıcının
cebindeki para kapsam anahtarının konumuna göre değişmez.

Kapsam filtresi alan okuma modelleri ve **almayanlar**:

| Okuma | Kapsam filtresi | Neden |
|---|---|---|
| Aylık rapor gelir/gider ve kategori dağılımı | **Alır** | Bölünen şey budur |
| Aylık rapordaki hesap bakiyeleri | Almaz | Kasadaki para tek havuz |
| Gelişmiş rapor dönem karşılaştırması, nakit akışı, bütçe sapması | **Alır** | Gelir/gider tarafı |
| Gelişmiş rapor net varlık, hesap ve kart dağılımı | Almaz | Tek havuz; filtreye takılsaydı "ne kadar param var" sorusunun aynı anda iki doğru cevabı olurdu |
| Birleşik feed | **Alır**, tek SQL sorgusunda | Geçmişin bir tarafını okumak |
| Planlanan görünüm | **Alır**, her kaynağın kendi sorgusunda | Aynı gerekçe |
| Yaklaşan ödemeler | Almaz | Ödenecek para tek havuzdan çıkar; anahtarın konumu neyi ödeyeceğini değiştirmez |

**Kapsam filtresi kapsamsız satırları da eler.** Transfer, kart ödemesi ve kart
ekstresi kapsam taşımaz; ikisini birden her iki kapsamda göstermek, kullanıcı
tarafları karşılaştırdığında aynı para hareketini iki kez saydırırdı. Bu yüzden
iki tarafın toplamı, filtresiz okumanın toplamından küçüktür ve olması gereken
budur.

### Gelir/gider kalemlerinin tek listesi

Bir kayıt ya ekonomik olayı tanır ya ödemeyi taşır (ADR 0014). **Tanıyan
kayıtların listesi tek yerdedir:** `RecognizedItems`
(`src/BusinessFinance.Infrastructure/Reports/`). Sekiz kaynağı `UNION ALL` ile
tek şekle indirir (gün, yön, kapsam, kategori, tutar):

| Kaynak | Yön | Gün |
|---|---|---|
| Hesaptan gelir/gider (`BudgetTransaction`; yatışın kesintisi dahil) | Kaydın türü | İşlem günü |
| Kart harcaması | Gider | Harcama günü |
| Gider ya da gelir kaynaklı borcun açılışı | Borçta gider, alacakta gelir | Başlangıç günü |
| Ödenen taksidin faiz payı | Borçta gider, alacakta gelir | Ödeme günü |
| Cari borçlandırma | Alacakta gelir, borçta gider | Borçlandırma günü |
| Tek seferlik alacak/borç | Alacakta gelir, borçta gider | Doğduğu gün |
| POS satışı (brüt) | Gelir | Tahsil günü |
| POS komisyonu (satışta ve kartla tahsilde) | Gider | Tahsil günü |

Aylık raporun toplamı, kapsam kırılımı ve kategori dağılımı, dönem
karşılaştırması, nakit akışı eğilimi, Bütçeler listesi ve bütçe sapması **hep
bu listeyi** gruplu tek sorguyla okur. Önceden her okuma kaynakları kendi
sayıyordu ve sessizce ayrışmışlardı: bütçe listesi tek seferlik borcu ve POS
komisyonunu saymıyor, iki bütçe okuması faizi saymıyor, eğilim borç açılışını
ve faizi kapsamla süzmüyordu. Yeni bir tanıma yolu `RecognizedItems`'a eklenir
ve bütün okumalar onu aynı anda görür. Taşıyan kayıtların listesi
`AccountMovements` içindedir.

Faiz gideri kalıcı bir hareket üretmez; kategorisi kanonik adıyla bulunur.
Kullanıcı kategoriyi yeniden adlandırdıysa faiz toplamda kalır, dağılımda ve
bütçede görünmez (bilinen sınır; aşama belgesinde).

Bütçe ilerlemesi kapsama duyarlıdır: harcama kategoriyle değil **kategori +
kapsam çiftiyle** okunur (`RecognizedItems.ExpenseByCategoryAndScopeAsync`);
aynı kategori hem işletme hem şahsi harcama tutabildiği için, ikisini birden
saymak kullanıcının koymadığı bir sınırı aşılmış gösterirdi.

**Bütçenin harcaması, raporda o kategorinin o kapsamdaki gideridir** (kullanıcı
kararı, 6 Ekim 2026). Bütçeler listesi ve bütçe sapması aynı fonksiyonu
çağırır; kategori dağılımı aynı listeyi okur. Üçünün aynı kategoriye aynı
sayıyı vermesi `MoneyFoundation_BudgetSpendingIsTheCategoryExpenseOfItsScope`
ile korunur. Yalnız hesap hareketlerini gören bellek içi
`MonthlyBudget.CalculateProgress` kaldırıldı: uygulama kodunda çağrılmıyordu ve
kuralı eksik anlatıyordu.

### Plan kapsamı gerçekleşmede yeniden türetilmez

Tekrarlayan plan ve taksit planının ürettiği kayıt kapsamını **plandan** alır.
`RecurringTransactionOccurrence` kapsamı üretim anında plandan kopyalar — tutar,
tür ve açıklama gibi. Kopya olmasının ikinci bir faydası var: planlanan
projection kapsamı bir join olmadan SQL'de filtreleyebilir. Kapsamı gerçekleşme
anında yeniden türetmek, aynı planın farklı aylarda farklı kapsam üretmesi
demekti.

### İstemcide kapsam: tek anahtar, düzeltilebilir çip

Kapsam denetimi Flutter tarafında **tek** yerdedir: `ScopeController`
(`lib/core/presentation/scope_controller.dart`). İki şeyi tutar — anahtarın
konumu (`Hepsi · İşletme · Şahsi`) ve onboarding cevabı. Sekme başına ayrı
filtre yoktur (ADR 0013); bölünen ekranlar aynı denetimi dinler ve konum
değişince kendilerini yeniden okur.

Denetim iki dar bağımlılık alır: cihaz deposu (`ScopeStore`, uygulamada
`ScopePreferences` — `flutter_secure_storage`, `ReceiptPreferences` ile aynı
gerekçe) ve profili okuyan tek fonksiyon. Onboarding cevabının **kaynağı
sunucudur**; cihazdaki kopya yalnız sunucu okunamadığında boyutun sessizce
kaybolmasını engeller. Profil isteği düşerse en son bilinen cevap geçerli kalır:
"hayır" varsaymak, işletme sahibinin boyutunu bir ağ hatasına kurban ederdi.

Oturum kapanınca seçim ve cevap **unutulur** (`forget`); aynı cihazdan giren
ikinci kullanıcı birincisinin anahtar konumunu devralmaz. Bağlama işi
kompozisyon kökündedir (`BusinessFinanceApp`): kimliği ve kapsamı birlikte
tanıması gereken tek yer orasıdır.

Kapsam **`FinancialDataChanges`'e bağlanmaz**. O sinyal "veri değişti" der;
anahtar veriyi değiştirmez, aynı veriye başka bir soru sorar. Oraya bağlansaydı
her kapsam dokunuşu, kapsamdan etkilenmeyen ekranları (hesaplar, kartlar) da
boşuna yeniden yükletirdi.

Bölünen ekranların başlığında aktif kapsam yazılıdır (`İşlemler · İşletme`);
bölünmeyen bölümler (net varlık, hesap bakiyeleri) filtre açıkken **toplam
gösterdiklerini yazar**. Sessizce aynı kalan bir sayı, filtrelenmiş sanılır ve
kullanıcı iki tarafı toplamaya çalışır.

**Formdaki çip kuralın önizlemesidir.** Kararın sahibi sunucudur
(`TransactionScopeResolution`); form aynı kuralı (`previewResolvedScope`:
kategori → bağlam → açık seçim → kaynağın etiketi) yalnız **gösterebilmek** için
uygular ve gösterdiği değeri gönderir. Tek taraflı kategoride çip çizilmez,
yerine bir bilgi satırı gelir (`Şahsi · kategoriden`, `AppScopeSection`); form,
sunucunun reddedeceği bir tarafı göndermez. Kart harcaması, taksit planı ve
tekrarlayan plan formları da aynı bölümü taşır. Tarafı sabit olan ekranlar
taraf sormaz ve yalnız kullanabilecekleri kategorileri listeler: POS ve gün
sonu işletmeye özel ve iki tarafa açık kategorileri, cari formu aynısını,
`Kendime aldım` şahsiye özel ve iki tarafa açık giderleri. Çip boş dursaydı
kullanıcı kaydın hangi tarafa
yazıldığını ancak listeye düştükten sonra görürdü. Taraf bulunamazsa form
sunucuya gitmeden durur ve alanın yanında söyler — sunucu da reddederdi
(`*.scope_unresolved`), ama hata kullanıcının düzeltebileceği yerde görünmeli.
Kapsam boyutu görünmeyen kullanıcıda alan hiç çizilmez ve istek kapsam
göndermez; sunucu kategoriden türetir.

### Ayın iki tarafı: özet ekranının hero metriği

Kapsam varken tek bir "net" hangi neti sorduğunu söylemiyordu. Aylık rapor bu
yüzden filtresiz okunduğunda **kırılım** da döndürür: işletme ve şahsi tarafın
gelir/gider/net tabloları ayrı ayrı (`scopeBreakdown`). İki tarafın toplamı
raporun kendi toplamına eşittir — gelir/gider üreten her kayıt tam olarak bir
kapsam taşır ve üçüncü bir kova yoktur.

Kırılım **sunucudan hazır gelir** çünkü istemci finansal toplamı ikinci kez
hesaplamaz. "İşletme neti" ile "şahsi net" bir çıkarma değil, ayrı ayrı
toplanmış iki tablodur; istemci çıkarsaydı ekrandaki sayı sunucununkiyle
tutmayabilirdi.

Aylık rapor ayrıca ayın giderini önceki ayla karşılaştırır
(`expenseComparison`, 22 Kasım 2026): içinde bulunulan ay önceki ayın **aynı
gününe kadar** olan gideriyle (Türkiye günü, `LocalDay`), geçmiş ay iki tam
ayla. Gider aynı `RecognizedItems` listesinden ve aynı kapsamla okunur; fark
sunucudadır. Önceki ayda gider yoksa ya da ileri bir ay okunuyorsa alan boştur.

Kırılım **yalnız filtresiz okumada** döner. Kapsam verilmişse rapor zaten tek
tarafı anlatıyordur; kırılım göndermek dışlanan tarafı sıfır gösterip "o
tarafta hiç hareket yok" dedirtirdi.

Toplamlar `SUM` yerine kapsama göre `GROUP BY` ile okunur; sorgu sayısı
değişmez (en fazla iki satır döner ve toplam onların toplamıdır). Kırılımı
ikinci bir tur sorguyla almak, özet ekranının ilk isteğini iki katına
çıkarırdı.

Ekranda üç sayı durur: **işletme neti**, **şahsi net** ve **bu ayın neti**
(hero). Üçüncüsü ilk ikisinin toplamıdır ve nakit hareketi değildir — kart
harcaması harcandığı gün gider yazılır, ödendiği gün değil. Şahsi tarafın adı
sayının yönüne göre değişmez: eskiden eksi ayda `Şahsi çekim` yazıyordu;
tasarım teslimiyle (27 Eylül 2026) tek ad `Şahsi net` oldu, yön işaretten ve
renkten okunur. **"Kâr" kelimesi hiçbir yerde kullanılmaz** —
muhasebe kârı satılan malın maliyetini ister ve ürün sınırının dışındadır.

Kapsam boyutu görünmeyen kullanıcıda ekran bugünkü davranışını korur: tek `Bu
ayın neti`. Bir taraf seçiliyken hero o tarafın netini adıyla gösterir.

## Cari hesap: karşı taraf ve açık bakiye

> Aşama 02 ve Aşama 03 Grup 2 — domain, kalıcılık, vade bazlı bakiye
> projection'ı, borç modelinin bağlanması ve **yazma yolu + feed + raporlar**.

Karşı taraf (`Counterparty`) müşteri, tedarikçi ya da ikisi birden. **Ayrı tip
yok:** mahalle esnafında aynı kişi hem alıcı hem satıcıdır ve ikiye bölmek
"Ahmet'le hesabım ne?" sorusunu cevapsız bırakırdı. Yön kaydın kendisinde durur.
Tutulan alanlar ad ve kullanıcının kendi notu; adres, vergi numarası ve telefon
Aşama 02'nin kapsamı dışında.

İki hareket türü ADR 0014'ü birebir uygular:

| Kayıt | Tanır | Taşır | Kategori | Kapsam | Vade |
|---|---|---|---|---|---|
| `CounterpartyCharge` | **Gelir/gider** | Hayır | **Zorunlu** | **Zorunlu** | İsteğe bağlı |
| `CounterpartyPayment` | Hayır | **Hesap bakiyesi** | Yok | Yok | Yok |

`DebtDirection` yeniden kullanılıyor çünkü sorduğu soru aynı: yükümlülük kimin
üzerinde. Borçlandırmada yön kategorinin türünü **belirler** — alacak doğuran
kayıt gelir kategorisi, borç doğuran kayıt gider kategorisi ister. Yön ile
kategori birbirini tutmazsa kayıt raporun yanlış tarafına düşerdi, o yüzden
tutmaması bir hata değil, reddedilen bir istek.

Tahsilatın kategori ve kapsam taşımaması ikisi de bilinçli ve bir test alanların
sonradan eklenmediğini koruyor: kategori "ne satıldı" sorusunu cevaplar ve o
soru borçlandırmada sorulmuştur; kapsam gelir/gider raporunu böler ve tahsilat
o rapora hiç girmez (ADR 0013). Kart ödemesinin ikisini de taşımamasıyla aynı
yapı.

**Cari bakiye kalıcı kolon değildir.** `CounterpartyBalance` hareketlerden
hesaplar: iki taraf ayrı ayrı durur (`Receivable`, `Payable`) ve `Net` ikisini
tek cümleye indirir. İptal edilmiş hareket hiç sayılmaz. **Fazla tahsilat
kırpılmaz**: eksiye düşen taraf, karşı tarafın bizde alacağı olduğu anlamına
gelir ve gerçektir — sıfıra çekmek kullanıcının parasını ekranda yok ederdi.
Kart tarafı Aşama 06 Grup 5'te aynı cevaba getirildi; ürün artık bu soruya tek
yerde tek cevap veriyor.

Pasifleştirme yeni iş yapmayı durdurur, geçmişi silmez: **pasif karşı tarafa
yeni borçlandırma yazılamaz, tahsilat yazılabilir.** Aksi hâlde artık iş
yapılmayan bir müşterinin kalan borcu kapatılamaz hâle gelirdi.

#### Cari bakiye okuma modeli

Bakiye üç tabloda duran hareketlerden okunur; `ICounterpartyRepository`
(Application portu) iki soru sorar ve ikisi de aynı projeksiyondan çıkar:
karşı taraf başına liste (`ListBalancesAsync`) ve tek karşı taraf
(`FindBalanceAsync`). Dönen `CounterpartyBalanceSummary` kimliği ve iki tarafı
birlikte taşır; `Net` ikisini tek cümleye, `IsSettled` "kapanmış cari mi"
sorusuna indirir.

Projection sorgulanan `asOfDate` değerini de alır ve her iki yönü
`Overdue*` / `NotOverdue*` olarak ayırır. Gecikme kalıcı kolon değildir:
yalnız iptal edilmemiş, vadesi sorgu tarihinden eski borçlandırmalar gecikmiş
sayılır. Tahsilat ve ödemeler tek bir borçlandırmaya bağlanmadığı için
deterministik mahsup kuralı **önce vadesi geçmiş hareketi kapatır**; gecikmiş
tutar `max(0, gecikmiş borçlandırmalar − o yöndeki bütün ödemeler)` olur.
Vadesi girilmemiş ve ileri vadeli kalan, `NotOverdue*` tarafındadır.

**Liste tek SQL ifadesidir.** Toplamlar karşı tarafın satırının içinde
ilişkili alt sorgular olarak durur; filtre (`All`/`Open`/`Settled`, aktiflik)
ve sıralama da veritabanında çalışır. Kişi başına ayrı bir toplam sorgusu,
elli kayıtlık bir listede yüzün üzerinde sorgu demek olurdu — ölçü
`CounterpartyBalances_ComeFromOneQueryAndStayInsideTheOwner` testiyle
sabitlendi (53 karşı taraf, tek okuma komutu).

**Sıfır bakiyeli karşı taraf listeden düşmez**, yalnız ayrı okunur: hesabın
kapanmış olması o kişiyle iş yapılmadığı anlamına gelmez. Eksi bakiye
(fazla tahsilat) **kapanmış sayılmaz** — hâlâ konuşulacak bir para vardır.

Kalıcılıkta sahiplik izolasyonu foreign key'in kendisindedir: hareketler
karşı tarafa `(UserId, CounterpartyId) → (UserId, Id)` ile bağlanır, yani
başka kullanıcının karşı tarafına yazılan bir hareket veritabanı seviyesinde
reddedilir. `(UserId, Name)` tekil indeksi aynı kişinin iki kez oluşmasını
engeller. Tahsilat tablosunda **kategori ve kapsam kolonu hiç yoktur**;
yokluğu migration testiyle korunuyor.

`AddObligationsAndCounterpartyDueDates` migration'ı mevcut cari geçmiş için
`DueDate` kolonunu **nullable ve varsayılansız** ekler; geçmiş satırların vadesi
bilinmediği için bir tarih uydurulmaz. Aynı adımda boş doğan `Obligations` ve
`ObligationSettlements` tabloları Grup 1 modelini kalıcılaştırır. Yükümlülük
kategoriye ve isteğe bağlı karşı tarafa, settlement hesaba ve yükümlülüğe
`(UserId, Id)` bileşik anahtarlarıyla bağlanır. `(UserId, ObligationId)` tekil
indeksi bir yükümlülüğün en fazla bir nakit kapanışı olmasını veritabanında da
korur. Bu checkpoint yalnız kalıcılığı kurar; yükümlülük endpoint'i henüz yoktur.

#### Taksitli sözleşme de aynı karşı tarafa bağlı

`DebtAgreement` karşı tarafın **adını taşımayı bıraktı**, kimliğine bağlandı
(`CounterpartyId`, aynı composite foreign key deseni). Ad tek yerde,
`Counterparty` kaydında yaşıyor; ikinci bir kopya, karşı taraf yeniden
adlandırıldığında sözleşmeyi eski adla bırakırdı. Okuma yolları (birleşik
feed, planlanan görünüm, fiş yinelenme araması, dışa aktarma) adı karşı
taraftan **join ile** alır; feed yine tek SQL sorgusudur.

Sözleşme açarken kullanıcı ad yazar: sunucu karşı tarafı **bulur ya da
kurar** ve iki adımlı bir akışa zorlamaz. Yeni karşı taraf, sözleşmeyle
**aynı kaydetme sınırında** yazılır; ayrı kaydetmek, sözleşme doğrulamada
düştüğünde ortada sahipsiz bir karşı taraf bırakırdı.

Aynı kişinin iki kaynağı birbirini toplamaz: net varlık taksitli sözleşmenin
**kalan anaparasını** sayar (ADR 0010), açık cari kendi projection'ında
durur. Cari borçlandırmanın gelir/gider raporuna ve feed'e katılması Grup
5'in işi; bugün oraya girmiyor.

Yedek dosyası **adı taşımaya devam ediyor**, kimliği değil: karşı taraf
tabloları şemaya kendi sürümüyle (v7) girecek. Geri yükleme addan karşı
tarafı yeniden kurar ve aynı ad tek kayıt olur.

**Ad tekliği tek kuraldır ve uygulamanın hesapladığı anahtara dayanır**
(`NameKeys`; kişilerde 8 Ekim 2026, beş kayıt türünde 9 Ekim 2026). Kişi,
hesap, kredi kartı, kategori ve POS `NameKey` kolonu taşır; anahtarda **yalnız
harfler ve rakamlar** kalır. Harf büyüklüğü, boşluk ve noktalama ad farkı
değildir (dört i harfi tek harftir): "İş Bankası", "İŞ BANKASI", "işbankası"
ve "İş-Bankası." tek addır. Bundan fazlası yapılmaz: "Örnek" ile "Ornek",
"Koç" ile "Koc", "Ahmet" ile "Ahmed" ayrı adlardır; ayırt edici ek ("İş
Bankası Şahsi", "İş Bankası 4512") başka addır. Hiç harf ya da rakam taşımayan
adın anahtarı kendi karakterleridir. Anahtar ikili karşılaştırılır
(`Latin1_General_100_BIN2`); veritabanının harf kuralı Türkçe İ/i ve I/ı
çiftlerini ayrı saydığı için teklik ona bırakılamazdı. "Bu ad zaten var"
denetimi ve veritabanındaki teklik **aynı kolonu** okur:
`UX_Accounts_UserId_NameKey`, `UX_CreditCards_UserId_NameKey`,
`UX_Categories_UserId_Type_NameKey` (kategoride teklik türle birlikte),
`UX_PosDefinitions_UserId_NameKey` (POS'ta daha önce hiç teklik yoktu) ve
`UX_Counterparties_UserId_NameKey`. Farklı listeler ayrıdır: hesap ile kart
aynı adı taşıyabilir. Pasif kayıt adını tutar. Yalnız yazımı değişen ad
anahtarı değiştirmez (`NameKeys.AfterRename`), bu yüzden yazım düzeltmek
serbesttir ve "bu ad var mı?" yalnız anahtar değişince sorulur. Kural
sıkılaşmadan önce açılmış aynı adlı kayıtlar birleştirilmez; ikincisi
kimliğiyle ayrılan bir anahtar taşır (`KeepApartFromSameName`; yükseltme
`AddNameKeys` ve geri yükleme uygular). `AddNameKeys` kişilerin anahtarını da
yeni kurala göre yeniden hesaplar (eski kural boşluğu sayıyordu).

Belgeden okunan satıcının kişilerle eşleşmesi ayrı ve **daha hoşgörülü** bir
kuraldır (`CounterpartyNameMatcher`), çünkü sonucu bir öneridir: aynı ad
(Türkçe harf, noktalama, sondaki şirket unvanı ve boşluk farkı sayılmaz);
biri öbürünün içinde, kelimeler bitişik ve aynı sırada (tek kelimelik ad
yalnız uzun adın ilk kelimesiyse); ya da yeterince uzun tek bir kelimede tek
harflik yazım farkı. En iyi düzeyde birden çok aday varsa kimse önerilmez;
pasif kişi önerilmez.

#### Cari hareket nereye girer

| Kayıt | Gelir/gider | Kasa | Bütçe | Net varlık | Feed |
|---|---|---|---|---|---|
| `CounterpartyCharge` (alacak) | **+gelir** | — | — | **+alacak** | `counterparty-charge` |
| `CounterpartyCharge` (borç) | **+gider** | — | **+harcama** | **+borç** | `counterparty-charge` |
| `CounterpartyPayment` | — | **±tutar** | — | bakiyeyi kapatır | `counterparty-settlement` |

Aylık rapor, dönem karşılaştırması, nakit akışı eğilimi, kategori dağılımı ve
bütçe ilerlemesi borçlandırmayı sayar; tahsilat hiçbirine girmez. Kasa
bakiyesi bunun tersi: yalnız tahsilatı görür. **Aynı satış iki kez
sayılmasın diye bölünme bu.**

Net varlıkta açık cari, taksitli sözleşmeyle aynı iki kovaya girer
(`receivableDebt` / `payableDebt`): sordukları soru aynı — ne alacağım var,
ne borcum. İki kaynak birbirini toplamaz; sözleşme kendi kalan anaparasını
(ADR 0010), cari kendi hareketlerini sayar.

Feed sekiz yazma modelini tek `UNION ALL` sorgusunda birleştirmeye devam
ediyor. Cari hareketin iki türü de **iptal edilebilir**: her biri tek başına
duran bir kayıttır, geri dönüşü olmayan bir planın sonucu değil.

Cari borçlandırma artık isteğe bağlı vade taşır. Bu vade cari listedeki gecikme
ayrımını besler; ortak planlanan projection'a katılması Aşama 03 Grup 4'ün
işidir ve bu checkpoint'te erkenden eklenmemiştir.

#### İstemci: `features/counterparties/`

> **Kalktı (23 Kasım 2026, ADR 0022 Faz 8).** İstemci `features/debt_book/`
> altındadır (liste, kişi sayfası, kayıt sayfası, yeni kayıt, `Kapananlar`);
> aşağısı geçmiştir. Kişinin hareketleri yine birleşik akıştan okunur.

Liste (bakiyeye göre sıralı, `Tümü / Açık hesap / Kapanmış` filtresi) ve
ayrıntı ekranı **tek controller** paylaşır: ayrıntıdan alınan bir tahsilat
listedeki bakiyeyi de değiştirir ve iki ayrı controller aynı yazımdan sonra
birbirini tazelemek zorunda kalırdı.

Liste sorgu tarihini API'ye gönderir; gecikmiş alacak/borç saat ikonlu ve açık
metinli rozetle görünür, renk tek başına anlam taşımaz. Ayrıntı kartı toplamın
altında vadesi geçmiş ve vadesi geçmemiş/vadesiz tutarı ayrı satırlarda gösterir.
Borçlandırma formundaki vade isteğe bağlıdır ve işlem tarihinden önce seçilemez.

Ayrıntı üç bloğu birlikte gösterir — açık cari bakiyesi, hareket geçmişi ve
varsa taksitli sözleşmeler — ama **hiçbiri diğerinin toplamına karışmaz**.
Geçmiş, ikinci bir okuma modelinden değil **birleşik feed'den** gelir
(`GET /api/v1/financial-activities?counterpartyId=…`): aynı hareketi iki
yerden okumak iki farklı sıralama ve iki farklı iptal kuralı demek olurdu.
Filtre, o kişiyle yapılmış **taksitli sözleşmenin** hareketlerini de
getirir; kullanıcı tek soru sorar, cevabı iki listeye bölünmez.

Formlar kayıt türünün kuralını yüzeyde tekrar eder: borçlandırma formu
**hesap sormaz** (para el değiştirmiyor), tahsilat formu **kategori ve
kapsam sormaz** (gelir/gider üretmiyor). Tahsilat alanı açık bakiyeyle dolu
açılır ama kilitli değildir — kısmi tahsilat kuraldır, istisna değil.
`FinancialDataChanges` yeni bir hedef aldı (`counterparties`): kişi
listesini değiştiren yazım yalnız onu, para yazan hareket ise gider/kasa
hedeflerini de yükseltir.

## Tek borç modeli (ADR 0021, dalga 1)

> Aşama 06.3 Grup 8 "Cari, borç ve alacak", dalga 1 (birleşme). Ekran, uçlar,
> istek/cevap sözleşmeleri, akış türleri ve yedek biçimi değişmedi.

Tek ödemeli yükümlülük ile taksitli borç planı artık **tek kayıttır**: `Debt`.
Plan borcun kimliği değil ayarıdır (`PlanKind`: `Single = 1`, `Installments = 2`).
Aşağıdaki iki bölüm ("Tek seferlik yükümlülük", "Borç ve alacak") davranışı
anlatmaya devam eder; değişen kalıcılıktır.

| Sınıf | Tablo | İçerik |
|---|---|---|
| `Debt` | `Debts` | Yön, kapsam, anapara ve toplam, oran, kaynak (`SourceType`), açılış hesabı ya da kategori, başlangıç ve ilk vade, plan, taksit sayısı, açıklama, giriş anı, iptal. Karşı taraf **boş olabilir** (elektrik faturası) |
| `DebtScheduleItem` | `DebtScheduleItems` | Vade kalemi: sıra, tutar, anapara/faiz payı (eski kalemlerde boş), vade. Ödeme alanı yoktur |
| `DebtPayment` | `DebtPayments` | Borcun ödemesi ya da tahsilatı: hesap, tutar, gün, an, kartla tahsilde POS kaydı, iptal. **Taşır**, tanımaz |
| `DebtPaymentAllocation` | `DebtPaymentAllocations` | Ödemenin hangi kalemi ne kadar kapattığı |

- **Kimlikler korunur.** Yükümlülüğün kimliği borcun kimliğidir ve tek kalemi
  de aynı kimliği taşır; kapanışın kimliği ödemenin kimliğidir; taksidin
  kimliği hem kalemin hem o taksidin ödemesinin kimliğidir. Gün sonunun
  saydığı kayıtlar (`DayCloseCountedRecords`, FK'siz) ve akıştaki satır
  kimlikleri bu yüzden birleşmeden etkilenmedi.
- **Dalga 1'de bir kalem tek ödemeyle, tam tutarla kapanır.**
  `UX_DebtPaymentAllocations_UserId_ScheduleItemId` ikinci kapanışı (eşzamanlı
  yazarı da) durdurur; taksitte ödemenin kimliği taksidinki olduğu için ikinci
  yazar birincil anahtara da çarpar. Dalga 2'nin kısmi ödemesi bu teklik
  indeksini kaldırır.
- **Giriş anı:** tek ödemeli borçta `CreatedAtUtc` oluşturma anıdır (uygulamanın
  saati); taksitli borçta boş gelir ve `EntryTimestamp` kayıtta yazar. Kolon
  gerçek bir alandır ve yalnız boşsa yazılır. Açılışı bilinmeyen eski borçta boş
  kalır, uydurulmaz.
- **Okumalar dalga 1'de uyum görünümlerinden okur** (`Debts/DebtViews.cs`):
  `Obligations`, `ObligationSettlements`, `DebtAgreements`, `DebtInstallments`
  `BusinessFinanceDbContext` üzerinde salt okunur `IQueryable`'lardır ve dört
  tabloyu eski iki biçimde verir; yazma `Debts` üzerindendir. Taksit görünümü
  her kalem için tek satır verir (iptal edilmemiş ödeme sol birleşimle
  bağlanır). Bu görünümler dalga 2'de okumalar tek modele geçince kalkar.
- Ödemeden borca kaskad yoktur (`Restrict`): SQL Server tahsis tablosuna iki
  kaskad yolunu kabul etmez; borç zaten silinmez, iptal edilir.
- Yükseltme `MergeObligationsAndDebtAgreements` migration'ıdır: yeni tablolar
  kurulur, eski dört tablonun verisi kimlikleriyle kopyalanır, eskiler en son
  düşer; `Down` ters kopyadır.

**Dalga 2a — kapanışın modeli** (`AddDebtPartialPaymentsAndPlans`). Domain
dalga 2'nin davranışlarını taşır; uçları dalga 2c'de açılır, ekran ve sözleşme
bu adımda değişmez.

- **Plan üç seçenektir:** `Single`, `Installments`, `None` (vade isteğe bağlı;
  `FirstDueDate` ve kalemin `DueDate`'i boş olabilir).
- **Kapanış türü:** `DebtPayment.Kind` `Payment` (para taşır) ya da `Discount`
  (bedeli düşürür, para yok). Ödemenin yeri tam olarak birdir: hesap (POS'la
  tahsil dahil) ya da kredi kartı (yalnız borçta); indirimin yeri yoktur
  (`CK_DebtPayments_Source`).
- **`Debt.Pay`** tutarı en eski açık kalemden başlayarak kalemlere böler ve
  kalanı aşamaz (`DebtAmountExceedsRemainingException`). Faizli borçta yalnız
  tam taksitler ödenir ve plan değişmez. **`ApplyDiscount`** yalnız kayıtlı mal
  ya da hizmet borcunda, aynı sırayla. **`ReversePayment`** yalnız kendi
  kapattığını açar. **`ChangePlan`** geçerli kalemleri `IsSuperseded` yapar
  (`PlanRevision` artar) ve kalanı yeni kalemlere böler; eski plana yapılmış
  ödeme geri alınırsa tutarı yeni planın ilk açık kalemine eklenir.
- **Kalan** geçerli plandaki kalemlerin açık tutarıdır; yerine plan gelmiş
  kalem kalana girmez.
- **Eşzamanlılık:** `Debt.Revision` her değişiklikte artan bir eşzamanlılık
  belirtecidir; kalan denetimi ile yazma aynı satırda sınanır. Tahsisin kalem
  başına tekliği kalktı (bir kalemi birden çok kapanış kapatır).
- **Uygulamadan önceki borç:** `IsCarriedOver` kaynağı (`SourceType`) bilir
  ama hesap ve kategori taşımaz; açılışı para ya da gelir/gider yazmaz.
  Açılışı bilinmeyen eski borçtan (`Unrecorded`) ayrıdır (`CK_Debts_Source`).
- Eski uçların davranışı aynıdır: yükümlülük kapanışı kalanı tek ödemeyle
  kapatır, eski taksit ucu taksidin kimliğiyle tam tutarı öder.

**Dalga 2b — okumalar kapanışlardan** (`Debts/DebtViews.cs`). Okumalar artık
"taksit başına tek ödeme" varsaymaz; iki görünümden okur:

- **`Payments`** (`DebtPaymentRows`): iptal edilmemiş her kapanış tek satır;
  hesabı ya da kartı, POS bağı ve içindeki faiz payıyla (ayrımı olmayan eski
  kalemde boş, faizsizde sıfır). Hesap hareketleri (`AccountMovements`), faiz
  geliri/gideri (`RecognizedItems`; kartla ödenen faizli taksitte de), akıştaki
  taksit ödemesi satırı ve işlem sonrası hareket bulma buradan okur. Eski
  taksit ödemesinin kimliği taksidinki olduğu için akış kimlikleri değişmedi.
- **`OpenItems`** (`DebtOpenItems`): iptal edilmemiş borçların geçerli plandaki
  kalemleri, açık tutarı ve açık anaparasıyla. Planlananlar (vadesi olan açık
  kalem, açık tutarıyla) buradan okur; planı olmayan borcun planlanacak günü
  yoktur.
- **Kalan** kapanışlardan hesaplanır: yükümlülük satırı `RemainingAmount` ve
  indirim düşülmüş `RecognizedAmount` taşır. Fatura açık mı sorusu "kapanış var
  mı" değil "kalan sıfırdan büyük mü"dür (liste, planlananlar, kişinin bekleyen
  faturaları). Net varlık o güne kadarki ödemeleri ve bütün indirimleri düşer;
  kalan anapara, kapanışların anapara payı düşülerek bulunur.
- **İndirim** gelir ya da gideri borcun açıldığı gün azaltır (açılış ve fatura
  tanıması bedel − indirim yazar). Uygulamadan önceki borç tanınmaz.
- **Kartla ödeme** hesabı oynatmaz; kart borcunun merkezi toplamı (`CardDebt`)
  onu okur. Kart ekstresi ve net varlıktaki kart borcu dalga 2c'de, kartla
  ödemenin ucuyla birlikte eklenir.
- İptal edilmiş taksitli borç okumalarda yoktur.

**Dalga 2c — uçlar, cari, akış ve yedek.** Borç kendi uçlarıyla kapanır
(`Application/Debts/DebtClosingUseCases.cs`): ödeme (hesap, kart ya da POS),
indirim, geri alma, plan değişikliği ve iptal; istek kimliği aynı kapanışı
döner, eşzamanlı yazma borcun `Revision` belirteciyle reddedilir. Sözleşme
`debt-api-contract.md`.

- **Liste** (`DebtBook`, `EfDebtBookReader`): açık borçlar ve kişilerin
  carileri bölümlere ayrılır (gecikmiş · yaklaşan · vadesiz); toplamlar
  sunucudandır. Cari ayrı satırdır, borçla birleştirilmez.
- **Cari gecikmesi** (`Counterparties/CounterpartyAging.cs`): ödemeler en eski
  alımı kapatır; gecikme ve sıradaki vade bu sıradan çıkar. Bakiye sorgusu tek
  ifadedir, gecikme listelenen kişilerin alımlarını bir kez okuyan ikinci
  sorgudur (kişi başına sorgu yok).
- **Cari indirim ve devir**: `CounterpartyChargeDiscount` alımın bedelini
  düşürür (tanıma, bakiye, gecikme, net varlık, işlem sonrası bakiye aynı
  tabloyu okur); kişinin `OpeningReceivable/OpeningPayable` alanları gelir
  yazmayan devreden bakiyedir ve gecikmede en eski kalemdir.
- **Kart**: kartla ödenen borç kart borcunun harcama tarafındadır
  (`CardDebt.ChargeRows`); ekstre, net varlıktaki kart borcu ve planlanan ekstre
  onu okur.
- **Akış**: yeni tür yok. Kartla ödeme var olan türlerle (`obligation-settlement`,
  `debt-payment`) ve kart kaynağıyla yazılır; kişisiz borç left join'le görünür;
  açılış satırları indirim düşülmüş bedeli yazar; devreden borcun açılış satırı
  yoktur. `Obligations` görünümü devredilmiş tek ödemeli borcu içermez
  (kategorisi yoktur ve tanımaz); kapanış satırı borca doğrudan bağlanır.
- **Yedek v13** borcu durumuyla taşır (kalemler, kapanışlar, dağılım) ve
  `Debt.Restore` ile değişmezlerini denetleyerek kurar; işlem yeniden
  oynatılmaz, çünkü plan değişikliğinin anı tutulmuyor.

## Tek seferlik yükümlülük

> Aşama 03, Grup 1–7 — Domain modeli, kalıcılık, kanonik planlanan projection,
> ödenmemiş fatura, settlement akışları ve yedek şeması v8 uygulanmıştır.

Ödenmemiş tek seferlik fatura artık tekrarlayan plan kavramına sokulmadan
temsil edilebilir. Model ADR 0014'ün ayrımını iki ayrı kayıtla korur:

| Kayıt | Tanır | Taşır | Kategori | Kapsam | Hesap |
|---|---|---|---|---|---|
| `Obligation` | Yöne göre gelir/gider | Hayır | **Zorunlu** | **Zorunlu** | Yok |
| `ObligationSettlement` | Hayır | **Hesap bakiyesi** | Yok | Yok | **Zorunlu** |

`DebtDirection.Payable` gider, `Receivable` gelir tanır. Yönle çelişen kategori
reddedilir. Karşı taraf isteğe bağlıdır; elektrik faturası kaydetmek için cari
hesap açma zorunluluğu yoktur. Karşı taraf verilirse aynı kullanıcıya ait ve
aktif olmalıdır.

Durum ikinci bir değişebilir gerçek olarak tutulmaz: `Open`, `Settled` ve
`Cancelled`, settlement ve iptal alanlarından hesaplanır. **Gecikme durum
değeri değildir**; `IsOverdueOn(asOfDate)` açık kayıt için vade ile sorgu
tarihini karşılaştırır. Vade bugün geçmişte veya gelecekte olabilir, fakat
düzenleme tarihinden önce olamaz. Düzenleme tarihi de sistemin UTC kayıt
zamanından ileri olamaz.

Kapanış aggregate üzerinde idempotenttir. İlk `Settle` çağrısı tek
`ObligationSettlement` üretir; sonraki çağrılar aynı hareketi döndürür ve ikinci
nakit etkisi oluşturmaz. Settlement yükümlülüğün tutarını ve yönünü aynen alır:
tahsilat hesabı artırır, ödeme azaltır. İptal, yükümlülükle varsa settlement'ı
birlikte UTC zaman damgasıyla iptal eder; finansal geçmiş fiziksel silinmez.

Yükümlülük ve kapanışı tek borç modelinin tablolarında (`Debts`,
`DebtScheduleItems`, `DebtPayments`, `DebtPaymentAllocations`) owner-scoped
bileşik ilişkilerle kalıcıdır; kalem başına tahsis tekliği iki stale yazarın
ikinci kapanışı oluşturmasını engeller (yukarıdaki "Tek borç modeli"). Açık yükümlülükler planlanan görünümde kategori ve
isteğe bağlı karşı tarafla tek SQL projection'ında okunur. `Open`, gecikme,
`readiness` ve `attentionCode` saklanmaz: iptal/settlement varlığı ile sorgu
tarihinden türetilir. Settlement oluştuğu anda satır hem kanonik görünümden hem
onun daraltılmış yaklaşan ödemeler görünümünden düşer.

> **23 Kasım 2026 (ADR 0022 Faz 8):** `/api/v1/obligations` uçları ve
> `Application/Obligations` katmanı kalktı; tek ödemeli kayıt `Debt`
> kullanım durumlarından (`CreateDebtUseCase`, `RecordDebtPaymentUseCase`,
> `CancelDebtUseCase`) yazılır. Aşağısı geçmiştir; okuma görünümü
> (`DebtViews.Obligations`) ve planlanan türler yerinde.

`CreateObligationUseCase` current user'ı oturumdan alır; kategori, isteğe bağlı
aktif karşı taraf ve kapsam zincirini doğruladıktan sonra aggregate'i yazar.
`POST /api/v1/obligations` açılan kaydı gerçekleşen hareket feed'ine
`obligation` türüyle, raporlara ve net varlığa düzenleme tarihinde katar. Hesap
tablosuna yazmadığı için kasa bakiyesi değişmez.

`GET /api/v1/obligations?asOfDate=...` durum ve gecikmeyi sorgu tarihinde
türetir. `POST /api/v1/obligations/{id}/settlement` current user'ın aktif ve
aynı para birimindeki hesabını çözer; tek settlement'ı yazar. Nakit etkisi hesap
bakiyesi, rapor bakiyeleri ve `obligation-settlement` feed satırında görünür;
kategori/kapsam taşımadığı için aylık gelir-gider ikinci kez değişmez.

**Sunucunun günü Türkiye günüdür** (`LocalDay`; 9 Ekim 2026, 12 Ekim 2026'da
değişti). Sunucu anı UTC tutar; Türkiye'de gece yarısından 03:00'e kadar
kullanıcının "bugün"ü UTC gününden bir gün ileridedir. "Gün gelecekte olamaz"
denetimi UTC günüyle yapıldığı için o saatlerde bugünün tarihiyle kasa sayımı,
gün sonu, POS tahsilatı, POS yatışı, yükümlülük, yükümlülüğün kapanışı ve
tasarruf hedefine katkı reddediliyordu. İlk çözüm UTC gününe bir gün pay
tanıyordu; pay gece sorununu kapattı ama günün her saatinde yarının tarihini de
kabul etti. Gün artık Türkiye saatiyle hesaplanır (`LocalDay.Today`, sabit
UTC+3; Türkiye 2016'dan beri yaz saati uygulamıyor): pay yoktur, yarının tarihi
reddedilir. Yalnız **gün** buradan okunur; kayıt anları, oturum süreleri ve
giriş sırası UTC kalır. Sunucunun "bugün"ü okuduğu her yer aynı kuralı kullanır:
yazma denetimleri, gecikme rozetleri, varsayılan `asOfDate` ve liste
pencereleri. `GET /api/v1/cash-counts/today` isteğe bağlı `date` alır (cihazın
günü; sunucunun gününden en çok bir gün gerideyse kullanılır, ilerideyse ya da
daha gerideyse sunucunun günü). Uygulama başka bir saat dilimine açılırsa
değişecek tek yer `LocalDay`'dir.

### Kasa (Aşama 06.3 Kasa K1, 1 Aralık 2026)

Kasa ayrı bir kayıt türü değildir, **hesaptaki bir işarettir**
(`Account.IsCashRegister`; Kasa D1-a): kullanıcı başına en çok bir tane, yalnız
etkin ve şahsi olmayan nakit hesap (Domain invariant'ı, SQL'de
`CK_Accounts_CashRegister` ve süzgeçli tekil indeks). Başkası işaretlenince
eskisinin işareti aynı işlemde önce kalkar (`ICashRegisterRepository.RunInTransactionAsync`;
tekil indeks sırayı zorunlu kılar); pasife alınan hesabın işareti düşer;
kasa şahsi yapılamaz (`cash_register.personal_account`). Kurulum (KY2)
`POST /api/v1/cash-register`: var olan hesabı işaretler ya da `Kasa` adlı
nakit hesabı açılış tutarıyla açıp işaretler (işletmesi olanda `İşletme`).

Kasanın sayımı kapsam sormaz (D3): işletmesi olan kullanıcıda `İşletme`,
olmayanda `Şahsi`; çelişen açık seçim `cash_counts.scope_conflict`. Başka nakit
hesabın sayımı eski zinciri (istek → hesabın etiketi) izler, işletmesi
olmayanda `Şahsi`ye düşer. Fark kaydının kapsamı kategoriden, iki kapsama
açıkta sayımdan gelir (D5).

İki okuma projection'dır, kalıcı tablo yoktur ve istemci tutar hesaplamaz:

- `GET /api/v1/cash-register/overview` — kasada olması gereken ve bugünün
  sayım kartı (`GetCashCountTodayUseCase`'in aynısı), son yedi günün kapanış
  bakiyeleri (`AccountMovements`'tan günlere bölünmüş tek sorgu), günlerin gün
  sonu ve sayım durumu, bugünün gün sonu adımı (yazılan + sayılan),
  bankadan gelecek para (yoldaki tahsilatlar POS adı, bankası ve ödeyen
  kişiyle; son yatış). Kasa yoksa kurulumun adayları döner.
- `GET /api/v1/cash-register/days?month=yyyy-MM` — ayın gün sonları kapattığı
  güne göre toplanmış ve kartlı tarafı POS'lara bölünmüş, kasanın sayımları
  (fark sayım anının gözleminden; farkı açıklayan kaydın türü: gelir, gider,
  `Kendime aldım`) ve ayın kutuları.

POS'un bankası (`PosDefinition.BankKey`, nullable) uygulamanın banka
listesindeki anahtardır; yalnız logo içindir, paraya dokunmaz.

Özetin gün sonu adımı günün toplamını (`total` = nakit + kart) ve ana gün
sonunun Z numarasını (`zNumber`) da taşır (K2): adım kutusu `₺10.620 · Z 3143`
yazar, istemci toplamaz. Hesaplar okuması (`GET /api/v1/accounts/overview`)
satırda `isCashRegister` taşır.

**Flutter (K2):** Kasa sayfası tek okumayla kurulur (`CashCountController`
→ `CashRepository.loadOverview`); Günler kendi denetleyicisiyle ayı okur
(`CashDaysController`). DTO'lar `cash_register_models.dart`'ta açık
sınıflardır. Kasa kurulmamışsa sayfa kurulumdur; gün sonu paneli kasasızken
kurulumu ayrı sayfada açar. Kasa işaretini değiştiren her yol
`accountsChanged` yükseltir, o da Kasa'yı yeniler.

**Kayıt ileri güne yazılmaz** (kullanıcı kararı, 12 Ekim 2026): olmuş olan
kayıt, olacak olan plandır. Kayıt üreten her yol günü bugünden ileri olan
isteği reddeder: gelir/gider, kart harcaması ve ödemesi, transfer, cari
borçlandırma ve tahsilat/ödeme, borç başlangıcı ve taksit ödemesi, iki
tekrarlayan gerçekleştirme ucu, kart taksidi gerçekleştirme ve banka ekstresi.
Denetim **Application** katmanındadır (kullanım durumunda), aggregate'te değil:
eski yedekteki ileri tarihli kayıt geri yüklenebilmelidir ve geri yükleme
aggregate'i doğrudan kurar. Eski ileri tarihli kayıtlar değişmez ve günü gelene
kadar bakiyeye girer; bakiye okumalarına tarih sınırı konmadı. Vade, plan
başlangıcı, ilk taksit tarihi ve hedef tarihi ileride olabilir. Tekrarlayan
kalem ve borç taksidi vadesinden önce **ödeme günüyle** gerçekleşir; kart
taksidi kendi gününe yazılır ve günü gelmeden gerçekleşmez.

**Yükümlülük iptal edilebilir** (`CancelObligationUseCase`, `DELETE
/api/v1/obligations/{id}`; 9 Ekim 2026). Aggregate iptali zaten biliyordu
(`Obligation.Cancel` kapanışını da iptal eder) ama uç yoktu; iki kez yazılan
bir fatura düzeltilemiyordu. İptal bir bütündür: tanınan gelir/gider, kapanışın
hesaba etkisi ve kartla tahsilde yoldaki POS kaydı tek `SaveChanges` ile düşer.
Kapanışın tek başına geri alınması yoktur. Cari tahsilatın iptaliyle aynı iki
kilit uygulanır: POS kaydı bir yatışa bağlıysa `obligations.deposit_locked`,
kapanış ya da POS kaydı bir gün sonunda sayıldıysa
`obligations.day_close_counted`. Okuma tarafında yeni bir şey yoktur: bütün
toplamlar iptal edilmiş yükümlülüğü ve kapanışı zaten eliyordu.

**Kişiye bağlı yükümlülük cari bakiyeye girmez** (Aşama 06.3 C3–C4, 9 Ekim
2026; bir okuma kuralıdır, yazılmış kayıt ve yedek değişmez). Kişi yükümlülüğün
bilgisidir; yükümlülük yalnız kendi kapanışıyla kapanır. Cari bakiye yalnız
cari hareketlerden (`CounterpartyCharge`, `CounterpartyPayment`) oluşur. Değişen
üç okuma: kişinin bakiyesi (`EfCounterpartyRepository.ProjectBalances`; gecikmiş
tutar da yalnız borçlandırmalardan), işlem sonrası açık bakiye
(`CounterpartyNet`) ve yükümlülük ile kapanışının ayrıntısı
(`EfFinancialActivityRepository`: cari satırı dönmez). Eskiden açık yükümlülük
bakiyeye katılıyordu ve aynı borç hem cari `Ödeme` ile hem yükümlülüğün
kapanışıyla iki kez ödenebiliyordu. Kişinin cevabı açık yükümlülüklerin
toplamını iki ayrı alanda bilgi olarak taşıyordu; bu alanlar 23 Kasım 2026'da
kalktı (kişi sayfası kayıtları kendi satırlarında gösterir). `receivable`,
`payable`, `net`, `isSettled` ve `balance=open` süzgeci tek ödemeli kaydı
içermez. Net varlık ve planlanan görünüm onu kendi tablosundan okur.

Profildeki `hasCounterpartyLedger` işareti 23 Kasım 2026'da kalktı: `Cari
hesap` menüsü yoktur, cari `Borç ve alacak`ın `İşletme` görünümüdür.

## Gün sonu kasa sayımı

> Aşama 04, Grup 2 — yalnız **Domain** katmanı uygulanmıştır. EF modeli,
> migration ve yazma yolu Grup 4'te, kasa sayımını ve POS tahsilatını SQL'den
> okuması gereken ilk grupla birlikte eklenecektir.

`CashCount` bir para hareketi **değil, bir gözlemdir**: hesap bakiyesine
dokunmaz, gelir/gider yazmaz ve tek başına hiçbir rapora girmez. Kasadaki para
zaten oradaydı; sayması onu değiştirmez.

**Beklenen tutar kaynak gerçek olarak saklanmaz.** Günün açık sayımının
farkı `DifferenceFrom(expectedBalance)` ile, sayım okunduğu anda hesap bakiyesi
projection'ından türetilir. Bu, bakiyenin kalıcı kolon olmama gerekçesinin
aynısıdır: fark kaydın yanına yazılsaydı, sonradan iptal edilen bir hareket
bakiyeyi değiştirdiği anda o sayı sessizce yanlışa dönerdi. Aynı sayım, bir
hareket iptal edildikten sonra **farklı bir fark verir** — doğru davranış budur.

**Sayım anının gözlemi ayrıca tutulur** (`ExpectedAtCount`, 27 Eylül 2026,
`AddCashCountExpectedSnapshot`). Kasa ekranının `Son sayımlar` listesi her
sayımın yanında "o gün uygulama ne diyordu" sorusunu cevaplar; bu bir türetme
değil, sayılan tutar gibi o anda yapılmış bir **gözlemdir** ve sonradan
değişmemesi gerekir. Kaynak gerçek olmadığı için hiçbir hesap onu okumaz:
bakiye, rapor ve düzeltme tutarı yine canlı projection'dan gelir. Kolon
nullable'dır; bu migration'dan önceki sayımlarda boştur ve bugünkü bakiyeden
doldurulmaz (olmamış bir geçmiş uydurmak olurdu). Farkı kaydedilmiş günün
sayımı da bu gözlemi okur: düzeltme bakiyeyi sayılana oturttuğu için canlı
fark sıfırdır, kullanıcının kaydettiği fark ise sayım anındaki tutardır.

`CashCountDifference` yönü anlamıyla taşır: fazla çıkan nakit gelir, eksik
çıkan nakit gider tarafındadır. Tutarı `Money`'ye çevirirken işaret düşer,
çünkü yönü `TransactionType` taşır. Dengede fark yoktur: `RecognizedType`
sorulursa hata verir ve sıfır tutarlı bir düzeltme kaydı yazılamaz.

Sayılan tutar `Money` **değildir**: sıfır meşrudur, kasası boşalan esnaf da
sayım yapar. Negatif sayım reddedilir — kasada eksi nakit bulunmaz.

**Fark otomatik düzeltme hareketi üretmez.** Sayım hatasını gerçek bir para
hareketi gibi yazmak, olmamış bir gideri kayda geçirmek olurdu. Düzeltme
ikinci ve ayrı bir eylemdir: kullanıcı açıkça onaylarsa `RecordAdjustment`
tek bir `BudgetTransaction` kimliğini bağlar. Çağrı idempotenttir (aynı
kimlikle tekrar ikinci kayıt üretmez) ve farklı bir kimlikle ikinci düzeltme
reddedilir — bir sayımın iki düzeltmesi olamaz.

**Aynı gün ve aynı hesap için ikinci sayım öncekini iptal eder, üzerine
yazmaz** (`SupersedeWith`). Eski gözlem gerçekten yapılmıştı ve iptal edilmiş
hâliyle kalır. Başka bir günün ya da başka bir hesabın sayımı önceki sayımı
kapatamaz.

Yalnız **kullanıcının kendi, aktif ve nakit** hesabı sayılır: banka bakiyesi
elle sayılmaz, sayım fiziksel bir gözlemdir. Kapsam sayım anında sabitlenir ve
düzeltme anında yeniden türetilmez; aksi hâlde aynı sayım iki farklı günde iki
farklı kapsam üretebilirdi (tekrarlayan planın kapsamında verilen kararın
aynısı).

## POS tahsilatı ve yoldaki para

> Aşama 04, Grup 3–4 — Domain, kalıcılık, hesap bakiyesi, net varlık ve
> gelir/gider raporunda tanıma; Grup 7 — yazma uçları ve ekranlar; Grup 8 —
> birleşik feed ve yedek v9. **Tamamı uygulanmıştır.**

`PosSettlement` ADR 0015'in kaydıdır ve **kredi kartı değildir**: `CreditCard`
borçlandığın karttır, bu ise tahsilat aracıdır. İkisi aynı kelimeyle anıldığı
sürece "kartla 800 lira aldım" cümlesi borç olarak kaydediliyordu.

ADR 0014'ün ayrımı burada tek kaydın **iki anına** düşer:

| An | Tanır | Taşır |
|---|---|---|
| Tahsilat günü | Gelir **brüt** tutar kadar, komisyon ayrı gider | Hesap bakiyesi kıpırdamaz |
| Geçiş günü | Hiçbir gelir/gider yazılmaz | Hesap **net** tutar kadar artar |

`SignedAccountEffect` geçiş gerçekleşene kadar sıfırdır; para henüz bankada
değildir. Tahsilat hesaba **yalnız bir yatışla** geçer (aşağıda "POS yatışı");
tahsilatı yatışsız "hesaba geçti" yapan bir yol yoktur.

**Komisyon brüt tutardan ayrı okunur ve ona eklenmez.** Net tutarı gelir olarak
yazmak, kullanıcının gerçekten kestiği faturayı küçültür ve komisyonu görünmez
bir gidere çevirirdi; dekonttaki işlem ücretinde öğrenilen dersin aynısı.
Komisyon `Money` değildir çünkü **sıfır meşrudur** — her kartta komisyon
kesilmez. Komisyon ile gider kategorisi birlikte bulunur ya da birlikte
bulunmaz; komisyonun tamamı brütü yiyemez, yoksa hesaba hiçbir şey geçmezdi.

**Komisyon oranı saklanmaz, paradan çözülür** (`CommissionRate`). Bu ADR
0009'un aynı kararıdır: oran ve tutar ayrı ayrı saklansaydı ikisi ayrı ayrı
düzenlenebilir ve sessizce çelişirdi. Kullanıcı oran girdiğinde
`CommissionFromRate` onu tutara çevirir; yuvarlama para tarafında yapılır,
çünkü hesaba geçecek olan paradır.

Para **banka hesabına** geçer: kasa bir kart ödemesi alamaz. Satış bir gelir
kategorisi ister; POS tahsilatı bir satışı tanır.

### POS tanımı (Aşama 06.3 Grup 4, ADR 0019 T4)

`PosDefinition` kullanıcının bir kez girdiği ayardır: ad, paranın geçeceği
banka hesabı, satış kategorisi, varsayılan komisyon oranı, komisyon kategorisi
(oran sıfırdan büyükse zorunlu), geçiş günü ve iş günü seçeneği. **Para
hareketi üretmez**; yalnız tahsilatı doldurur. Yemek kartı ayrı bir özellik
değil, kendi oranı ve süresi olan bir tanımdır.

- Tahsilat isteği `posDefinitionId` taşıyabilir; boş bırakılan alanlar (hesap,
  satış kategorisi, komisyon, komisyon kategorisi, beklenen gün) tanımdan dolar,
  açıkça gönderilen alan tanımı ezer. Tanımsız istekte hesap, kategori ve
  beklenen gün zorunludur (`pos_settlements.details_required`); sunucu
  uydurmaz.
- Oran **tanımda** saklanır, tahsilatta saklanmaz: tahsilat tutarı taşır ve
  oran ondan çözülür (ADR 0009). Tanım sonradan değişse de yazılmış tahsilat
  yazıldığı tutarla kalır.
- Beklenen gün `PosDefinition.ExpectedTransferDate` ile hesaplanır. İş günü
  seçeneği açıksa süre hafta içi günlerle sayılır ve sonuç hafta sonuna düşmez
  (cuma satışının ertesi günü pazartesidir); tatil takvimi yoktur.
- Önizleme (`GET /api/v1/pos-definitions/{id}/preview`) komisyonu, neti ve
  beklenen günü tahsilatı yazan kuralla aynı yerden döner; istemci parayı
  kendisi hesaplamaz.
- **Ana POS** (`IsDefault`): tahsilat formunda seçili gelen POS. Kullanıcı
  başına en çok bir tanedir ve bu, işareti koyan use case'te korunur (öncekinin
  işareti aynı `SaveChanges`'te kalkar). İlk eklenen POS kendiliğinden ana POS
  olur; pasife alınan POS işaretini kaybeder ve pasif POS seçilemez.
- `PosSettlement.PosDefinitionId` nullable'dır: tanımlardan önce yazılmış ve
  tanımsız girilen tahsilatın hangi POS'tan geldiği bilinmiyor ve uydurulmaz.
  Tahsilatı olan tanım silinemez (`409 pos_definitions.has_settlements`),
  pasife alınır; pasif tanımla yeni tahsilat yazılamaz.
- POS adı kullanıcı başına tektir (`409 pos_definitions.duplicate_name`;
  9 Ekim 2026). Kural öbür adlı kayıtlarla aynıdır (`NameKeys`): harf
  büyüklüğü, boşluk ve noktalama ad farkı değildir; pasif POS adını tutar.

`PosTransitBalance` yoldaki parayı verir: geçişi gerçekleşmemiş tahsilatların
**net** toplamı. Kalıcı kolon değildir ve bir hesap türü de değildir (ADR
0015). İptal edilmiş ve geçmiş tahsilatlar sayılmaz — ilki hiç olmadı, ikincisi
artık hesabın kendi bakiyesinde duruyor; ikisini de saymak aynı parayı iki
yerde göstermek olurdu. Brüt toplamak da bankanın kestiği komisyonu
kullanıcının cebinde sayardı.

### POS yatışı (ADR 0019 T5; Aşama 06.3 Grup 5, uygulandı)

`PosDeposit` bankanın POS parasını hesaba yatırdığı andır: **bir ya da birkaç**
yoldaki tahsilatı tek para hareketiyle kapatır. Yatış **taşır** (ADR 0014):
hesap bakiyesini değiştirir, gelir yazmaz — satış tahsilat gününde tanındı.

- **Yatan tutar kullanıcının girdiği sayıdır** (`DepositedAmount`): bankanın
  gerçekten yatırdığı tutar. Beklenen tutar (kapatılan tahsilatların net
  toplamı) kolon değildir; yatan ile kesintinin toplamıdır.
- **Eksik yatan kısım kesintidir** ve sıradan bir giderdir: aynı hesaptan,
  yatış günü, tam fark kadar bir `BudgetTransaction`. Yatış onu kimliğiyle
  taşır (`DeductionTransactionId`). Raporlara, bütçeye ve dışa aktarıma ikinci
  bir kaynak açılmaz. Hesaba tahsilatların neti girer, kesinti gideri çıkar;
  farkı tam olarak yatan tutardır.
- **Fazla yatan tutar reddedilir**: fazlası gelir değil, fazla yazılmış
  komisyondur; gelir yazmak satışı şişirirdi.
- **Bir yatış tek hesaba düşer**; farklı POS'ların aynı hesaba geçen
  tahsilatları birlikte kapatılabilir. Yatış günü kapattığı hiçbir tahsilattan
  önce ve gelecekte olamaz.
- **Kesinti kategorisi**: açık seçim → seçilen tahsilatların POS'undaki
  komisyon kategorisi (POS'u yoksa tahsilatın kendi komisyon kategorisi), tek
  aday varsa. Aday yoksa ya da birden çoksa sunucu seçmez
  (`pos_deposits.deduction_category_required`). **Kesintinin kapsamı** her
  zaman işletmedir (ADR 0020 T2): kapatılan tahsilatların ve hesabın etiketine
  bakılmaz; şahsi kategori ya da şahsi istek `pos_deposits.scope_conflict` ile
  reddedilir.
- **Geri alma** (`Revert`) üç şeyi birlikte yapar: tahsilatlar yola döner,
  kesinti gideri iptal olur, yatış iptal damgası alır. Kayıt silinmez.
- **Yatışa bağlı tahsilat iptal edilemez** (`409 pos_settlements.deposit_locked`);
  önce yatış geri alınır. Kesinti gideri de tek başına iptal edilemez
  (`transactions.cancel_origin_locked`): iptal edilseydi yatış, hesaba gerçekte
  geçmemiş bir tutarı geçmiş gösterirdi.
- Yatış isteği `clientRequestId` ile idempotenttir (`RequestScopedId`, amaç
  `pos-deposit`): aynı istek ilk yatışı döner.

`PosSettlement.TransferredOn` kalır, ama artık **yatışın gününün kopyasıdır**:
tahsilat yatışa `(UserId, PosDepositId, TransferredOn)` üçlü foreign key'iyle
bağlanır ve SQL kopyanın ayrışmasına izin vermez. Kopya, tarihe göre okuyan
sorguların (bakiye, net varlık, günlük akış, raporlar) yatış tablosuna
birleşmeden çalışmasını sağlar; bu sorgular yatış gelirken değişmedi.
`PosSettlements.Version` (rowversion) aynı tahsilat için yarışan yatış ile
iptalden yalnız birinin yazılmasını sağlar.

### Kartla tahsil (ADR 0019 T5; Aşama 06.3 Grup 5 teslim 3/3)

Müşteri veresiye borcunu ya da tek seferlik alacağı POS'tan kartla öderse
kayıt **var olan `PosSettlement`'ın ikinci türüdür** (`Kind`: `Sale` |
`Collection`). Tahsil türü satışın yolunu paylaşır (komisyon, yolda bekleme,
yatış) ama **gelir tanımaz**: gelir kategorisi yoktur (`CategoryId` boş),
kapsamı yalnız komisyonun kapsamıdır (komisyon yoksa boş). Komisyon satıştaki
kuralla tahsil günü gider yazılır (Grup 5 açılış kararı 1).

`CounterpartyPayment.PosSettlementId` ve `ObligationSettlement.PosSettlementId`
tahsilatı bu kayda bağlar (filtreli tekil indeks: bir tahsil kaydı tek
tahsilata aittir). Bağlıyken tahsilatın **hesap etkisi sıfırdır**: cari ya da
alacak o gün brüt tutarla kapanır, para hesaba yatışla ve net olarak girer.
Böylece yoldaki para, net varlık, yatış, işlem sonrası bakiye ve gün sonu
listesi **tek kaynaktan iki kaynaklı** olur (İ6); ayrı bir tablo seçilseydi her
biri ikinci kaynağı ayrıca öğrenmek zorundaydı.

Kuralın uygulandığı yerler: gelir okuyan rapor, trend ve bütçe sorguları
`Kind = Sale` ile süzer (komisyon iki türde de giderdir);
`AccountMovements`, raporun hesap başına toplamları ve Kasa'nın günlük akışı
bağlı tahsilatı saymaz; akışta `pos-sale` satırları tahsili göstermez, cari
tahsilat ve yükümlülük kapanışı satırı POS alanlarını taşır; POS listesi,
yatış ayrıntısı ve gün sonu listesi kişinin adını `CardCollectionPayers`'tan
okur. Kurulum `CardCollectionBuilder`'dadır (POS'tan dolum, kapsam zinciri
hesabın etiketi → komisyon kategorisi; sunucu kapsam uydurmaz).

İptal bir bütündür: cari tahsilatın iptali tahsil kaydını da iptal eder; para
yatışla geçtiyse önce yatış geri alınır (`counterparty_payments.deposit_locked`),
gün sonunda sayıldıysa önce gün sonu. Tahsil kaydı Kasa'dan tek başına iptal
edilemez (`pos_settlements.collection_locked`). Yükümlülük kapanışının geri
alma ucu yoktur; kartla kapanış da bugün düzeltilemez (nakitte de böyle).

**İkinci liste kalktı (6 Ekim 2026):** raporun hesap başına bakiye toplamları
ve Kasa'nın günlük akışı önceden `AccountMovements`'tan ayrı yazılmıştı ve
kartla tahsil süzgeci üç yerde tekrarlanıyordu. Dördü de artık aynı listeyi
okur; süzgeç tek yerdedir.

### Gün sonu (ADR 0019 T1–T2; Aşama 06.3 Grup 5, backend uygulandı)

Gün sonu **yeni bir finansal kayıt türü değildir** (İ3): nakit satış kasaya
sıradan bir gelir (`BudgetTransaction`), her POS'un kartlı satışı sıradan bir
POS tahsilatı (`PosSettlement`) olur. İkisi de raporlara, bütçeye, bakiyeye ve
İşlemler'e başka her gelir ve tahsilat gibi girer.

`DayClose` bu kayıtları birbirine bağlayan **kimliktir** ve **tutar taşımaz**:
kapatılan gün, isteğe bağlı aralık başı ve Z numarası, "ek gün sonu" işareti ve
geri alma damgası. Rapor, net, bütçe, bakiye ve akış onu okumaz; cevapladığı üç
soru "hangi kayıtlar birlikte doğdu", "gün kapatıldı mı" ve "hangi Z ile"dir.
Gelir ve tahsilat ona nullable `DayCloseId` ile bağlanır. ADR 0019'un reddettiği
"ayrı `DailyClose` tablosu" Z toplamı, not ve durum taşıyan bir ikinci kaynaktı;
tutar taşımayan kimlik o reddin dışındadır (kullanıcı kararı, 4 Ekim 2026).

- **Hesap tek yerdedir** (`DayClosePlan`): önizleme ve kayıt aynı planı kurar.
  Yazılan nakit = nakit − işaretli nakit kayıtlar; yazılan kart = kart −
  işaretli kartlı kayıtlar (İ2: aynı satış iki kez gelir sayılmaz).
- **Her taraf kendi tutarından**: nakit ya da bir POS satırı yalnız kendi
  tutarı yazıldıysa kayıt üretir. Toplamdan eksik taraf **hesaplanmaz**
  (10 Ekim 2026; raporun toplamı kredili satış ya da yemek kartı içerebilir ve
  farkı nakde ya da karta yazmak olmayan bir parayı kaydederdi). Toplam yalnız
  farkı döner; yazılanların altındaysa `day_closes.total_below_parts`.
- **Zaten girilmiş kayıtlar**: nakit hesaba yazılmış **İşletme** kapsamlı
  gelirler ve POS tahsilatları işaretli gelir. Nakit hesaba cari ve alacak
  tahsilatları ile o gün yazılmış vadeli satışlar (alacak yönlü
  `CounterpartyCharge`, alacak yönlü işletme `Obligation`) **hazır cevapla
  gelmez** (`requiresAnswer`, `included` boş): yazılan nakdin içinde olup
  olmadıkları kayıtlardan bilinemez; nakit yazıldıysa cevaplanmadan plan
  `day_closes.records_unanswered` ile engellidir. Banka hesabına yazılmış
  gelir, şahsi nakit gelir ve bir gün sonunun ürettiği kayıtlar listede
  yoktur. Kartlı kayıt kendi POS satırından düşer; o satıra tutar yazılmadıysa
  ana POS'un satırından. İstek kullanıcının **değiştirdiği** işaretleri ve
  cevap isteyen her kaydın cevabını taşır; panel açıkken girilen hazır
  işaretli kayıt varsayılanıyla işlenir, cevap isteyen kayıt cevapsız sayılır.
  Listede olmayan kayıt için cevap taşıyan istek `day_closes.records_changed`
  ile reddedilir.
- **Ortak tutar**: kayıt bir grup taşır (cari kayıtta kişi, faturada ve kendi
  kapanışında fatura). Bir grubun satışı da tahsilatı da dahil edilirse
  önizleme grubu `overlapGroups` içinde döner ve istek `overlaps` ile ortak
  tutarı taşır: düşülen = satışlar + tahsilatlar − ortak tutar. Cevap yoksa
  `day_closes.overlap_unanswered`, sınırın dışındaysa ya da sorulmayan grup
  için verildiyse `day_closes.invalid_overlap`. Sıfırdan büyük cevap
  `DayCloseCountedOverlap` olarak saklanır; rapor, net, bütçe, bakiye, cari
  bakiye ve akış onu okumaz, yalnız günün ekranı ve geri alma okur.
- **Panelin okuduğu hazır sayılar** (`DayCloseOverlapGroupDto.From`,
  `DayCloseCashDeductionsDto`): grubun üç cevabının sonucu (`separateAmount`,
  `insideAmount`, verilen cevapla `deductedAmount`), hangi tarafın büyük
  olduğu (`largerSide`) ve grubun türü (`kind`); nakitten düşülenin dökümü
  (tek tek girilmiş satış, tahsilat, veresiye satış, fatura ve ortak tutar).
  İstemci bunların hiçbirini toplamaz. Kaydın giriş anı gönderilmez: panel
  saat yazmaz (kullanıcı kararı, 10 Ekim 2026).
- **İşaretli kayıtlar tutarı aşarsa** istek reddedilir
  (`day_closes.existing_exceeds_cash` / `_card`). Yazılacak tutar sıfırsa o
  taraf için kayıt üretilmez; **hiç kayıt üretmeyen gün sonu meşrudur** ve günü
  kapatır.
- **Kasa ve satış kategorisi**: nakit satış her zaman **kasa olarak işaretli
  hesaba** yazılır (Kasa D4, 1 Aralık 2026; istekte hesap alanı yoktur), kasa
  yoksa `day_closes.cash_register_missing`. Kategori açık seçim → son gün
  sonununki → ana POS'un satış kategorisi. "Zaten girilmiş" okumaları (nakit
  gelir, nakit tahsilat, tek seferlik alacağın nakit tahsili) türü nakit olan
  her hesabı değil **yalnız kasayı** okur (D6): cüzdana işletme geliri olarak
  yazılan para kasanın satışından düşülmez. Bilinen sınır: kasa değiştirildikten
  sonra geçmiş bir güne girilen ek gün sonu yeni kasayı okur. Kapsam sorulmaz: gün sonu işletme satışıdır ve
  işletme yazılır; şahsi kategori `day_closes.scope_conflict` ile engellenir
  (ADR 0020 T2). POS satırı hesabı, kategorileri, oranı ve
  beklenen günü POS'tan alır.
- **Gün başına tek gün sonu**: ikincisi yalnız açıkça `isAdditional` ile yazılır
  ve o günün zaten kapalı olmasını ister. Ek gün sonunda hiçbir kayıt işaretli
  gelmez (ilk gün sonunda düşüldüler). Aralıktaki bütün günler kapalı sayılır;
  aynı Z numarası ikinci kez yazılamaz. İki kural SQL'de filtreli tekil
  indekslerle de durur.
- **Geri alma bir bütündür** (`Revert`): ürettiği gelir ve tahsilatlar birlikte
  iptal olur, gün yeniden açılır, gün sonu kaydı kalır. Ürettiği bir tahsilat
  yatışla hesaba geçtiyse `409 day_closes.deposit_locked`; önce yatış geri
  alınır. Kayıtlar tek başına iptal edilemez (köken kilidi).
- İstek `clientRequestId` ile idempotenttir (`RequestScopedId`, amaç
  `day-close`); gün sonu ve kayıtları tek `SaveChanges` ile yazılır.
- **Gün sonu düştüğü kayıtları sahiplenir** (`DayCloseCountedRecord`: gün
  sonu, kayıt türü, kayıt kimliği; tutarsız). Bağ olmadan aynı kayıt bir ek
  gün sonunda ikinci kez düşülebiliyor ve sonradan iptal edilince günün
  geliri sessizce eksiliyordu. Sayılan kayıt "zaten girilmiş" listesinde
  görünmez ve tek başına iptal edilemez (`*.day_close_counted`); bir kayıt en
  çok bir gün sonunda sayılır (tekil indeks). Geri alma bağı siler. Bağ dört
  ayrı tabloyu gösterdiği için kayda foreign key yoktur; sayılan kayıt
  silinemediği ve iptal edilemediği için bağ boşa düşemez.
- **Ana gün sonu, eki dururken geri alınamaz**
  (`day_closes.additional_exists`).
- **Günün okuması** (`GET /api/v1/day-closes/day?date=`): o günün gün sonları
  (ana önce), her birinin yazdığı ve saydığı kayıtlar, dışarıda kalan tek tek
  girilmiş kayıtlar ve günün toplamı. Toplam saklanmaz: geri alınmamış gün
  sonlarının yazdığı ve saydığı kayıtlardan toplanır. "Zaten girilmiş" listesi
  ile "saydığı kayıtlar" aynı okumadır (`ReadRecordsAsync`); biri
  sayılmamışları, diğeri sayılmışları alır.
- **Akış satırı gün sonunun kimliğini taşır** (`DayCloseId`): yazılan kayıtta
  kaydın kendi alanından, sayılan kayıtta bağdan. Bağlı kayıtta `canCancel`
  `false`'tur.

Z numarasını ve aralığı sunucu kabul eder; arayüzü ve "iki aya böl" Grup 7'de
(Z okuma) gelir.

### POS tahsilatı ve yatışı birleşik feed'de

Tahsilat feed'de **tek** okuma satırıdır: `pos-sale`, tahsilat günü, brüt
tutarla ve tahsilatın kimliğiyle. Paranın hesaba geçişi tahsilatın değil
**yatışın** satırıdır: `pos-deposit`, yatışın kimliğiyle, yatış günü ve
**gerçekten yatan tutarla** tek satırdır — kaç tahsilatı kapatırsa kapatsın.
İki satır ayrı günlerin gerçeğidir: gelir tahsilat günü, para yatış günü.

**Bir kaydın parçası ayrı satır olmaz** (2 Ekim 2026, kullanıcı kararı;
fikir kaydı F06 ve KP11 kesinti için bunu zaten söylüyordu). Komisyon satışın,
kesinti yatışın parçasıdır: ikisi de gider olarak tanınır ve raporda, bütçede
sayılır, ama akışta bağlı olduğu satırın alanıdır (`FeeAmount`). Ayrı satır
olduklarında beş satışın beş komisyonu alt alta duruyor ve hangisinin hangi
satışa ait olduğu okunmuyordu. Borç taksidindeki faizle aynı desen: parça
ayrı hareket değildir. Kesinti gideri (`BudgetTransaction`) akıştan süzülür;
`pos-commission` türü kalktı.

Yatış satırı **kapsam taşımaz** (parayı taşır, gelir/gider üretmez) ve kapsam
filtreli okumada düşer; satış kapsam taşır ve kalır.

Bu satırların hiçbiri feed üzerinden iptal edilemez. Tahsilat kendi
ekranından iptal edilir; yatış kendi ucundan geri alınır ve kesinti gideri
onunla birlikte düşer.

### Giriş anı, gün içi sıra ve işlem sonrası bakiye (2 Ekim 2026)

Akış gün içinde **giriş sırasına** göre dizilir (en yeni üstte); türe göre
dizildiğinde günün akışı okunmuyordu. Sıranın kaynağı kaydın veritabanına
yazıldığı andır:

- **Kullanıcıdan istenmez ve Domain'in bilgisi değildir.** Kaydın tarihi
  kullanıcının seçtiği gündür; giriş anı kalıcılığın bir gözlemidir. Bu yüzden
  bir **gölge kolondur** (`CreatedAtUtc`, `EntryTimestamp`) ve
  `BusinessFinanceDbContext.SaveChanges` içinde yazılır; Domain
  constructor'ları değişmedi.
- Kendi anını taşımayan yedi tabloya eklendi (`BudgetTransactions`,
  `Transfers`, `CreditCardCharges`, `CreditCardPayments`,
  `CounterpartyCharges`, `CounterpartyPayments`, `DebtAgreements`). POS
  tahsilatı, yatış, yükümlülük ve kapanışı ile borç taksidi bu bilgiyi kendi
  alanında zaten taşıyor; akış her dalda doğru alanı okur.
- **Eski kayıtlarda boştur**: ne zaman girildikleri bilinmez ve uydurulmaz.
  Boş değer sıralamada günün en eskisi sayılır. Yedekten geri yüklenen kayıt
  dosyadaki anı taşır; geri yükleme anı yazılmaz
  (`StampsEntryTime` yalnız geri yüklemede kapanır).

**İşlem sonrası bakiye** aynı sırayı okur
(`GET /api/v1/financial-activities/{kind}/{id}/balances`): önceki günler
bütünüyle, aynı günde giriş anı o hareketten büyük olmayanlar. Kalıcı kolon
değildir. Hesap hareketlerinin listesi **tek yerdedir** (`AccountMovements`,
kart için `CardDebt`): dokuz para yolu `UNION ALL` ile tek şekle iner (hesap,
gün, giriş anı, işaretli tutar). Güncel bakiye (`CalculateBalanceAsync`),
işlem sonrası bakiye, aylık ve gelişmiş rapordaki hesap bakiyeleri
(`SumByAccountAsync`) ve Kasa'nın günlük giren/çıkanı (`FlowAsync`) aynı
listeyi okur; işlem sonrası bakiye yalnız bir kesim noktası (`EntryCutoff`)
ekler. Ayrı listeler olsaydı yeni bir para yolu eklendiğinde biri unutulur ve
sayılar ayrışırdı; dört okumanın birbirini tutması
`MoneyFoundation_BalancesDebtsAndTransitAgreeAcrossEveryRead` ile korunur. Hareket kendi tablosunda, sahiplik
kapsamıyla bulunur; birleşik sorgu tek satır için kullanılmaz. Hesabı olmayan
(veresiye, yükümlülük), iptal edilmiş ve giriş anı bilinmeyen hareket için
bakiye dönmez.

Aynı okuma hesabın yanında hareketin değiştirdiği diğer sayıları da döner
(2 Ekim 2026, kullanıcı kararı): cari kayıtta **karşı tarafın açık bakiyesi**,
borç kaydında **anlaşmanın kalanı**, kartta **kalan limit**. Üçü de aynı kesim
noktasını kullanır ve kalıcı değildir.

- Cari: `CounterpartyNet` kişinin güncel bakiyesiyle aynı dört kaynağı
  (borçlandırma, tahsilat/ödeme, açık yükümlülük) aynı işaretlerle toplar.
  Güncel bakiye bütün karşı tarafları tek sorguda okuduğu için ayrı durur;
  ikisinin ayrışmadığını test tutar (son hareketin sonrası = güncel bakiye).
  Tutar artı döner, tarafı `ActivityBalanceSide` söyler; fazla tahsilat
  kırpılmaz. Yükümlülük doğduğu andan kapandığı ana kadar açıktır.
- Borç: o an ödenmemiş taksitlerin toplamı; `DebtAgreement.RemainingAmount`
  ile aynı tanım, kesim noktasıyla.
- Limit: kartın **bugünkü** limiti eksi o andaki borç. Limitin geçmişi
  tutulmaz; bu bilinen ve kabul edilmiş bir sınırdır.

Her bakiye, hareketin ona ne yaptığını da taşır (`ActivityBalanceChange`:
arttı, azaldı, değişmedi). Yön sunucudadır çünkü istemcinin elindeki satır
onu her türde bilmez (cari tahsilat, yükümlülük kapanışı). **POS satışı
hesabını "değişmedi" olarak döner**: satış tanır, para yatışla geçer. Kullanıcı
yeşil `+₺1.500` satırını "hesabıma para girdi" diye okuyabiliyordu; ayrıntıdaki
mavi bakiye paranın henüz yolda olduğunu söyler (kullanıcı kararı, 2 Ekim
2026). Satır kalabalık olduğu için işaret listeye değil ayrıntıya kondu.

**Başlık hesap adına düşmez.** Açıklaması olmayan transfer, kart ödemesi ve
yatışta `title` boştur ve istemci türün adını yazar; hesap alt satırdaki
"kaynak → hedef"te zaten vardır.

**Gün sonu kasa sayımı feed'de yoktur** ve bu bir eksiklik değildir: sayım
hiçbir para hareketi üretmeyen bir gözlemdir. Farkı onaylandığında üretilen
düzeltme kaydı normal bir `account-transaction` olarak zaten görünür.

### Kalıcılık: iki yeni tablo, türetilen hiçbir şey kolon değil

`AddCashCountsAndPosSettlements` `CashCounts` ve `PosSettlements` tablolarını
kurar. İkisi de bu adımda **boş doğar**: yorumlanacak bir geçmiş yoktur, bu
yüzden zorunlu kolonlar backfill istemez ve kalıcı bir DEFAULT bırakılmaz.
Dolu bir tabloda bu yol kullanılmaz (migration kuralı, `AGENTS.md`).

Türetilen hiçbir şey kolon değildir: `PosSettlements` brüt tutarı, komisyonu ve
geçiş gününü saklar; net tutar, komisyon oranı ve "yolda mı" bundan çıkar.
`CashCounts` yalnız sayılan tutarı saklar; beklenen bakiye ve fark kolon
değildir. Migration testi bu yokluğu açıkça sınar — saklansalardı sessizce
eskiyen ikinci bir gerçek olurlardı.

Sahiplik kapısı SQL seviyesinde de duruyor: her iki tablo da hesabına ve
kategorilerine `(UserId, Id)` bileşik anahtarıyla bağlanır. `CashCounts`
üzerinde **filtreli tekil indeks** (`IsCancelled = 0`) bir gün ve bir kasa için
tek açık sayım bırakır; iki eşzamanlı yazar aynı gün için iki açık sayım
bıraksaydı hangisinin geçerli olduğu belirsizleşirdi.

### Kullanılabilir bakiye ile net varlık ayrı sorulardır

Geçmiş POS tahsilatı hesap bakiyesine **net** tutarıyla girer; geçmemiş olan
hiç girmez. Bakiye iki yerde hesaplanıyor (`EfAccountRepository` tek hesap
için, `EfFinancialReportRepository` rapor dağılımları için) ve ikisi de aynı
kuralı uygular.

Net varlık ayrıca **yoldaki parayı** taşır (`NetWorthDto.MoneyInTransit`):

```text
kullanılabilir bakiye = hesapların bakiyesi (yoldaki para hariç)
net varlık            = kullanılabilir + yolda − kart borcu + alacak − borç
```

İki sayının farkı **tam olarak** yoldaki tutardır ve bu bir test kapısıdır,
yorum değil. Yoldaki toplam tek bir gruplanmış sorguyla okunur; tahsilat başına
sorgu, gelişmiş raporun sabit komut kapısının tam da reddettiği şekildir
(61 → 63).

### POS satışı raporda nereye girer

Tanıma **tahsilat gününde**dir; geçiş günü hiçbir gelir/gider yazmaz.

| Rapor | Brüt tutar | Komisyon | Geçiş günü |
|---|---|---|---|
| Aylık gelir/gider | **+gelir** | **+gider** | — |
| Kategori dağılımı | — (gelir tarafı) | komisyon kategorisinde | — |
| Nakit akışı eğilimi | **+gelir** | **+gider** | — |
| Bütçe sapması | — | **+harcama** | — |
| Hesap bakiyesi | — | — | **+net** |
| Net varlık | yolda iken `moneyInTransit`, geçince likit | — | kova değişir |

Komisyon bütçeyi tüketir çünkü kendi kategorisi olan, o gün tanınmış gerçek bir
giderdir. Brüt tutar bütçeyi tüketmez: o bir gelirdir ve bütçe gider bütçesidir.

Kapsam filtresi gelir/gider tarafını daraltır; net varlık ve yoldaki para
kapsamdan **etkilenmez** (ADR 0013). Tanıma altı sabit gruplanmış sorgu ekledi
(63 → 69) ve hiçbiri tahsilat adediyle büyümüyor.

Net varlık cevabı iki tarafın toplamını da taşır (`totalAssets`: likit + yolda
+ alacak + varsa kart alacağı; `totalLiabilities`: kart borcu + borç) ve
yoldaki paranın en yakın geçiş gününü (`nextTransitDate`). Üçü de sunucuda
hesaplanır; Özet ekranının varlık kartı kalemleri kendisi toplamaz. Geçiş günü
yoldaki tutarı okuyan filtrenin aynısıyla tek bir `MIN` sorgusudur.

### Kasa ve POS yazma uçları

```text
GET  /api/v1/cash-counts/today?accountId=&date=   beklenen bakiye + o günün sayımı
                                            (`date`: cihazın takvim günü, isteğe bağlı)
                                            + son sayım + bugünkü nakit giriş/çıkış
GET  /api/v1/cash-counts                    geçmiş sayımlar
POST /api/v1/cash-counts                    gün sonu sayımı (gözlem)
POST /api/v1/cash-counts/{id}/adjustment    farkı tek kayda çevirir

GET  /api/v1/pos-settlements                tahsilatlar + yoldaki toplam
POST /api/v1/pos-settlements                tahsilat (tanır, taşımaz)
DELETE /api/v1/pos-settlements/{id}         iptal (satış, komisyon ve yoldaki
                                            tutar düşer); yatışa bağlıysa 409

GET  /api/v1/pos-deposits/preview           seçilen tahsilatlar için beklenen,
                                            kesinti ve dolu gelecek kategori
POST /api/v1/pos-deposits                   yatış (taşır, tanımaz); eksik yatan
                                            kısım kesinti gideri olur
GET  /api/v1/pos-deposits/{id}              yatış ve kapattığı tahsilatlar
DELETE /api/v1/pos-deposits/{id}            yatışın geri alınması (tahsilatlar
                                            yola döner, kesinti iptal olur)

POST /api/v1/day-closes/preview             gün sonunun önizlemesi: yazılacak
                                            tutarlar, düşülen kayıtlar, komisyon
                                            (hiçbir şey yazmaz)
POST /api/v1/day-closes                     gün sonu: nakit gelir + POS tahsilatı
GET  /api/v1/day-closes?from=&to=           aralıktaki günleri kapatan gün sonları
GET  /api/v1/day-closes/day?date=           günün bütünü: gün sonları, yazdıkları,
                                            saydıkları, dışarıda kalanlar, toplam
GET  /api/v1/day-closes/{id}                gün sonu ve ürettiği kayıtlar
DELETE /api/v1/day-closes/{id}              bir bütün olarak geri alma; ürettiği
                                            tahsilat yatışa bağlıysa 409

GET  /api/v1/pos-definitions                kullanıcının POS'ları (ana POS önce)
POST /api/v1/pos-definitions                POS ekler (para hareketi yazmaz)
PUT  /api/v1/pos-definitions/{id}           düzenler; yazılmış tahsilat değişmez
PATCH /api/v1/pos-definitions/{id}/active   pasife alır / etkinleştirir
PUT  /api/v1/pos-definitions/{id}/default   ana POS'u seçer (kullanıcı başına bir)
DELETE /api/v1/pos-definitions/{id}         siler; tahsilatı varsa 409
GET  /api/v1/pos-definitions/{id}/usage     { inUse }: silme onayından önce sorulur
GET  /api/v1/pos-definitions/{id}/preview   komisyon, net ve beklenen gün
```

`today` cevabı ayrıca `changeSinceCount` taşır: günün sayımından bu yana kasa
bakiyesindeki değişim (farkı kaydedilmiş sayımda güncel bakiye − sayılan,
kaydedilmemişte güncel bakiye − sayım anındaki beklenen; gözlem yoksa boş).
Farkın anlamını değiştirmez; ekranın "oturdu" diyememesi için vardır.

**Bir sayımın farkı tek kayıtla açıklanır** (KS2): ya bir gelir/gider
(`AdjustmentTransactionId`) ya bir aktarım (`AdjustmentTransferId`; eksik para
kasadan şahsi hesaba geçmişse). İkisi birden dolu olamaz (Domain ve
`CK_CashCounts_Adjustment`). `adjustment` isteği `tookForMyself: true` ile
gelirse `personalAccountId` (şahsi etiketli, aktif, başka bir hesap) aktarım,
`categoryId` (işletmeye özel olmayan) şahsi gider yazar; tutar farkın tamamı,
gün sayımın günüdür ve kayıtla sayımdaki bağ **tek yazmada** kaydedilir.
Açıklamanın durumu (`adjustmentStatus`: `none` / `recorded` / `cancelled`)
kalıcı alan değildir; bağlı kaydın güncel durumundan okunur. Bağlı kayıt iptal
edilince bağ silinmez ve sayım yeniden açılmaz (KS3): yeni fark kaydı yeni bir
sayım ister. `today` cevabındaki `previousUnrecordedDifference` yalnız önceki
sayımın farkı için duran bir kayıt yoksa ve bugün kasa tutmuyorsa doludur (KS4).

**Fark yalnız güncel sayıma yazılır** (kullanıcı kararı, 8 Ekim 2026;
`CashCount.RequiresRecount`). Sayımdan sonra o kasaya kayıt girildiyse
(`AccountMovements` içinde giriş anı sayımdan sonra olan bir satır; günü
geçmişte olsa da), bakiye sayım anındakinden farklıysa (iptal yeni satır
yazmaz, bakiyeyi değiştirir), daha yeni bir sayım varsa ya da sayım anındaki
bakiye bilinmiyorsa `POST /cash-counts/{id}/adjustment`
`409 cash_counts.recount_required` döner ve `today` cevabı `requiresRecount:
true` taşır. Uygulama kaydın sayımdan sonra **girildiğini** bilir, olayın ne
zaman **olduğunu** bilmez; doğru farkı yalnız yeni bir sayım söyler. Yazılan
tutar sayım anındaki farktır: denetimden hemen sonra araya giren bir kayıt
sonucu bozmaz, ortaya çıkan durum "önce fark kaydedildi, sonra o kayıt
girildi" sırasıyla aynıdır. Farkı kaydedilmiş sayıma gelen ikinci istek aynı
sonucu döner. Bilinen sınır: sayımdan sonra yalnız iptallerle ve net sıfır
olacak biçimde değişen kasa güncel sayılır.

Canlı beklenen bakiye ve fark **yalnız günün açık sayımında** hesaplanır.
Geçmiş bir günün farkını bugünkü bakiyeye karşı yeniden hesaplamak, aradaki
bütün hareketleri o günün farkına yazmak olurdu; sayı doğru görünür, anlamı
yanlış olurdu. Listede geçmiş sayımın beklenen tutarı ve farkı, sayım anında
saklanan gözlemden (`ExpectedAtCount`) gelir; gözlem yoksa (eski sayım, geri
yüklenmiş yedek) ikisi boş döner.

`today` cevabı beklenen tutarın nereden geldiğini de taşır: bugünden önceki son
geçerli sayım (`previousCount`) ve bugünkü nakit giriş/çıkış (`todayInflow`,
`todayOutflow`). Giriş ve çıkış hesap bakiyesiyle aynı kaynaklardan, yalnız o
günün tarihine süzülerek sunucuda toplanır (`IAccountDayFlowReader`); istemci
toplama yapmaz.

Aynı gün ve aynı kasa için ikinci sayım öncekini **iptal eder** ve ikisi tek
`SaveChanges` sınırında yazılır; ayrı yazılsaydı SQL'deki filtreli tekil indeks
araya düşen ikinci açık sayımı zaten reddederdi. Düzeltme idempotenttir: bir
sayımın iki düzeltmesi olamaz, tekrarlanan onay aynı kaydı döndürür.

Komisyon **ya tutar ya oran** olarak gelir, ikisi birden değil: ikisi de
gönderilseydi hangisinin doğru olduğu sorusu doğardı. Oran gelirse tutara
çevrilir ve saklanan tek şey tutardır (ADR 0009'un aynı kararı).
`moneyInTransit` liste penceresinden bağımsız okunur — yolda olan paranın
toplamı, kullanıcının hangi aya baktığından etkilenmemelidir.

Flutter tarafında iki özellik aynı bağımlılık yönünü korur:

```text
CashPage
  ├─ CashCountView → CashCountController → CashRepository → ApiClient
  └─ PosSettlementsView → PosController → PosRepository → ApiClient
```

DTO'lar açık Dart modelleridir; para alanları JSON number veya `double`'a
çevrilmez. Yön kontrolü bile kanonik para metninin işaretinden okunur, tutar
hesabı istemcide yapılmaz. `_CashPageHost` controller'ları shell'in profil ve
kapsam kaynaklı yeniden çizimlerinden daha uzun yaşatır; sayfa her çizildiğinde
yeni istek/listener üretmez ve ikisini tek sahip olarak dispose eder.

Üçüncü `StatefulShellBranch` sabittir; `ScopeController.isVisible` yalnız dalın
`Kasa` veya `Bütçeler` içeriğini ve gezinme etiketini seçer. Yerinden inen ekran
`/more/cash` ya da `/more/budgets` rotasında kalır. Böylece profil ön ayarı
Navigator yığınını yeniden kurmaz ve özellik yetkisine dönüşmez.

### Taşınabilirlik: dışa aktarma ile yedek ayrı şeylerdir

İşlem CSV'si kaydın kapsamını `type`'ın yanında bir kolonda taşır. Kapsamsız
bir dosya, kullanıcının kendi arşivinde işletme ile cebini bir daha ayıramaz
hâle getirirdi: aynı hesaptan, aynı kategoriye yazılmış iki kayıt arasındaki
tek fark kapsamdır.

CSV yine de **geri yüklenemez**; okumak ve arşivlemek içindir. İçe aktarma
banka ekstresi ayrıştırıcısıdır ve kapsam kolonunu okumaz — zincir hesabın ya
da kategorinin varsayılanından çözülür. İstemci kendi dışa aktarımını içe
aktarma ekranında tanıyıp reddeder; tanıma **tam başlık dizesine değil, yalnız
bu dosyada bulunan kolonlara** bakar, çünkü tam eşleşme bir kolon eklendiğinde
sessizce yanlışa döner ve koruma kalkardı (kapsam kolonu eklenirken tam olarak
bu oldu). Veriyi bir hesaptan diğerine taşımanın tek yolu yedek/geri yükleme
akışıdır (`documentation/restore-runbook.md`).

Yükümlülük yedeğe kendi koleksiyonuyla girer ve onu kapatan nakit hareketi
**ayrı bir koleksiyon değildir**: `settlement` yükümlülüğün içinde durur, çünkü
bağ bire birdir ve ayrı yazılsaydı dosya sahipsiz bir ödeme taşıyabilirdi.
Gecikme dosyaya yazılmaz — vade ile okuma gününden türeyen bir sonuçtur ve
saklanan hâli dosyanın açıldığı gün yanlış olurdu. Aynı gerekçeyle tekrarlayan
planın occurrence sayacı geri yüklerken dosyadan kopyalanmaz, occurrence
geçmişi yeniden oynanarak türetilir; dosyadaki değer yalnız doğrulama içindir.
Yedek şemasının **güncel sürümü ve hangi sürümleri okuduğu** tek yerde,
`documentation/restore-runbook.md` içinde tutulur.

### Kalıcılık

Kapsam `tinyint` kolondur ve `[Scope] IN (1, 2)` CHECK kısıtıyla korunur;
`DefaultScope` nullable'dır ve `[DefaultScope] IS NULL OR [DefaultScope] IN (1, 2)`
ile. Kolonları ekleyen `AddTransactionScope`, `InitialCreate`'ten sonra zincirin
**ilk gerçek yükseltme adımıdır** (ADR 0012'nin bir daha kullanılmayacağını
yazdığı serbestlik burada bitti). Zorunlu kolonlar varsayılansız `NOT NULL`
eklenir; bu, migration kurallarının istisnası değil ön koşulunun sağlanmış
hâlidir — tablolar Aşama 01 Grup 1'de boşaltıldı. Varsayılansız ekleme aynı
zamanda o ön koşulu denetler: tablo boş değilse SQL Server komutu reddeder ve
yükseltme sessizce yanlış veri üretmek yerine durur.

## Vergi: kayıtta vergi alanı yok

ADR 0016 vergiye dair bilgiyi kayıtların üstüne taşınan alanlar olarak kurmuştu:
gelir veya gider tanıyan beş kayıtta KDV (`VatDetails`), gider tarafında
indirilebilirlik, kategoride indirilebilirlik varsayılanı ve bunları okuyan ay
sonu muhasebeci paketi. **ADR 0018 bunların hepsini kaldırdı** (Aşama 06.3
Grup 2): ürün bir bütçe uygulamasıdır, ön muhasebe değildir; KDV'yi muhasebeci
GİB'e zaten elektronik giden belgelerden kurar.

- **Şema:** `RemoveVatAndTaxDeductibility` migration'ı `BudgetTransactions`,
  `CreditCardCharges`, `CounterpartyCharges`, `Obligations` ve `PosSettlements`
  tablolarındaki `VatRate`/`VatAmount` kolonlarını, dört tablodaki
  `IsTaxDeductible` kolonunu, `Categories.DefaultIsTaxDeductible` kolonunu ve
  bunları koruyan `CK_*_VatRate`, `CK_*_VatAmount`, `CK_*_IsTaxDeductible`
  kısıtlarını düşürür. Kısıtlar kolonlardan önce düşer; geri dönüşte kolonlar
  kısıtlardan önce, nullable ve varsayılansız gelir. **Veri kaybettiren bir
  adımdır** ve kullanıcı kararıdır (`docs/project-status.md`).
- **Sözleşme:** istekte `vatRate`, `vatAmount`, `isTaxDeductible`,
  `defaultIsTaxDeductible` alanları yoktur; cevapta `vat` nesnesi dönmez.
  `/api/v1/accountant-package` ve `/api/v1/exports/accountant-package.zip`
  uçları kalktı.
- **Fiş okuma:** model belgedeki KDV tutarını okur, ama yalnız "ara toplam +
  KDV = genel toplam" denetimi için; taslakta KDV alanı yoktur ve KDV forma
  hiç ulaşmaz.
- **Yedek:** şema v11; KDV ve indirilebilirlik taşınmaz
  (`documentation/restore-runbook.md`).

Yürürlükte kalan ilke: uygulama **hiçbir vergi tutarını türetmez** (ADR 0016
§1, ADR 0018 İ1). Vergi bir nakit çıkışıdır — tanımlıysa bir tekrarlayan plan,
ödendiyse o gün yazılan bir giderdir.

### Vergi bir nakit planıdır (Aşama 06.3 Grup 3, ADR 0018)

Vergi **ayrı bir kayıt türü değildir** (İ6). Yeni aggregate, yeni tablo ve
ikinci bir "yaklaşanlar" kaynağı yoktur; mevcut modeller genişledi:

- **Tanımlı vergi** `RecurringTransaction.TaxKind` dolu bir plandır. Vergi planında
  beklenen tutar (`AmountValue`) ve kaynak (`SourceType`) boş olabilir; sıradan
  planda ikisi de zorunlu kalır (ADR 0005). Tutar ile para birimi artık ayrı
  alanlardır (`Money?` hesaplanır), çünkü "bilinmiyor" sıfır değildir (İ5).
- **Ritim** iki alanla genişledi: `DayOfMonth` (boşsa başlangıç günü; `31` ay
  sonu) ve `SelectedMonths` (ay kümesi, `RecurrenceFrequency.SelectedMonths`).
  Mevcut planlarda ikisi de boştur ve davranış değişmez.
- **Kalem** (`RecurringTransactionOccurrence`) tutarı boş olabilir ("tutar belli
  oldu" onu yazar); kaynağı ödeme anında değişebilir; yeni `Closed` durumu toplu
  ödemeyle kapatılmış kalemdir ve kendi sonucu yerine kapatan ödemenin
  kimliğini (`ClosedByTransactionId` ya da `ClosedByChargeId`) taşır. Bir kalem
  tam olarak tek sonuç taşır (İ7); SQL'deki `CK_RecurringOccurrences_Realization`
  üç durumu da ayrı ayrı denetler.
- **Ödenen vergi** vergi işaretli (`Category.IsTax`) bir kategorideki gider ya da
  kart harcamasıdır. "Ödenenler" bu iki tablonun `UNION ALL` okumasıdır
  (`EfTaxPaymentRepository`); gider formundan girilen vergi de oradadır (T6).
- **"Ödedim"** kalemi ödeme gününe ve seçilen kaynaktan gerçekleştirir; kaynağın
  tek dallanması (hesap → gider, kart → kart harcaması) değişmedi.
  **Geri alma** sonucu iptal eder ve kalemi bekleyene döndürür, tek
  `SaveChanges` sınırında. Birleşik akıştaki köken kilidi yerinde kalır.
- **Toplu vergi ödemesi** tek gider (ya da kart harcaması) yazar ve seçilen
  kalemleri kapatır. Ödeme kimliği istek kimliği ile kullanıcı kimliğinden
  türetilir (`RequestScopedId`): tekrar gönderilen istek ikinci gider yazmaz ve
  gider tablosuna bir istek kolonu eklenmez. Ödemenin iptali — vergi ekranından
  da İşlemler'den de — kapattığı kalemleri aynı sınırda açar.
- **Kalemi yerinde üretmek** (`RecurringOccurrenceMaterializer`): "Ödedim",
  "tutar belli oldu" ve kapatma henüz üretilmemiş bir güne yazabilir; yalnız o
  plan o güne kadar ilerletilir, gün ritme düşmüyorsa plana dokunulmaz.
- **Düzenleme** ritmi de değiştirebilir (kullanıcı kararı, 30 Eylül 2026):
  bekleyen kalemler yeniden kurulur, ödenmiş ve kapatılmış kalemler kalır, yeni
  başlangıç son ödenen kalemden sonradır. Ritim değişmezse bekleyenler planı
  izler; kullanıcının o dönem için yazdığı tutar korunur.
- **Kapsam** açık seçimden, yoksa profilin tarafından gelir
  (`TransactionScopeResolution.ResolveTax`); ödeme kaynağının etiketine bakılmaz
  (ADR 0018 İ9, 30 Eylül 2026). Vergide ADR 0013 zincirinin hesap/kart basamağı
  yoktur.
- **Toplu tanımlama** (`CreateTaxPlansUseCase`) her planı tek plan oluşturmanın
  kuralıyla kurar (`CreateRecurringTransactionUseCase.BuildAsync`: doğrular,
  yazmaz) ve hepsini tek `SaveChanges` ile yazar.
- **Planlanan projection** tutarsız kalemi `amount = null` ile taşır; "7 günde
  çıkacak" toplamı onu saymaz, `UnknownAmountCount` ile ayrıca söyler. Gecikmiş
  yükümlülüklerin toplamı ayrı bir alandadır (`OverdueOutgoingTotal`). Satır
  planın kimliğini ve vergi türünü taşır; vergi türü kalemin sorgusuna join ile
  gelir, projection'ın sorgu sayısı değişmedi. Vergi ekranının toplamı
  (`PendingTotal`) aynı satırlardan, gecikenler dahil kurulur.
- **Tanım ayrıntısı** projection'ı yalnız o plan için izdüşürür
  (`IPlannedActivityRepository.ListForRecurringPlanAsync`, üç yıllık ufuk) ve
  gecikmişleri + vadesi gelmemiş ilk üç kalemi gösterir; seyrek ritimli vergide
  sabit bir pencere listeyi boş bırakırdı.
- **Geri yükleme** tekrarlayan planı artık geçmişi yeniden oynayarak değil anlık
  görüntüden kurar (`RecurringTransaction.Restore`,
  `RecurringTransactionOccurrence.Restore`): ritmi değişmiş bir planın eski
  kalemleri yeni ritme uymaz. Sayacın kalem sayısına eşit olduğu ve hiçbir
  kalemin sıradaki günden sonra olmadığı doğrulanır.

### Vergi ve SGK takvimi: yeni bir zamanlayıcı yok

Takvim kalemi **tekrarlayan bir plandır**. Yeni tablo, yeni zamanlayıcı ve
ikinci bir "yaklaşanlar" kaynağı yoktur; kalem planlanan projection'a diğer
planlarla aynı yoldan düşer, aynı yoldan duraklatılır ve silinir.

`GET /api/v1/tax-calendar/suggestions` hazır vergi türlerini döner (Aşama 06.3
Grup 3'ten beri sekiz tür: Bağkur, KDV, muhtasar ve prim hizmet, geçici vergi,
yıllık gelir vergisi, emlak, motorlu taşıtlar, ilan-reklam). Bu uç **hiçbir şey
yazmaz** — tür, önerinin doldurduğu formla mevcut
`POST /api/v1/recurring-transactions` ucundan `taxKind` ile kurulur. İkinci bir
yazma yolu, aynı planın iki ayrı biçimde oluşabilmesi olurdu.

Öneri **tutar taşımaz**: bir sayı önermek, hesaplanmış bir vergi tutarı iddia
etmek olurdu (ADR 0016). Önerilen gün bir başlangıç noktasıdır; kurulduğu andan
sonra tarih de tutar da kullanıcınındır ve uygulama onları kendiliğinden
güncellemez. Mevzuat takibi yapılmadığı arayüzde yazılıdır.

**Çeyreklik dönem** (`RecurrenceFrequency.Quarterly`) eklendi: geçici verginin
ritmi budur. Ayrı bir hesap yolu değil, aylık adımın üç aylık hâlidir — ay sonu
davranışı (kısa ayda son güne çekme) aynı kuralı izler.

**Plandaki tutar bir beklentidir.** Gerçekleştirme isteği isteğe bağlı bir tutar
taşır ve kayda o yazılır; boş bırakmak "plandaki tutar doğru" demektir. Yalnız
**bekleyen** occurrence düzeltilebilir — gerçekleşmiş olan geçmiştir ve
düzeltmesi iptal + yeni kayıttır. **Planın kendi tutarı değişmez**: düzeltilen
bu dönemdir, plan değil. Bu yalnız verginin sorunu değildi; elektrik faturası
gibi her dönem değişen her kalem beklentiyi gerçekleşmiş hareket olarak
yazıyordu.

### Karşılık olarak hedefler

`SavingsGoal` **nullable** bir kapsam taşır. İşletme kapsamlı hedef bir
*karşılıktır* — vergi için kenara konan para — ve şahsi hedeflerden ayrı
raporlanır. Boş olması meşrudur: kapsamı arayüzünde hiç görmeyen kişisel
kullanıcının hedefi etiket taşımaz.

Hedef gelir/gider üretmez; kapsam burada da **parayı bölmez**, yalnız hedeflerin
listesini ve toplamını böler (ADR 0013). Yeni bir modül yazılmadı: karşılık,
mevcut manuel katkı mekanizmasının kapsam etiketli hâlidir.

`GET /api/v1/goals?scope=business` filtreli okumadır ve **kapsamsız hedefleri de
eler** — filtrenin her yerdeki kuralı bu. Filtresiz okuma bir kırılım döner
(`scopeBreakdown`): işletme, şahsi ve **etiketsiz** üç kova. Üçüncü kova aylık
raporda yoktur ama burada vardır, çünkü hedef kapsam taşımak zorunda değildir ve
etiketsizleri bir tarafa saymak olmayan bir cevabı uydurmak olurdu. Toplamı
istemci çıkarmaz, sunucu verir.

### Doğrulama kodu: taşınan tek sır

E-posta doğrulama ve parola sıfırlama tek bir yazma modelini paylaşır
(`VerificationCode`) ve amaç (`VerificationPurpose`) kodun arandığı her sorgunun
parçasıdır: doğrulama için üretilmiş bir kodla parola sıfırlanamaz.

Altı haneli bir kod tek başına zayıftır. Onu güvenli kılan üç sınır aggregate'in
kendi içindedir ve birlikte çalışır: **süre** (15 dakika), **tek kullanım** ve
**deneme sayısı** (beş yanlıştan sonra kod ölür). Sonuncusu olmadan hız sınırı
tek başına yetmezdi — saldırgan aynı kodu günlerce tahmin edebilirdi.

Kodun kendisi saklanmaz; refresh token'da olduğu gibi yalnız **SHA-256 hash'i**
kolonda durur, API cevabında dönmez ve loglanmaz. Yeni kod üretmek eskisini
tüketilmiş sayar: aynı anda iki geçerli kod, birini gören saldırgana ikinci bir
şans verirdi.

**Gönderici bir port'tur** (`IVerificationEmailSender`). Application yalnız ne
gönderileceğini bilir; metin, sağlayıcı ve HTTP çağrısı Infrastructure'dadır
(`BrevoVerificationEmailSender`). Bu ayrım testlerin ağa çıkmamasının sebebidir:
tek canlı sözleşme testi ortam değişkeni yokken açıkça skip olur. Anahtar yoksa
gönderim `NotConfigured` döner — bir hata değil, kapalı bir kapı: yerelde posta
göndermeden çalışmak mümkün olmalı.

**Doğrulanmamış hesap kilitlenmez.** Kayıtla birlikte kod gider ama kayıt onu
rehin almaz; posta servisi ulaşılamazsa bile hesap açılır ve kullanıcı giriş
yapar. Doğrulama, uygulama içindeki kalıcı bir uyarıyı kaldıran adımdır.

**Enumeration iki yolda da kapalıdır.** Bilinmeyen adres, bilinen adres, pasif
hesap ve az önce kod istemiş adres aynı `202`'ye döner; sıfırlamayı tamamlarken
bilinmeyen adres, yanlış kod ve süresi geçmiş kod aynı hata koduna gider.
Kullanıcıya yararlı olan tek ayrım oturum açmış kullanıcının kendi yeniden
gönderim isteğindedir (`account.verification_code_too_soon`) — orada kimlik
zaten biliniyor.

### Hesabın kendisi: oturumlar ve kapatma

`RefreshSession` bu aşamaya kadar yalnız kimlik akışının içinden okunuyordu;
artık kullanıcının görebildiği bir liste. Okuma **sahiplik kapsamlıdır**
(`FindOwnedByIdAsync`) ve satır token ya da token hash'i taşımaz — oturumun ne
zaman açıldığını ve ne zaman düşeceğini söyler, ne olduğunu değil.

Token çiftine `sessionId` eklendi. Sır değildir (token olmadan işe yaramaz) ama
istemcinin **hangi satırın kendisi olduğunu** bilmesini sağlar; bu bilgi
olmadan kullanıcı kendi oturumunu kapatıp uygulamadan düşerdi.

**Parola değişimi kimlik akışının bir parçasıdır**: başarılı olduğunda
kullanıcının bütün refresh oturumları iptal edilir ve isteği yapan cihaz
cevapla birlikte yeni bir oturum alır. Çalınmış bir parolayla açılmış oturumun,
parola değiştikten sonra yaşamaya devam etmemesi kuralı budur; taze çift ise
parolasını değiştiren kullanıcının kendi uygulamasından atılmamasıdır.

**Hesap silme ADR 0017'yi uygular.** `IUserAccountEraser` Application'da bir
port, `EfUserAccountEraser` Infrastructure'da tek transaction'lı gerçek silme.
Şemadaki bütün foreign key'ler `Restrict` olduğu için sıra açıkça yazılıdır
(çocuktan ebeveyne); dosyalar veritabanının dışında yaşadığı için anahtarları
silmeden önce okunur, dosyaların kendisi transaction kapandıktan sonra silinir.
Sıra yalnız bu tek sınıfta bilinir ve gerçek SQL üzerinde çalışan bir testle
korunur.

## Planlama ve read-model mimarisi

```text
RecurringTransaction (tanım)
        │ generate(throughDate), occurrence key ile idempotent
        v
RecurringTransactionOccurrence (planned)
        │ açık kullanıcı onayı / atomik realize
        v
BudgetTransaction (gerçek finans olayı)

UpcomingPayments read model
  ├─ planned recurring occurrence
  ├─ son kapanmış kredi kartı ekstresi
  ├─ gerçekleşmemiş installment item
  ├─ ödenecek borç taksidi
  └─ açık tek seferlik ödenecek yükümlülük

AdvancedReport read model
  ├─ hesap hareketleri + transfer + kart ödemesi → likit varlık
  ├─ card charge - card payment → kart borcu
  ├─ aylık gelir/gider + kart charge → dönem/trend/bütçe
  └─ upcoming candidate → gelecek ödeme yükü
```

Recurring tanımı bakiye veya rapor etkisi üretmez. Dönem anahtarı owner
kapsamında unique olduğu için aynı üretim aralığının retry edilmesi ikinci kayıt
oluşturmaz. Occurrence gerçekleşirken durum değişikliği ve `BudgetTransaction`
aynı SQL `SaveChanges` sınırındadır; yarım onay bırakılmaz. Cloud scheduler yoktur;
üretim açık use case olarak çağrılır.

Plan isteğe bağlı iki bitiş sınırı taşır: `EndDate` ve toplam occurrence sayısı
`OccurrenceLimit`. İkisi birlikte verilebilir; üretim tarihi veya sayaçtan önce
dolana göre biter. `GeneratedOccurrenceCount` gerçekleşen para hareketini değil,
üretilmiş occurrence satırını sayar. Sınıra ulaşınca `NextOccurrenceDate=null`
olur ve plan pasifleşir; geçmiş occurrence'lar silinmez. Planlanan projection da
aynı sayaçtan sonra tarih türetmez. Mevcut planların sayacı migration sırasında
owner + plan anahtarıyla bağlı occurrence satırları sayılarak backfill edilir;
kalıcı veritabanı varsayılanı bırakılmaz.

**Abonelik planın alanıdır, ayrı aggregate değildir** (24 Kasım 2026).
`RecurringTransaction` boş bırakılabilir `ServiceKey`, `TrialEndsOn`,
`TrialIntent` ve `TrialReminderDays` taşır (`SubscriptionTerms` değer nesnesi);
deneme ya bütünüyle vardır ya hiç yoktur. İptal edilecek deneme
(`HoldsForTrial`) tutarsız ve kaynaksız olabilir ve vade üretmez
(`GeneratesOccurrences`); üretim, `ListDueAsync` ve planlanan görünüm onu
süzer. Abonelik kategorisi rolle bulunur (`CategoryRole.Subscriptions`),
adla değil. Aylık abonelik payı sunucudadır (`GetSubscriptionSummaryUseCase`).

**Geçmişi olan plan yumuşak silinir** (`DeletedAtUtc`). `RecurringTransaction`
üstünde EF sorgu süzgeci (`HasQueryFilter(DeletedAtUtc == null)`) silinmiş planı
bütün okumalardan çıkarır; yedek, kullanıcı silme ve hesap silme denetimi süzgeci
açıkça kaldırır (`IgnoreQueryFilters`). Silinmiş planın ödenmiş kalemleri ve
ürettiği kayıtlar kalır; feed kökeni (`recurring`) yalnız silinmemiş planın
kalemine verilir, bu yüzden bu kayıtlar sıradan kayıt gibi iptal edilir ve
iptal kalemi aynı yazmada plandan ayırır (`DetachRetiredOccurrenceAsync`).

Raporlar kalıcı ikinci bakiye kaynakları değildir. Bütün toplamlar owner-scoped,
`AsNoTracking` projection/aggregate sorgularından hesaplanır. Yaklaşan kart
ekstrelerinde kart başına SQL çağrısı yapılmaz: kart dönemleri bellekte belirlenir,
charge/payment verileri tarih penceresinde toplu alınır ve `CardId` lookup'larıyla
Domain ekstre hesabına verilir. `MonthlyBudgets(UserId, Year, Month)` indexi gerçek
rapor filtresini destekler.

Flutter bağımlılık yönü şöyledir:

```text
PlanningPage → PlanningController → PlanningRepository → authenticated ApiClient
      │                 │                    │
Material 3 +        yükleme/hata/         açık Dart DTO,
Semantics +         unauthorized/         money string,
metin özeti         stale snapshot        API query/body
```

Grafik yalnız görselleştirme için `double` kullanır; finansal tutar hesapları ve
HTTP sözleşmesi dört ondalıklı string kalır. `CustomPainter` ek paket gerektirmez,
Material color scheme kullanır ve aynı veri görünür aylık metin listesi ile
Semantics açıklamasında tekrar sunulur. Offline persistence yoktur; stale-cache
yalnız controller belleğindeki son başarılı snapshot'tır ve banner ile işaretlenir.

## Cihaz üstü hatırlatma mimarisi (Aşama 06 Grup 3)

Hatırlatma tamamen **istemci tarafındadır**; backend'de tek satır kod veya tek
kolon şema değişmedi.

```text
ActivityRepository.listPlanned(30 gün)   ← kanonik planlanan projection
        │
        ▼
ReminderPlanner (saf)  ── gün başına tek bildirim, kova sayıları
        │
        ▼
NotificationSchedulerContract (port)
        │
        ▼
LocalNotificationScheduler → flutter_local_notifications → Android AlarmManager
```

Kurallar:

- **İkinci bir vade mantığı yoktur.** Hangi kaydın ne zaman ödeneceğine
  planlanan projection karar verir; istemci o listeyi zamanlayıcı biçimine
  çevirir. Vade kuralı istemcide tekrarlansaydı iki gerçek doğardı.
- **Eklenti kenardadır.** `ReminderPlanner` saf bir sınıftır ve
  `NotificationSchedulerContract` bir porttur; controller ve planlayıcı
  testlerinin hiçbiri platform kanalına dokunmaz.
- **Yeniden kurma, tek tek iptalin yerine geçer.** Her senkronizasyon
  `cancelAll` ile başlar ve listeyi baştan yazar; ödenen kalemin bildirimi
  listede olmadığı için kendiliğinden düşer. Senkronizasyon iki yerden tetiklenir:
  oturum açılışı ve `FinancialDataChanges.planningRevision`. Yalnız planlanan
  hedefe bağlıdır — gün sonu sayımı gibi hatırlatmayı ilgilendirmeyen bir
  mutation telefonun bildirimlerini yeniden yazdırmamalı.
- **Ayar cihazda yaşar** (`flutter_secure_storage`, `ScopePreferences` ile aynı
  gerekçe) ve oturum kapanınca silinir.
- **Bildirim gövdesi finansal veri taşımaz**: tutar ve karşı taraf adı geçmez.
- **Kesin alarm istenmez.** `inexactAllowWhileIdle` kullanılıyor;
  `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM` bildirilmiyor. Sabah hatırlatmasının
  saniye hassasiyetine ihtiyacı yok ve kesin alarm Android 14'ten beri
  kullanıcıyı ikinci bir izin ekranına sokuyor.
- **Zaman dilimi cihazın o anki UTC farkından kuruluyor**; IANA konum adını
  öğrenmek için üçüncü bir native bağımlılık (`flutter_timezone`) eklenmedi.
  Bedeli tek ve sınırlı: yaz saati geçişinin öbür tarafına kurulmuş bir
  hatırlatma bir saat kayar. Kendi kendini toparlar — liste uygulama her
  açıldığında ve veri her değiştiğinde o anki farkla yeniden kurulur.

Sunucudan cihaza push (FCM) bu aşamada **eklenmedi**: sunucu ayakta değilken
hiçbir şey göndermez ve uygulama bugün yalnız geliştirme makinesi açıkken
çalışıyor. Karar Aşama 07'de yeniden açılır.

## Doğrulanan teknik kararlar

- Solution biçimi: `.slnx`
- İlk .NET hedef framework'ü: `net10.0`
- Nullable reference types: Açık
- Implicit usings: Açık
- Domain tipi ayrımı: değerler için `record`, kimlik sahibi entity'ler için
  gerektiğinde `class`
- Kullanıcı sahipliği: Domain'de Identity bağımlılığı olmadan `Guid UserId`
- Identity tipi: Infrastructure'da `ApplicationUser : IdentityUser<Guid>`
- Access token: HS256 JWT, 15 dakika, `sub`/`email`/`jti`
- Refresh token: 64 rastgele byte, sunucuda SHA-256 hash, 30 günlük varsayılan ömür
- Object-level authorization: `AccountId + current UserId` kapsamlı lookup ve update
- İşlem sınırı: aynı kullanıcıya ait aktif hesap ve kategori, uyumlu
  gelir/gider türü ve pozitif `Money`
- Bütçe sınırı: aktif gider kategorisi, ay/yıl dönemi ve aynı
  kullanıcı/kategori/dönemdeki giderlerden hesaplanan ilerleme
- Domain doğrulaması: Release 128/128 unit test; solution build başarılı
- Kaynak kontrol yaklaşımı: Tek amaçlı feature branch ve küçük checkpoint'ler

## Güven sınırları

| Sınır | Güvenilmeyen girdi | Uygulanan kontrol |
|---|---|---|
| Flutter → API | JSON, filtreler, kimlik iddiası | DTO validation, bearer doğrulama, current-user sorgusu |
| API → Application/Domain | HTTP ve route değerleri | Use case, Domain invariant'ı, `decimal` para |
| Application → SQL | Kullanıcıya ait kimlikler | Owner predicate, composite FK, unique constraint |
| Cihaz depolaması | İstemci state'i | Secure storage; parola yok; logout/401 temizliği |
| Local host → dış ağ | Yanlış bind/firewall | API ve SQL loopback bind; internet yayını yok |
| Uygulama → cihaz bildirimi | Kilit ekranında görünen metin | Gövdede tutar ve karşı taraf adı yok; yalnız tür ve adet |
| API → Gemini | Fiş byte'ları ve güvenilmeyen model yanıtı | Sunucuda secret, `store=false`, timeout/retry, yapılandırılmış JSON, altı kademe doğrulama; fotoğraf/yanıt loglanmaz veya sağlayıcı etkileşim geçmişinde tutulmaz |

Native Android istemci tarayıcı olmadığı için CORS güvenlik sınırı değildir.
Yerel web istemcisi tarayıcı sınırındadır: yalnız Development ortamında,
`WebClient:AllowedOrigins` altındaki kesin origin'ler kabul edilir; politika
authentication veya authorization yerine geçmez.
Debug HTTP yerel geliştirme içindir; release/production HTTPS ve signing ayrı
yayın kapısıdır. `/health/live` process'i, `/health/ready` SQL erişimini ölçer.

## Bilinen riskler ve varsayımlar

- Fiziksel cihaz, gerçek Wi-Fi/USB, üretici Android katmanı ve hardware-backed
  secure storage test edilmedi; haricî testten önce zorunlu kapıdır.
- Release yapılandırması geliştirme application ID'si ve debug signing kullanır;
  mevcut debug APK production artefact değildir.
- İstemci hızlı çift submit'i kilitler, fakat transaction POST için sunucu
  idempotency key'i yoktur. Ağ seviyesindeki tekrar riski, offline yazma kararıyla birlikte değerlendirilir
  (`PROJECT-ROADMAP.md`).
- Database row-level security yoktur; izolasyon owner predicate ve composite
  foreign key'lerle sağlanır.
- Offline cache/sync yoktur; planlama ekranı yalnız process belleğindeki
  son snapshot'ı ağ hatasında açık “son güncel veri” uyarısıyla gösterebilir.

E-posta gönderimi, scheduled/background job, public/indexable web/SEO ve gömülü
agent/LLM/webhook otomasyonu yoktur; bunlar için ayrı shipping belgesi oluşturulmaz.

## İlgili belgeler

- [Kullanıcı ve hata akışları](flows.md)
- [İzin ve izolasyon](permissions.md)
- [Değişkenler ve secret sınırı](variables.md)
- [Test kapsam haritası](tests.md)
- [Yerel kurulum ve kabul](local-setup-and-acceptance.md)
- [HTTP API sözleşme kararı](adr/0001-http-api-contracts.md)
- [Transfer ve raporlama kararı](adr/0002-transfer-reporting.md)
- [Kredi kartı, ekstre ve taksit kararı](adr/0003-credit-card-statements-installments.md)
- [Backup restore runbook](restore-runbook.md)
- [Fiş analizi API sözleşmesi](receipt-analysis-api-contract.md)
- [Fiş okuma öneri katmanıdır kararı](adr/0011-receipt-reading-is-a-suggestion-layer.md)

## Fiş analizi backend mimarisi

```text
multipart JPEG/PNG + JWT
        │
        ├─ IAttachmentFileInspector (MIME + magic byte + EICAR)
        ├─ IReceiptImagePreprocessor (EXIF + ölçek + yumuşak kontrast)
        ├─ ICategoryRepository (current user + expense + active)
        ├─ IReceiptAnalyzer ──HTTPS──> Gemini Interactions API
        └─ ReceiptDraftValidator (şekil → tip → anlam → tutarlılık → sahiplik → karar)
                                 │
                                 └─ ReceiptDraft; kalıcı yazma yok
```

`AnalyzeReceiptUseCase` Application katmanındadır ve akışı orkestre eder.
Görüntü ön işleme ile Gemini istemcisi Infrastructure adapter'larıdır; Domain'e
fiş veya AI tipi eklenmemiştir. Use case'in transaction repository,
`DbContext`, attachment store veya unit-of-work bağımlılığı bulunmaz. Bu
negatif bağımlılık analiz endpoint'inin öneri üretirken finansal kayıt
yazamamasını mimari olarak da sınırlar.

Çift kayıt uyarısı bu sınırı **bozmadan** geçer:
`IReceiptDuplicateLookup` tek soruya ("bunu zaten kaydettim mi?") cevap veren
salt-okunur bir porttur. Tam repository'yi vermek, yapısal bir güvenceyi bir
yorum satırıyla değiştirmek olurdu. Fotoğraf parmak izi bilerek kullanılmıyor:
saklanan belge **orijinal**, analize giden ise küçültülmüş kopyadır — iki hash
hiçbir zaman eşleşmez — ve saklanmayan fotoğrafların hash'ini hatırlamak analiz
uç noktasının durum yazması demekti.

Bu katmanın kalıcı kararları — modelin karar verici değil öneri katmanı olması,
yönün (gider/gelir) belgeden okunmayıp üründe sabitlenmesi, belge türü kapısının
iddiaya değil reddetmeye çalışması, kategorinin kapalı bir şema `enum`'undan
seçilmesi, ödeme kaynağının hiçbir koşulda modelce seçilmemesi, aritmetik
yasağı ve olasılık skoru yerine üç durumlu alan güveni — 
`adr/0011-receipt-reading-is-a-suggestion-layer.md` belgesindedir.

Uç nokta önce bildirilen ve gerçek byte uzunluğunu karşılaştırır, ardından
mevcut attachment denetçisini yeniden kullanır. Denetçi güvenli PDF'i genel
belge yüklemesinde kabul edebilir; fiş akışı bunun üstüne ayrı JPEG/PNG kapısı
koyar. Normalize edilen görsel sağlayıcıya gider, orijinal byte'lar bu istekte
saklanmaz. Sağlayıcı kullanımı ve normalizasyon ölçümleri Application sonucunda
ölçüm turu için taşınır fakat HTTP cevabına veya kalıcı depoya yazılmaz.

`BusinessFinance.ReceiptMeasurement` yalnız manuel sentetik veri toplama
aracıdır. Üretimdeki Infrastructure adapter'larını doğrudan kullanır; sonuçları
Git dışındaki `artifacts/` alanına artımlı yazar ve uygulama/API dependency
graph'ına eklenmez.

Yanıt `ReceiptDraft`tır: para dört ondalıklı string, tarih `yyyy-MM-dd`, alan
durumu `read/suspect/missing` ve kategori owner-scoped kimliktir. Model çıktısı
veri kabul edilmez; saf doğrulayıcıdan geçer. Finansal yazma sonraki Flutter
onay akışında mevcut transaction veya card-charge endpoint'ine yapılacaktır.

### Fiş yakalamanın istemci tarafı (Grup 5)

```text
ReceiptScanController -> ReceiptImageSource   (image_picker: kamera | galeri)
        |                      \-> orijinal byte'lar
        |-> ReceiptImageNormalizer (isolate: EXIF bake, uzun kenar 2400, JPEG q85)
        \-> ReceiptRepository -> ApiClient.postMultipart(75 sn) -> /receipts/analyze
```

Fotoğrafın **iki hâli** taşınır ve biri diğerinin yerine geçmez: analize
küçültülmüş kopya gider, belge olarak saklanacak olan orijinaldir (Grup 7).
Bu yüzden `image_picker`'a `maxWidth`/`imageQuality` verilmez — verilseydi
eklenti yalnız küçültülmüş yeni dosyayı döndürür ve orijinale erişim kalmazdı.

Küçültme saf Dart'ta (`image` paketi) ve `compute` ile ayrı isolate'te yapılır;
aynı iş `normalizeSync` ile testten doğrudan çağrılabilir. Boyut merdiveni önce
kaliteyi, sonra çözünürlüğü düşürür ve son basamakta yine de sınırı aşarsa
dosyayı gönderir: asıl kapı sunucunun 5 MiB sınırıdır, istemci onun yerine
karar vermez.

İptal, isteği gerçekten kesmez — sunucu okumayı bitirir — yalnız sonucu
geçersiz kılar. Controller bunu bir koşum sayacıyla yapar ve arayüz iptali
"istek durduruldu" diye anlatmaz.

Bu tek çağrının istemci zaman aşımı 75 saniyedir: sunucunun sağlayıcıya
tanıdığı 60 saniyenin üstüne yükleme payı ekler. Varsayılan 15 saniyelik
istemci bütçesi, sunucu fişi okumuşken isteği keserdi.

## Import ve dosya mimarisi

```text
CSV bytes -> strict parser -> ImportBatch/Rows -> mapping/duplicate review
                                              -> atomic BudgetTransaction confirm

DebtAgreement -> generated DebtInstallments -> payment account movement
SavingsGoal   -> exactly one progress source: account OR contributions

multipart attachment -> signature/threat inspector -> local object store bytes
                                               \-> SQL owner-scoped metadata

schema v2 backup -> checksum + strict graph -> GUID remap -> Serializable SQL
                                      \-> attachment re-scan/object compensation
```

Import staging gerçek transaction üretmez. Confirm seçilmiş ve ready satırları
tek SQL transaction'da üretir; rowversion aynı satırın yarışan confirm'ini engeller.
Borç ödemesi hesap likiditesini etkiler fakat income/expense değildir. Hedefte
account balance ve manual contribution kaynakları karşılıklı dışlanır.

Attachment storage `IAttachmentObjectStore` portudur. Uygulanan local adapter
`AttachmentStorage:RootPath` altında çalışır; SQL yalnız metadata tutar. Object
store ile SQL arasında distributed transaction yoktur, save hatasında compensating
delete uygulanır. Backup schema v2 attachment byte'ını da taşıdığı için payload
10 MiB sınırı tüm içerik toplamına uygulanır.

Flutter bağımlılık yönü:

```text
DataToolsPage -> DataToolsController -> DataToolsRepository -> ApiClient
 file_selector      state/error          explicit DTO       JSON/multipart/binary
 share_plus         submit lock          endpoint map        bearer + one 401 retry
```

## Presentation katmanı tasarım sistemi

Bu aşama Domain, Application, Infrastructure ve API katmanlarına dokunmaz;
yalnız Flutter presentation katmanının içini düzenler. Katman ayrımı
(`Page → Controller → Repository → ApiClient`) değişmemiştir.

```text
lib/core/theme/            token'lar
├── app_spacing.dart       boşluk ölçeği + fabClearance
├── app_radius.dart        köşe yarıçapları
├── app_breakpoints.dart   pencere sınıfları + context.windowSize
├── app_finance_colors.dart ThemeExtension (bkz. ADR 0006)
└── app_typography.dart    sabit genişlikli rakam

lib/core/widgets/          ortak bileşenler
├── app_money_text.dart        tutar: renk + hizalama + ekran okuyucu cümlesi
├── app_status_chip.dart       durum rozeti (ikon + etiket zorunlu)
├── app_section_header.dart    başlık (semantics header)
├── app_submit_button.dart     gönderim kilidi
├── app_confirm_dialog.dart    açık onay
├── app_content_width.dart     geniş ekranda okunabilir genişlik
├── app_adaptive_sheet.dart    sheet / dialog seçimi
├── app_responsive_grid.dart   sütun sayısı hesabı
└── app_state_views.dart       loading / error / empty / unauthorized
```

Kalıcı karar: finansal anlam renkleri `ColorScheme` rollerine bindirilmez,
ayrı bir `ThemeExtension` taşır — `adr/0006-financial-color-theme-extension.md`.

Kuralların uygulanması iki kapıya bağlıdır: kontrast ve pencere sınıfı birim
testleriyle, "ham renk / ölçek dışı boşluk / doğrudan genişlik karşılaştırması
yok" kuralı ise kaynak kodu tarayan yapısal bir testle
(`test/architecture/design_tokens_test.dart`). İkincisi backend'deki mimari
testlerin Flutter tarafındaki karşılığıdır: ihlal her zaman henüz testi olmayan
yeni bir dosyada ortaya çıkar.

Ayrıntı ve yeni ekran kontrol listesi: `documentation/design-system.md`.

## Hata cümlesini istemci üretir

Sunucu kararlı bir **makine kodu** gönderir (`transactions.not_found`,
`budgets.scope_unresolved`); o kodun hangi dilde, hangi tonda ve hangi
yönlendirmeyle okunacağı istemcinin işidir. `ProblemDetails` içindeki `detail`
alanı bu yüzden **hiçbir koşulda ekrana yazılmaz**.

Kural yeni değil ama uygulaması eksikti: 27 Ağustos 2026 kabul turunda
`The scope could not be resolved from the request, the account or the category.`
cümlesi Türkçe arayüzde göründü. Sözlükte karşılığı olmayan her kod sunucunun
kendi cümlesine düşüyordu ve o cümleler geliştiriciye konuşuyor, çoğu İngilizce
ve hiçbiri kullanıcının o ekranda ne yapabileceğini bilmiyor.

Çeviri tek yerde (`lib/core/network/api_error_messages.dart`) ve üç katmanlı;
ilk tutan kazanır:

| Katman | Ne yapar | Örnek |
|---|---|---|
| Tam kod | Kendi cümlesini hak eden kod. Ölçüt: kalıptan çıkan cümle kullanıcıya **ne yapacağını** söyleyemiyorsa buraya yazılır | `recurring.has_realized_history` → "…silinemez. Durdurmak için planı duraklatabilirsiniz." |
| Kalıp | Kodlar `<alan>.<sebep>` biçiminde ve sebep tarafı tekrar ediyor. Alanın Türkçe adı sebebin şablonuna konur | `counterparties.not_found` → "Cari hesap bulunamadı…" |
| Nötr yedek | Hiçbiri tutmazsa. Bilmediği hatayı tarif etmeye çalışmaz | "İşlem tamamlanamadı. Lütfen tekrar deneyin." |

Üçüncü katman kuralın **kapısıdır**: istemci güncellenmeden sunucuya yeni bir
kod eklendiğinde kullanıcı İngilizce bir cümle değil, anlamlı ve nötr bir cümle
görür. Envanteri tek tek eşlemek yerine kalıp katmanının olması da bunun içindir
— backend bugün ~250 kod üretiyor ve her birine elle cümle yazan bir sözlük,
ilk yeni koddan sonra yine sunucunun cümlesine düşerdi.

`ApiException.message` bu yüzden daima sözlükten gelir; `ApiException.local`
istemcinin kendi hatalarını (ağ, zaman aşımı, biçimsiz cevap) aynı yoldan
geçirir. Kapı testi: hiçbir kod İngilizce bir cümleye dönmemeli
(`test/core/network/api_error_messages_test.dart`).

## Log ve hata sınırı (Aşama 06.1 Grup 4)

Kullanıcının parası, kimliği ve sırrı **log gövdesine girmez**; hata cevabı da
**sunucunun iç yapısını anlatmaz**. İkisi ayrı sınırdır ve ayrı kapıları var
(`LeakageTests`).

Uygulamanın kendi log satırları bilerek yoksuldur: ele geçmemiş bir istisna
yalnız **türünü** ve `traceId`'sini yazar, mesajını ve yığınını değil; posta
sağlayıcısı yalnız sonucu yazar, adresi ve kodu değil. Bu, log seviyesinden
bağımsız bir kuraldır ve kapısı da öyle ölçer: bütün süzgeçler kaldırılıp
`Trace`'e inildiğinde bile `BusinessFinance.*` kategorilerinde hassas bir değer
geçmemeli.

Framework tarafında bir sınır daha var ve o **yapılandırmadadır**: ASP.NET Core
istek satırını **sorgu dizesiyle birlikte** `Information` seviyesinde loglar.
Bugün sorgu dizesinde yalnız kimlik, tarih, enum ve bayrak taşınıyor — hiçbir
tutar, açıklama veya ad oraya konmuyor. `Microsoft.AspNetCore` kategorisinin
`Warning`'de kalması bu yüzden bir gürültü tercihi değil, sınırın kendisidir ve
testle tutulur.

Hata cevabı tarafında ProblemDetails yalnız `title`, `detail`, `code` ve
`traceId` taşır; yığın izi, SQL metni, iç dosya yolu ya da framework sürümü
taşımaz. **Development ve Production ayrı ayrı** ölçülür: geliştirme profiline
özel bir ayrıntılı hata sayfası yoktur ve yanlış ortamda çalışan bir sunucu bu
yüzden fazladan bir şey anlatmaz. `traceId` bilerek dışarıda tutulur — içerik
taşımaz ve kullanıcının destekle konuşurken söyleyebileceği tek şeydir.

İstemci tarafında ekrana çıkan cümlenin kaynağı ikidir: `ApiErrorMessages`
sözlüğü ya da ekranın kendi sabit Türkçe metni. Yakalanan hatanın kendisini
metne çevirmek (`$error`, `error.toString()`) sunucunun iç yapısını ekrana
taşırdı; kaynağı tarayan bir test bunu tutar
(`test/core/network/error_surface_test.dart`). `error.message` serbesttir,
çünkü o değer sunucudan gelmez — sözlüğün ürettiği cümledir.

## Borç açılışı ve faiz mimarisi

Borç, para hareketi olan kavramlar arasında **hiçbir yazma modeli
üretmeyen** tek kavramdı. Taksit ödemesi yalnız `PaymentAccountId` yazıyordu ve
bakiye etkisi altı ayrı repository'de elle yazılmış LINQ ile hesaplanıyordu;
borcun *açılışı* ise hiçbir kayıt üretmiyordu. Sonuç, bakiye ile gider
raporunun birbirini tutmamasıydı.

### Açılış birinci sınıf bir olay

`DebtAgreement` artık bir `DebtSourceType` taşır ve tam olarak bir kaynağı
doludur — `RecurringSourceType` deseninin aynısı, hem Domain invariant'ı hem
SQL check constraint'i:

```text
Cash      -> OpeningAccountId dolu, CategoryId boş
             açılış: hesap ± anapara, gelir/gider yok
Expense   -> CategoryId dolu, OpeningAccountId boş  (yalnız borç yönünde)
             açılış: kategorili gider + anapara, bakiye etkisi yok
Unrecorded-> ikisi de boş; yalnız migration ve şema 4 öncesi yedekler üretir
```

Ayrı bir tablo eklenmedi: sözleşmenin kendisi açılış kaydıdır, tıpkı
`CreditCardCharge`'ın harcamanın kendisi olması gibi. Okuma modelleri bu
satırları birleştirir.

### Faiz

Anüite (azalan bakiye), nominal yıllık oran, aylık = yıllık / 12. Saf Domain'de
`AmortizationSchedule`; iki yön de var, ters yön kapalı formülü olmadığı için
ikiye bölme kullanır. Para kanonik, oran türetilmiştir.

Taksit başına anapara/faiz payı **saklanır**. Bu bir projeksiyon önbelleği
değil, sözleşme anında sabitlenen bir özelliktir; aylık gider raporu faiz
payını SQL'de toplamak zorunda ve anüite ayrımı EF LINQ'e çevrilmiyor.
Ayrımı olmayan (kolonlardan önce yazılmış) satırlar sıfır faiz katar.

Gerekçelerin tamamı: `adr/0009-debt-source-and-annuity-interest.md`.

### Net varlıkta borç kalan anaparadır

`netWorth = likit varlık − kart borcu + kalan alacak anaparası − kalan borç
anaparası`. Gelecekteki faiz yükümlülük sayılmaz: doğmamış bir maliyettir ve
ödendiği ay hem gidere yazılır hem borcu azaltır, iki kez düşülemez. Ayrımı
olmayan bir taksitte tamamı anapara sayılır — bilinmeyen bir ayrımda borcu
olduğundan büyük göstermek, yok saymaktan güvenlidir.

`DebtResponse.RemainingAmount` bundan ayrıdır ve kalan **ödemelerin** toplamı
olmaya devam eder: o alan "daha ne kadar ödeyeceğim" sorusunu yanıtlar.

Gerekçe: `adr/0010-net-worth-measures-debt-at-principal.md`.

## Kategori ve hesap okumaları — 13 Ekim 2026

`IFinancePageReader` / `EfFinancePageReader` mevcut iki kanonik listeden okur.
`RecognizedItem` kaynak kimliğini/türünü, bağlı işlemi ve tutarını, hesap/kart/
kişi kimliklerini ve giriş anını taşır. Kategori toplamı, dağılım, kesişimli
menüler ve yılın ayları aynı listeyi SQL'de toplar. `AccountMovement` kaynak,
karşı hesap, kategori, kişi/kart ve içindeki kısım bilgisini taşır; sayfa
toplamı ve listesi aynı sorgunun farklı okumalarıdır. Görünen satırların ortak
işlem bilgisi yalnız sayfadaki kimlikler için birleşik projeksiyondan okunur.
50 satırlık SQL sayfalaması ve sınırlı sorgu bütçesi testle korunur.

Bir POS yatışı gerçekten yatırılan tutarıyla tek hesap hareketidir; bağlı
kesinti gideri hesapta tekrar çıkarılmaz. Transfer çıkışı masraf dahil tek
harekettir; hedefe yalnız transfer tutarı girer. Net bakiye aynı kalır;
Kasa'nın günlük giren/çıkanı da bu tutarları okur. Gelir/gider raporunda
kesinti ve masraf sıradan gider olarak kalır (`RecognizedItems`).

Kategoride nullable `CategoryRole` vardır. Dört rol ad yerine bulunur;
rol kategorisi iki kapsama açık kalır ve kullanıcı/rol tekildir. Yeni ödeme
gerektiğinde eksik faiz rolü açılır; eski faiz de rolden okunur. Transfer
`FeeTransactionId` ve bağlı gideri taşır; aynı `SaveChanges` gider ve transferi
yazar, iptal ikisini birlikte değiştirir. İlk rolü eşzamanlı açan istekler SQL
tekliğinin kazanan kaydını paylaşır. Yedek v12 yazar ve v11'i yükselterek okur.

## Finans sayfalarının Flutter katmanı — 13 Ekim 2026

`FinanceReportPage` (özet/kategori/hesap/yolda), `AccountsOverviewPage` ve
`TransferPage` açık tipli `FinancePageRepositoryContract` üzerinden çalışır.
`FinancePageRepository → ApiClient` yalnız veri katmanında JSON okur;
`FinancePageController` seçim, istek nesli, revision, 50 satırlık devam,
bayat veri ve oturum durumunu yönetir. `TransferController` 250 ms gecikmeli
sunucu önizlemesini ve kaydetme yarışını yönetir. Dispose edilen veya eski
bir seçime ait yanıt yeni sayfanın durumunu değiştirmez.

Toplam, pay, çubuk oranı, ay sonu bakiyesi ve transferin toplam çıkışı hazır
DTO alanlarıdır; istemcide ikinci finansal toplam üretilmez. Kategori
kaleminin `scope` alanı, bağlı nötr işlemin kapsamından bağımsızdır: masraflı
transferin kendisi kapsamsızken gider parçası kendi gerçek kapsamını taşır.

İşlemler ve yeni sayfalar aynı `ActivityTile` ve `showActivityDetail`
açıcısını kullanır. İşlem ayrıntısı, parça kategorisini sunucudan okur;
POS yatışı mevcut `PosDeposit` paneline, gün sonuna bağlı kayıt mevcut gün
sonu ayrıntısına gider. Bakiye, kalan, limit ve iptal kilitleri bu ortak
açılışta korunur. Eski hesap/transfer sekmesi ve kart feature'ındaki transfer
liste/form/ayrıntı kopyaları kaldırıldı; kart akışı kendi feature'ında kalır.

## Kişinin hesabında borç para ve kişinin türü — 17 Kasım 2026 (ADR 0022)

`CounterpartyLoan` kişiye verilen ya da kişiden alınan borç paradır: **taşır**
(ADR 0014). Hesap bakiyesini değiştirir, kişinin bakiyesini artırır, gelir ya
da gider yazmaz; kategori ve kapsam taşımaz. Borçlandırmayla (`CounterpartyCharge`)
aynı tabloda durmaz: borçlandırmayı okuyan her yol onu gelir ya da gider diye
okur ve unutulan tek bir süzgeç borç parayı sessizce gelir yazardı. Ayrı
tablonun okumalarda unutulması ise bakiyeyi görünür biçimde bozar ve
`MoneyFoundation_*` ile kişi testlerinde yakalanır.

Borç parayı okuyan yerler: kişinin bakiyesi (`CounterpartyBalance`, liste
SQL'i), gecikme (`CounterpartyAging`; alımlarla **tek** `UNION ALL` sorgusunda,
kişi listesi iki sorguda kalır), işlem sonrası açık bakiye (`CounterpartyNet`),
hesap hareketleri (`AccountMovements`; para yollarından biri), birleşik akış
(`counterparty-loan`), hesap sayfası, kişi silme (geçmiş sayılır), hesap
silme ve yedek (v14). `RecognizedItems`e **girmez**.

Avans ayrı bir kayıt değildir: tahsilat ya da ödemedir. Kişinin bakiyesi iki
toplamdır (alacak, borç) ve borç para kendi tarafına yazılır; avans borç para
gibi yazılsaydı sonraki satıştan düşmezdi.

`Counterparty.Scope` kişinin türüdür (nullable; eski kişide boş, uydurulmaz).
Listeyi böler, kaydın rapordaki kapsamı değildir: borçlandırmanın kapsamı
`TransactionScopeResolution.Resolve(seçim, kategori, kişinin türü)` ile
kurulur, türü boş eski kişide profil karar verir. Gün sonu yalnız `İşletme`
kapsamlı veresiye satışı sayar. Borçlandırma istek kimliği taşır
(`RequestScopedId`, amaç `counterparty-charge`); borç para da (`counterparty-loan`).

Satış ya da alımla birlikte o gün alınan ya da verilen peşin veya avans tutarı
(`paidNow`) sıradan bir `CounterpartyPayment`tır; satışla tek `SaveChanges`te
yazılır ve `PaidWithChargeId` ile ona bağlanır. Bağ hiçbir okumayı değiştirmez
(ödeme kişinin hesabına yazılır, en eski kalemden düşer); yalnız satışın
iptalinde "avans da iptal olsun mu" sorusunu, akıştaki tahsilatın
ayrıntısında bağlı satışın adını (`paidWithTitle` / `paidWithDate`; satış
iptal edildiyse yazılmaz) ve ileride gün sonunun ortak tutarını mümkün kılar. Satış iptali bağlı tahsilatı varsayılan olarak
**iptal etmez**: para gerçekten alındıysa kişinin hesabında kalır.

Kişiye kredi kartıyla ödeme (`CounterpartyPayment.CreditCardId`; hesap o zaman
boş) kart borcudur, gider değildir: `CardDebt` (güncel borç, ekstre, kalan
limit, net varlık) onu kartla ödenen borcun yanında üçüncü kaynak olarak okur;
`AccountMovements` okumaz. Kart sayfasının hareketlerinde ve akışta (kaynak
kartın adı) görünür. Limit, kart harcamasıyla aynı kuralla kullanım durumunda
denetlenir.

Vazgeçme (`CounterpartyWriteOff`) **tanır**: alacaktan vazgeçmek gider,
bağışlanan borç gelirdir; `RecognizedItems`in kaynaklarından biridir (rapor,
kategori dağılımı, bütçe, eğilim onu aynı anda görür). Para hareket etmez;
kişinin bakiyesi, gecikme (ödeme gibi en eski kalemden) ve `CounterpartyNet`
onu ödeme gibi düşer. Kategori kullanımı (`ICategoryUsageReader`) onu sayar.

`Kalanı indirim say` yeni bir kayıt türü değildir: var olan alım indirimidir
(`CounterpartyChargeDiscount`), ödemeyle aynı yazmada en yeni açık alımlara
dağıtılır ve `PaymentId` ile ödemeye bağlanır. Bağlı etkidir (ADR 0021 İ7):
ödemenin iptali onu da geri alır, tek başına geri alınamaz.

**Okumalar (Faz 3).** `Borç ve alacak` listesi `GetDebtBookUseCase`tır: kişi
bakiyeleri (`ListBalancesAsync`, iki sorgu), açık ve kapanmış borçlar
(`IDebtBookReader`) ve kapsam süzgeci için kayıt kapsamları; sabit sayıda
sorgu. Kişi sayfası (`GetCounterpartyPageUseCase`) aynı bakiye ve borç
okumalarını tek kişi için birleştirir; hareketleri birleşik akış (kişi ve
yön süzgeciyle) verir, ayrı bir hareket okuması yoktur. Kişinin hesabındaki
vadeli açık kısımlar `CounterpartyAging.ListOpenDuesAsync` ile gecikmeyle aynı
sıradan bulunur ve planlanan görünüme isteğe bağlı olarak girer.
