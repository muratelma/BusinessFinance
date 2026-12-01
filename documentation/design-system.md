# Tasarım Sistemi

Bu belge uygulamanın görsel ve etkileşim kurallarını tanımlar. Amacı bir stil
kılavuzu olmaktan çok, **yeni ekran eklerken hangi kararların zaten verilmiş
olduğunu** göstermektir: renk, boşluk, kırılım noktası ve erişilebilirlik
kararları ekran başına yeniden verilmez.

Temel Material 3'tür. Özel bir font paketi yoktur.

**Marka rengi akromatiktir** (`#16191D`; karanlık temada `#EDEFF2`). Bu estetik
değil yapısal bir karardır: renkli bir marka rengi, gelir yeşili ve gider
kırmızısıyla birlikte ekranda üç ayrı doygun renk ailesi oluşturuyor ve
hiçbiri öne çıkmıyordu. Akromatik markayla ekranda **anlamlı renk yalnız
ikidir** — yeşil gelir, kırmızı gider — ve renk yalnız bilgi taşır
(bkz. `adr/0007-achromatic-brand-and-own-surfaces.md`).

Buton, kayan eylem butonu ve seçili durum gibi vurgular bu akromatik renkle
boyanır; para göstergeleri dışında renk kullanılmaz.

## Token'lar

Hepsi `lib/core/theme/` altındadır.

### Boşluk — `AppSpacing`

| Ad | Değer | Kullanım |
|---|---|---|
| `xxSmall` | 2 | Başlık ile alt satırı arası (tasarımda `gap: 2`) |
| `xSmall` | 4 | Satır içi küçük ayrım |
| `small` | 8 | Liste öğeleri arası, chip iç boşluğu |
| `compact` | 12 | Kart ve satır içinin sık adımı (10 Kasım 2026'da merdivene girdi; önceden `small + xSmall` diye yazılıyordu) |
| `medium` | 16 | Sayfa ve kart iç boşluğu, bölüm arası |
| `large` | 24 | Bölüm grubu ayrımı |
| `xLarge` | 32 | Büyük ayrım |
| `xxLarge` | 48 | Boş durum çevresi |
| `fabClearance` | 96 | Kaydırılabilir listenin altına bırakılan pay |

`fabClearance` ölçeğin bir adımı değildir; son satırın kayan eylem butonunun
altında kalmaması için tek amaçlı bir yerleşim sabitidir.

`step6`, `step10`, `step14` ve `step20` **geçici ara adımlardır**: bileşen içi
ince ayarlarda toplama olarak yazılan değerler korunarak adlandırıldı
(10 Kasım 2026). Yeni kodda kullanılmaz; komşu adıma birleşmeleri ayrı bir
karardır. İki `AppSpacing` adını toplamak yerine merdivenin adımı seçilir;
toplama yalnız yerleşim hesabında kalır (klavye payı, girinti, menü genişliği).

Ölçekte olmayan bir değere ihtiyaç duyduğunuzu düşünüyorsanız önce yakın adıma
yuvarlayın. Ölçeği büyütmek, her ekranın kendi ara değerini uydurmasına giden
ilk adımdır.

### Köşe yarıçapı — `AppRadius`

| Ad | Değer | Kullanım |
|---|---|---|
| `card` | 20 | Kart, panel, liste kutusu |
| `field` | 16 | Form alanı, buton yüzeyi |
| `sheet` | 28 | Bottom sheet ve dialog |
| `chip` | 999 | Rozet, etiket |

### Pencere sınıfı — `AppBreakpoints`

Material 3 pencere boyut sınıfları:

```text
< 600 dp    compact    telefon dikey
600–839 dp  medium     telefon yatay, küçük tablet
>= 840 dp   expanded   tablet ve üzeri
```

`contentMaxWidth` = 720 dp: ray açıldığında sayfa içeriğinin sınırı.

Genişlik **doğrudan karşılaştırılmaz**. `context.windowSize` okunur; yapısal
test `maxWidth >= <sayı>` biçimindeki karşılaştırmaları reddeder. Bunun nedeni
somut: shell 720, planlama 700 kullanıyordu ve aynı kavramın iki eşiği
ekranları birbirinden farklı davrandırıyordu.

### Yüzeyler — `AppSurfaces`

| Token | Kullanım |
|---|---|
| `canvas` | Sayfa zemini |
| `card` | Kart, panel, liste yüzeyi |
| `cardMuted` | Kart içi ikincil bölge: ikon kapsülü, ilerleme yolu, arama alanı |
| `border` | Kartı zeminden ayıran ince kenarlık |
| `borderStrong` | Seçili kart, form alanının kenarı (alanın zemini `card`; 28 Ekim 2026, hesap seçici teslimi); parçalı seçicinin kenarı |
| `overlay` | Yüzen katmanların gölgesi |

**Kart zeminden kenarlıkla ayrılır, gölgeyle değil.** Gölge yalnız gerçekten
yüzen katmanlara ayrılmıştır (`AppElevation`):

| Ad | Değer | Nerede |
|---|---|---|
| `flat` | 0 | Kart, panel, liste |
| `raised` | 3 | Kayan eylem butonu |
| `floating` | 6 | Bottom sheet, dialog |

Her kart gölge taşısaydı derinlik bilgisi anlamını yitirirdi: her şey
yüzüyorsa hiçbir şey yüzmüyordur.

### Mürekkep merdiveni — `AppSurfaces.ink*`

Bir ekranda üç okuma kademesi vardır ve hepsi birden koyu olamaz.

| Token | Nerede | Aydınlık | Karanlık |
|---|---|---|---|
| `ink` | satır başlığı, tutar, ekran başlığı | `#16191D` | `#EDEFF2` |
| `inkMuted` | tarih, kaynak, açıklama, alt satır | `#5C6572` | `#A5ADB8` |
| `inkFaint` | bölüm etiketi, yer tutucu, sayaç | `#646D7A` | `#8E97A3` |

`colorScheme.onSurface` ve `onSurfaceVariant` bu paletten verilir. Önceki
sürümde `ColorScheme.fromSeed`'in ürettikleri kullanılıyordu; akromatik seed
ile ikisi de koyu çıkıyor, aralarında okunabilir bir kademe farkı olmuyor ve
ekran baştan sona siyah okunuyordu.

**Soluk olmak silik olmak değildir:** üç kademe de AA normal metin eşiğini
geçer (en soluğu 4,63:1). Kademelerin gerçekten ayrıştığı testle sabitlenir —
en güçlü ile en soluk arasında en az iki kat kontrast farkı olmalı.

Renkli zeminde (tintli metrik kutusu) bu merdiven **kullanılmaz**; orada
`on*Container` geçerlidir, çünkü merdiven nötr yüzeylere göre ölçülmüştür.

### Finansal renkler — `AppFinanceColors`

Her rolün **tam olarak iki tonu** vardır ve ikisi de adı konmuş token'dır
(bkz. ADR 0008). Ton seçimi tesadüf değildir; hangisinin nerede kullanılacağı
adından okunur.

| Token | Nerede | Eşik |
|---|---|---|
| `income` / `expense` / `neutral` | metin ve ikon | 4.5:1 |
| `incomeFill` / `expenseFill` / `neutralFill` | halka dilimi, çubuk, ilerleme dolgusu | 3:1 |
| `*Container` + `on*Container` | rozet, ikon kapsülü, tintli kutu zemini | çift olarak 4.5:1 |
| `planned`, `cancelled` (+ çiftleri) | plan ve iptal durumları | 4.5:1 |
| `categorySlices` | kategori dağılımı dilimleri | 3:1 |

Aydınlık palet (karanlık palet ayrıdır, aynı değerler koyu yüzeyde okunmaz):

| Rol | Metin | Dolgu |
|---|---|---|
| Gelir | `#137D3F` | `#209E54` |
| Gider | `#CF2E1F` | `#E5544A` |
| Nötr | `#0B6AD6` | `#2589FA` |

Metin tonları eşiğin **hemen üstünde** seçilmiştir; daha koyu bir ton daha
güvenli değil, yalnızca daha ölüdür.

Üç kural:

1. **Alfa'dan ton türetilmez.** `income.withValues(alpha: 0.12)` gibi bir
   kapsül zemini, altındaki yüzey değiştikçe farklı bir renge dönüşür ve
   hiçbir yerde ölçülmüş bir değer olmaz. Kapsül `*Container`, üstündeki
   ikon/tutar `on*Container` kullanır.
2. **Marka rengi dolgu değildir.** `colorScheme.primary` akromatiktir ve bir
   ilerleme şeridinde veya grafik sütununda siyah kütleye dönüşür. Marka
   rengi buton ve seçili sekme gibi **eylem** yüzeylerinde kalır.
3. **Nötr rol mavidir, mor değil.** Mor, gelir yeşili ve gider kırmızısıyla
   aynı ailede olmayan üçüncü bir doygun hue açıyordu.

Renkli zeminde gösterilen tutar `AppMoneyText(onContainer: true)` ister:
yüzeye göre seçilmiş rol tonu kendi container'ı üzerinde 3,95:1'e düşer.

### Tipografi — `AppTypography`

Metin ölçeği ürün rollerine göre tanımlıdır; ekranlar ham `textTheme` seçimi
yapmaz.

| Rol | Stil | Nerede |
|---|---|---|
| Hero metrik | `displaySmall` 32/700 (10 Kasım 2026'da 36'dan indi) | Sayfanın ana sayısı: Özet'in neti, Kasa bakiyesi, kart borcu, toplam bakiye |
| Ekran başlığı | `headlineSmall` 24/700; `AppPageHeader` ana sekmede 26/700, geri oklu sayfada 22/600, harf aralıksız | Sayfa başlığı |
| Kart metriği | `titleLarge` 22/700 | Kart içi tutar |
| Bölüm başlığı | `titleMedium` 18/600 | `AppSectionHeader` |
| Satır başlığı | `titleSmall` 16/600 | Liste satırı |
| Gövde | `bodyLarge/Medium` 16/14 | Açıklama metni |
| Yardımcı | `bodySmall` 14 | Tarih, kaynak, alt satır |
| Etiket | `labelMedium/Small` 13/13, harf aralıklı | Metrik etiketi, rozet, alt çubuk |

Ölçek 27 Eylül 2026'da Claude Design teslim paketinin token'larıyla
(`tokens/typography.css`) birebir eşitlendi; önceki ölçek bir kademe
küçüktü.

**Harf aralığı tek kuraldır** (10 Kasım 2026): gövde, başlık, düğme ve para
metni bütün uygulamada harf aralıksızdır; sıfır temada açıkça yazılır, çünkü
boş bırakılan kademe Material'ın aralığını devralır. Aralık taşıyan yalnız
hero metrik ve `headlineSmall` (sıkı) ile 13 puntoluk etiketlerdir (açık).
Sayfayı ya da paneli harf aralıksız çizmek için sarmalayıcı yoktur;
`AppUntrackedText`, `AppTypography.untracked` ve `AppTextTracking` kalktı.

**Yazı boyu sayıyla yazılmaz** (10 Kasım 2026). Metin boyunu tema kademesinden
alır; kademenin yalnız boyunu isteyen yer `AppTextSizes` adını seçer
(`lib/core/theme/app_typography.dart`). Tema kademeleri de aynı adları okur,
bu yüzden bir boyu değiştirmek tek satırdır.

| Ad | Boy | En sık nerede |
|---|---|---|
| `leafMonth` | 11 | Tarih yaprağının ayı (44×48 sabit kutu) |
| `micro` | 12 | Grup etiketi, rozet |
| `caption` | 13 | Alt satır, yardımcı not, etiket kademeleri |
| `body` | 14 | Gövde ve yardımcı metin |
| `compact` | 15 | Seçici, menü ve sık satırlar |
| `row` | 16 | Satır başlığı, düğme, geniş gövde |
| `leafDay` | 17 | Tarih yaprağının günü |
| `section` | 18 | Bölüm başlığı |
| `metric` | 22 | Kart içi tutar, onay başlığı, geri oklu sayfa başlığı |
| `screenTitle` | 24 | `headlineSmall` |
| `pageTitle` | 26 | Ana sekme başlığı |
| `amount` | 28 | Panelin ve özet kartının büyük tutarı |
| `hero` | 32 | Sayfanın ana sayısı |

Tarih yaprağının iki boyu yalnız ona aittir: 12 ve 16'ya çekilince yaprak
büyük yazıda kutusundan taşıyor (test yakaladı), bu yüzden kendi adıyla durur.
Sıkı boş durumun başlığı 17'den 16'ya (`row`) indi. Sayfanın ana sayısı üç
kademedir: ana sayı 32 (`hero`), alt sayfanın ve panelin toplamı 28
(`amount`), kart içi toplam 22 (`metric`).

**Panelin kenarı sayfanın kenarıdır** (10 Kasım 2026): alttan açılan form ve
ayrıntı panelleri 16 dp kenarla çizilir; `AppFormSheet` başlık, gövde, hata ve
eylem satırı boşluklarını `AppSheetInsets`'ten alır (`app_spacing.dart`).
Panelin ilk satırı tutamacın hemen altından başlar (`AppSheetInsets.top`:
telefonda 0, geniş ekranın tutamaçsız kutusunda 24). Eylem satırı sabit
olmayan panel (ayrıntı, menü, süzgeç) gövdesini `AppSheetInsets.detail` ile
kurar: kenar 16, son 24. Eylem düzeni iki kalıptır: form panelinde sağa yaslı
`Vazgeç` ve dolu düğme, ayrıntı panelinde tam genişlikte 48 dp düğmeler.
Panel başlığı `titleLarge` 22/700'dür.

**Köşe yarıçapı ve düğme boyu sayıyla yazılmaz** (10 Kasım 2026): `AppRadius`
(`card` 20, `field` 16, `inner` 12, `small` 8, `sheet` 28, `chip`) ve
`AppSizes` (`button` 48, `menuButton` 40, `rowButton` 36; Özet'teki bütçe halkası `ring` 52 ve çizgisi `ringStroke` 5; borç-alacağın
`sideBadge` 18, `sideBadgeIcon` 10, `infoCapsule` 24, `quickTile` 52; form alanının
boyu `fieldHeight` 56 — alana benzeyen öğe, ör. kredi türü kutusu ve kişi alanı, bu
boyda durur, 30 Kasım 2026). İşaretin içindeki harf (₺'li para) çapa oranlıdır:
`AppTextSizes.glyphRatio` (0,66). Tek haneli yarıçap
grafik işaretidir ve ada bağlanmaz. Onay (`AppConfirmDialog`) 27 Kasım
2026'dan beri alttan açılan paneldir ve panel kenarlarını kullanır.

**Bilgi notu ve işlem satırı tek boydur** (10 Kasım 2026): `AppInlineNotice`
ve `ActivityTile` 13 Ekim tesliminin sıkı boyunda çizilir, `compact`
parametreleri kalktı; `AppRow`'un hiç kullanılmayan `compact`'ı da kalktı.
`AppEmptyView` iki boyda kalır: boş durumlar yeniden tasarlanacak. Giriş akışı (`features/auth`) kendi
oranlı ölçeğini kullanır (`NomivaScale`), avatarın harfi dairenin çapına
oranlıdır; `design_tokens_test.dart` bu ikisi dışında sayıyla yazılmış boyu
reddeder.

`AppMoneyText` tasarım sisteminin para ölçeğini `size` ile alır: `hero`
(32/700), `metric` (22/600), `row` (16/600), `body` (14/400). İptal edilmiş
tutar soluk renkte ve **üstü çizili** yazılır.

Para için iki yardımcı vardır: `AppTypography.money` (sabit genişlikli rakam,
harf aralıksız) ve `heroMoney` (ek ağırlık ve sıkı harf aralığı). Orantılı rakamlarda tutar
sütunu kayar ve `1.000,00` ile `9.999,99` göz kaydırmadan karşılaştırılamaz.

Etiketler büyük harfe çevrilmez: Türkçede `i/İ` dönüşümü tuzaklıdır ve ekran
okuyucu büyük harfli metni farklı okuyabilir. Ayrım harf aralığı ve ağırlıkla
yapılır.

## Bileşenler

`lib/core/widgets/` altında.

| Bileşen | Ne yapar |
|---|---|
| `AppCard` | Tek kart yüzeyi: kenarlık, yarıçap, seçili durumu |
| `AppMetricTile` | Bir sayı ve ne olduğu; `standard` ve `hero` boyları; `tinted` ile rolünün zemini |
| `AppListRow` | İkon kapsülü + başlık + alt satır + sağ blok; `titleMaxLines` ile başlık satır sayısı |
| `AppMoneyText` | Tutarı biçimler, rengini etkiden alır, sabit genişlikli rakam kullanır, ekran okuyucuya cümle verir |
| `MoneyText` | Biçimlendirmenin kendisi: dört ondalıklı sunucu dizesini **iki** basamağa yuvarlar, binlik ayırır; `percent` oranlar, `editable` düzenlenebilir alana önceden doldurulan tutar için (yuvarlamaz, yalnız son sıfırları atar) |
| `DateText` | `yyyy-MM-dd` sunucu tarihini okunur hâle getirir: `dayMonth`, `dayMonthYear`, `monthYear`. Ay adlarının tek kaynağı |
| `AppStatusChip` | Durum rozeti; ikon **ve** etiket zorunlu; en az 32 dp yüksek |
| `AppRowAction` | Bir liste satırının kendi eylemi (`Öde`, `Tahsil et`, `Gerçekleştir`, `Sil`); çerçeveli, rozetle aynı yükseklikte |
| `AppSectionHeader` | Bölüm başlığı; ekran okuyucuya `header` olarak bildirilir |
| `AppMenuGroupLabel` | Açılır listedeki grup başlığı; seçeneklerden boyut, renk ve harf aralığıyla ayrılır |
| `AppSubmitButton` | Gönderim butonu; istek uçarken ikinci dokunuşu yutar |
| `AppConfirmDialog` | Geri alınması zor eylemden önce açık onay |
| `AppFormSheet` | Veri giren panellerin kabuğu: başlık, kaydırılan gövde, eylem satırı |
| `AppFormField` | Panel alanlarının ortak dikey aralığı |
| `AppCodeInput` | E-postayla gelen kısa kodun alanı: her rakam kendi kutusunda (yükseklik `AppSizes.button`, köşe `AppRadius.inner`, rakam 22/600). Kutular yalnız çizimdir; yazılan tek bir görünmez `TextField`'dadır, böylece yapıştırma ve ekran okuyucu tek alanla çalışır. Son rakamda `onCompleted` bir kez çağrılır |
| `AppDateField` | Tarih seçen form alanı; metin alanlarıyla aynı dekorasyonu kullanır. Olmuş bir kaydın formu `lastDate` olarak bugünü verir (gelir, gider, harcama, ödeme, tahsilat, transfer, borç başlangıcı); vade, plan başlangıcı ve hedef tarihi vermez. Değer aralığın dışındaysa takvim en yakın sınırda açılır |
| `AppContentWidth` | Geniş ekranda içeriği okunabilir genişlikle sınırlar |
| `AppAdaptiveSheet` | Telefonda bottom sheet, geniş ekranda ortalanmış dialog |
| `AppResponsiveGrid` | Sütun sayısını kartın en küçük okunabilir genişliğinden türetir |
| `AppScopeSwitch` | Uygulamanın tek kapsam anahtarı: `Hepsi · İşletme · Şahsi` |
| `AppScopeField` | Formdaki düzeltilebilir kapsam çipi; altında değerin nereden geldiği yazılı |
| `AppScopeSection` | Formun taraf bölümü: tek taraflı kategoride `AppScopeInfoRow`, iki tarafa açık kategoride `AppScopeField`. Formlar çipi doğrudan değil bunu kullanır |
| `AppScopeInfoRow` | Sorulmayan tarafın bilgi satırı: `Şahsi · kategoriden`. Taraf vurgulu, nedeni soluk; dokunulmaz, ekran okuyucu tek cümle okur |
| `AppLoadingView` / `AppErrorView` / `AppEmptyView` / `AppUnauthorizedView` | Ortak durum ekranları |
| `AppPageHeader` | Sayfa başlığı: 64 dp satır, sağda 48 dp ikon eylemleri, isteğe bağlı geri oku. Ana sekmede 26/700, geri oklu sayfada 22/600. Ölçüler "Başlık ve boşluk standardı" bölümünde |
| `AppAvatar` | Hesabın avatarı: marka zemininde e-postanın baş harfleri; doğrulanmamış e-postada kırmızı nokta |
| `AppIconCapsule` | Satır başındaki yuvarlak kapsül; zemin rolün `*Container`, ikon `on*Container` tonu. Kapsüllü listelerde ayırıcı 72 dp'den başlar (`rowInset`) |
| `AppRow` | Kart içi satır: serbest baş (kapsül, tarih yaprağı), 16/600 başlık, iki satırlık alt metin, sağ öğe; büyük yazıda sağ öğe alta iner |
| `AppDividedColumn` | Satırlar arasına yazının başladığı yerden ayırıcı çizer |
| `AppStatusTag` | Dolgusuz durum etiketi: ikon 16 + metin 13/600, rolün metin renginde (Tuttu, Eksik, Yolda, Sayılmadı). Dolgulu `AppStatusChip` yalnız sayfadaki tek önemli durum için |
| `AppCardHead` | Kartın başlık şeridi: 52 dp, solda 15/600 başlık + gri meta, sağda durum, altında kenar çizgisi |
| `AppTextAction` | Bölüm başlığının sağındaki dolgusuz metin eylemi (`+ Ekle`, `Tümü ›`), 48 dp dokunma alanı. Formun içindeki bağlantıda `underlined: true` ile altı çizilir (`Parolamı unuttum`, `Kodu yeniden gönder`, `Tekrar dene`; giriş ekranındaki bağlantılar gibi) |
| `AppDateLeaf` | Takvim yaprağı 44×48: gün 17/700, ay 11/600 |
| `AppDetailBlock` / `AppDetailRow` | Panel içindeki gri etiket–değer bloğu (işlem detayı, POS detayı) |
| `AppSegmentRail` | Tek parça seçim rayı: gri zemin, seçili dilim beyaz + güçlü kenar. `selected: null` seçimsizdir; kapsam anahtarı, kasa seçici ve gün sonu toplu cevabı bunu kullanır |

Birkaç bileşenin sözleşmesinde neden şu kararların olduğu:

- **`AppMoneyText` işaret koyarken nötr hareketi atlar.** Transfer ne kazanç ne
  kayıptır; işaret koymak onu gelir/gidere benzetirdi.
- **`AppStatusChip` ikonu ve etiketi zorunlu alan yapar.** "Hiçbir bilgi yalnız
  renkle taşınmaz" kuralı böylece hatırlanması gereken bir şey olmaktan çıkıp
  imzanın parçası olur.
- **`AppSubmitButton` kaçan hatayı bildirir.** `onPressed` senkrondur ve dönen
  future'ı kimse beklemez; sessizce yutulsa hata kaybolurdu. Kilit `finally`
  içinde açılır, çünkü bir ağ hatası butonu kalıcı olarak ölü bırakmamalı.
- **`AppConfirmDialog` `null`'ı asla onay saymaz.** Barrier'a dokunup kapatmak
  bir karar değildir.
- **`AppListRow` ikonu sabit boyutlu bir kapsüle koyar.** Farklı uzunluktaki
  başlıklar arasında sol kenar hizası böyle korunur.
- **`AppMetricTile` kendini tek cümlede duyurur.** Parçalar ayrı okunsaydı
  hangi sayının neye ait olduğu kaybolurdu.
- **Özet ekranının hero kartı** üstte işaretli gelir ve gider satırlarını,
  kalın bir çizginin altında ayın netini (hero boyu) taşır; anahtar `Hepsi`
  konumundaysa altındaki gri blokta `İşletme neti` ve şahsi taraf durur. Üç
  sayı da sunucudan gelir; ekran aralarında çıkarma yapmaz. Geçen ayla fark da
  sunucudandır (`periodComparison.netChange`). Şahsi tarafın etiketi
  her zaman `Şahsi net`tir; yön işaretten ve renkten okunur (tasarım teslimi,
  27 Eylül 2026 — eskiden eksi ayda `Şahsi çekim` yazıyordu). **"Kâr" kelimesi hiçbir ekranda kullanılmaz.**
- **`AppFormSheet` panelin kapanışını kendi üstlenir.** Panel içeriği
  `Navigator.pop` çağırmaz; sonucu döndürür, kabuk kapatır. `null` dönmek
  "doğrulama düştü, açık kal" demektir. Bu, kapanışın **tek** bir yerde
  olmasını sağlar ve aşağıdaki tuzağı ortadan kaldırır.
- **`AppFormSheet` üçüncü bir eylem taşıyabilir** (`secondaryLabel` /
  `onSecondary`). Filtre panelindeki `Temizle` bunun tek örneğidir:
  temizlemek vazgeçmekten farklıdır — vazgeçmek hiçbir şey değiştirmez,
  temizlemek boş filtreyi uygular.
- **Tek eylemli panel `Vazgeç` çizmez** (`showCancel: false`). Tek örneği
  e-posta doğrulama panelidir; panel tutamaçla ya da dışına dokunarak kapanır.
  Aynı panel kabuğun kapanış kuralının da tek istisnasıdır: son rakam
  yazılınca kod düğmeye basılmadan denendiği için başarıda paneli kendisi
  kapatır.
- **Kapsam anahtarı tek parça bir raydır** (`AppSegmentRail`). Etiket büyük
  yazıda dilim içinde küçülür, ray taşmaz. Seçili dilim beyaz yüzey ve güçlü
  kenarla ayrılır ve ekran okuyucuya `seçili` olarak söylenir. Dilim 40 dp,
  dokunma alanı rayın iç boşluğunu da kapsar ve 48 dp olur.
- **Anahtar Özet ekranında, kaydırılan gövdenin dışındadır.** Uygulamanın tek
  kapsam denetimi odur ve yükleme, hata ya da boş durumda da yerinde durmalı;
  kullanıcı boş bir liste görüp anahtarı aramamalı. Bölünen diğer ekranlar
  aktif kapsamı **başlıklarında yazar**, denetimi kopyalamaz.
- **Bölünmeyen bölüm, bölünmediğini yazar.** Filtre açıkken sessizce aynı kalan
  bir sayı filtrelenmiş sanılır; net varlık ve hesap bakiyelerinin altında
  toplam gösterdiklerini söyleyen bir satır durur.
- **`AppDateField` kendi görünümünü tanımlamaz.** `InputDecorator` ile tema
  dekorasyonunu okur; tarih alanı yanındaki metin alanlarından ayrı bir tür
  gibi görünmemelidir. Etiketi **her zaman üstte** durur
  (`FloatingLabelBehavior.always`): değer yokken yer tutucu ("Seçilmedi")
  içerik yerinde çizilir ve etiket aşağı inseydi ikisi üst üste binerdi.

### Gezinme ve birincil eylem

- Telefon dikeyde alt çubuk **yüzen bir kapsüldür** (`ShellNavigationBar`,
  `main_shell.dart`; teslim `design/design_handoff_altcubuk`, N7, 10 Kasım
  2026): 64 dp yükseklik, iki yanda 16 dp, tam yuvarlak, kart zemini, 1 dp
  kenarlık ve hafif gölge. Dört sekme ikiye ikiye ayrılır; ortada 64 dp'lik
  yuvada 48 dp'lik marka renginde yazısız `+` (`İşlem ekle`) durur.
- **Kapsülün boyu sabittir, konumu ekranın altından verilir**
  (`ShellNavigationBar.bottomOffset`): hareket çizgisi olan telefonda 22 dp
  (çizginin yaklaşık 8 dp üstü; iPhone'da da Android'de de aynı yer), üç
  düğmeli gezinmede düğmelerin 8 dp üstü, sistem boşluğu yoksa 12 dp. Teslim
  "sistem boşluğu + 8" diyordu; iPhone'da çizgiyle arası 30 dp'ye çıktığı için
  kullanıcı kararıyla değişti (10 Kasım 2026). Hiçbir ölçü ekran yüksekliğinden
  türetilmez; yalnız genişlik ekrana uyar.
- **Çubuk içeriğin üstünde yüzer** (`Scaffold.extendBody`) ve **arkasında
  sayfa renginde bir perde** vardır: içerik kapsülün 24 dp üstünden başlayarak
  silinir, kapsülün altından ve yanlarından görünmez (perdesiz hâlde alttaki
  şeritten satır parçaları görünüyor, ekran kalabalık duruyordu). Çubukla
  birlikte görünen sayfa gövdesini `AppPageInsets.aboveBar` ile kurar: son
  satır perdenin başladığı yerde biter. Klavye açıkken çubuk gizlenir.
- **Seçili sekme** 56 dp'lik gri hapla (sekmenin tamamı), mürekkep rengi ve
  kalın yazıyla anlatılır; ikon dolgulu olmaz (dolgulu `storefront` ve
  `grid_view` kötü duruyordu). İkon 24 dp, yazı 12/16; ikonlar `home`,
  `swap_vert`, `storefront`, `grid_view` (kişisel profilde üçüncü sekme
  `donut_small`). Sekme yazısı büyük yazıda en çok 1,3× büyür, kapsül büyümez.
- Ortadaki `+` **her sekmede kalır**.
- **Sistem alt boşluğu tek yerde ele alınır** (`AppSystemButtonsInset`, uygulama
  kökünde). Hareket çizgili telefonda içerik ekranın altına kadar çizilir;
  açılan sayfanın son satırı ekranın altından 32 dp yukarıda, çizginin yaklaşık
  18 dp üstünde biter. Üç düğmeli Android gezinmesinde sistem çubuğu opaktır:
  içerik düğmelerin üstünde biter ve sayfalar boşluğu sıfır görür, böylece
  liste sonu (32), form sonu (24) ve alt çubuk kendi kuralını düğmelerin
  üstünden uygular. Sayfalar sistem boşluğu için ayrıca pay eklemez.
- Bu yüzden **alt çubuğun olduğu sekmelerde sayfaların kendi kayan butonu
  olmaz**; sayfaya özel ekleme eylemi başlık çubuğuna taşınır. İki kayan buton
  aynı ekranda birbiriyle yarışıyordu.
- Alt çubuğun olmadığı ekranlarda (Kategoriler, Hesaplar, …) sayfanın kendi
  kayan butonu sağ altta kalır: daire, ikon ve tooltip.
- Geniş ekranda kapsül yoktur; birincil eylem gezinme rayının başında durur.
- **Sayfa geçişi** (8 Kasım 2026): alt sekmelerin kökleri (Özet, İşlemler,
  Bütçeler, Diğer) geçişsizdir; alt çubuk yerinde durur. Bir sayfanın üstüne
  açılan her şey (Hesaplar, Kategori özeti, Vergi, formlar…) platformun kendi
  geçişiyle açılır: iPhone'da sağdan kayarak gelir ve **soldan kenarından
  çekince kapanır**, Android'de kendi geçişiyle (`app_router.dart`
  `_sessionPage`). Hepsi geçişsizken iPhone'da kenardan çekerek geri
  dönülemiyordu; bu hareket yalnız kayarak açılan sayfada vardır.
- **Üçten fazla segmentli bir seçicide etiket segmentin içinde durmaz.**
  Segmentler genişliği eşit paylaşır; `Komisyon yok · Tutar · Oran` üçlüsünde
  ilk etiket telefonda kelimenin ortasından bölünüyordu (`Komisyo / n yok`).
  Grubun adı `labelMedium` ile üstte durur (`Komisyon`) ve segmentler kısalır
  (`Yok · Tutar · Oran`) — kapsam seçicisiyle aynı desen. Cihaz kabulünde
  görüldü ve orada düzeltildi.
- **Birleşik feed POS'u iki satır olarak çizer**: `POS satışı` ve
  `POS yatışı`. İki etikette de `kart` kelimesi tek başına geçmez (ADR 0015):
  borçlandığın kart aynı listede yan yana görünüyor. İkonlar
  `point_of_sale_outlined` ve `move_to_inbox_outlined`; ikincisi paranın artık
  yolda olmadığını söyler. Yatış satırına dokununca genel ayrıntı yerine yatış
  ayrıntısı açılır.
- **İşlem satırının adı** (2 Ekim 2026, kullanıcı kararı). Üç kural:
  1. **Üst satır kaydın ne olduğunu söyler, hesap adı olmaz.** Açıklama
     yazıldıysa o; yoksa gelir/giderde kategori, kişiyle ilgili kayıtta kişi,
     para taşıyan kayıtta türün adı (`Transfer`, `Kart ödemesi`, `POS yatışı`).
     Sunucu bu türlerde boş başlık gönderir; adı istemci yazar.
  2. **Sol alt satır nerede olduğunu söyler ve üst satırı tekrar etmez**:
     kategori • POS adı • hesap ya da "kaynak → hedef". POS satışında hesap
     yazılmaz (ayrıntıdadır); yatışta birden çok tahsilat varsa `N tahsilat`.
  3. **Bir kaydın parçası ayrı satır olmaz.** Komisyon satışın, kesinti
     yatışın tutarının **altında** `bodySmall` ile yazılır (`komisyon ₺97,50`,
     `kesinti ₺14,00`). Sol alt satıra konmaz: orası taşardı. İptal edilmiş
     satırda tutarla birlikte üstü çizilir.
  Aynı günün satırları giriş sırasına göre dizilir, en yeni üstte.
- **İşlem ayrıntısı.** `Köken` satırı yoktur (kullanıcı kararı, 2 Ekim 2026:
  ayrıntı kalabalıktı; banka bağlantısı gelirse geri eklenir) — neden iptal
  edilemediğini alttaki kilit notu söyler. Para taşıyan harekette son satır
  **`Bakiye`**dir: o hareketten hemen sonraki hesap bakiyesi (kartta
  `Kart borcu`; transferde iki satır, değer `hesap · tutar`). **Sayının rengi
  paranın yönüdür** (kullanıcı kararı, 2 Ekim 2026): hesaba para girdiyse
  yeşil, çıktıysa kırmızı; kart borcunda ters (borç arttıysa kırmızı). POS
  satışında bakiye **mavidir**: satış gelir yazdı ama hesaba dokunmadı, para
  yolda. Yönü sunucu söyler (`change`), istemci türden türetmez. Sunucudan gelir
  ve panel açılırken bir kez istenir; cevap beklenirken satır `…` ile
  **yerinde durur**, panel sonradan büyümez. POS satışının ayrıntısı
  `POS / Komisyon / Net tutar / Hesap / Geçiş günü` (yoldaysa `Beklenen gün`)
  satırlarını taşır. Yatışın dökümü `Satış / Komisyon / Yatması beklenen /
  Kesinti / Kesinti kategorisi`; transfer masrafı komisyon ve kesinti gibi
  işaretli yazılır (`-₺50,00`). Etiketler yine kısa tutulur; büyük yazıda
  (`usesLargeText`) `AppDetailRow` değeri etiketin altına, sağa indirir —
  etiket esnemediği için tutarı sıkıştırıyordu (14 Ekim 2026).
- **Ayrıntının alt notu önce neyin yazıldığını, sonra neyin sayılmadığını
  söyler**, geniş zamanla (`yazılır`, `sayılmaz`; 14 Ekim 2026, kullanıcı
  kararı): `Masraf gider olarak yazılır; transfer iptal edilirse o da iptal
  olur. Aktarılan tutar gelir ya da gider sayılmaz.` İç terimler (`gelir/gider
  raporu`, `yatış gelir yazmaz`) arayüze yazılmaz.
- **İşlem ayrıntısında hesabın dışındaki "sonrası" satırları** (2 Ekim 2026,
  kullanıcı kararı). Üçü de düz yazılır; yeşil/kırmızı yalnız hesap
  bakiyesinde ve kart borcundadır ("alacağım arttı"nın iyi mi kötü mü olduğu
  belli değildir):
  - Kişinin açık bakiyesi — **etiket ve ikon tarafı söyler**: `Alacağın`
    (`call_received`) ya da `Borcun` (`call_made`), yanında tutar; açık tutar
    yoksa `Cari — Kapandı`. Veresiye/vadeli kayıt, tahsilat/ödeme ve karşı
    tarafı olan tek seferlik borç/alacakta. İlk teslimde satır
    `Cari — ₺100,00 borç` idi; kullanıcı emülatörde fazla tahsilat sonrası
    kimin kime borçlu olduğunu okuyamadı. Dört seçenek çizildi; seçilen bu.
  - **Taraf çevrildiyse tek satır açıklama** gri bloğun hemen altında,
    `swap_vert` ikonuyla: `Alacağın kapandı; ₺100,00 borcun var.` (tersi:
    `Borcun kapandı; … alacağın var.`). Yalnız o hareket tarafı çevirdiğinde
    çıkar (`previousSide` ≠ `side`); ilk kayıt ve kapanış çevirme değildir.
    Cümle nedeni varsaymaz: fazla tahsilat da olabilir, eskiden kalan bir
    borç da.
  - `Kalan` — borç anlaşmasının kalanı; sıfırsa `Kapandı`. Borç açılışı ve
    taksitte.
  - `Limit` — kartın o andaki borca göre kalan limiti; `Kart borcu`nun
    altında. Bugünkü limitle hesaplanır.
  Satırların ikonu ve etiketi tek yerdedir (`_BalanceSlot`): cevap beklenirken
  çizilen `…` satırı ile dolu satır aynıdır, panel boyut değiştirmez. `Kalan
  limit` denendi ve 2.0× yazıda taştı; etiket bu yüzden `Limit`.
- **Tahsilat ile ödeme adını yönden alır.** `Cari tahsilat` / `Cari ödeme`,
  `Alacak tahsilatı` / `Borç ödemesi`; yön gelmezse iki yönü karşılayan eski
  ad kalır. `Alacak tahsilatı` ve `Borç ödemesi` yalnız **tek seferlik**
  alacağın ve borcun kapanışıdır; taksit kendi adını taşır (`Alacak taksidi
  tahsilatı`, `Borç taksidi ödemesi`), çünkü ikisi aynı listede yan yana
  durur. Cari borçlandırma da yönden okunur (`Veresiye satış` / `Vadeli
  alım`), hesaptan yazılan kayıt etkisinden (`Gelir` / `Gider`). Adların tek
  kaynağı `FinancialActivity.kindLabel`dir; hiçbir sayfa adı kopyalamaz.
  Liste satırında ok paranın yönüdür: tahsilatta `kişi → hesap`,
  ödemede `hesap → kişi`. Ayrıntıda `Hesap` hep hesap, `Karşı taraf` hep
  kişidir.
- **`İşlem ekle` launcher'ı başlıklıdır.** Dokuz satır düz listede telefonda
  kaydırmadan okunmuyordu; satırlar niyet başlıklarının (`Para girdi`,
  `Para çıktı`, `Para taşı`, `Belge okut`, `Plan kur`) altında yoğun
  (`dense`) satırlar olarak durur. Açıklama alt satırı her satırda değil,
  yalnız adı yön veya zaman konusunda tek başına yetmeyen satırlarda bulunur —
  dokuz açıklama listeyi ekranın dışına taşırıyordu. Başlık rengi
  `colorScheme.primary`, tipografi `labelLarge`.

### Bir ekrandaki eylem grupları

Ekran başına **tek birincil eylem** kuralı, tek bir *eyleme* uygulanır — tek
bir butona değil. Aynı eylemin iki biçimi varsa ikisi de dolgulu olur ve bir
grup gibi yan yana durur; ikinciyi tonal yapmak onu daha az önemli bir iş gibi
gösterir.

Kredi kartı sayfası bunun örneği:

| Grup | Butonlar | Ağırlık |
|---|---|---|
| Para harcama | `Harcama` · `Taksitli harcama` | İkisi de dolgulu |
| Kartı yönetme | `Ödeme` · `Ekstre` | Tonal ve çerçeveli |

Taksitli harcama da bir harcamadır, yalnız tek seferde değil taksitle.

Eylemler tek bir `Wrap` içinde toplanacaksa **`runSpacing` verilmesi
zorunludur**: verilmediğinde alt satıra düşen butonun kenarı üsttekine yapışır
ve iki satır tek bir blok gibi görünür.

### Liste satırında durum ve eylem

Bir liste satırı bazen "bu iş oldu" der, bazen "bunu yap" düğmesi taşır. İkisi
**aynı yerde ve aynı boyda** durur: rozet başlığın altındaki `badge` alanında,
eylem onun yanında `AppRowAction` olarak. Satırın sağ bloğu her zaman tutardır.

Bunun kuralı olmasının sebebi, kural olmadığında olan: taksit listelerinde
gerçekleşmiş satır kocaman bir `Chip`, gerçekleşmemiş satır dolgulu bir buton
taşıyordu. Aynı listedeki iki satır farklı yükseklikte ve farklı ağırlıkta
görünüyor, göz sütunu takip edemiyordu — oysa ikisi aynı bilginin iki hâli.

- Dolgulu buton (`FilledButton`) satır içinde kullanılmaz; o ağırlık ekranın
  birincil eylemine ayrılmıştır.
- **Çerçevesiz metin butonu da kullanılmaz.** Cihazda görüldü: rozetin
  yanındaki çerçevesiz `Gerçekleştir`, ikinci bir durum etiketi gibi okunuyor
  ve tıklanabilir olduğu fark edilmiyordu.
- **İnce çizgili hap da kullanılmaz.** İkinci deneme buydu ve o da cihazda
  yanlış çıktı: içi boş, soluk bir hayalet gibi duruyordu. `AppRowAction`
  **yumuşak dolguludur** (`secondaryContainer`) — dokunulacak yeri söyler,
  birincil eylemin ağırlığına çıkmaz.
- **Eylem ve rozet aynı yükseklikte** (32 dp) ve aynı hap biçiminde: satır bir
  "durum + eylem" çifti taşır ve ikisi birbirine benzemediğinde satır dağılmış
  görünüyordu. Yerleşim `Wrap(alignment: spaceBetween)`: durum solda, eylem
  sağda; sığmayan durumda alt satıra iner, kırpılmaz.
- **Eylem ikonu varsayılan olarak yoktur.** Rozet zaten bir ikon taşıyor;
  yan yana iki küçük ikon ikisini de okunmaz yapıyordu.
- Eylem butonu `visualDensity: compact` ve `minimumSize: Size.zero` ile
  rozetle aynı yükseklikte kalır; dokunma hedefi
  `tapTargetSize: padded` ile Material'in kendi payıyla korunur — yani
  görünen kutu küçük, dokunulan alan değil.
- Rozet **her** satırda vardır (`Ödendi`, `Gecikmiş`, `Planlandı`); eylem
  yalnız gereken satırda. Durumun kaybolduğu satır, kullanıcıya neden buton
  olmadığını söylemez.

### Arama alanı (27 Kasım 2026)

**`AppSearchField`** uygulamanın tek arama alanıdır: tam yuvarlak hap
(`AppRadius.chip`, `Abonelikler` hapıyla aynı dil), gri zemin (`cardMuted`),
48 dp, 20 dp arama simgesi, yazı `bodyMedium`, ipucu soluk; yazı varken
temizleme düğmesi, başlıkta açılan aramada (`onClose`) kapatma düğmesi.
Önceden altı ekran alanı ayrı ayrı yazıyordu (köşe 16, yazı ve simge boyları
farklı). Kullananlar: Tekrarlayanlar ve Abonelikler, İşlemler, Borç ve
alacak, hizmet seçimi, kişi seçimi, kategori menüsü (menüde 44 dp'lik yerde).
Yeni arama alanı elle yazılmaz.

### Form bölümü ve yönetim satırları (27 Kasım 2026)

- **`AppSectionHeader.form`**: formun içindeki küçük bölüm adı (`Tekrar`,
  `Değiştirilemez`, `Hesap yönetimi`): `titleSmall`, soluk; sayfa başlığıyla
  yarışmaz. Önceden plan formunda elle yazılıydı.
- **`AppRowsCard`, `AppManageRow`** (`core/widgets/app_manage_rows.dart`):
  yönetim listesinin kartı ve satırı (`Planı duraklat`, `Hesabı pasife al`,
  kırmızı `… sil`). Planlamadaki `RecurringRowsCard` / `RecurringManageRow`
  aynı bileşenin eski adlarıdır.
- **Hesabı düzenle** (pano 56, A): üstte düzenlenen alanlar (ad, varsayılan
  kapsam); `Değiştirilemez` kartında tür ve açılış bakiyesi kilit
  simgesiyle; `Hesap yönetimi`nde pasife alma / etkinleştirme ve silme;
  `Değişiklikleri kaydet` satırların altında, plan formundaki gibi 24 dp
  arayla (sayfanın dibine sabitlenmez).
  Anahtar yoktur; pasif hesapta üstte durum notu.
- **`AppSheetInsets.textActionBottom`** (16 dp): yazı düğmesiyle (`Vazgeç`)
  biten panelin altı; dolgulu düğmeli panellerin 20 dp'si değişmez.

### Onay paneli (27 Kasım 2026)

`AppConfirmDialog` alttan açılan paneldir (geniş ekranda aynı içerik kutudur,
`AppAdaptiveSheet`). Kullanıcı eski ortalanmış kutuyu modern bulmadı; panolar
`tasarim-onizleme/tekrarlayanlar-test-2026-11-25/53` (seçenekler, A seçildi) ve
`54` (logosuz kayıtlar ve açıklamalı onaylar).

| Kademe | Ne söyler |
|---|---|
| **Kayıt** (`AppConfirmSubject`: `mark`, `title`, `detail`) | Kararın konusu; ödeme panelinin başlığı (`AppPayHeader`): logo, kategori simgesi, kişinin baş harfleri ya da konunun simgesi; tutar ayrıntı satırında, adın yanında değil |
| **Soru** (`title`, 22/700 sola yaslı) | Neyin olacağı: `Abonelik silinsin mi?` |
| **Sonuç satırları** (`AppConfirmLine`) | `removed` kırmızı eksi (kalkan), `kept` yeşil tik (kalan), `restored` gri ok (geri dönen, yeniden açılan), `note` gri ⓘ (kural ya da bilgi, soluk yazı) |
| **Eylem** | Tam genişlik dolgulu düğme, adı ne olacağını söyler (`Aboneliği sil`); altında `Vazgeç` yazı düğmesi |

- **Açıklama paragraf olmaz.** Eski kutuda sonuç ortalanmış bir paragrafın
  içinde kayboluyordu; şimdi her sonuç ayrı satırdır. Sonuç olmayan cümle
  (`Hareketi olan kişi silinemez…`) not satırıdır.
- **İki yolu olan soru** `AppConfirmDialog.choose`: her seçenek seçim
  menüsünün satırı gibi çerçeveli bir satırdır, altında ne zaman doğru
  olduğu yazar (`İkisini de iptal et` · `Kayıt yanlış girildiyse.`); vazgeçmek
  `null` döner, hiçbir şey yapılmaz.
- **`destructive: true` yalnız gerçekten yıkıcı kararda** (kırmızı düğme).
  Silme ve iptal yıkıcı; gerçekleştirme, çıkış, pasife alma ve kayıt
  yazmayan gün sonunun geri alınması değil (koyu düğme).
- Panelin altı formlarla aynı kuraldır (`AppSheetInsets.actions`, 20 dp):
  sistem çubuğunun payı eklenmez.
- Kaydı olan kişi, kullanılmış hesap ve tahsilatı olan POS silinmez: silme
  paneli nedenini söyleyip doğrudan `Pasife al`ı sunar.
- "Emin misiniz?" gibi neyin olacağını söylemeyen bir kalıp kullanılmaz.

### Panel hangi katmanda açılır

`AppAdaptiveSheet` panelleri **kök Navigator'da** açar
(`useRootNavigator: true`). Kabuk her sekmeye kendi Navigator'ını veriyor ve o
Navigator, kayan eylem butonunu ve alt gezinme çubuğunu taşıyan `Scaffold`'un
**gövdesinin içinde**. Varsayılanıyla (`false`) açılan panel o iç katmanda
çiziliyor ve altı artı butonunun arkasında kalıyordu.

Yeni bir panel açarken `showModalBottomSheet` doğrudan çağırılmaz;
`AppAdaptiveSheet` (ya da onu kullanan `AppFormSheet`) kullanılır. Kuralın tek
bir yerde durmasının sebebi bu: her çağıranın hatırlaması gereken bir bayrak,
er geç unutulur.

### Kaç kart: liste mi, grup mu

Kart sayısı içeriğin ne olduğuna göre seçilir; ikisi karıştırıldığında ekran
ya parçalanıyor ya da yapışıyor.

| İçerik | Biçim |
|---|---|
| Birbirinin alternatifi olan kapılar (ayarlar menüsü, bölüm listesi) | **Tek kart**, satırlar arasında ince ayrıcı |
| Ayrı ayrı nesneler (hesap, kart, borç, plan) | **Kart başına bir kutu**, aralarında `AppSpacing.small` |

Menü satırı bir liste kaydı değil bir kapıdır: yedi kapıyı yedi ayrı kutuya
bölmek, birbiriyle ilgili şeyleri ilgisiz gösteriyordu. Bunları yapışık
kartlarla çizmek de yanlıştı: yan yana iki kenarlık kalın bir çizgi gibi
görünüyor. Ayrıcı ikon sütununun sağından başlar
(`indent: medium + 40 + medium`), böylece ikon sütunu kesintisiz kalır.

### Kart arası boşluk

Tema `cardTheme.margin`'i **sıfırlar**: boşluğu listeyi kuran verir, kartın
kendisi değil. Bunun bir bedeli var ve iki kez ödendi — boşluğu vermeyi
unutan liste, kartları birbirine yapışık çiziyor ve alt alta yedi giriş tek
bir blok gibi okunuyor.

- `ListView.separated` kullanılıyorsa `separatorBuilder` ile
  `SizedBox(height: AppSpacing.small)`.
- `for` döngüsüyle `Column` içine yazılıyorsa her kart
  `Padding(bottom: AppSpacing.small)` ile sarılır.
- Ham `Card` yerine `AppCard` kullanılır: `shape`'i yerel olarak ezen kart
  ekrandaki diğer kartlardan farklı bir yarıçapla çizilir ve dokunma dalgası
  kartın şeklini tutmaz.
- Bir satırın durumu kartın **zeminini** boyayarak anlatılmaz (gecikmiş
  ödemeyi `errorContainer` ile doldurmak gibi): dolu zemin satırdaki tutarın
  kendi finansal rengini bastırır. Durum rozetle söylenir.

### Grafikler

| Soru | Biçim |
|---|---|
| Bir dönem nasıl bölündü? | Halka (`AppDonutChart`) |
| Dönemler nasıl değişti? | Dönem başına tek net çubuk (`AppTrendChart`) |
| Bir kalem toplamın ne kadarı? | Satır altı pay çubuğu (`AppShareBar`) |

Sütun grafiği bir **zaman serisi** içindir; tek bir dönemin iki parçaya
bölünmesi için değil. Gelir ve gideri yan yana sütun olarak çizmek, verisi
olmayan aylarda ekranı boş sütunlarla dolduruyordu.

Grafikler tek başına erişilebilir değildir: her dilim ve her sütun kendi ekran
okuyucu cümlesini taşır, değerler efsanede metin olarak da yazılır ve
eğilimde yön çizginin altı/üstü ile renkten bağımsız da anlaşılır.

**Yerleşim tuzağı:** `FractionallySizedBox` yalnız verilen eksende oran
uygular; diğer eksende çocuğunun boyutunu alır. Boyutsuz bir `DecoratedBox`
ile birlikte kullanıldığında çubuk sıfır boyutta çizilir ve grafik "var ama
boş" görünür. Bu hata pay çubuğunda ve eğilim grafiğinde birer kez yapıldı;
ikisi de artık çubuğun gerçekten çizildiğini ölçen testlerle korunuyor.

### Form panelleri

Veri giren her panel `AppFormSheet` kabuğunu kullanır: üstte başlık (ve
gerekirse tek cümlelik kural), ortada kaydırılan alanlar, altta ayırıcı
çizgiyle ayrılmış eylem satırı. Alanlar `AppFormField` ile dizilir.

Kabuk üç şeyi tek yerde çözer:

1. **Controller ömrü.** Panel içeriği `StatefulWidget` olmak zorundadır ve
   `TextEditingController` onun `State.dispose()`'unda bırakılır.
2. **Klavye alanı.** Gövde `viewInsets` kadar pay bırakır; başlık ve eylem
   satırı yerinde kalır.
3. **Gönderim kilidi.** Eylem `AppSubmitButton` olduğu için ikinci dokunuş
   ikinci yazma olmaz.

**Yerleşim tuzağı — controller'ı erken bırakmak.** `await showDialog` çağrısı
`Navigator.pop` anında döner, **kapanma animasyonu bitince değil**. Panelin
widget ağacı bu sırada hâlâ canlıdır ve kare çizer. `await`'ten hemen sonra
`controller.dispose()` çağıran paneller bu yüzden `A TextEditingController was
used after being disposed` hatası veriyor, ardından ağaç yarım sökülürken
`'_dependents.isEmpty': is not true` kırmızı ekranını gösteriyordu. Hata
zamanlamaya bağlı olduğu için her seferinde çıkmıyordu. Doğru yer
`State.dispose()`'tur; kabuk bunu zorunlu kılar.

### Liste satırında kayıt adı ve kategori

Bir hareketin adı **kullanıcının yazdığı metindir**, kategori adı değil
(`title = açıklama ?? kategori adı`, sunucuda üretilir). Kategori paylaşılan
bir raporlama kovasıdır; aynı kategorideki üç abonelik aksi hâlde birbirinden
ayırt edilemezdi.

Bunun bedeli listede görülür: kullanıcı bir cümle yazdığında satır başlığı o
cümle olur ve kategori satırdan tamamen kaybolurdu. İki kural bunu çözer,
adlandırma kuralını bozmadan:

1. **Başlık tek satırdır** (`AppListRow.titleMaxLines: 1`). Serbest metin iki
   satıra yayılıp satırın asıl bilgisini aşağı itmez; tamamı ayrıntı
   panelindedir.
2. **Kategori alt satırın ilk bilgisidir** — `Ulaşım • Banka • 16 Ağustos`.
   Başlık zaten kategori adına eşitse (kullanıcı açıklama yazmamıştır) tekrar
   yazılmaz.

Form tarafında karşılığı: alanın etiketi `Ad (isteğe bağlı)`, yardımcı metni
"Boş bırakılırsa kategori adı kullanılır". Etiket `Açıklama` ve altında
`0/500` sayacı olduğunda alan uzun cümle yazmaya davet ediyordu, oysa girilen
şey kaydın adı oluyor.

### Dil

Uygulamanın kendi metinleri kaynak kodda Türkçedir, fakat Material'in **kendi**
ürettiği metinler (tarih seçici butonları, ay ve gün adları, metin alanı
bağlam menüsü) delege verilmedikçe İngilizce kalır. `AppLocale` üç global
delegeyi ve `tr_TR` yerelini tek yerde tutar; `MaterialApp` ve testler aynı
kaynağı kullanır.

### `AppInlineNotice` — kaydın yanındaki eksik notu

Bir kaydın **eksiğini o kaydın yanında** söyler ve eksiği kapatan eylemi
yanına koyar. Hata görünümü kullanılmaz: veri geçerli, yalnız yarım; hata gibi
gösterilirse kullanıcı bir şeyin bozulduğunu sanır ve düzeltmek yerine korkar.

- Nötr rolün kapsül tonu (`neutralContainer` / `onNeutralContainer`).
- İkon, cümle ve eylem etiketi aynı şeyi ayrı ayrı söyler; bilgi yalnız renkle
  taşınmaz.
- Eylem isteğe bağlıdır, ama varsa **not ile aynı blokta** durur. Kullanıcıyı
  "bir yerlerde bir ayar vardır" aramasına bırakmak, eksiği hiç söylememekten
  iyi değildir.

İlk kullanımı: açılışı kayıtsız borçlar. O borç hesaba ve
raporlara hiç girmiyor ve bunu yalnız kullanıcı düzeltebilir.

### `AppFormError` — kaydın reddi, formun içinde

Sunucunun reddettiği kaydın nedenini **formun içinde**, `Kaydet`in hemen
üstünde söyler (10 Ekim 2026). Reddedilen kayıt formu kapatmaz: form kapanıp
cümle arkadaki sayfada çıkarsa kullanıcı kaydın yazıldığını sanabilir ve
yazdıkları kaybolur.

- `AppInlineNotice` ile aynı biçim (ikon + cümle, kapsül zemin), hata tonunda
  (`errorContainer` / `onErrorContainer`, `error_outline`). Finansal gider
  tonu kullanılmaz: ret bir gider değildir.
- Tam sayfa formda `Kaydet`in üstünde durur. Panelde `AppFormSheet`'in
  `errorMessage` alanına verilir: kaydırılan gövdenin dışında, eylem satırının
  üstünde çizilir, gövde nerede olursa olsun görünür.
- Panel formu kaydı kendisi yazdırır (`onSave` cümle döner, yazıldıysa `null`);
  cümleyi form söylediği için arkadaki sayfanın şeridine bırakılmaz
  (`refusalOf`).
- Bir alana ait doğrulama (boş ad, geçersiz tutar) yine alanın `errorText`'idir.

Kullanan formlar: hesap, kategori, POS, kredi kartı, kişi. Öbür formlardaki
düz kırmızı cümleler henüz bu bileşene taşınmadı.

### Ekran iskeleti

- Başlık **sayfanın kendisinden** gelir. Shell bir başlık daha çizseydi aynı
  ad ekranda iki kez görünürdü.
- Uzun listeler kart yüzeyine oturur, satır araları ince ayırıcıyla ayrılır.
  Her satırı ayrı karta koymak listeyi parçalıyordu.
- Kısa liste grupları (özet bölümleri) tek kart içinde toplanır.
- Durum ekranları (yüklenen / boş / hata / yetkisiz) tek iskeleti paylaşır:
  ikon kapsülü, başlık, açıklama, isteğe bağlı eylem.

### Cari hesap ekranları

> **Kalktı (23 Kasım 2026, ADR 0022 Faz 8).** Bu ekranlar silindi; yerine
> `Borç ve alacak` (aşağıda). Bölüm geçmiş olarak duruyor.

Listede her satır tek bakışta üç soruyu cevaplar: kim, hangi tarafta, ne
kadar. Net tek sayıya iner ama **işaret kaybolmaz** — eksi, bizim ona
borçlu olduğumuz demektir ve gider tonunda okunur; kapanmış hesap nötr
tondadır ve "Hesap kapandı" yazar (renk tek başına bilgi taşımaz).

Vadesi geçmiş bakiye satırda saat ikonlu `AppStatusChip` ve “Vadesi geçmiş
alacak/borç” metniyle gösterilir; renk tek başına gecikme anlatmaz. Aynı kişi
iki yönde de gecikmiş olabilir, bu yüzden rozetler `Wrap` içinde yeniden akar.
2.0× metin ölçeğinde etiket kırpılmaz. Ayrıntı kartında toplamın altında
vadesi geçmiş ve vadesi geçmemiş/vadesiz tutarlar ayrı satırlardır.

Ayrıntıda iki taraf **ayrı satırlarda** durur, net üçüncü satırdır: aynı
kişi hem müşteri hem tedarikçi olabilir ve tek sayıya indirmek hangi
tarafın açık olduğunu gizlerdi. Taksitli sözleşmeler ayrı kartta ve
"bakiyeye eklenmez" notuyla durur.

Kartta hiçbir tutar eksi işaretle yazılmaz (9 Ekim 2026). İki satır kısa
adlarını korur: `Size borcu` gelir tonunda, `Sizin borcunuz` gider tonunda;
fazla tahsilat borcumuz satırına, fazla ödeme alacak satırına yazılır
(tutarlar sunucudan). Eskiden `Size borcu −₺300,00` gelir tonundaydı ve alacak
gibi okunuyordu: ton işaretin tersini söylüyordu. `Net` satırı tarafı adıyla
taşır (`Net - Borcunuz` gider tonunda, `Net - Alacağınız` gelir tonunda);
renk tek başına taraf anlatmaz. İlk denemedeki uzun etiket (`Fazla tahsilat ·
sizin borcunuz`) ve `Net · siz borçlusunuz` kullanıcı tarafından reddedildi:
etiketler kısa kalır.

Yükümlülüğün iptali var olan iki kalıbı kullanır: kapanış panelinin altında
hata tonunda, 48 dp `Kaydı iptal et` metin düğmesi (POS tahsilatı ayrıntısındaki
düğmenin aynısı) ve `AppConfirmDialog` (ikon, başlık, kaydı gösteren vurgu, tek
cümle, yıkıcı birincil düğme).

Kişiye bağlı açık faturalar da ayrı karttadır (`Bekleyen faturalar`, 9 Ekim
2026): düğmelerin altında, sözleşmelerin üstünde. Satırlar `AppListRow`
(yön ikonu, ad, `Ödenecek · Vade 20 Ağustos · Gecikmiş`, tutar), altında
ayırıcı ve sunucudan gelen toplam satırı. Kartta düğme yoktur; tek satırlık
notu nereden kapatılacağını söyler. Bu, mevcut dille kurulmuş geçici hâldir:
cari borç, faturalar ve borç planlarının birlikte duruşu cari sayfası
çizilirken kararlaştırılır.

`Diğer` menüsündeki `Cari hesap` satırı ve onu açan
`ScopeController.showsCounterpartyLedger` 23 Kasım 2026'da kalktı.

Pasif karşı tarafta borçlandırma butonları kapalı, tahsilat açıktır ve
sebebi `AppInlineNotice` ile satırın yanında yazar — kapalı bir butonun
neden kapalı olduğu ekranda görünmezse kullanıcı hatayı kendinde arar.

## Profil ön ayarlı ana gezinme ve Kasa ekranı

Ana gezinme dört hedefi korur. Üçüncü hedef işletme profilinde `Kasa`
(`point_of_sale`), kişisel profilde `Bütçeler` (`donut_small`) olur; yerinden
inen hedef `Diğer` listesinde aynı görünür metin ve vektör ikonla yer alır.
Compact görünümde yüzen kapsül, medium/expanded görünümde gezinme rayı
aynı hedef modelini okur. Seçili durum kapsülde hap ve yazı kalınlığı, rayda
ikon dolgusu ile ve ikisinde semantic `selected` ile anlatılır; yalnız renge
bırakılmaz.

`Kasa` sayfası (Aşama 06.3 Kasa K2, 1 Aralık 2026; panolar
`tasarim-onizleme/kasa-2026-11-30/`, kararlar `stages/06.3-kasa/04-TASARIM.md`)
yalnız kasa olarak işaretli hesabı gösterir; eski seçici rayı, `Son sayımlar`
ve geçmiş simgesi kalktı. Dosyalar `lib/features/cash/presentation/`:
`cash_page.dart` (sayfa), `cash_overview_card.dart` (tek büyük kart),
`cash_bank_section.dart` (Bankadan gelecek), `cash_setup_view.dart` (kurulum),
`cash_days_page.dart` (Günler), `cash_count_view.dart` (sayım ve fark
panelleri), `cash_parts.dart` (ortak parçalar).

- **Renk:** Kasa'nın ağacı `CashPalette` ile `AppSurfaces.apple`'ı okur
  (açık `#F2F2F7` zemin, kenarsız beyaz kart; koyu siyah zemin, `#1C1C1E`
  kart). Yalnız Kasa'da; uygulama geneli ayrı karardır (K4, backlog 27).
  Mürekkep merdiveni ve finans rolleri temanınkidir.
- **Kart:** `CashCard` kenarsız, `AppRadius.card`. Tek büyük kartın sırası
  (pano 31 N1): `Kasada olması gereken` + hero tutar ve sağda girdi/çıktı
  (kuruş sıfırsa yazılmaz; renksiz oklar; dar ekranda ya da büyük yazıda
  küçülür, büyük yazıda tutarın altına iner), eğri (`AppSizes.cashCurve`,
  balonsuz; seçili günde kesik çizgi ve kapanış etiketi), iki katlı gün ekseni
  (`AppSizes.cashDay` kutu, `AppSizes.cashDayMark` işaret satırı; bugün koyu),
  nakit işleri (`CashActionRow`), `AppSpacing.small` zemin şeridi, `Bugün`
  başlığı ve iki adım kutusu (sıradaki koyu çerçeveli; tamamlanan yeşil tik),
  tek dolu düğme. Adımların altında yalnız gerektiğinde tek kısa satır.
- **Sayım işareti** (`CashCountMark`): tik tuttu, kırmızı aşağı ok eksik, yeşil
  yukarı ok fazla, boş halka sayılmadı; anlamı ekran okuyucuya da söylenir.
- **Bankadan gelecek:** `Yolda` + `AppMoneySize.metric` toplam (siyah), satırın
  solunda bankanın logosu (`CashBankMark`; `bank_catalog.dart` anahtarı,
  bilinmeyen POS baş harf), geciken satırın yalnız alt yazısı kırmızı; dipte
  eylem satırı. Boş hâller: yeşil tik + son yatış; POS yokken davet kartı.
- **Kurulum:** ortalanmış blok; örnek önizleme, başlık `screenTitle`, seçenek
  satırları tek kartta (`AppIconCapsule`, sağda tutar ve seçim dairesi),
  tutar alanı `AppSizes.setupAmount` kutu ve `AppTextSizes.amount` yazı.
- **Sayım paneli** (pano 24): sola yaslı büyük alan (`AppTextSizes.hero` +
  `AppSpacing.small`, altında 2 dp koyu çizgi), fiş (`cardMuted`, Olmalı /
  Sayılan / çizgi / Fark ya da Tuttu; sayılar sığmazsa küçülür), `Banknotla
  say ›` satırı. Banknot sayfası aynı panelin ikinci sayfasıdır: banknot
  etiketi, kapsül sayaç (− · adet · +, üçü de 48 dp; adet klavyeyle de
  yazılır), satır toplamı; madeni para çerçeveli kutuda (simge, `Madeni paraların
  toplamı`, tutar; en az `AppSizes.fieldHeight`, kutunun tamamına dokunulur),
  açıklama satırı yok. İki sayfanın başlığı panellerin ortak başlığı
  (22/700); gün ve hesap yalnız ilk sayfada, banknot sayfası geri ok + başlık.
- **Günler** (pano 37): takvim hücresi sabit boydadır, içerik büyük yazıda
  küçülür; hücre tutarı `cashCellAmount` (`9.870`, `112 bin`, `1,25 mn`);
  iki kutu aynı yapıda (simge kapsülü, metrik sayı, bölmeli çubuk, tek satır
  açıklama); farkı olan günler `AppDateLeaf` ile; gün ayrıntısı `cardMuted`
  bloklar ve `Σ Toplam`.

Yeni ölçü adları: `AppSizes.setupAmount` (64), `AppSizes.cashCurve` (64),
`AppSizes.cashDay` (38), `AppSizes.cashDayMark` (14); renk: `AppSurfaces.apple`.

`Kendime aldım` paneli (Kasa'nın nakit işlerinden) ve `Eksiği kaydet` paneli aynı kalıbı kullanır: `AppFormSheet`, üstte
seçim rayı (`AppSegmentRail`; `Şahsi hesaba aktar · Şahsi gider`, `Gider ·
Kendime aldım · Bilmiyorum`), altında rayın seçimine göre tek alan. Rayda uzun
ad kullanılmaz; açıklama alanın yardım satırındadır.

Özet'in Net varlık kartında `Yolda` satırı aynı işareti taşır: tutarın altında
en erken beklenen gün (takvim ikonu, soluk); gün geçmişse `27 Eylül · Gecikti`
(uyarı ikonu, gider tonu). Satır ok taşır ve Kasa'yı açar. Satırın sağ tarafı
200 dp ile sınırlıdır; sığmayan gün yazısı kısalır, başlık sıkışmaz.

Ekran ve sayım panelinin iki modu 2.0× metin ölçeğinde test edilir. Alt gezinme/ray
hedefleri Material'ın en az 48 dp dokunma alanını, görünür etiketi ve ekran
okuyucu anlamını korur; sabit genişlikli özel bir mobil yerleşim eklenmez.

## Hesabın kapısı ve `Hesabım` sayfası (Aşama 06 Grup 1)

**10 Kasım 2026 teslimi** (`design/design_handoff_hesabim`): `AppAvatar` e-postanın
durumunu köşesinde taşır (`AppAvatarStatus`): doğrulanmamış adres sağ üstte
kırmızı nokta (çap avatarın %20'si, 2 dp zemin halkası), doğrulanmış adres sağ
altta kart renginde daire içinde yeşil dolgulu `verified` (çap avatarın %34'ü).
Üç yerde aynı okunur: Özet avatarı (40), Diğer'deki Hesabım kartı (64) ve
Hesabım'ın kimlik kartı (56). Avatar ekran okuyucuya kapalıdır; durumun adı
(`E-posta doğrulandı` / `E-posta doğrulanmadı`) çağıranın etiketindedir.
Sayfanın güncel sırası ve akışları `documentation/flows.md` "Hesabım akışı"ndadır;
aşağıdaki eski anlatım o teslimden önceki hâli tarif eder.

`Özet` ekranının `AppBar`'ı tek bir action taşır: `account_circle_outlined`
ikonu, `Hesabım` tooltip'i ve semantic etiketiyle. İkon bir profil fotoğrafı
gibi okunmaz — uygulamada avatar yoktur ve kullanıcı görseli hiç saklanmaz.
Dokunma hedefi `IconButton`'ın Material varsayılanıdır (48 dp).

Sayfa mevcut bileşenlerle kurulur; yeni token, renk veya yarıçap eklenmedi:
`AppCard` bölümler için, `AppListRow` satırlar için, `AppSectionHeader` bölüm
başlıkları için, `AppConfirmDialog` onay için, `AppFormSheet` parola ve silme
panelleri için. Yıkıcı bölüm rengini temadan alır (`colorScheme.error`);
ayrı bir "tehlike" token'ı tanımlanmadı.

Parola panelinde yeni parolanın kuralı `helperText` olarak yazılıdır ve
doğrulama **istek gitmeden** çalışır: kural ekranda yazılıyken sunucuya
sordurmak kullanıcıyı bekletirdi.

## Doğrulama uyarısı ve kod alanı (Aşama 06 Grup 2)

Doğrulanmamış adresin uyarısı Material'ın `Badge` bileşeniyle hesap ikonunun
üstünde durur (`smallSize: 8`, etiketsiz). Nokta **tek başına** bilgi taşımaz:
aynı gerçeği `Hesabım` sayfasındaki kart cümleyle söyler, dolayısıyla rengi
göremeyen kullanıcı da uyarıyı okur.

Kod alanı altı hane sınırlıdır (`maxLength: 6`, `counterText: ''` ile sayaç
gizli), sayı klavyesi açar ve doğrulaması **istek gitmeden** çalışır. Panel
`AppFormSheet`'in üçüncü eylemini (`secondaryLabel`) `Kodu yeniden gönder` için
kullanır — vazgeçmek de göndermek de olmayan, kendi sonucunu üreten seçenek.

Parola sıfırlama kendi sayfasıdır (`/password-reset`) ve giriş/kayıt ile aynı
oturumsuz kabuğu paylaşır; `PasswordField` sıfırlama akışında `Yeni parola`
etiketini alır, çünkü "Parola" demek mevcut parolayı soruyormuş gibi görünürdü.

## Varsayılan kapsam alanı (Aşama 06 Grup 4)

Kapsamın artık **üç** denetimi var ve üçü ayrı şeyler sorar; ortak çipi
(`AppScopeChoiceChip`) paylaşırlar ama tek bir bileşende toplanmazlar:

| Bileşen | Nerede | Boşluğun anlamı |
|---|---|---|
| `AppScopeSwitch` | Özet ekranının kapsam barı | `Hepsi` — iki tarafı birden oku |
| `AppScopeField` | İşlem formu, yalnız iki tarafa açık kategoride | Boş kalamaz; hiçbir işaret yoksa alan zorunlu |
| `AppScopeInfoRow` | İşlem formu, tek taraflı kategoride | Soru yok: taraf kategoriden bellidir |
| `AppScopeDefaultField` | Hesap, kart ve kategori formu | Hesapta ve kartta `Yok` (bu kaynak taraf söylemiyor; yeni kayıtta alan boş gelir); kategoride başlık `Kapsam`, boş değer `İkisi de` (kayıt girerken sorulur). Ortak seçim alanıdır (`AppPickField`; 12–13 Kasım 2026 bölümü) |

Üçüncüsü Grup 4'te eklendi. Üç çipi de sarmalanır (`Wrap`), seçili olan yalnız
renkle değil onay işaretiyle bildirilir ve alan kendi yardımcı cümlesini taşır —
cümleyi çağıran yazar, çünkü hesapta, kartta ve kategoride farklı okunur.

Alan yalnız kapsam boyutunu gören kullanıcıda çizilir.

## Hatırlatma ayarı ekranı (Aşama 06 Grup 3)

Ekranın tamamı cihaz ayarıdır; hiçbir alanı sunucuya yazılmaz. Kapısı `Diğer`
menüsünde, `Raporlar` (eski `Planlama ve raporlar`) ile `Veri ve yedek` arasında —
kurduğunuz şeyler ile dosya işleri arasındaki doğal yer.

Yapı **kademelidir**: kapalıyken tek bir anahtar durur, tür ve saat bölümleri
hiç çizilmez. Kullanıcı henüz "istiyorum" demeden ona beş kova ve bir saat
seçtirmek, cevabı kullanılmayacak bir soru sormak olurdu.

Bölümler standart bileşenlerle kurulur: `AppCard` içinde `SwitchListTile`
satırları, saat için `ListTile` + Material `showTimePicker`. İki `AppInlineNotice`
kullanılır — izin reddi ve liste okunamaması. Üçüncü bir not (kilit ekranında
tutar yazmadığı) **her hâlde** durur: gizlilik sözü, ancak görünürse sözdür.

## Giriş akışı (Nomiva teslimi, 7 Kasım 2026)

Kaynak `design/nomiva-handoff/TASARIM_NOTLARI.md` ve prototipi; kod
`lib/features/auth/presentation/`. Bu bölümün renkleri ve yazısı **yalnız
giriş akışında** geçerlidir (kullanıcı kararı): uygulamanın geri kalanı
yukarıdaki token'larla çizilir.

- **Renk:** `NomivaColors`. Üst bölüm iki temada da `#050608`; form kağıdı,
  alan, düğme ve hata renkleri temaya göre (açık/koyu tablosu teslimdedir).
  Vurgu indigo (`#6A6CF6`, `#8B5CF6`) yalnız açılıştaki hale ve dalgada ve
  `İşletmem var` anahtarındadır; küçük metinde kullanılmaz. Özet'e geçişteki
  daire Özet'in zemin rengindedir, vurgu değildir (kullanıcı kararı).
- **Yazı:** Figtree (400/500/600/700, SIL OFL), uygulamanın içinde
  (`assets/fonts/figtree`), internetten indirilmez. Lisans metni `main.dart`'ta
  lisans listesine eklenir. Figtree'de **₺ işareti yoktur**; uygulamanın
  geneline geçerse o karakter sistem yazısından çizilir, ayrıca bakılır.
- **Logo:** `assets/brand/nomiva_isaret_koyu_zemin.svg` (`NomivaMark`,
  `flutter_svg`). Ad ve slogan yazı ölçeğinden etkilenmez; logodur.
- **Ölçü tasarım birimindedir ve ekrana oranla büyür** (8 Kasım 2026).
  Tasarım 320 × 700 pt'lik bir ekranda çizildi; ölçüler (`NomivaSpacing`)
  olduğu gibi alınınca 412 dp'lik Pixel 8'de her şey ~%22 küçük kalmıştı.
  Bütün konum, boy, yazı, boşluk, kavis ve logo tek bir katsayıyla çarpılır
  (`NomivaScale`, `AuthFlow` kurar, `NomivaScaleScope` dağıtır): katsayı
  genişliğin ve yüksekliğin tasarıma oranlarının küçüğüdür, 0,85–1,35
  arasında tutulur. Böylece iki telefonda neyin nerede durduğu aynıdır, kısa
  ekranda form taşmaz. Telefonda form ekranı (yan boşluklar dışında)
  doldurur; tablette ve telefon yatayda en büyük telefonun genişliğinde
  ortada durur, üst bölüm ve kavis ekrana yayılır, form kayar. Klavye
  katsayıyı değiştirmez (tam ekran boyundan okunur). Erişilebilirlik yazı
  ölçeği katsayının üstüne biner.
- **Tasarım ölçüleri** (tasarım biriminde): yan boşluk 24, öğe aralığı 11
  (kayıtta ve sıfırlamada 8, düğmenin üstünde +10), başlık 23/700, etiket
  12/500 alanın üstünde (5 aralık), alan 46 yüksek / köşe 12 / metin 14,
  düğme 50 yüksek tam yuvarlak 15/600, bağlantı 13/600 altı çizili, "ya da"
  12/500, Google/Apple düğmesi 52 daire (aralık 16), alt bağlantı sosyal
  düğmelerden 30 aşağıda. **Satır yüksekliği bütün yazılarda 1,2'dir**
  (`nomivaLineHeight`, Figtree'nin normali); verilmezse Material 3'ün 1,43'ü
  miras alınır ve her satır uzar. **Harf aralığı sıfırdır**
  (`nomivaLetterSpacing`); verilmezse Material 3'ün 0,25–0,4'ü miras alınır,
  satırlar uzar, hata cümleleri ikinci satıra taşar. Alanın yüksekliği iç boşluktan gelir:
  `InputDecoration.constraints` kutuyu büyütür ama dolguyu büyütmez. Dokunma
  hedefi 48'in altına inmez; bağlantıların dokunma alanı 48'dir ama yerleşimde
  yazı kadar yer kaplar.
- **Bileşenler** (`widgets/auth_form_parts.dart`): `AuthField` (etiket +
  solda dolu simge, hata gelince kırmızı kenar ve zemin, parolada göz, boşken
  isteğe bağlı örnek yazı), `AuthPrimaryButton` (beklerken daireye daralır),
  `AuthTextLink`, `AuthOverhangingLink`, `AuthFooter` + `AuthFooterSlot`,
  `AuthBanner`, `AuthTitle`, `AuthSubtitle`, `AuthOrDivider`, `AuthSocialRow`
  (Google her platformda, Apple yalnız iPhone'da).
- **Hareket:** açılış ~4,2 sn, Slate örneğine göre (8 Kasım 2026): logo
  beklemeden gelir ve ~0,9 sn'de oturur; ad, slogan, hale ve dalga ~1,7 sn'de
  tamamlanır; bütün hâl ~1,3 sn durur; kağıt 1 sn'de yavaş başlayıp yavaş biten eğriyle yükselir.
  Açılış logo çözülüp ilk kare çizildikten sonra başlar (logo oturum kontrolü
  sırasında önceden çözülür): ilk kareler pahalıdır, erken başlayan zamanlı
  animasyon kare atlar. Paneller 360 ms yatay, üst bölüm 420 ms, Özet'e geçiş
  560 ms.
  Hareketi azaltma ayarında süreler sıfırdır.
- **Telefonun açılış ekranı** aynı koyu renktir ve **ortasında 108 dp
  genişliğinde Nomiva işareti** vardır (kullanıcı kararı, 10 Kasım 2026; 8
  Kasım'daki logosuz ekranın yerini aldı, oturumu açık kişi hiç logo
  görmüyordu). Android 12+ `windowSplashScreenAnimatedIcon` = `splash_icon`
  (288 dp tuvalin ortasında işaret), eski Android `launch_background` içinde
  `splash_mark`, iOS `LaunchImage` (108 pt). Görseller
  `assets/brand/nomiva_isaret_acilis.png`'den üretildi; bu PNG aynı zamanda
  açılış perdesinin işaretidir (SVG ilk karede çizilmeyebiliyor).
  `MainActivity` Android 12 açılış ekranını **solmadan** kaldırır: varsayılan
  solma işareti bir an karartıp yeniden getiriyordu.
- **Açılış perdesi** (`LaunchCurtain`, `lib/app/launch_curtain.dart`;
  sinyaller `core/presentation/launch_signals.dart`): ilk karede telefonun
  ekranıyla aynı işareti aynı yerde çizer (logo çözülene kadar ilk kare
  bekletilir). Sabit işaret en az 1 sn görünür. Oturum açıksa Özet'in ilk
  verisini (en çok 6 sn) bekler, sonra 700 ms'de işaret %10 büyüyerek
  silinir, koyu zemin çekilir ve Özet %96'dan yaklaşarak yerine oturur. Oturum kapalıysa giriş ekranı işareti
  ekranın ortasından devralır (`LaunchHandoff.take`), perde tek katman olarak
  180 ms'de solar ve ancak ondan sonra işaret 750 ms'de tasarımdaki yerine
  kalkar. Girişten sonra da aynı perde, Özet'in zemin renginde ve logosuz, Özet
  verisini bekler ve 480 ms'de solar; Özet bu sırada 16 dp yukarı kayar.
  Veri girişte, geçişten önce yüklenir (`HomePrefetch`,
  `AuthController.prepareHome`); yönlendirici hazır modeli alır, ikinci
  istek gitmez. Bekleme göstergesi yalnız 1,2 sn'yi
  aşan oturum kontrolünde çıkar.
- **Uygulama ikonu** `flutter_launcher_icons` ile üretilir
  (`assets/brand/app_icon`); Android uyarlanabilir ikonun ön planı güvenli
  alan boşluğunu kendisi taşır, araç ikinci bir iç boşluk eklemez.

## Erişilebilirlik kuralları

1. **Hiçbir bilgi yalnız renkle taşınmaz.** Her durum ikon veya metinle de
   bildirilir. Renk körlüğünde yeşil/kırmızı ayrımı hiçbir sayısal ölçütle
   garanti edilemez; kontrast oranı parlaklık farkını ölçer, ton farkını değil.
2. **Her dokunulabilir öğe en az 48×48 dp.**
3. **İkon-yalnız her eylemin erişilebilir adı vardır** (`tooltip` veya
   `semanticLabel`).
4. **Her ekran 2.0× yazı ölçeğinde taşmadan çalışır.** En sık hata deseni: bir
   metnin iki buton arasında esnek olmaması. `Flexible` kullanın; başlık+eylem
   satırlarında `Wrap` kullanın ki eylem alt satıra inebilsin.
5. **Kontrast eşiği** normal metin için 4.5:1, büyük metin ve metin dışı öğeler
   için 3:1.
6. **Loading / empty / error / unauthorized / stale** durumları her ekranda
   görünür ele alınır.
7. **Metin alanının dışına dokunmak klavyeyi kapatır** (6 Kasım 2026, iPhone
   cihaz testi). Kural uygulama genelindedir (`TapOutsideDismissesKeyboard`,
   `MaterialApp.builder`); ekran ayrıca bir şey yapmaz. Dokunup kaydırmadan
   bırakmak kapatır, kaydırmak kapatmaz; başka bir metin alanına dokunmak odağı
   oraya taşır, düğmeye dokunmak hem düğmeyi çalıştırır hem klavyeyi kapatır.
   iPhone'da klavyeyi kapatan geri tuşu yoktur; Flutter'ın telefondaki
   varsayılanı dokunmada odağı bırakmaz. Kendi `onTapOutside`'ını veren alan
   kuralın dışında kalır.
8. **Çerçevesiz düğme sütunun genişliğine yayılmaz.** `CrossAxisAlignment.stretch`
   sütunda `TextButton` `Center` içine konur; yoksa yazının yanındaki boş yer de
   düğme olur ve görünmez bir dokunma alanı doğar (giriş, kayıt ve parola
   sıfırlama ekranlarında düzeltildi). Dolu düğme (`FilledButton`) yayılabilir:
   sınırı görünür.

## Yeni ekran eklerken kontrol listesi

- [ ] Boşluklar `AppSpacing`, yarıçaplar `AppRadius` adlarından geliyor.
- [ ] Ham `Colors.*` yok; anlamlı renk `AppFinanceColors`, yüzey rengi
      `Theme.of(context).colorScheme`.
- [ ] Genişlik doğrudan karşılaştırılmıyor; gerekiyorsa `context.windowSize`.
- [ ] Tutarlar `AppMoneyText` ile gösteriliyor. Bileşen kullanılamayan bir
      yerde (bir cümlenin içinde geçen tutar) en azından `MoneyText.format`
      ile — ham sunucu dizesi `1000.0000` olarak ekrana yazılmıyor.
- [ ] Durumlar `AppStatusChip` ile, ikon ve metinle birlikte.
- [ ] Liste satırındaki durum ve eylem aynı yerde ve aynı boyda; satır içinde
      dolgulu buton yok.
- [ ] Tarihler `DateText`'ten geçiyor; ham `2026-09-30` ekrana yazılmıyor
      (ekran okuyucuya verilen cümleler de dahil).
- [ ] Gönderim butonları `AppSubmitButton`, onaylar `AppConfirmDialog`.
- [ ] Form paneli açılıyorsa `AppFormSheet`; alanlar `AppFormField` ile
      diziliyor ve panel içeriği `Navigator.pop` çağırmıyor.
- [ ] Tarih alanı `AppDateField`; ekranda çıplak `showDatePicker` yok.
- [ ] Form paneli açılmıyorsa ve yalnız içerik gösteriliyorsa
      `AppAdaptiveSheet`.
- [ ] Test `MaterialApp`'i `AppLocale` delegelerini kuruyor (tarih seçiciye
      dokunan testlerde zorunlu).
- [ ] Yardımcı metin `bodySmall`, bölüm etiketi `labelMedium`/`labelSmall`
      kullanıyor; hepsi tek koyulukta değil.
- [ ] Açılır listede grup başlığı varsa `AppMenuGroupLabel`.
- [ ] Uzun satır listeleri tek kartta ve ayırıcılarla gruplanmış.
- [ ] Loading / empty / error / unauthorized durumları görünür.
- [ ] Test dosyası `MaterialApp`'i `AppTheme.light()` ile kuruyor.
- [ ] Ekran testine erişilebilirlik kapısı eklendi
      (`expectNoOverflow` + `expectMeetsAccessibility`,
      `test/helpers/accessibility.dart`).

### Ödenmemiş fatura formu

`/transactions/new/obligation` tam sayfa bir finans formudur; `Yükümlülükler`
listesinden açıldığında aynı form `/more/obligations/new` adresindedir (liste
shell'in dışında olduğu için kendi altındaki rotaya açar). Okunan değerler
öneri olarak görünür; belge tarihi ile son ödeme tarihi ayrı alanlardır. Form
hesap ve sıklık alanı çizmez. Loading, error ve unauthorized durumları mevcut
durum bileşenlerini; gönderim kilidi `AppSubmitButton`'ı kullanır. Yeni renk,
boşluk veya tipografi token'ı eklenmemiştir.

### Yükümlülük listesi ve kapanış paneli

> **Kalktı (23 Kasım 2026, ADR 0022 Faz 8).** Tek ödemeli kayıt `Borç ve
> alacak` kayıt sayfasında ödenir. Bölüm geçmiş olarak duruyor.

`/more/obligations` üç metin etiketli sekme kullanır: yaklaşan, geciken,
kapanan. Durum `AppStatusChip` içinde ikon + metinle verilir; gecikme yalnız
renkle anlatılmaz. Satırlar mevcut `AppCard`, `AppListRow` ve `AppMoneyText`
bileşenlerini kullanır. Kapanış `AppFormSheet` içinde hesap seçimi ve gönderim
kilidiyle yapılır. Loading, empty, error, unauthorized ve stale-cache durumları
görünürdür; yeni tasarım token'ı eklenmemiştir.

## Kuralları uygulayan testler

| Kapı | Yer |
|---|---|
| Kontrast: 5 rol metni + 3 dolgu + 6 kategori dilimi × 3 yüzey × 2 tema | `test/core/theme/app_finance_colors_test.dart` |
| Rol başına metin ve dolgu tonunun ayrı kalması | `test/core/theme/app_finance_colors_test.dart` |
| Mürekkep merdiveni: üç kademe × 3 zemin × 2 tema + kademelerin ayrışması | `test/core/theme/app_surfaces_test.dart` |
| Tintli metrik kutusunun kendi zeminine karşı okunurluğu | `test/core/widgets/app_metric_tile_test.dart` |
| Pencere sınıfı eşikleri | `test/core/theme/app_breakpoints_test.dart` |
| Yerleşim bileşenleri | `test/core/widgets/` |
| Form paneli sözleşmeleri (kapanış, doğrulama, üçüncü eylem) | `test/core/widgets/app_form_sheet_test.dart` |
| Tarih alanı dekorasyonu ve API biçimi | `test/core/widgets/app_date_field_test.dart` |
| Kapsam anahtarı ve kapsam çipi (üç konum, onay işareti, 2.0×, erişilebilirlik) | `test/core/widgets/app_scope_selector_test.dart` |
| Üç sayılı hero: tutarlılık, etiketin yönü, 2.0× taşma, `kâr` yasağı | `test/features/dashboard/dashboard_hero_test.dart` |
| Türkçe Material metinleri | `test/widget_test.dart` |
| Profil ön ayarlı dört ana hedef ve karşı hedefin `Diğer` erişimi | `test/widget_test.dart` |
| Kasa/POS 2.0× metin, dokunma hedefi, ad ve kontrast | `test/features/cash/cash_pos_feature_test.dart` |
| Ham renk / ölçek dışı boşluk / doğrudan genişlik karşılaştırması | `test/architecture/design_tokens_test.dart` |
| Dokunma hedefi, adlandırılmış hedef, metin kontrastı, 2.0× taşma | `test/helpers/accessibility.dart` + ekran testleri |

Yapısal kapı kaynak kodu tarar. Bunun nedeni, kuralın doğası: ihlal her zaman
henüz testi olmayan **yeni** bir dosyada ortaya çıkar, dolayısıyla widget
testleriyle korunamaz.

## Ay/dönem seçici (`AppMonthPicker`)

Ay gezinmesi iki denetimden oluşur ve ikisi ayrı işler için:

- **Oklar** komşu aya gider. Yerinde kalıyorlar; bir ay geri gitmek için panel
  açmak fazladan iki dokunuş olurdu.
- **Ay adının kendisi bir butondur** ve dönem seçici panelini açar: yıl için
  iki ok, altında on iki ay çipi. Uzağa gitmek için oklar yanlış araçtı —
  sekiz ay geri bakmak sekiz dokunuş ve sekiz ağ isteği demekti.

Takvim (`showDatePicker`) kullanılmaz: gün seçtirir, oysa burada gün diye bir
şey yoktur ve kullanıcı olmayan bir kararı vermek zorunda kalırdı.

## Bütçenin eşik uyarısı

Bütçe iki eşikte konuşur ve ikisi **birbirine benzemez**:

| Durum | Rozet tonu | Çubuk dolgusu |
|---|---|---|
| Limit içinde | `planned` + `check_circle_outline` (`Limit içinde`) | `neutralFill` |
| Eşiğe yaklaştı (`>= budgetWarningThreshold`) | `planned` + `info_outline` (`Limite yakın`) | `neutralFill` — değişmez |
| Limit aşıldı | `expense` + `warning_amber_rounded` (`Aşıldı`) | `expenseFill` |

Bütçeler ekranı (Claude Design teslimi): geri oklu `AppPageHeader` ve `+`,
ay seçici, doluluğa göre dizilmiş kartlar. Kart: kategori kapsülü (aşımda
gider tonu), ad ve kapsam, sağ üstte durum kapsülü; `metric` boyunda
harcanan `/ limit`, 8 dp çubuk, altında `%NN` ve `₺… kaldı` / `₺… fazla`
(aşımda gider rengi). Tasarımdaki %88 bütçe `Limit içinde` görünüyordu;
Aşama 06'nın "aşılmadan önce uyar" kararı korunarak eşiği geçen bütçe
`Limite yakın` kapsülü alır.

Uyarı için altıncı bir renk rolü **açılmadı** (ADR 0008). İki gerekçe: yeni bir
hue paleti finansal rollerden çıkarıp dekoratif bir uyarı ailesi kurardı; ve
uyarı ile aşım aynı renge boyansaydı ikisini ayırt eden tek şey metin kalır,
renk de aşılmamış bir sınır için alarm verirdi. Uyarıyı taşıyan şey sözdür,
renk değil — rozet zaten ikon **ve** metin taşımak zorundadır.

Eşiğin değeri tek yerdedir: `lib/core/models/budget_threshold.dart`. Bütçe
ekranı ve Özet'in `Bütçe durumu` kartı aynı sabiti okur; iki ayrı eşik, Özet
"limit içinde" derken bütçe ekranının uyarmasına yol açardı.

## Özet ekranı (Claude Design teslimi, 27 Eylül 2026)

Üstten alta: `AppPageHeader` + avatar · kapsam rayı (kaydırılan gövdenin
dışında) · ay seçici · gecikmiş ödeme şeridi (`expenseContainer`, 52 dp) ·
gelir/gider/net kartı · kategori giderleri (104'lük halka + satır altı pay
çubukları) · bütçe halkaları · yaklaşanlar zaman çizelgesi · varlık durumu ·
hesap bakiyeleri.

- **Kategori giderleri** halkanın yanında `Bu ay toplam` ve altında, aynı
  yerde, önceki aya göre farkı yazar (`Geçen ayın aynı gününe göre` / geçmiş
  ayda `Önceki aya göre`; `↑ ₺1.241,00 fazla` gider renginde, `↓ … az` gelir
  renginde). Fark sunucudandır (`expenseComparison`); yoksa (önceki ayda gider
  yok, eski sunucu) `En büyük pay` yazılır. Kart uzamaz (kullanıcı kararı,
  22 Kasım 2026).
- **Bütçeler başlığı** seçili ay ve kapsamdaki bütçelerin toplam adedini gösterir.
- **Bütçe halkaları** en dolu bütçeleri gösterir: 4 ve fazlası 2×2, 2–3
  ikili, 1 tek. Aşılan bütçe gider zemininde, halka gider dolgusunda. Yüzde
  ve halka boyu yalnız çizim oranıdır; kalan/aşım tutarı sunucunun
  `remaining`'idir.
- Tek bütçede halka solda, kategori ile kalan/aşım tutarı sağdadır. Birden
  çok kutuda kategori üstte (15/600, simge 18), halka ve tutar alttadır.
  Halka 60 dp, çizgisi 6 dp ve yuvarlak uçludur (`AppSizes.ring`,
  `ringStroke`); yüzde halkanın içinde 15/700, tutar 16/700, `Kalan` 14 gri,
  `Aşım` kutunun metin rengindedir. Etiket ile tutarı ince çizgi ayırır: soluk metin renginde,
  tutar sütunu kadar uzanır. Dar ekranda tutar tek satırda küçülür.
  Aynı sıradaki halkalar kategori adı iki satıra taşsa da hizalıdır.
  Başlık seçili ayın bütçe listesini açar.
- **Yaklaşanlar** bugün dahil yedi günün ilk dört vadesini gösterir. Tarih
  bağlantısı aynı haftayı açar. Altta haftanın tüm ödeme adedi ve bilinen
  tutarı yer alır. Tahsilat ve karta yansıyan kalemler kendi adıyla görünür.
  İçerik kartın sol kenarına yakındır (sol 12 dp, tarih sütunu 30 dp); her
  satır kendi tarihini yazar, tutar sağda ortalıdır. Alt satırda gün yalnız
  `Bugün` ve `Yarın` için yazılır; dolu nokta bugünün kaydıdır. Alttaki
  `7 günde ödenecek` toplamı hep yazılır; ödeme adedi (`· 5 ödeme`) yalnız
  listede görünmeyen ödeme varsa eklenir.
  Tahsilat ve karta yansıyan kalem toplanmaz; rengi yeter (kullanıcı kararı,
  22 Kasım 2026).
  Tutarı belirsiz ödeme ayrıca belirtilir. Eski vadeler üst şeritten açılır.
- **Varlık durumu** üst yüzeyde net varlığı, kapsam seçilmişse “İşletme ve
  şahsi toplamı” açıklamasını, oran çubuğunu ve sunucunun iki toplamını gösterir.
  POS satırı beklenen toplamı ve varsa “Geciken yatış var” uyarısını taşır;
  yoldaki para hesapta olmadığı için tutarı mavidir. Aynı grubun satırları
  simgeden sonra başlayan ince çizgiyle, varlıklar ile borçlar aynı renkte
  boydan boya bir çizgiyle; çizgiler piksel ızgarasına oturtulur (aynı
  kalınlıkta görünsünler diye). İlk ve son satır 10 dp, diğerleri 6 dp iç
  boşluk taşır.
  POS ayrıntısı Kasa’da açılır.
  Varlık ve borç satırları en az ortak dokunma alanı yüksekliğindedir,
  büyük yazıda içerikle büyür. Tutarlar sağda aynı kenara yaslanır, POS
  ayrıntısının oku kalem adının yanında durur.
- Dokununca başka ekrana giden özet kartları (bütçe halkaları, yaklaşanlar)
  ekran okuyucuya **tek durak**tır: etiket içeriğin cümlelerini taşır, eylem
  aynı düğümdedir.

### Ekran görüntüsüyle karşılaştırma

`test/screenshots/` ekranları teslim paketindeki çerçeveyle aynı biçimde
(412×892 dp, 2×, gerçek Roboto ve Material ikon fontu) PNG'ye çizer; örnek
veri paketteki `DATA` ile aynıdır. Normal test koşusunda atlanır:

```bash
SCREENSHOT_DIR=/tmp/shots flutter test test/screenshots
```

## İşlemler ekranı (Claude Design teslimi, 27 Eylül 2026)

- `AppPageHeader` + filtre ikonu; gri arama alanı (48 dp, `cardMuted`);
  yatay kayan çipler (DS `AppScopeChoiceChip`: 14/600, 32 dp); planlananlar
  şeridi (`plannedContainer`, 48 dp).
- Akış günlere bölünür: gün başlığı sayfa zemininde 15/600 tarih + gri
  göreli gün, `PinnedHeaderSliver` ile üstte durur; günün kayıtları tam
  genişlik beyaz blokta, üst/alt kenar çizgisi, ayırıcı 72 dp'den.
- Satır: yuvarlak rol kapsülü, 16/600 başlık, alt satırda kategori ve hesap
  (tarih gün başlığında), sağda `row` boyunda işaretli tutar. İptal edilmiş
  satır 0,55 soluk, tutar işaretsiz ve üstü çizili, altında `İptal edildi`.
- Ayrıntı paneli: kapsül + başlık + `Tür · Kapsam`, 28/700 tutar ve dolgulu
  durum kapsülü (`Gerçekleşti` / `İptal edildi`), `AppDetailBlock`,
  tam genişlik kenarlı `Hareketi iptal et`.

## İşlem ekle paneli (Claude Design teslimi, 27 Eylül 2026)

Kök Navigator'da açılır, alt çubuğun üstüne biner. Başlık `İşlem ekle`
(24/700). Üç katman: rol kapsül renginde üç kutucuk (Gelir / Gider /
Transfer; 96 dp, kart yarıçapı, ikon 24 + 14/600), `Belgeden oku` altında iki
gri kutucuk (Fiş veya fatura, Banka dekontu; 64 dp), `Diğer` altında kapsüllü
satırlar (POS tahsilatı, Ödenmemiş fatura, Kart borcu öde, Tekrarlayan işlem).
Açıklama yalnız yanlış anlaşılabilecek satırda; kutucukta görünmeyen ayrıntı
ekran okuyucu cümlesindedir (`QuickAddOption.spokenLabel`). Niyet başlıkları
(`Para girdi`, `Para taşı`…) panelden kalktı; `QuickAddIntent` modelde
duruyor ve transferin gider sayılmadığını (ADR 0014) yine o taşır.

## Vergi takibi (Claude Design teslimi, 30 Eylül 2026, Aşama 06.3 Grup 3)

Kaynak `design/vergiler-handoff/` (ölçü `screens-v5/*.jsx`, kıyaslama referansı
`screenshots/`). Teslimin
örnek verisi tasarımı göstermek içindir; dönem etiketi ("KDV · Ağustos") gibi
anlamlar uygulanmadı, satırda vergi adı ve tarih yaprağı durur.

- **Sayfa kabuğu** (`TaxPageScaffold`): geri oklu `AppPageHeader`, kayan gövde
  (yan 16, alt 32) ve isteğe bağlı sabit alt şerit (üstte 1 dp çizgi, tuval
  zemini). Vergi takibinin alt şeridi her hâlde "Vergi ödemesi ekle"dir; bir
  gönderim değil panel açtığı için `AppSubmitButton` değil `FilledButton`.
- **Bekleyenler kartı**: `AppCardHead` "Gecikenler ve 30 gün" + `N gecikti`;
  satır en az 72 dp (tarih yaprağı, ad, durum + göreli gün, tutar ya da
  "Tutar ödemede girilecek"); sağda kenarlı hap `TaxPayButton` (36 dp, dokunma
  48). Alt şerit gri, iki eşit hücre: "Ödenecek" (gecikenler dahil) ve
  "Tutarı belli olmayan · N ödeme"; ikincisi sıfırsa çizilmez.
- **Paneller**: form panelleri 24/700 başlık + tek satır (`TaxSheetTitle`) ve
  büyük tutar alanı (`TaxAmountInput`, "Sayımı gir" dili); ayrıntı panelleri
  kapsül + ad + `Vergi · İşletme` + kapat (`TaxSheetHead`), tutar + durum,
  `AppDetailBlock`, başka sayfaya giden bağlantı ayrı kartta eylem satırı
  (`TaxActionCard` / `TaxActionRow`, en az 64 dp), altta en fazla iki eşit
  buton (`TaxSheetFooter`, büyük yazıda alt alta). Yıkıcı eylem kenarlı ve
  kırmızı metinli; onay diyaloğu sonucu yazar.
- **Tanım formu**: kapsam rayı en üstte ve başlıksız (`AppSegmentRail`,
  Özet'teki anahtarın iki dilimli hâli; yalnız `ScopeController.isVisible`).
  Ay seçimi `AppMonthChips` (6×2, büyük yazıda 4×3, seçili marka dolgusu);
  tekrarlayan plan formu da aynı çipleri kullanır. Başlangıç, ritimden
  türetilen tarihlerin seçimidir. Ritim değişince nötr `AppInlineNotice`.
- **Ortak yeni parçalar**: `AppUnknownAmount` (tutarı belli olmayan kalemin
  tutar yeri; Planlananlar, Özet, Planlama), `AppMonthChips`,
  `AppDetailBlock.background`, `AppDateField.valueText` (Türkçe tarih).
- **Özet**: Yaklaşanlar kartının başında gecikenler satırı (gider zemini, sayı,
  en eski vade, sunucunun gecikmiş toplamı; ok yok, kart Planlananlar'ı açar).
  Üstteki gecikme şeridi tutarsız kalır; ok ile tarih arasında 8 dp.

### Vergi panellerinin kabuğu (1 Ekim 2026, emülatör turu)

- **`TaxSheetBody`** paneli ekranın tamamına yaymaz: tutamaç ve alt güvenli
  alan dahil panel, durum çubuğunun altındaki alanın en çok %91,7'sini kaplar
  (tasarımdaki 818/892); arkada sayfanın başlığı görünür kalır. İçerik
  sığmıyorsa gövde kayar. Form panellerinde gönderim butonu `footer` olarak
  **kaydırmanın dışında** durur ve gövde kayıyorsa üstünde 1 dp çizgi çıkar.
- **`AppAdaptiveSheet`** panelleri `useSafeArea` ile açar: uzun panel durum
  çubuğunun altına girmez, tutamaç her zaman tutulabilir (bütün paneller).
- **`TaxAmountInput`** simge ve tutarı tek grup olarak çizginin ortasına
  koyar; alan yalnız yazılan kadar yer kaplar (temanın alan dolgusu burada
  kapalıdır), etiketle tutar arası 4 + 4 dp.
- **İki panel üst üste açılmaz**: bekleyen kalemin "Tutarı gir"i panelin
  yerine açılır ve kapanınca kalem paneli yeni tutarla geri gelir; ikincisi
  birincisinin kapanış animasyonu ve klavye indikten sonra açılır.
- **`AppDateField.iconLeading`**: takvim simgesi değerin solunda (tasarımdaki
  panel alanları); varsayılan sağdadır, diğer formlar öyle çizilmiştir.
- **`AppConfirmSubject`**: karar tek bir kayıt hakkındaysa onay panelinin
  başlığı (yukarıda "Onay paneli").
- Ödenenler ana sayfada son 5 ödemeyi, `Tümü` hepsini ay başlıkları altında
  gösterir; başlık toplam yazmaz.

## POS'larım ve POS'tan dolan tahsilat formu (1 Ekim 2026, Aşama 06.3 Grup 4)

Tasarım teslimi yok; mevcut dille kuruldu. Kasa sekmesi yeniden tasarlanınca
(Grup 6) kapı "Kartla gelecek" bölümüne taşınır.

- **Kapı**: Kasa'daki "POS tahsilatları" başlığında `POS'larım` ve `+ Ekle`.
- **POS'larım**: kart içinde `AppRow` (POS kapsülü, ad, `hesap · %oran · süre`).
  Sağda **yıldız**: dolu yıldız ana POS'tur, boş yıldıza dokunmak onu ana POS
  yapar; pasif POS'ta yıldız yerine `Pasif` etiketi durur. Boş durum bir
  sonraki adımı sunar ("POS ekle").
- **POS formu** ayrı sayfadır: ad, paranın geçeceği hesap, satış kategorisi,
  komisyon oranı (%), komisyon gider kategorisi (yalnız oran yazılınca), kaç
  günde geçtiği, "İş günü say" anahtarı. İşletme setindeki "Satış geliri" ve
  "Banka ve POS komisyonu" hazır seçili gelir. Düzenlemede altta `Pasife al` /
  `Etkinleştir` ve kırmızı metinli `Sil`.
- **Tahsilat formu**: POS seçiliyken yalnız POS, tutar ve gün sorulur; altında
  `AppDetailBlock` ile komisyon, hesaba geçecek, beklenen gün ve hesap
  (sunucunun önizlemesi; tutar yazılana kadar `—`). POS seçiminde **"Elle gir"
  bir POS değildir**: `AppMenuGroupLabel` ile ayrı grup başlığının ("POS
  seçmeden") altında ve kalem simgesiyle durur.
- **Kelime**: arayüzde "tanım" geçmez; "POS", "POS ekle", "Elle gir".

## Yatış panelleri (2 Ekim 2026, Aşama 06.3 Grup 5)

Tasarım teslimi yok; mevcut dille kuruldu (`lib/features/pos/presentation/
pos_deposit_sheets.dart`). Kasa sekmesi yeniden tasarlanınca (Grup 6) kapı
"Kartla gelecek" bölümüne taşınır.

- **Kapı**: "POS tahsilatları" kartında, yoldaki toplamın altında
  `AppTextAction` — `Hesaba geçenleri işaretle`. Yalnız yolda tahsilat varken
  görünür. Yoldaki satırın ayrıntısındaki `Hesaba geçti` aynı paneli yalnız o
  tahsilat seçili açar.
- **Panel üst üste açılmaz**: tahsilat ayrıntısı bir sonuçla kapanır
  (`PosSettlementSheetAction`), açan taraf sıradaki paneli açar — vergi
  panellerindeki kuralın aynısı.
- **"Hesaba geçenleri işaretle"** bir `AppFormSheet`'tir: yoldaki tahsilatlar
  onay kutulu satırlarla (başlık, `hesap · beklenen gün`, sağda net tutar),
  `AppDetailBlock` içinde `Beklenen` ve `Hesap`, `Yatan tutar` alanı (beklenen
  tutarla dolu gelir), `Yattığı gün`. Günü gelmiş tahsilatlar seçili gelir.
  Bir yatış tek hesaba düşer: ilk seçimden sonra başka hesabın satırları
  soluklaşır ve seçilemez; birden çok hesap varsa altında tek cümle yazar.
  Satır `CheckboxListTile` değildir — o kendi yazı stilini taşır; satırın
  tamamı dokunma hedefidir ve yazısı `bodyMedium` / `bodySmall`'dır.
- **Kesinti yalnız fark varsa görünür**: yatan tutar beklenenden azsa
  `Kesinti` satırı (gider tonunda, işaretli) ve `Kesinti kategorisi` alanı
  çıkar; kategori POS'un komisyon kategorisiyle dolu gelir. Yatan tutar
  beklenenden fazlaysa alanın altında hata metni durur ve kayıt gönderilmez.
  Beklenen ve kesinti **sunucunun önizlemesidir**; tutar yazılırken kısa bir
  duraklamadan sonra istenir.
- **Yatış ayrıntısı**: tahsilat ayrıntısıyla aynı iskelet — kapsül + başlık
  (`POS yatışı`, altında hesap), büyük tutar (yatan), durum etiketi
  (`Hesaba geçti · gün` ya da `Geri alındı`), `AppDetailBlock` (Satış,
  Komisyon, Beklenen, Kesinti, Kategori, Tarih, Hesap, Bakiye),
  `Kapattığı tahsilatlar`, tek cümle
  kural metni ve çerçeveli `Yatışı geri al` (görünür onayla). Geri alınmış
  yatışta eylem yoktur. Kapattığı tahsilatların başlığı kullanıcının yazdığı
  metindir ve uzun olabilir; `AppDetailRow` yerine saran bir satırla çizilir
  (`AppDetailRow` etiketi esnemez ve 2.0× yazıda taşar).
- **Hesaba geçmiş tahsilatın ayrıntısı** `Kaydı iptal et` sunmaz; yerinde
  `Yatışı gör` ve "Kaydı iptal etmek için önce yatışı geri alın." durur.

## Gün sonu paneli, ayrıntısı ve Kasa kartı (4 Ekim 2026, Aşama 06.3 Grup 5)

Panel 10 Ekim 2026'da `design/gun-sonu-handoff/gunsonu/README.md` teslimine
göre yeniden kuruldu (`lib/features/day_close/`). README, karelerle çelişirse
geçerlidir. Ayrıntı ve Kasa kartı mevcut dille kalır.
Kasa sekmesi yeniden tasarlanınca (Grup 6) kart "Bugün" bölümüne taşınır.
Kullanıcı paneli ekran görüntüsünde onayladı (4 Ekim).

- **Kelime**: `Gün sonu` günün **satışının** girilmesidir. Çekmecedeki nakdin
  sayılması `Kasa sayımı` / `Kasayı say`dır; ikisi aynı adı taşımaz.
- **Kapılar**: "+" menüsünde işletme profilinde `POS tahsilatı`nın yerinde
  `Gün sonu` (alt yazı: `Günün nakit ve kartlı satışı`); Kasa'nın en üstünde
  gün sonu kartı. Menüden gelen kullanıcı vazgeçerse geldiği ekrana döner.
- **Panel** bir `AppFormSheet`'tir: `Gün`, `Nakit tutarı`, ana POS'un alanı,
  `Diğer POS'lar (n)`, `Toplam (isteğe bağlı)`. Gün doğal Türkçeyle, para girişi
  mevcut Türkçe binlik biçimleyicisiyle gösterilir; dört ondalık kayıpsız
  gönderilir. Boş para alanında da para birimi görünür. Toplamdan alan
  hesaplanmaz; toplam yalnız sunucunun verdiği farkı gösterir.
- **Yan boşluk 16 dp** (`AppFormSheet.horizontalPadding`; öbür formlar 24 dp).
  Teslim 16 dp çerçeveyle ve harf aralıksız çizildi; kural cümlesi ve soru
  cümlesi bu yüzden `letterSpacing: 0` taşır ve tek satıra sığar. Deneme
  niteliğindedir (kullanıcı, 10 Ekim 2026): beğenilirse öbür formlara da
  uygulanır, beğenilmezse bu panel 24 dp'ye döner. Soru bloğunda kişinin adı,
  satırda saat yazılmaz.
- **Gün içinde girilenler**: etiket 13 / `inkFaint`, altında
  `İşaretli kayıtlar yazılan tutarın içindedir; tekrar kaydedilmez.` Önce hazır
  işaretli kayıtlar, ince çizgi, toplu soru ve sorulan kayıtlar. Nakit boşken
  nakit kayıtları ve soru gizlidir; kartlı kayıtlar görünür. Görünür kayıt
  kalmadıysa bölüm çizilmez. Satır en az 56 dp, sol hedef 48 dp; ad 16/600,
  tür ve yer ikinci satırda, saat yok; tutar sağda ve kırpılmaz.
- **Toplu cevap**: `Bunlar yazdığınız nakit tutarın içinde mi?`, seçimsiz
  `AppSegmentRail<bool>` (`Hepsi içinde` / `Hiçbiri`), altında
  `Tek tek değiştirmek için satıra dokunun.` Karışık veya cevapsız satırlarda
  seçimsizdir. Sorulan satır `?` → işaretli → işaretsiz → işaretli; hazır
  işaretli satır iki hâllidir. Satırın tamamı onay kutusu anlamı taşır;
  cevapsız satır ekran okuyucuda karışıktır.
- **Satış ve tahsilat sorusu**: dahil olan aynı kişinin/faturanın kayıtları
  bitişik dizilir; sorusu kendi satırlarının altında `cardMuted`, 16 dp
  yarıçaplı bloktadır. Soru, sağda `Kayıtlı sayılan` sütun başlığı, üç 48 dp
  radyo satırı ve sağda sunucunun verdiği tutar. Blokta ad yazılmaz: o
  kişinin satırlarının hemen altındadır. `İkisi ayrı ayrı`, küçük olanın büyüğün içinde
  olduğunu söyleyen seçenek (satış/tahsilat veya fatura/tahsilat),
  `Bir kısmı ikisinde de var`. Son seçenek `İkisinde de sayılan` alanını ve
  `En çok ₺…` yardımını açar; sağdaki sonucu yeni önizleme gelince gösterir.
  Seçenek panel durumudur; tutar kıyaslayarak türetilmez. Bir kaydın seçimi
  değişince soru yeniden cevaplanır. İşaretli gelen satır yoksa kural
  cümlesinin altına çizgi çizilmez.
- **`Yazılacak`**: yalnız yazılan alanın gri kartı çizilir. `Yeni nakit satış`,
  kasa ve kategori, sağda gelir yeşiliyle `+₺…`; ince çizgi altında
  `Nakit tutarı` / `Zaten kayıtlı −₺…`; sıfır olmayan `cash.deductions`
  parçalarının 13 / `inkFaint` dökümü. İkisinde de sayılan parça eksiyle
  ayrı satırdır. POS kartı satış adı, komisyon ve hesaba geçiş günü taşır;
  kayıtlı tutar varsa `Kart tutarı` / `Zaten kayıtlı` dökümü açılır.
  Cevapsızken tutar yerine `n kayıt için seçim yapılınca hesaplanır.` veya
  `Yukarıdaki soru cevaplanınca hesaplanır.` yazılır. `düşüldü` kullanılmaz.
  Bütün yazılacaklar sıfırsa `Yazılacak kayıt yok; gün kapatılır.` görünür.
- **Kasa ve kategori sorulmaz**: özetin altındaki `Kasayı ya da kategoriyi
  değiştir` iki açılır alanı gösterir. Sunucu seçemediyse alanlar kendiliğinden
  açılır.
- **Cevapsız durum**: `Gün sonunu kaydet` kapalı; kırmızı veya uyarı kutusu
  yoktur. Önizleme beklenirken de kaydet kapalıdır; nakit kartında
  `Hesaplanıyor…` görünür. 2.0× yazıda tutar başlığın altına iner; ad ve tutar
  kırpılmaz. Yeni renk, token veya paket eklenmedi.
- **Toplam farkı**: mevcut `AppInlineNotice` ile
  `Yalnız kart satışı kaydedilir. Toplamla arasındaki ₺… kaydedilmez.`;
  yalnız nakitte `Yalnız nakit satış kaydedilir.`, iki alan yazıldıysa
  `Nakit ve kart satışı kaydedilir.`. Neden tahmin edilmez.
- **Engeller alanın yanında söylenir** (alanın `errorText`'i); bir alana ait
  olmayanlar listenin altında tek bir `AppInlineNotice`'tir. "Tutar yazılmadı"
  yalnız `Gün sonunu kaydet`e basıldıktan sonra söylenir: boş açılan panel
  uyarıyla karşılamaz.
- **Kapalı gün**: `Gün`ün altında bildirim ve `Ek gün sonu` onay satırı;
  alanlar kilitli, kayıt listesi gizli. Kutu işaretlenince ikisi de açılır.
- **Gün ayrıntısı günü gösterir, tek gün sonunu değil** (`showDayCloseDay`;
  4 Ekim emülatör turundan sonra). Yatış ayrıntısıyla aynı iskelet: kapsül +
  başlık (`Gün sonu`, altında gün), durum etiketi (`Gün kapatıldı` / `Gün sonu
  girilmedi`), `AppDetailBlock` içinde günün `Nakit` ve `Kart` toplamı.
  Altında her gün sonu için bir bölüm (`Gün sonu`, `Ek gün sonu`, varsa
  `· Z 3143`): gri blokta kayıt satırları, alt yazı kaydın bağını söyler
  (`Yazıldı · Dükkan kasası`, `Yazıldı · yolda`, `Sayıldı · nakit`), altında
  çerçeveli `Gün sonunu geri al` / `Eki geri al`. Eki olan ana gün sonunda
  düğme yerine tek cümle durur. En altta `Gün sonunun dışında` (sayılmamış,
  tek tek girilmiş kayıtlar). Büyük tutar yoktur: gün tek bir para hareketi
  değildir.
- **Kasa kartı** `AppCard`'dır: kapsül, `Gün sonu`, altında `Bugün girilmedi`
  ya da `Bugün girildi`. Gün açıkken tam genişlik `Gün sonunu gir`; kapalıyken
  günün toplamını taşıyan dokunulabilir tek satır (`Nakit ₺… · Kart ₺…`,
  sağda ok; günün ayrıntısını açar) ve metin eylemi `Ek gün sonu gir`.
- **Gün sonuna bağlı kayıt İşlemler'de okunur**: gün sonunun yazdığı kayıt
  satırın alt yazısında `Gün sonu` taşır. Ayrıntıda `Hareketi iptal et`
  yerine kilit satırı (yazılan: "Gün sonundan gelen kayıt…", sayılan: "Gün
  sonunda sayıldı…") ve çerçeveli `Gün sonunu gör` durur. Kasa'daki tahsilat
  ayrıntısı gün sonundan gelen tahsilatta `Kaydı iptal et` yerine tek cümleyi
  gösterir.
- Hata durumları görünür: yatış panelinde ve yatış ayrıntısında
  `AppInlineNotice`; ayrıntı okunamazsa `AppErrorView` ("Tekrar dene"), oturum
  bittiyse `AppUnauthorizedView`.
- **Yatış ayrıntısı diğer işlem ayrıntılarının dilini kullanır** (2 Ekim
  2026, kullanıcı bildirimi): kapsül ve büyük tutar **nötr rolde** (mavi) —
  listedeki satırla aynı; satırlar ikonludur; `Bakiye` yeşildir (yatış parayı
  hesaba sokar). İlk teslimde kapsül gri, tutar siyahtı ve panel diğer
  ayrıntıların yanında yarım görünüyordu. Gün etiketi `Tarih`tir: ikonlu
  satırda uzun etiket 2.0× yazıda taşıyor.
- **Yatış ayrıntısı yatan tutarın nereden geldiğini söyler** (2 Ekim 2026,
  kullanıcı isteği): `Satış` (kapattığı tahsilatların brüt toplamı) ve
  `Komisyon` satırları `Beklenen`in üstünde durur — satış − komisyon =
  beklenen. Günler sonra yatan küsuratlı bir tutarda ne kadar komisyon
  kesildiği başka türlü okunmuyordu. İki toplam sunucudan gelir
  (`grossAmount`, `commissionAmount`); komisyon satış günü gider yazılmıştır,
  burada yeniden yazılmaz. Sıfır komisyonda da satır durur (panel yüklenince
  boyut değiştirmesin); geri alınmış yatışta iki satır da yoktur. `Komisyon`
  bankanın anlaşmalı payı, `Kesinti` beklenenin altında yatan farktır; ikonları
  ayrıdır (`percent`, `remove_circle_outline`).
- **Yatış ayrıntısı diğer ayrıntılar gibi açılır** (2 Ekim 2026): ekranı
  kaplayan bir "yükleniyor" perdesi yoktur. İşlemler'den açılınca satırın
  taşıdıklarıyla (`PosDepositSummary`: yatan tutar, gün, hesap, kesinti,
  tahsilat sayısı) **hemen ve son boyutunda** çizilir; `Beklenen`, `Bakiye` ve
  kapattığı tahsilatlar `…` ile yerlerinde bekler, `Yatışı geri al` yüklenene
  kadar kapalıdır. Kasa'daki tahsilattan açılınca (özet yok) sabit yükseklikte
  küçük bir bekleme kutusu gösterilir. `AppLoadingView` bir panelin içinde
  çıplak kullanılmaz: ortalandığı için paneli tam yüksekliğe çıkarır.

## Kartla tahsil (5 Ekim 2026, Aşama 06.3 Grup 5 teslim 3/3)

Tasarım teslimi yok; mevcut dille kuruldu.

- **`CollectionMethodRail`** (`lib/features/pos/presentation/card_collection_fields.dart`):
  `Nakit / hesaba · Kartla (POS)` rayı, `AppSegmentRail` üstünde. Yalnız
  tahsilatta çıkar (cari tahsilat formu, `Yükümlülükler > Tahsil et ve kapat`);
  ödemede yoktur ("POS" yalnız satış tarafında, ADR 0019 T7).
- **`CardCollectionFields`**: kartla seçilince hesap alanının yerine gelir.
  POS seçici (ana POS seçili; `Elle gir` kendi grup başlığında) ve POS
  seçiliyken POS tahsilatı formundaki önizleme bloğunun aynısı (`Komisyon`,
  `Hesaba geçecek`, `Beklenen gün`, `Geçeceği hesap`); elle girişte hesap,
  beklenen gün ve `Yok · Tutar · Oran` komisyon. Tutar ve gün formun kendi
  alanlarıdır.
- **Kasa POS listesi**: tahsil satırının başlığı kişi, alt yazısı
  `Tahsilat · Hesaba geçecek · …`; ayrıntıda `Tahsil edilen` (brüt satış
  yerine), alt başlıkta `Kartla tahsil`, iptal düğmesi yerine "Tahsilatın
  parçası. İptal için tahsilatı kişinin hareketlerinden iptal edin."
- **Yatış ayrıntısı**: `Satış` ve `Tahsilat` iki ayrı satır (tutarlar
  sunucudan); tahsil yoksa yalnız `Satış`.
- **İşlemler**: satır `Ahmet → Garanti POS` (POS yoksa `hesap (kartla)`),
  tutarın altında `komisyon ₺…`; ayrıntıda `POS`, `Komisyon`, `Net tutar`,
  `Hesap`, `Beklenen`/`Geçiş günü`.
- **Gün sonu listesi**: kart tarafındaki tahsil `Kartla tahsil · POS`.

## Kategori ve hesap sayfaları — 13 Ekim 2026

Görsel kaynak `design_handoff_secici/README.md` ve 53 teslim karesidir.
Görevin salt okunur geçmiş kararı nedeniyle A8c/A8d uygulanmaz; kalan **51
hâl**, `finance_pages_screenshot_test.dart` ile gerçek bileşenlerden çizilir.
Karelerin örnek tutarı yerine sunucu cevabı kullanılır.

- `AppFilterMenu`: çipin altında ara başlıklı menü; başlık seçilmez, seçili
  satırda işaret ikonun yerine geçer. Kaynak/kişi menüleri kesişimlidir.
  Çip 36 dp'dir; üstünde 8, altında 4 dp taşır ve dokunma alanı o 48 dp'nin
  tamamıdır (`AppFilterChip` ve menü düğmesi aynı hapı kullanır).
- `AppMonthPicker.showWithAmounts`: ortada ay/yıl dialog'u; başlıkta seçili
  ay ve sunucunun tutarı, 12 hücre ve sunucunun çubuk oranı. Gelir/gider
  çubukları rol renginde, hesap bakiyesi çubukları gridir. Kayıtsız ileri ay
  kapalıdır; kaydı olan açıktır. `Bu ay`, `Vazgeç`, `Göster` yolları vardır.
- `AppSummaryCard`: 28/700 tutar, açıklama ve isteğe bağlı alt hücreler.
  Seçim kategori toplamını daraltıyorsa alt satırda kategorinin tamamı
  yazılır. Kategori özetindeki toplam ve satır tutarları
  mürekkep rengindedir; pay çubuğu ve ikon kapsülü yönü gösterir.
  Kategori özetinde (Claude Design S5, 27 Ekim 2026) alt satır geçen aya göre
  sunucunun yüzdesidir: `↑ Geçen aydan %60 fazla` / `↓ … az`; renk yoktur,
  yön yalnız ok ve kelimedir. Geçen ay sıfırsa `Geçen ay kayıt yok`, fark
  yoksa `Geçen ayla aynı` (ok yok). Sağda (`trailing`, alttan hizalı, 16 dp
  ara) son altı ayın çubukları: 10 dp geniş, 4 dp ara, en çok 40 dp, yarıçap
  3; seçili ay `expenseFill` / `incomeFill`, öteki aylar `borderStrong`; kaydı
  olmayan ay çizilmez, ay adı yazılmaz, erişilebilir adı `Son altı ay`.
  Kategori sayfasının kartı aynıdır (kullanıcı, 27 Ekim 2026) ve hep tek alt
  satır taşır: `Hesap / kart`, `Kişi` ya da kapsam kategoriyi daraltıyorsa
  karşılaştırmanın yerine `Kategorinin tamamı ₺…` yazar (ok yok); çubuklar
  seçimi izler.
- `AppDayHeading`: tarih koyu, gün adı soluk. Kategori günleri kart içindedir;
  hesap ve Yolda günleri tam genişlik satır bloklarıdır.
- `AppCard.dashed`: kategorisiz geçmiş ayrı kesik kenarlı karttır.
  `AppPageHeader.compact` yeni okuma sayfalarının başlığını 48 dp içerik
  yüksekliğiyle kurar; büyük yazıda eylemler alta geçer.
- Yolda özeti mavi kutu, içindeki beyaz satır en yakın kayıttır; tutar net,
  alt yazı komisyondur. Birden çok kayıt `Tümünü gör · N satış`ı açar.
- Ortak işlem satırının durum yazısı ikonsuz ve tek satırdır. Ödendi/tahsil
  edildi durumu yeşil, açık durum nötrdür. Kartlı satışın `Yolda` /
  `Hesaba geçti` bilgisi ayrı satır açmaz, alt yazıdadır (kare B8).
  Masraf/faiz/kesinti tutarın altında kalır. Büyük yazıda sağ tutar alt satıra
  iner; dar alana sığmayan sayısal grup küçültülür, tutar kesilmez ve ekran
  okuyucu tam değeri okur.

Yeni token veya paket eklenmedi. Boşluklar `AppSpacing`, renkler mevcut
semantik yüzey ve finans rolleridir. 375 dp, 2.0× yazı ve açık/koyu tema
widget kapıları vardır; canlı TalkBack/VoiceOver kabulü yapılmadı.

## Teslim denetimi düzeltmesi — 13 Ekim 2026

Filtreler ortak AppFilterChip ile görünür seçim işareti taşır. AppFilterMenu seçili/açık yüzeyi, bağlam başlığı ve 16 dp ekran kenarı payını korur; kategori menüsü solda, özet ve hesap menüsü sağda açılır. Kaynak menüsü 340 dp, uzun kaynak 348 dp; hesap çıkış menüsü 340 dp'dir. Büyük yazıda tutar alt satıra geçer.

Tutar içeren ay seçici 348 dp; hücreler normal yazıda 60 dp, çubuklar içeriden ve yuvarlaktır. Seçili ay çubuğu beyaz, boş ileri ay kenarı kesiklidir. Bu ay eylemi yalnız farklı ay seçiliyken görünür. Hesap özetinde normal yazıda üç eşit sütun; büyük yazıda doğal sarma vardır. AppEmptyView.compact liste içindeki referans boş hâlini çizer. Pasif hesap bölümünün ikonlu kartı kendi açılma durumunu gösterir.

Görsel denetimin sınırı ve karşılaştırmalar: research/DIS-GOZ-2026-10-13-kategori-hesap-teslim-denetimi.md. Çizim testinin geçmesi tasarım kabulü sayılmaz.

## Teslim ölçüleri — 13 Ekim 2026 (ikinci denetim)

Gün sonu panelinde alınan ölçü kararı (10 Ekim 2026) yeni sayfalarda sürer:
**yan boşluk 16 dp, metin harf aralıksız.** **Yeni tasarlanan her ekran bu ölçüyle kurulur;**
eski ekranlar yeniden tasarlandıkça geçer, kalanlar en sona bırakılır (kullanıcı
kararı, 14 Ekim 2026). Kategori özeti, kategori sayfası,
hesap sayfası, Yolda, Hesaplar, Yeni transfer ve tutarlı ay seçici bu ölçüyle
kuruldu. Harf aralığı 10 Kasım 2026'dan beri temanın kendisindedir ve bütün
ekranlar için geçerlidir (yukarıda "Harf aralığı tek kuraldır"); bu sayfaları
saran `AppUntrackedText` kalktı. Ölçüler teslimin kaynak dosyalarından (`screens-v9/*.jsx`) alınır:

| Parça | Ölçü |
|---|---|
| Başlık (`AppPageHeader`) | 10 Kasım 2026'dan beri ortak başlık standardı (64 dp satır, 22/600; aşağıda "Başlık ve boşluk standardı"). Teslimdeki 26/700 ve 12/4/4/8 iç boşluk kullanıcı kararıyla bırakıldı. Ay düğmesi 48 dp, 16/600, 20 dp ok. `tune` ikonu 22 dp |
| Yön rayı | Kenardan 16, üstten 4 dp; dilim 36 dp, yazı 15/600 |
| Çip ve menü düğmesi | 36 dp hap, 14/600; yan boşluk 14 (işaretli çipte sol 8, menüde sağ 6), aralık 8. Seçili zemin `primaryContainer`; açık menüde mürekkep kenar; seçeneği kalmayan düğme kesik kenarlı ve soluk |
| Menü | Çipin 8 dp altında, kenardan 16 dp; başlık 12/16/8 ve çizgi; satır 48 dp (alt yazılıysa 56), ikon 20, ad 15, tutar 15/600 (seçilide 700). Ara başlık 12/600, çizgiden önce 4 dp |
| Özet kartı (`AppSummaryCard`) | 16/20 iç boşluk; etiket ve alt satır 14/1,35 soluk; tutar 28/700 ve 1,25. Alt hücreler çizgiden 12 dp aşağıda; etiket 13, tutar 15/600 |
| Kategori satırı | En az 72 dp; 14 dikey, sol 16, sağ 12; kapsül 40. Üstte ad 16/600 (en çok iki satır) ve sağında kısalmayan tutar; 6 dp altında tam genişlik 4 dp pay çizgisi (iz `cardMuted`, dolu kısım `expenseFill` / `incomeFill`, en az yüzde iki) ve ucunda 32 dp sağa yaslı yüzde (13, soluk, `Pay` kelimesi yok). Büyük yazıda tutar adın altına iner (S5, 27 Ekim 2026) |
| Gün başlığı (`AppDayHeading`) | Üst 20, alt 8; tarih 15/600, gün adı 14 soluk, arası 8 |
| İşlem satırı (`ActivityTile.compact`) | Kartta üste hizalı, kapsül–yazı arası 14, çizgi 70 dp'den; tam genişlik blokta ortalı, arası 16, çizgi 72 dp'den, blok üst ve alt çizgili. Başlık 16/600 ve 1,3; alt yazı 14/1,35; durum 13/600. Kartlı satışın parası durum satırındadır, günüyle: mavi `Yolda · 26 Eki bekleniyor`, yeşil `Hesaba geçti · 15 Eki` (14 Ekim kararı; kare B8'de alt yazıdaydı) |
| Yolda kutusu | 20 dp yarıçap, 12 iç boşluk, kenarlıksız; içindeki beyaz satır 16 dp yarıçap, 12/14; `Tümünü gör` 44 dp |
| Boş hâl (`AppEmptyView.compact`) | 40/32 boşluk, 56 dp daire, başlık 17/600; eylem altı çizili 15/600 |
| Bilgi notu (`AppInlineNotice.compact`) | 16 dp yarıçap, 10/14 iç boşluk, 18 dp ikon, 14/1,4; toplam tutar kalın |
| Hesaplar | Aşağıdaki "Hesaplar — HS1e" bölümü |
| Yeni transfer | Alanlar arası 16; `Kaydet` altta, ince çizginin altında 12/16/20 boşlukla |

Ölçek dışı adımlar (6, 10, 14) `AppSpacing` adlarının toplamı olarak yazılır;
yeni token eklenmedi. Menü açıkken geri tuşu sayfayı değil menüyü kapatır.
`AppPageHeader` başlığı en az yüksekliğin ortasında durur.

Kareyle bilerek farklı kalanlar: `POS satışı` adı (karede `Kartlı satış`;
işlem adları tek sözlükten gelir), eksi işareti (`-`; karede `−`; kullanıcı kararı, 14 Ekim 2026), kategorisiz
kalemin alt yazısı (`kategori seçilmeli` yazılmaz), boş hâl
başlığında hesap adına ek getirilmez (`Eylül'de Bonus Kart için gider yok`),
işlem ayrıntısı İşlemler'deki ortak paneldir. Karşılaştırma ve kalan farklar:
`research/DIS-GOZ-2026-10-13-kategori-hesap-tasarim-duzeltmesi.md`.

## Hesaplar — HS1e (14 Ekim 2026)

Kullanıcının Claude Design'da yeniden çizdiği sayfa (`hesaplar yeni.png`);
13 Ekim'deki D5 karesinin yerini alır. Ölçüler tasarımın verdiği değerlerdir.

- **Başlık:** geri, `Hesaplar` (26/700), sağda iki 48 dp düğme: `Transfer yap`
  (`swap_horiz`) ve `Hesap ekle` (`add`). Ayrı `Transfer yap` düğmesi kalktı.
  Hesap yokken iki düğme de çizilmez; boş hâl ve dolgulu `Hesap ekle` kalır.
- **Toplam kartı:** 16/20/18 iç boşluk; `Toplam bakiye` 14, tutar 32/700.
  Altında 10 dp pay çubuğu (uçları yuvarlak, dilimler arası 3 dp) ve dilim
  satırları: 10 dp nokta, ad 14, yüzde 13 soluk, tutar 14/600 (en az 104 dp,
  sağa yaslı). Satırlar arası 10 dp.
- **Pay sunucudan gelir** (`cashShare`, `bankShare`, `inactiveShare`); istemci
  pay hesaplamaz. Pay gelmezse (toplam sıfır ya da eksi, ya da bir parça eksi)
  çubuk ve yüzdeler çizilmez, tutarlar kalır. `Pasif` dilimi ve satırı yalnız
  pasif bakiye sıfır değilken çizilir.
- **Renkler:** Nakit `categorySlice(2)` (#0B8798), Banka `categorySlice(4)`
  (#8B5CF6), Pasif `categoryOtherSlice`. Aynı renk çubukta, noktada ve hesap
  satırının ikonunda kullanılır; ikonun zemini gridir.
- **Gruplar:** `Nakit · 3`, `Banka · 2`, `Pasif · 1` (13/600, üst 24, alt 8).
  Başlık toplam yazmaz; toplam kartın satırındadır. Pasif hesaplar açılır bir
  satır değil, kendi grubudur.
- **Hesap satırı:** 12 dikey, sol 16, sağ 12, parçalar arası 14; ad 16/600 tek
  satır, altında kapsam (varsa), tutar 16/600, 20 dp ok; ayırıcı 70 dp'den.
  Pasif satırda ad ve tutar soluk, kapsamın yerinde `Pasif` etiketi (16 dp
  duraklatma ikonu, 13/600).
- Büyük yazıda dilim satırının ve hesap satırının tutarı adın altına iner.

Aynı gün yapılan öbür düzeltmeler:

- **Yolda sayfası ve kutusu:** satırı POS'un adı tanıtır (`Ziraat POS`), alt
  yazı yalnız beklenen gündür (`7 Eki bekleniyor`); kartla tahsilatta başlık
  kişi, alt yazı `Tahsilat · 7 Eki bekleniyor`. `POS satışı` her satırda aynı
  olduğu için başlıktan çıktı; alt yazı artık ikinci satıra taşmıyor. Dip not
  bilgi kutusudur (`AppInlineNotice.compact`).
- **Ay seçici:** `Bu ay` solda, `Vazgeç` ve `Göster` sağda. Üst yazı sayfanın
  adıyla başlar: `Kategori özeti · Gider · İşletme`, `Ticari mal alımı · Gider`,
  `Ziraat vadesiz · ay sonu bakiye`.
- **Sarmalayıcının kapsamı:** üç sayfa ince bir sarmalayıcı ile özel bir
  gövdeye ayrılmıştı ki gövdenin bağlamı `AppUntrackedText`in altında kalsın.
  Sarmalayıcı 10 Kasım 2026'da kalktı (harf aralığı temadan gelir); ince
  sarmalayıcı ile gövde ayrımı duruyor. İşlem ayrıntısı gezginin bağlamıyla
  açılır ki ortak panel her yerden aynı görünsün.

## Hesap seçici ve Özet'te hesap bakiyeleri — 27 Ekim 2026

Teslim: `design/hesap-secici-handoff/` (Claude Design, kareler H1, H1b, H1g,
H6, H7, H7o, V1). Kareler `test/screenshots/hesap_secici_screenshot_test.dart`
ile aynı örnek veride çizilir.

- **`AppAccountField`** (`core/widgets/app_account_field.dart`): hesap ya da
  kart seçilen her form alanı. Alan içerik ne olursa olsun 56 dp'dir (iç
  boşluk 8 · 12 · 8 · 16; yalnız büyük yazıda büyür). Kapalı alanda 32 dp
  kapsül (simge 18), ad 15/20 600, `tür · kapsam` 13/16 soluk ve bakiye
  14/500 soluk; değer yokken etiket alanın içinde yer tutucudur (28 Ekim
  2026, POS tahsilatı teslimi). Menü alanın 8 dp altında, alan genişliğinde, kenarlıksız,
  `AppElevation.floating` gölgeli, 16 yarıçap, en çok 600 dp. Gruplar
  `Nakit`, `Banka`, `Kredi kartı` (12/600, harf aralıklı, `inkFaint`; arada
  çizgi). Satır en az 56 dp: 20 dp türün renginde simge, ad 15, kapsam 13,
  tutar 15/600. Seçili satır solda 4 dp marka çubuğu ve `cardMuted` zemin
  taşır, ad 600, tutar 700; işaret yoktur. Kartın tutarı eksi kart borcudur ve
  gider rengindedir, alt yazısı `Kart borcu · kapsam`. Transferde giren
  hesabın menüsünde çıkan hesap soluk ve seçilemez (`Para buradan çıkıyor`).
  Hiç seçenek yoksa menü açılmaz: alanın altında `Henüz hesap yok` kartı açılır
  (1 px kenar, 16 yarıçap, gölgesiz), form aşağı kayar; `Hesap ekle` ekleme
  formunu doğrudan açar (`/more/accounts/new`, `addAccountFromForm`; Hesaplar
  sayfası araya girmez), kaydedince açıldığı forma dönülür ve yeni hesap
  seçili gelir (28 Ekim 2026). Bankaya geçecek parayı soran alan formu `Banka`
  ön değeriyle, gün sonunun kasası `Nakit` ön değeriyle açar. Türü sınırlı alan
  kendi boş metnini taşır (`Henüz banka hesabı yok`, `Henüz kasa yok`).
  İsteğe bağlı alanda listenin başında `Seçilmedi` / `Tümü` satırı vardır.
  Büyük yazıda tutar adın altına iner; ad kısalır, tutar kısalmaz.
- **POS alanı** (`POS tahsilatı`, `Kartla tahsil`) aynı bileşendir: satırda
  `point_of_sale` simgesi (mavi), POS adı ve altında paranın geçeceği hesap;
  başlık, ara başlık ve çizgi yoktur. En altta kalem simgeli `Elle gir` satırı
  durur, alt yazısı `POS seçmeden; hesabı siz seçersiniz` (`manualLabel` /
  `manualNote`). Seçilince kapalı alan aynı gri kapsülle yalnız `Elle gir`
  yazar. Hiç POS yoksa alan `Elle gir` ile gelir. POS ve hesap alanının altında
  yardımcı metin yoktur. Panelin sırası: POS seçiliyken POS · Müşterinin
  ödediği · Tahsilat günü · özet · Açıklama; `Elle gir`de POS · Paranın
  geçeceği hesap · Müşterinin ödediği · Satış kategorisi · Tahsilat günü ·
  Paranın beklendiği gün · Komisyon (13 px soluk başlık, 8 boşluk) ·
  Açıklama. Tutar `₺` önekli ve binlik ayırıcılı yazılır (28 Ekim 2026,
  Claude Design'ın POS tahsilatı README'si ve karesi).
- **`AppDateField`** değeri `28 Ekim 2026` biçiminde yazar (`DateText.dayMonthYear`);
  gönderilen değer yine `yyyy-MM-dd`dir.
- **Renkler** Hesaplar sayfasıyla aynıdır: nakit `categorySlice(2)`, banka
  `categorySlice(4)`, kart ve POS `neutral`.
- **Satır bilgisi tek yerden gelir** (`AccountDirectory`,
  `features/accounts/presentation/account_directory.dart`): Hesaplar
  sayfasının okuması ve kart listesi bir kez okunur, hesap ya da kart
  değişince yenilenir, oturum değişince boşaltılır. Ekran yalnız hangi
  seçeneklerin, hangi sırayla listeleneceğini bilir (`AccountChoices`).
  Rehber okunamazsa satır adıyla ve formun bildiği türle çizilir. Kapsam
  yalnız `ScopeController.isVisible` iken yazılır.
- **Özet · Hesap bakiyeleri** (`DashboardAccountBalances`): tek kart, `Nakit`
  ve `Banka` grupları (8 dp nokta + 15/600 ad; grup toplamı yok, gruplar
  arasında çizgi). Satır en az 56 dp: 40 dp kapsül, ad 15/500, kapsam, bakiye
  16/600; satırlar arasında çizgi yok; grup içinde bakiye büyükten küçüğe;
  pasif hesap çizilmez. Özet en çok beş hesap gösterir (bakiyesi, eksi ya da
  artı, en büyük olanlar); başlıkta etkin hesap sayısı (`6 hesap ›`)
  Hesaplar'ı açar. Eksi bakiye renklenmez (nakit hesabın eksiye düşmesi
  uyarı değildir, 2 Ekim 2026). Bölüm kapsam seçiliyken de "toplam" notunu yazmaz.
- **Teslimden bilerek ayrılanlar:** menünün 150 ms'lik
  inme hareketi yoktur (Material menüsünün kendi açılışı kullanılır).

## Kategori seçici ve POS tahsilatı — 28 Ekim 2026

Teslim: `design/kategori-pos-handoff/` (Claude Design; README ve
`kod/KatSec.jsx`, `kod/PosSec.jsx`). Kareler
`test/screenshots/kategori_secici_screenshot_test.dart` ve
`pos_screenshot_test.dart` (`pos-05`, `pos-06`) ile aynı örnek veride çizilir.

- **`AppCategoryField`** (`core/widgets/app_category_field.dart`): kategori
  seçilen her form alanı; değer **kategori + kapsam** çiftidir
  (`AppCategoryValue`). Kapalı alan hesap alanıyla aynıdır: 56 dp, 32 dp
  kapsül (kategorinin simgesi, 18), ad 15/20 600 ve altında kapsam 13/16
  soluk; iki kapsama açık kategoride kapsam seçilmemişse alt yazı hata
  renginde `Kapsam seçin`.
- **Açılış:** alan kaydırılan gövdenin başına kayar (üstte 16 dp), menü alanın
  8 dp altında, **formun içinde** açılır: kartla aynı zemin, 16 yarıçap,
  `AppElevation.floating` gölge, kenarlıksız. Menü içerik kadar uzar, en çok
  gövdenin 16 dp üstüne kadar; geri kalan yer boş kalır ve formun alttaki
  alanları ekranın dışına itilir. Klavye açılınca menü yeniden ölçülür. Satıra
  dokunmak seçer ve kapatır; geri tuşu ve alana yeniden dokunmak seçmeden
  kapatır; alanın ve menünün dışına dokunmak da seçmeden kapatır (menünün
  altındaki boş yer dışarıdır); kapanınca form eski kaydırma konumuna döner.
- **Alttan açılan panelde** (`AppFormSheet`) menünün altında boş yer
  bırakılmaz: alan panelin başına kayar ve panelin gövdesi alan + menü kadar
  boylanır (`AppFormSheetFit`; boy değişimi 200 ms kayar). Kısa listede panel
  kısalır; uzun listede panelin en büyük boyuna kadar uzar ve liste menünün
  içinde kayar. Menü kapanınca panel eski boyuna döner. En küçük ve en büyük
  boy ile menünün altındaki pay emülatör turunda ayarlanacak (kullanıcı,
  28 Ekim 2026). Kareler: `kategori_panel_screenshot_test.dart` (4, 7, 18
  kategori).
- **İçerik:** 8'den fazla kategoride arama (44 dp, kenarlardan 8, 12 yarıçap,
  `cardMuted` zemin, odakta 2 dp marka kenarı, yazı varken ×) ve arama boşken
  `Son kullanılanlar` (en çok dört; satırın sağında kapsam 13 soluk; seçili
  işaretlenmez). Gruplar `İşletme · Şahsi · İşletme veya şahsi`; boş grup
  çizilmez. Grup başlığı 12/600 harf aralıklı `inkFaint`, iç boşluk 12·16·4,
  gruplar arası çizgi. Satır en az 48 dp, 20 dp `inkMuted` simge, ad 15/1,3 tek
  satır; seçili satır `cardMuted` + solda 4 dp marka çubuğu, ad 600. Aramada
  eşleşen harfler 700; arama Türkçe büyük/küçük harfi tanır.
- **İki kapsama açık kategori:** satırın sağında `expand_more`; dokununca ad
  kalınlaşır, ok `expand_less` olur ve altında `İşletme` (`storefront`) ile
  `Şahsi` (`person`) satırları açılır (48 dp, solda 48 dp). Alt satır kategoriyi
  ve kapsamı birlikte seçer. Formda ayrı kapsam sorusu yoktur; hesabın kapsamı
  ön değer olmaz (kullanıcı kararı D5).
- **Eşleşme yok:** `search_off` · `Bu adla kategori yok` (15/600) · açıklama
  (14 soluk) · `+ "…" ekle` metin düğmesi (40 dp, 14/600). Hiç kategori yoksa
  menü açılmaz; alanın altında `Henüz kategori yok` kartı ve `Kategori ekle`.
- **`+ "…" ekle`:** kategori formu adı ve türü dolu açılır
  (`/more/categories/new?type=&name=`, `addCategoryFromForm`; tür kilitli),
  kaydedince forma dönülür ve yeni kategori seçili gelir. Yeni kategori iki
  kapsama açıksa menü onunla yeniden açılır ve kapsam sorulur.
- **Bayraklar:** `fixedScope` kapsamı sabit ekranlar içindir (POS, gün sonu,
  cari: `İşletme`; `Kendime aldım`: `Şahsi`): yalnız o kapsamın ve iki kapsama
  açık kategoriler listelenir, ok ve alt satır yoktur, alt yazı ekranın
  kapsamıdır. `showScope: false` (kapsamı görmeyen kullanıcı) düz liste çizer:
  grup başlığı, alt satır, alt yazı yok.
- **Simge** kategorinin adından gelir (`categoryIcon`,
  `core/widgets/app_category_icon.dart`): varsayılan setlerin adları ad
  tekliğindeki anahtarla eşlenir, bulunmayan ad `local_offer`.
- **`AppChoiceSegments`** (`core/widgets/app_choice_segments.dart`): formdaki
  tek seçimli parçalı düğme. Üstte 13 soluk başlık, 8 boşluk; tam genişlik,
  40 dp, form alanıyla aynı köşe (16 yarıçap; teslimdeki 48 dp hap kullanıcı
  kararıyla değişti), kenar `borderStrong`, parçalar arası 1 dp çizgi.
  Seçili parça marka dolgulu, yazı 14/600; diğerleri 14/500. İşaret (✓) yoktur.
- **Form alanı (bütün formlar):** boş alanın etiketi 16 ve soluk, kenara kayan
  etiket 12 (soluk; odakta mürekkep, hatada hata rengi). Değer ile sağdaki ok
  arası 6 dp (hesap ve kategori alanı). `AppDateField` değeri 16 yazar.
  Adın stili yalnız temadan gelir; `test/core/theme/form_label_consistency_test.dart`
  beş alan türünde (metin, açılır liste, tarih, hesap, kategori) boyu ölçer ve
  temanın dışında `labelStyle` yazılmasını reddeder.
- **POS tahsilatı paneli:** açıklama tek satır (`Gelir bugün yazılır, para
  hesaba sonra geçer.`); `Elle gir` sırası POS · Paranın geçeceği hesap ·
  Satış kategorisi · Müşterinin ödediği · Tahsilat günü · Paranın beklendiği
  gün · Komisyon · Açıklama; komisyon `AppChoiceSegments`, tutar alanı
  `Komisyon tutarı`. Satış ve komisyon kategorisi `İşletme` sabit kapsamlıdır.
  Panel 16 dp yan boşluk ve harf aralıksız metinle çizilir.
- **Teslimden bilerek ayrılanlar:** menünün 150 ms'lik inme hareketi yoktur;
  panelde altta sabit duran eylem satırı (POS panelindeki `Vazgeç` /
  `Tahsilatı kaydet`) menü açıkken görünür kalır; POS panelinin yan boşluğu teslim
  karesindeki 24 değil 16'dır (teslim ölçüsü kuralı, 10 Ekim 2026).

### Kategori seçicinin bağlandığı alanlar — 28 Ekim 2026 (ikinci parça)

Eski açılır kategori listesi ve formdaki kapsam çipi şu alanlarda
`AppCategoryField`'a geçti; değiştirilen panel ve sayfalar 16 dp yan boşluk ve
harf aralıksız metinle çizilir:

- **Kapsam menüde seçilir:** Gelir/Gider ekle, bütçe (`Gider kategorisi`),
  kart harcaması, taksit planı, tekrarlayan plan, borç/alacak planının
  kategorili kaynağı. Hesabın ya da kartın kapsamı ön değer olmaz (D5).
- **Kapsamı sabit, `FixedScopeCategoryField`**
  (`features/categories/presentation/fixed_scope_category_field.dart`; eklenen
  kategoriyi kendisi tutar): POS tahsilatı (satış, komisyon), POS ekle (satış,
  komisyon), kartla tahsil (komisyon), yatış kesintisi, gün sonu satışı, cari
  borçlandırma (`İşletme`); `Kendime aldım` (`Şahsi`). Kartla tahsilin
  komisyonu da `AppChoiceSegments`'tir.
- **Düz liste, kapsam sorulmaz:** vergi planı ve vergi ödemesi (vergide kapsam
  ayrı sorulur, ADR 0018 İ9; `+ ekle` yok, yeni kategori vergi işaretsiz
  açılırdı), kasa farkı (kapsamı sunucu sayımdan alır), banka ekstresi eşleme
  (kapsamı sunucu türetir).
- **Bilerek dokunulmayanlar:** kasa sayımının kapsamı (kategori değil), nakit
  borcun kapsamı (kategorisi yok), transfer masrafının kapsamı, kalkacak
  yükümlülük formu ve eski İşlemler sayfası.

## Başlık ve boşluk standardı — 10 Kasım 2026

Kullanıcı kararı. Önceden üç başlık ölçüsü vardı (ilk teslimin 76 dp'lik büyük
başlığı, 13 Ekim tesliminin 64 dp'lik kompakt başlığı ve standart `AppBar`);
hangisinin nerede kullanılacağının kuralı yoktu ve her sayfa başlığın altına
kendi boşluğunu koyuyordu (0, 4 ya da 12 dp).

**Başlık (`AppPageHeader`) tek ölçüdür:**

| Parça | Ölçü |
|---|---|
| Satır | En az 64 dp (`AppPageHeader.rowHeight`), saatin hemen altında başlar; üstte ve altta ek boşluk yok. Yazı ve eylemler satırın ortasında (saatin 32 dp altında) |
| Ana sekme başlığı (geri oku yok) | 26/700, 1,2 satır, harf aralıksız; soldan 16 dp |
| İçine girilen sayfa başlığı (geri oklu) | 22/600, 1,2 satır, harf aralıksız; geri okunun glifi soldan 16 dp, yazı 56 dp |
| Eylemler | 48 dp dokunma alanı, son glifin kenarı sağdan 16 dp |
| Büyük yazı | Başlık iki satıra çıkar, eylemler alt satıra iner; satır uzar |

Yükseklik Material 3'ün küçük üst çubuğuyla aynıdır. Ana sekme / içine
girilen sayfa ayrımı (büyük ve küçük başlık) Apple ve Material'ın ortak
düzenidir. `compact` parametresi kalktı: boyu sayfanın türü (geri oku var mı)
belirler. `Scaffold.appBar` yuvasında aynı satırı `AppPageBar` çizer (başlık
bir `Text`, isteğe bağlı eylemler ve sekme çubuğu); geri oku rota geri
dönebiliyorsa kendiliğinden çıkar. **Yeni sayfada `AppBar` kullanılmaz.**

**Kural teslimin üstündedir** (kullanıcı kararı, 10 Kasım 2026): bir tasarım
tesliminin başlık ya da boşluk ölçüsü bu bölümle çelişirse bu bölüm
uygulanır; teslimden görsel dil alınır, ölçü buradan gelir.
Aynı gün kural bütün ortak ölçülere genişledi: yazı boyları, dikey aralıklar,
panel boşlukları, köşe yarıçapları, düğme boyları ve ortak bileşenler de
kuraldan gelir ve **kalıcıdır**; yeni tasarımlar bunların üstüne kurulur.
Kuraldan ayrılmak yalnız kural tasarımı gözle görülür biçimde bozuyorsa olur;
o zaman ekrana özel sayı yazılmaz, kural herkes için değişir ya da yeni bir ad
eklenir (`AGENTS.md` "Flutter kuralları").

**Başlığın altındaki boşluk içeriğin türüne göre tektir:**

| Başlığın hemen altındaki içerik | Üst boşluk |
|---|---|
| Liste, kart, anahtar, seçici, arama, bölüm başlığı | 0 |
| Form (ilk öğe etiketli alan) | 8 (`small`): etiket çerçevenin üstüne taşar, görünen boşluk listeyle aynı kalır |
| Sekme çubuğunun altındaki liste | 16 (`medium`) |
| Başlığa yapışık denetim (Özet'in anahtarı, Kasa'nın seçicisi) ile altındaki içerik | 16 (`medium`); liste ayrıca üst boşluk eklemez |

Görünen pay satırın içindedir: yazının altında yaklaşık 18 dp, 40 dp avatarın
altında 12 dp, ikon düğmesinin altında 8 dp.

**Boşluk merdiveni** (yeni token yok):

| Nerede | Boşluk |
|---|---|
| Ekran kenarı | 16 (`medium`) |
| Başlığın altı ile ilk içerik | 0 |
| Aynı gruptaki kartlar arası | 8 (`small`) |
| Bölüm başlığı ile kartı arası | 8 (`small`) |
| İki bölüm arası | 24 (`large`) |
| Kartın iç boşluğu | 16 (`medium`) |
| Uyarı ya da not ile ilgili içerik | 8 (`notice`) |
| Form alanları arası, ayrı bloklar arası | 16 (`field`, `block`) |
| Satırda başlık ile alt yazı arası | 2 (`xxSmall`) |
| Listenin sonu | 32 (`xLarge`); `+` düğmesi varsa `fabClearance` |

**Tek merkez.** Ölçüler sayfalara yazılmaz, adlarından okunur:

| Ne | Nerede |
|---|---|
| Başlık satırı, yazı boyları, kenar payları | `AppPageHeader` (`Scaffold.appBar` yuvasında `AppPageBar`) |
| Sayfa gövdesinin boşluğu | `AppPageInsets`: `list`, `listWithFab`, `fullBleedList`, `form`, `underTabs`, `underTabsWithFab`, `headerControl` |
| Sayfa içi dikey aralıklar | `AppGaps`: `rowText` 2, `card` 8, `sectionTitle` 8, `chip` 8, `notice` 8, `field` 16, `block` 16, `section` 24 |
| Bölüm başlığı | `AppSectionHeader`: altındaki 8 dp'yi kendisi taşır, üstünde boşluk taşımaz; üstteki bölüm aralığını (`AppGaps.section`) sayfa verir. Yan eylemi 48 dp'lik düğme olan başlık `padding: EdgeInsets.zero` alır |
| Süzgeç çipi şeridi | `AppFilterStrip`: kenar `AppPageInsets.filterStrip`, çip arası `AppGaps.chip`; şerit dikey boşluk taşımaz, nefesi çipin dokunma payı verir |

Liste sonu 32, kayan `+` düğmesi olan sayfada `fabClearance`; form sonu 24.
`test/architecture/design_tokens_test.dart` kaydırılan sayfa gövdesinin kendi
`EdgeInsets` değerini yazmasını reddeder.

Uygulanan: bütün sayfalar; uygulamada `AppBar` kalmadı. Cari hesap, borç ve
alacaklar ile yükümlülük sayfalarında yalnız başlık ve üst boşluk kurala
çekildi, içerikleri yeniden tasarımı bekler. Süzgeç şeritleri `AppFilterStrip`'e bağlandı; testteki tek istisna vergi
panelinin gövdesidir (`tax_parts.dart`). Çipin kendisi hâlâ iki türlüdür
(`ChoiceChip` ve kategori sayfalarının 36 dp hapı). Sıradaki fazlar
`research/DEVIR-2026-11-07.md` §14'te.

## Boş durum, ilk kullanım türü — 11 Kasım 2026

Boş durum üç türdür (kullanıcı kararı; gerekçe ve inceleme
`research/DIS-GOZ-2026-11-11-bos-durum-ilk-kullanim.md`):

| Tür | Ne zaman | Bileşen | Durum |
|---|---|---|---|
| İlk kullanım | Sayfada hiç kayıt yok | `AppFirstUseView` | Uygulandı: Hesaplar, Kredi kartları, Bütçeler, Kategoriler, Cari hesap, Borç ve alacaklar, Tasarruf hedefleri, Tekrarlayanlar, POS'larım, İşlemler |
| Sonuç yok | Kayıt var; seçilen ay, filtre ya da arama boş | `AppNoResultsView` | Uygulandı (12 Kasım 2026): İşlemler, Kart hareketleri, Cari hesap, Yaklaşanlar, Planlanan işlemler, kategori ve hesap sayfaları |
| Bölüm boş | Dolu sayfanın içindeki boş bölüm | `AppSectionEmpty` | Uygulandı (12 Kasım 2026): Kredi kartları hareketleri, kişinin sayfası, Kasa, Veri araçları. Özet'teki satırlar kendi kartlarında durur |

`AppFirstUseView` (`lib/core/widgets/app_first_use_view.dart`) ikon yerine
sayfanın dolu hâlinin soluk çizimini gösterir; altında başlık (`section`, 18),
tek cümle (`body`, 14, soluk) ve tek dolu düğme (48 dp, en az 160 dp geniş)
durur. Sayfa yalnız çizimin türünü, ikonu, metni ve eylemi verir; ölçülerin
hepsi bileşenin içindedir.

- Çizim türleri (`AppEmptyPreview`): `rows` (liste satırları), `card` (kredi
  kartı destesi), `ring` (halkalı satırlar, bütçe). Üçü aynı yüksekliktedir;
  başlık ve düğme her sayfada aynı yerde durur.
- Çizim ekranı yatayda sarar (en çok 420 dp), aşağı doğru daralır ve
  silikleşir, yalnız ilk parçası renklidir (nötr ton) ve hareketsizdir:
  "yükleniyor" iskeletine benzememesi için.
- Çizim ekran okuyucuya okunmaz; başlık, cümle ve düğme okunur.
- Blok sayfanın ortasının biraz üstünde durur (üst boşluk ekran boyunun %14'ü).
- Kayıt yokken ekleme yalnız bu düğmededir; başlıktaki `+` gizlenir. Aynı
  eylem ekranda iki kez görünmez.
- Metin: başlık noktasız, ilk kullanımda `Henüz … yok`; cümle tek satır,
  başlığı tekrar etmez, sonraki adımı söyler.

Kalan sayfalar aynı gün bağlandı (ikinci oturum):

- **Gövdedeki ekle düğmesi boşken çizilmez.** Cari hesap, Borç ve alacaklar,
  Tasarruf hedefleri ve Tekrarlayanlar'da listenin üstündeki dolu düğme,
  POS'larım'da başlıktaki `+`, Kategoriler'de sağ alttaki düğme kayıt yokken
  gizlenir; ekleme yalnız ortadaki düğmededir.
- **İlk kullanım ile "sonuç yok" ayrıdır.** Cari hesap'ta ilk kullanım yalnız
  süzgeç `Tümü`yken; İşlemler'de yalnız arama, hızlı süzgeç ve gelişmiş süzgeç
  kapalıyken çizilir. Süzgeç açıkken boş liste eski küçük boş durumu
  gösterir. Cari hesap'ın ilk kullanımında süzgeç şeridi de çizilmez.
  **Kapsam istisnadır** (kullanıcı kararı): İşlemler ve Kategori özeti
  `İşletme` ya da `Şahsi` seçiliyken de boşsa ilk kullanımı çizer.
- **Üstünde içerik olan sayfa** (`embedded`): İşlemler'de arama, süzgeç ve
  planlanan şeridi, Kategori özeti'nde özet kartı blokun üstündedir; üst
  boşluk ekran boyuna göre değil sabittir (24 dp). Blok üstündeki içeriğin
  devamı gibi okunur ve ortadaki düğme alt çubuktaki artıdan uzak durur.
- **Kategori yönetimi** sayfasının başlığı menüdeki adıyla aynıdır (eskiden
  `Kategoriler` yazıyordu). Hesap varsayılan kategori setiyle açıldığı için
  bu sayfanın boş hâli pratikte görülmez.
- **Bütçeler ay bazlıdır:** başlık dönemi söyler (`Bu ay için bütçe yok`) ve ay
  seçici blokun üstünde kalır. Geçen ayda bütçe varsa düğme `Geçen ayı
  kopyala` olur ve başlıktaki `+` yerinde durur; geçen ay da boşsa düğme
  `Bütçe ekle` olur ve `+` gizlenir. Geçen ayın dolu olup olmadığını
  `BudgetsController.canCopyPreviousMonth` söyler (boş ayda bir okuma daha).
- **İşlemler'de düğme** ortak `İşlem ekle` panelini açar (alt çubuktaki artıyla
  aynı panel).
- **Kısa telefon:** ekran boyu 760 dp'nin altındaysa üst boşluk %14'ten %5'e
  iner; 680 dp'nin altındaysa çizimin üçüncü parçası çizilmez. 360×640'ta
  İşlemler'de düğme alt çubuğun üstünde kalır (testle ölçülür).

| Sayfa | Başlık | Cümle | Düğme |
|---|---|---|---|
| Bütçeler | Bu ay için bütçe yok | Bir gider kategorisine aylık limit belirleyin. / Geçen ayın bütçelerini bu aya kopyalayın. | Bütçe ekle / Geçen ayı kopyala |
| Kategori yönetimi | Henüz kategori yok | Gelir ve giderlerinizi kategorilere ayırın. | Kategori ekle |
| Kategori özeti | Kasım'da gider yok | Gider ekledikçe kategoriler burada toplanır. | — (rapor sayfası) |
| Cari hesap | Henüz karşı taraf yok | Cari hareketinizin olduğu kişileri ekleyin. | Karşı taraf ekle |
| Borç ve alacaklar | Henüz borç ya da alacak yok | Aldığınız ya da verdiğiniz borcu ekleyin. | Borç / alacak ekle |
| Tasarruf hedefleri | Henüz tasarruf hedefi yok | Biriktirmek istediğiniz hedef tutarı ekleyin. | Tasarruf hedefi ekle |
| Tekrarlayanlar | Henüz tekrarlayan plan yok | Kira, maaş gibi düzenli ödemelerinizi ekleyin. | Tekrarlayan plan ekle |
| POS'larım | Henüz POS yok | POS'unuzu ya da yemek kartınızı bir kez ekleyin. | POS ekle |
| İşlemler | Henüz işlem yok | İlk gelir ya da giderinizi ekleyin. | İşlem ekle |

### Sonuç yok türü — 12 Kasım 2026

`AppNoResultsView` (`lib/core/widgets/app_no_results_view.dart`): ortada soluk
ikon (56 dp daire), başlık (`row`, 16), tek cümle (`body`, 14, soluk) ve tek
**çerçeveli** düğme (48 dp, en az 160 dp). Renk ve ekleme düğmesi yoktur; dolu
düğme ve çizim ilk kullanıma aittir. Seçim ve inceleme
`research/DIS-GOZ-2026-11-11-bos-durum-sonuc-yok.md` (kullanıcı üç seçenekten
A'yı seçti).

- **İkonu sayfa değil sebep seçer** (`AppNoResultsReason`): `search` büyüteç,
  `filter` üstü çizili huni, `period` takvim.
- **Başlık neyin boş olduğunu söyler** (`“kira” için sonuç yok`, `Son 3 ayda
  kart hareketi yok`); en çok iki satır, uzun kelime `…` ile kesilir.
- **Cümle sebebi ya da çıkışı söyler, düğmeyi tekrar etmez.** Filtrede seçili
  filtreler yazılır (`AppNoResultsView.filterSentence`): en çok iki ad, fazlası
  sayıyla (`Filtre: Transferler · Bu ay +2`). Yeni filtre eklenince tasarım
  değişmez, listeye bir ad girer.
- **Düğme çıkışı kendisi yapar.** Arama: `Aramayı temizle`. Filtre: `Filtreyi
  temizle` (hepsini birden kaldırır). Dönem: bir sonraki dönemi açar (`Son 1
  yıla bak` → `Tüm zamanlara bak`; `30 güne bak` → `90 güne bak`); en geniş
  dönem de boşsa düğme ve cümle çizilmez. Ay seçilen sayfalarda `Ay seç`.
- **Arama ve filtre birlikteyse** tek düğme aramayı temizler; cümle filtreyi
  yazar.
- **Yer:** blok üstündeki içerikten 120 dp aşağıda başlar (ekran 760 dp'den
  kısaysa 56 dp); liste gövdesinde de kaydırılan sayfanın içinde de aynıdır.
- Başlık ekran okuyucuya canlı bölge olarak okunur; ikon okunmaz.

| Sayfa | Sebep | Başlık | Düğme |
|---|---|---|---|
| İşlemler | arama | “kira” için sonuç yok | Aramayı temizle |
| İşlemler | filtre | Bu filtreye uyan işlem yok | Filtreyi temizle |
| Kart hareketleri | dönem | Son 3 ayda kart hareketi yok | Son 1 yıla bak / Tüm zamanlara bak |
| Kart hareketleri | filtre (tür) | Bu filtreye uyan hareket yok | Filtreyi temizle |
| Cari hesap | filtre | Açık hesap yok / Kapanmış cari yok | Tümünü göster |
| Yaklaşanlar | dönem | 30 gün içinde yaklaşan ödeme yok | 90 güne bak |
| Planlanan işlemler | dönem / filtre (tür) | 30 gün içinde planlanan işlem yok | 90 güne bak / Filtreyi temizle |
| Kategori ve hesap sayfası | dönem (ay) | Kasım'da bu hesapta hareket yok | Ay seç |
| Kategori ve hesap sayfası | filtre | Bu seçime uyan işlem yok | Filtreyi temizle |

Aynı gün kalan yerler de bağlandı:

| Yer | Tür | Metin |
|---|---|---|
| POS tahsilatları | sonuç yok (ay / filtre) | `Kasım'da POS tahsilatı yok` + `Ay seç`; `Bu filtreye uyan tahsilat yok` + `Filtreyi temizle` |
| Ödenenler (vergi) | ilk kullanım, düğmesiz | `Henüz ödenen vergi yok` / `Ödediğiniz vergiler burada listelenir.` |
| Yolda | ilk kullanım, düğmesiz (`embedded`) | `Yolda satış yok` / `Parası hesaba geçmemiş satışlar burada görünür.` |
| Kişinin sayfası · Hareketler | bölüm boş | `Henüz cari hareket yok.` |
| Kasa | bölüm boş | `Sayılacak kasa yok. …` / `İşletme kasası yok. …` |
| Veri araçları | bölüm boş | `Henüz önizlemeye alınmış CSV yok.` / `Bu işleme bağlı belge yok.` |
| Özet | hata | Rapor yoksa `AppErrorView` (`Finansal özet alınamadı.` + `Tekrar dene`); boş durum değildir |

### Bölüm boş türü — 12 Kasım 2026

`AppSectionEmpty` (`lib/core/widgets/app_section_empty.dart`): kartın içinde
tek soluk cümle (`bodyMedium`, soluk). İkon, başlık ve düğme yoktur; bölümün
eylemi bölümün kendi düğmesindedir. Cümle noktayla biter (cümledir, başlık
değil).

**Üç türden hangisi?** Sayfanın tamamı boşsa ilk kullanım; kayıt var ama
arama, filtre ya da dönem boşsa sonuç yok; dolu sayfanın bir bölümü boşsa
bölüm boş. Okuma başarısızsa hiçbiri değil, hata ekranı.

Bilerek eski `AppEmptyView`'da kalanlar: Kategori yönetimi'nde tek sekmenin
boş hâli (hesap hazır kategori setiyle açılır, pratikte görülmez) ve
Yükümlülükler (sayfa borç ve alacak birleşmesinde kalkacak).

## Kredi kartları sayfası — 11 Kasım 2026

Liste ve ayrı kart detayı tek sayfada birleşti (kullanıcı kararı; referans
banka uygulamalarının kart sayfası).

| Bölüm | Kural |
|---|---|
| Kartlar | `PageView`, `viewportFraction` 0,9: komşu kartın kenarı görünür; altında nokta göstergesi (`_PageDots`). Kart değişince alttaki bölümler o kartın verisiyle baştan kurulur |
| Kartın yüzü | `CreditCardTile`: ad (`row`), `Güncel borç` / `Kart alacağınız` ve tutar (`amount`, 28), altta `Hesap kesimi` ve `Son ödeme` (`Ayın 15'i`). Yüzey `colorScheme.primary` / `onPrimary` (birincil düğmeyle aynı çift). Büyük yazıda kart uzar (`heightOf`) |
| İşlemler | Tek sırada beş kutu (`_QuickAction`, 52 dp kutu + 12 punto etiket): Harcama · Taksitli harcama · Ödeme · Ekstre · Düzenle |
| Limit | Tek satır `Kullanılabilir limit` + tutar, 6 dp çubuk, altında `Kart limiti`. Çubuğun doluluğu yalnız çizimdir; sayı olarak yazılmaz |
| Dönem borcu | Tutar `metric` (22), yalnız gecikmişse gider rengi; sağda `Son ödeme` + gün (`Son ödeme geçti` / `Ödendi`); altında `Ekim 2026 ekstresi · Asgari …`; iki eşit düğme (40 dp) |
| Taksitler | Her taksitli harcama tek satır: ad, `2/6 taksit · sıradaki 15 Kasım`, toplam, 6 dp ilerleme çubuğu. Taksitlerin listesi satıra dokununca açılan panelde |
| Hareketler | Harcama ve ödeme tek listede, en yeni üstte; sayfada son 10, başlıkta `Tümü`. Satır: ton kapsülü (gider / nötr), ad, gün, tutar |
| Kart hareketleri sayfası | Başlıkta tek filtre ikonu; panel `AppFormSheet` (`Dönem`, `Tür`; `Uygula` / `Temizle` / `Vazgeç`). Varsayılandan farklı seçim listenin üstünde kaldırılabilir etikettir |
| Ekstre | Alttan açılan panel: başlık + ay okları, gri kutuda kalan borç ve son ödeme tarihi, hesap özeti (tutarlar sağa yaslı), iki ödeme düğmesi (48 dp) |

Fişten ya da dekonttan gelindiğinde sayfa seçim ekranıdır: not `karta dokunun`
der, dokunulan kartta form önerilerle açılır.

Açık: karanlık temada kartın yüzü açık renk çıkar (ayrı yüzey rengi kararı);
limit çubuğunun oranı istemcide çizilir (sunucudan gelmesi kararı).

## Kredi kartı teslimleri ve ortak seçim alanları — 12–13 Kasım 2026

Claude Design teslimleri `design/design_handoff_kart_hareketleri` ve
`design/design_handoff_kart_taksit_limit`; üstündeki üç düzeltme turu
kullanıcının emülatör bulgularıdır. Kredi kartları sayfasında 11 Kasım
tablosunun yerini alır.

### Kredi kartları sayfası

| Bölüm | Kural |
|---|---|
| Kartın yüzü | `CreditCardTile`. Limit kartın içindedir: solda `Güncel borç` + tutar; sağda `Son ödeme` / `Kesim` iki sütunlu ızgara (etiketler sola, günler sağa yaslı, arası 10, satır arası 6); altta çubuk (dönem borcu kırmızı, borcun kalanı gri) ve `Kullanılabilir ₺… / ₺limit`, limitin %10'u altında uyarı tonu ve simgesi. **Ölçüler bilerek kuralın üstündedir, yalnız bu kartta** (kullanıcı kararı): ad 16/600, tutar 28/700, etiketler 13, günler 14/600, kullanılabilir 15/700. Büyük yazıda kart uzar (`heightOf` ölçer; uyarı simgesinin satırı uzatması dahil) |
| Dönem borcu | Başlık · tutar · `Son ödeme tarihi` ve `Asgari ödeme` satırları (etiket solda, değer sağa yaslı ve kartın kenarından 12 içeride — `Ödeme yap`ın yuvarlak ucunun göze bittiği yer) · `Ödeme yap`. Değerin üstünde küçük durum notu: `N gün kaldı`; son üç gün `3 gün kaldı` / `Yarın son gün` / `Bugün son gün` kırmızı; `Ödeme tarihi geçti` (asgari ödenmediyse gün ve asgari kırmızı, etiket `Kalan asgari ödeme`). Asgari ödendiyse yeşil `✓ Ödendi`. Kısmen ödendiyse tutarın altında `₺… ödendi · Ekstre ₺…`. Tamamı ödendiyse soluk ekstre tutarı + yeşil `✓ Tamamı ödendi`, asgari satırı ve düğme yok. Ekstre sıfırsa `Bu dönemde borç oluşmadı.`; ekstre yoksa `Dönem borcu` başlığı ve tek cümle. Gün sayısı yalnız etikettir |
| Taksitler | Plan varsa kısa yatay şerit (`CardInstallmentStrip`), karta dokununca Taksitler sayfası (`CardInstallmentsPage`) |
| Taksit ayrıntısı | Alttan panel, en çok ekranın %80'i (`AppAdaptiveSheet.tallDetailHeight`). Başlık (`AppSheetInsets.header`) ve toplam tutar kutusu sabittir; panelin tutma yeridir, oradan aşağı çekince kapanır. Liste altında kayar; açılışta sıradaki taksit görünür. Günü gelmiş sıradaki taksitte düğme `N. taksiti gerçekleştir ₺…` |
| Hareketler bölümü | Tam genişlik blok, en çok 6 satır, ortak `ActivityTile`; alt yazı `tarih · kategori` (taksitte `tarih · Taksit 1/9`). Başlıkta `Tümü ›`. Sayfanın son bölümü |
| Hareketler sayfası | Özet kartı (dönem adı ve durumu aynı satırda, tarih aralığı, `Harcama` / `Ödeme`), uygulanan filtre çipleri, gün blokları, kaydırdıkça yükleme. Başlıkta filtre ikonu 4 dp içeride (`relaxedActionsInset`, deneme) |
| Tarih aralığı | `CardStatementRangeDialog`: başlık ‹ seçim › (ekstre modunda ad / aralık; özel aralıkta seçilen aralık / okların gösterdiği ekstre; boşken `Özel aralık`), altında `Ekstre \| Özel aralık` (`AppFilterSegments`), ekstreyi kapsayan haftaların ızgarası (ilk gün ve ayın 1'i küçük ay adı, `AppTextSizes.leafMonth`), seçim şeridi hafta başına tek parça, altta yalnız `Vazgeç` `Seç`. Dış göz: `research/DIS-GOZ-2026-11-13-tarih-araligi.md` |
| Başlık | `AppPageBar(actionsInset: AppPageHeader.relaxedActionsInset)`: `+` 4 dp içeride (deneme; beğenilirse varsayılan olur) |

Ayrıntıdan dönüş: `showActivityDetail` `Future<bool>` döner (kayıt iptal
edildi mi). Kart sayfası ve Hareketler yalnız değişiklikte tazelenir;
tazelenirken eski veri yerinde kalır (`FutureBuilder`'ın eski verisi), böylece
kaydırma yeri korunur.

### Ortak bileşenler

| Bileşen | Kural |
|---|---|
| `AppPickField` (`core/widgets/app_pick_field.dart`) | Az seçenekli soruların ortak alanı (hesap türü, kategori türü, planlama, vergi, borç, hedef, veri araçları, işlem filtresi türü). Alan boşken de seçiliyken de 56 dp; boşken başlık alanın içinde yer tutucu. Menü (`MenuAnchor`) alanın 8 dp altında, alan genişliğinde; altında yer yoksa yukarı açılır. Seçili satır `AppPickMenuRow`: solda 4 dp çubuk, gri zemin, ✓ yok. `AppPickOption.blank`: kullanıcı seçmeden gelen değer alanı boş gösterir, menüden seçilince adını yazar |
| `AppScopeDefaultField` | `AppPickField` üstünde: `Yok` (`Kapsamı kategori belirler`) · `İşletme` · `Şahsi` (`Kategoride kapsam yoksa geçerli`; 16 Kasım 2026'dan beri. Alan `AppScopeDefaultField.narrowFieldWidth` 304 dp'den darsa, yani 320 dp telefonda, kısa hâli `Kategoride yoksa geçerli`); alanın altında açıklama yok. Hesapta ve kartta yeni kayıtta alan boş gelir (`emptyIsBlank`); kategoride boş değer `İkisi de` (`Kayıt girerken sorulur`) yazılır |
| `AppFilterSheet` ailesi (`app_filter_sheet.dart`) | başlık (bölümlerle aynı kenarda; `✕` yok, öbür paneller gibi aşağı kaydırılarak kapanır — 27 Kasım 2026) · `Sıfırla` · bölümler (`AppFilterSection`, `AppFilterSegments`) · `Sonuçları göster`. `Sıfırla` her zaman yerindedir, sıfırlanacak bir şey yokken soluk (0,38); yazısı bölümlerin iç hizasında biter (sağdan 28) ve altı çizilidir |
| `AppFilterSelectField` | Filtre panelinin seçim alanı; menüsü `AppAnimatedMenu`, satırları kategori çipinin menüsüyle aynı (`appFilterMenuItems`) |
| `AppAnimatedMenu` (`app_animated_menu.dart`) | Hareketli yüzen menü (`OverlayPortal`): açılış 220 ms (dikey %85→%100, solma, satırlar gecikmeli), kapanış 150 ms; en çok 336 dp (altı buçuk satır); yer varsa aşağı; ok alanla birlikte döner; "animasyonları kapat"ta hareketsiz. Şimdilik yalnız filtrenin kategori alanında |
| `AppCategoryField` | Akış içi menüsü artık hareketlidir: yer baştan ayrılır, görünen kısım yukarıdan aşağı açılır (220 ms) ve kapanırken toplanır (180 ms); kapanışta önce menü toplanır, sonra kaydırma eski yerine döner. Menü yüzen alt çubuğun arkasına girmez (`MediaQuery.paddingOf(context).bottom` düşülür) |
| `AppTextAction(underlined: true)` | Alt çizgi yazıdan 2 dp ayrık ve ince (1,2): yazı saydam, görünen yazı 2 dp yukarıdaki gölgesidir. Bütün altı çizili bağlantılar (giriş ekranındakiler dahil) bu çizgiyi alır |
| `AppPageHeader.actionsInset` / `AppPageBar.actionsInset` | Sağdaki eylemlerin kenara uzaklığı; varsayılan 4, deneme `relaxedActionsInset` 8 |
| `AppAdaptiveSheet.show(maxHeightFactor:)` | Uzun listeli ayrıntı paneli ekranı kaplamaz |
| `AppFormSheet.trailing` | Başlığın sağı (taksit panelindeki kart etiketi `CardNameChip`) |
| `DateText.dayRangeShort` | Ay değişince iki uç boşluklu tireyle (`16 Eki – 15 Kas`); aynı ayda `15–17 Eyl` |

**Denenip geri alınan (13 Kasım 2026):** menünün sayfanın akışı içinde açılıp
alttaki alanları itmesi (`AppInlineMenu`). Hiç yukarı açılmıyordu ama açılıp
kapanırken sayfa yer değiştiriyordu; kullanıcı yüzen menüyü istedi. Menü yönü
kullanıcıyla ayrıca konuşulacak.

**Bilerek eski açılır menüde kalanlar** (kayıt listesi seçenler):
`data_tools_page` işlem seçimi, `obligation_form_page` (sayfa borç
birleşmesinde kalkacak), `transactions_page` hesap/kategori seçimleri.

**Yeni transfer:** masraf alanının etiketi `Masraf (bankanın aldığı ücret)`,
alanın altında yardım yazısı yok; önizleme kutusu formun sonunda.

## Seçim menüleri ve başlık eylemleri — 15 Kasım 2026

**Yüzen menünün en çok boyu:** `AppSizes.menuMaxHeight` (384 dp, yaklaşık
yedi satır). Ortak seçim alanı (`AppPickField`), taksit sayısı ve filtre
(`AppFilterSelectField`) bu sınırı kullanır; yer azsa menü o kadar kısalır.
**Hesap menüsü** (`AppAccountField`) grup başlıklarıyla birlikte altı hesabı
gösterir; devamı yeni bir grupsa menü o grubun başlığıyla biter (üç nakit ve
üç banka hesabı olan kullanıcıda `Kredi kartı` başlığı; kartlar kaydırınca
gelir), aynı grupsa sıradaki satırın yarısı görünür.
**Kategori menüsü bu kurala bağlı değildir** (kullanıcı kararı): az
kategoride içerik kadar, kalabalık listede en çok
`AppCategoryField.maxMenuHeight` (600 dp: arama, son kullanılanlar ve ilk
grubun altı satırı) kadar uzar; panelde ve tam sayfada aynı boydadır, ekranın
sonuna kadar uzamaz. Açık menünün altından sıradaki alanın kenarı görünmez
(sayfada ayrılan yer gövdenin sonuna kadardır, panelde menünün altı 8 dp). Hepsinde uzun liste menünün içinde kayar ve **kaydırma
çubuğu her zaman görünür**; kategori menüsü de artık çubuk çizer.

**Yüzen menüler `AppAnimatedMenu` ile açılır** (13 Kasım'da yalnız filtredeydi):
hesap, ortak seçim alanı ve taksit sayısı `MenuAnchor`'dan geçti. Alanın oku
`AppMenuArrow`dur ve menüyle döner. `spanKey` verilirse menü alanın değil o
kutunun genişliğinde açılır (taksit sayısı: bütün satır). Menü alttaki sistem
çubuğunun ve yüzen alt çubuğun arkasında bitmez. `app_filter_menu.dart`
içindeki çip menüsü `MenuAnchor`'da kaldı.

**Başlık eylemleri 8 dp içeride** (`AppPageHeader.defaultActionsInset`;
kullanıcı kararı): 24 dp'lik ikonun kenarı 20 dp'de durur. Kart sayfalarındaki
deneme (`relaxedActionsInset`) kural oldu ve ad kalktı; yan yana iki eylem ve
ay düğmesi aynı payla durur.

**Kayıt formlarında alt çubuk yoktur** (`MainShell.hideBar`,
`/transactions/new/…`): form tam ekran açılır, menünün ve son alanların
üstünde çubuk durmaz.

**Panelde yüzen menü** (15 Kasım 2026, akşam): form panelinde (`AppFormSheet`)
alanın altında menüye yer yoksa `AppAnimatedMenu` alanın altına menü kadar yer
ayırır ve panel uzar; menü yukarı açılmaz, sabit eylem satırının (`Vazgeç`,
`Kaydet`) üstüne taşmaz. Her yerde menünün alt sınırı alanın içinde durduğu
kaydırılan gövdenin sonudur. `expectedHeight` kısa menü için az yer ayırır.

**Alanla menünün arasına yazı girmez.** Kategori alanında menü açıkken yardım
ve hata yazısı menünün altında yazılır; yüzen menüler kutunun altından açılır
ve yardım yazısını örter (`AppAnimatedMenu.anchorHeight`).

**Panel başlığının yanındaki düğme başlığı aşağı itmez**
(`AppSheetHeaderSlot`): geri oku ya da ay okları olan başlık düğmesiz başlıkla
aynı yükseklikte durur. `AppFormSheet` `leading`/`trailing` için kendisi
uygular; elle kurulan panel başlığı da bu yuvayı kullanır. Başlık
`AppSheetInsets.body` ile boşluklanan gövdenin içine konmaz;
`design_tokens_test` "panelin başlığı gövde payının içine konmaz" bunu,
`app_account_field_sheet_test` başlık yüksekliğini ve paneldeki menünün eylem
satırına taşmadığını korur.

Kart yüzünde alacaklı kartın etiketi `Karttaki fazla ödeme`dir (`Kart alacağınız`
yerine).

## Seçim menülerinin son hâli — 15 Kasım 2026 (akşam)

Bu bölüm aynı günün yukarıdaki iki bölümünü günceller; çelişen yerde bu
geçerlidir.

**Tek hareket.** Yüzen menü (`AppAnimatedMenu`), akış içindeki kategori
menüsü ve filtre çipinin menüsü aynı hareketi kullanır (`AppMenuMotion`,
`AppMenuReveal`, `AppMenuFade`): kutu alanın kenarından **uzar** (ölçeklenmez;
köşeleri ve gölgesi yerindedir), içerik hareketin ilk yarısında belirir. Süre
menünün boyuna göre seçilir (`openFor` 240–420 ms, `closeFor` 190–300 ms).
Kategori menüsünde alttaki alanların itilmesi ve sayfanın alanı başa taşıması
aynı orana bağlıdır (`AppMenuReveal.sizeFactor`); üçü ayrı ayrı olunca menü
"bir anda" açılmış gibi okunuyordu.

**Boy kuralları.**

| Menü | En çok boy | Not |
|---|---|---|
| Hesap seçme (`AppAccountField`) | `AppAccountField.maxMenuHeight` 439 dp | `Gider ekle`deki ödeme kaynağı menüsünün boyu; daha az hesapta içerik kadar, kaymaz |
| Filtre çipi (`AppFilterMenu`) | `AppFilterMenu.maxMenuHeight` 442 dp | Satırlar 48 dp; 520/600/690 dp'lik özel boylar kalktı |
| Kategori (`AppCategoryField`) | `AppCategoryField.maxMenuHeight` 600 dp | Panelde ve sayfada aynı; ekranın sonuna kadar uzamaz |
| Diğer yüzen menüler | `AppSizes.menuMaxHeight` 384 dp | Hesap türü, kapsam, taksit sayısı, filtre panelindeki kategori |

Hepsinde uzun liste menünün içinde kayar ve kaydırma çubuğu hep görünür.

**Panelde yüzen menü** kategori alanının paneldeki davranışını izler: yer
yetmiyorsa panel `alan + menü` kadar boylanır (`AppFormSheetFit`), alan başa
kayar, panelin diğer alanları o sırada görünmez, menünün altında eylem satırına
8 dp kalır; seçince panel eski hâline döner. Yer yetiyorsa hiçbir şey itilmez.
Menünün boyu ölçümden değil panelin verebileceği yerden bilinir; ayrılan yer
menünün gerçek boyuna çekilir.

**Filtre çipinin menüsü** artık `MenuAnchor` değil `AppAnimatedMenu`'dür
(`menuWidth`, `menuScreenLeft`): dışarı dokununca da toplanarak kapanır.
Menünün başlığı (`Kasım gideri`) grup başlıklarıyla aynı yazıdadır.

**Tutar alanları** yazarken binlik ayırır (`TurkishAmountInputFormatter`:
`1233` → `1.233`, `1.233,5`); önceden dolu tutar `MoneyText.field` ile aynı
yazımda gelir. Okuma tek yerdedir: `MoneyText.normalizeInput` (virgül
ondalık, nokta binlik; virgülsüz `23.100` binlik gruplu tam sayıdır). Yeni bir
tutar alanı biçimlendiriciyi takar ve metni bu yoldan okur; elle
`replaceAll(',', '.')` yazılmaz. Oran ya da tutar yazılabilen komisyon alanları
ve hesabın açılış bakiyesi biçimlendirici takmaz.

**Ekstre penceresi:** `Ekstredeki asgari tutar` tek satır ve kalındır; altındaki
açıklama kalktı.

## Planlananlar ve ortak tarih aralığı · 22 Kasım 2026

Kaynak: Codex'in 04, 06 ve 18. panoları (`design/planlananlar/README.md`).

- **`AppRangeCalendarGrid`** (`app_range_calendar.dart`): Kart Hareketleri'nin
  ekstre seçicisinden ortak bileşene alınan takvim ızgarası (hafta şeridi,
  uçlarda dolu daire, ayın ilk günü küçük ay adı). `dimOutside` gösterilen
  dönemin dışındaki günleri soluklaştırır.
- **`AppDateRangeDialog`**: aynı dilde ay sayfalı aralık seçici; ortalı
  başlıkta seçim, altında ay; ‹ › ay çevirir; `Vazgeç` / `Seç`. İlk dokunuş
  başlangıç, ikincisi bitiş; `maxDays` aşılırsa `Seç` kapanır ve neden yazılır.
- **`AppFilterRadioRow`**, **`AppFilterRangeRow`** (`app_filter_sheet.dart`):
  filtre panelinin dönem satırları, Kart Hareketleri ile Planlananlar ortak.
- **Planlananlar ekranı:** `AppPageHeader` + altı çizili `Filtre`
  (`AppTextAction.underlined`). Dönem kartı: 56 dp açık gri başlık (tarih
  18/700, sağda kapsam menüsü), beyaz yüzeyde toplam satırları (15 / tutar
  16/700). Gecikenler kartı: 36 dp gider tonlu saat kapsülü, sayı ve tarih,
  sağda bilinen tutar ve aç/kapa oku. Gün başlığı 15/600, soluk gün adı ve
  yanında `Gecikmiş` (gider rengi) ya da `Bugün`. Satır: 36 dp tür kapsülü, ad
  `titleSmall`, tutar 16/700 (renksiz; etki alttaki satırda yazılı), tür
  13 soluk; en altta etki (soluk) ve kısa eylem (nötr mavi, `›`) aynı
  satırda, sığmazsa eylem alta iner. Tutarı belli olmayan vergide tutar
  yerine `Tutar bekliyor`. Eylemsiz bilgi satırında alt satır çizilmez. Aynı günün satırları tek kartta, 16 dp
  içeriden başlayan çizgiyle ayrılır.

## Tekrarlayanlar listesi · 22 Kasım 2026

Kaynak: Codex 09, 10, 11. panolar. `AppPageHeader` + `+` (`IconButton`,
"Tekrarlayan plan ekle"); arama alanı İşlemler'inkiyle aynı (`cardMuted`
dolgu, 48 dp, `AppRadius.field`). Satır (`RecurringPlanRow`): 36 dp kapsül
(gelir yeşil, gider gri, duran plan soluk), ad `titleSmall` ve tutar 16/700
üstte; yön+sıklık ve vade 13 soluk altta, gecikme gider renginde. Satırlar
tek kartta, kapsülden sonra başlayan çizgiyle ayrılır. `Duraklatılan ve
bitenler` 56 dp kart satırı, sağda sayı ve ok.

## Plan ayrıntısı · 22 Kasım 2026

Kaynak: Codex 07 ve 17. panolar. Özet kartı `surfaces.ink` zemin,
`AppRadius.card`, 16 dp iç boşluk; ritim 15/600 ve tutar 16/700 düz metin
(`AppMoneyText` koyu zeminde kendi rengini kullandığı için), alt satır %80
saydam. Bölüm başlıkları (`AppSectionHeader`) kartlarla aynı kenarda, üstte
24 dp. Açık vade kartı Planlananlar satırının dili: 36 dp kapsül, gün
`titleSmall` ve tutar 16/700, tür ve `Gecikti` 13, en altta kaynak ve mavi
eylem. Geçmiş satırı 48 dp, gün ve tutar. Yönetim: `OutlinedButton` (duraklat
/ sürdür) altında soluk sonuç cümlesi; `Planı sil` hata renginde metin düğmesi.

## Borç ve alacak · 27 Kasım 2026 (yeniden tasarım)

Kararlar `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6.10–§6.21 (panolar
`tasarim-onizleme/borc-alacak-2026-11-27/` 13–16). Ortak parçalar
`debt_book_parts.dart`:

- **`DebtSideRail`**: gri rayın içinde iki taraf; seçili olan beyaz ve hafif
  gölgeli. Toplam 22/700, altında ince ayraç, soluk `Gecikmiş` ve kırmızı
  kuruşsuz tutar (`debtWholeAmount`), yoksa `Gecikme yok`. Başlık yazıları koyu
  (renkli hâli karşılaştırılacak).
- **`DebtListControl`**: listenin ilk başlığındaki hap; süzgeç simgesi ve seçili
  kapsam. Kapsam `Hepsi` değilse ya da süzgeç açıksa dolu; süzgeçte nokta.
  Kapsamı görünmeyen kullanıcıda hap `Filtrele` yazar; kişi hareketlerinin
  paneli `Hareketleri filtrele` (öbür panellerle aynı fiil; 30 Kasım 2026).
- **Satır** (`DebtBookItemRow`, `DebtPersonRow`): 40 dp renkli baş harf
  (`PersonInitials`, abonelik tonları) ya da ikon kapsülü; ad ve kalan;
  ikinci satırda kapsam simgesi (`DebtScopeIcon`: dükkân İşletme, kişi Şahsi)
  ve tür adı (`kindLabel`: tek kalem tam ad, birkaçında `3 satış`, iki türde
  `Satış ve alım`, fazlasında `N kayıt`); sağda durum (kırmızı kuruşsuz
  gecikmiş tutar ya da gün). Taksitli kayıtta simgenin çevresinde ödenen pay
  halkası (`DebtInstallmentMark`) ve üçüncü satırda `6 taksit kaldı · son taksit
  Nisan 2027`. Kişiler'de sağda yön: yeşil `↙ Size borçlu`, koyu `↗ Borçlusunuz`;
  iki yönlü kişide net. Durum yazısı dar ekranda küçülür, büyük yazıda alt
  satıra iner (`_SubtitleLine`).
- **`DebtSectionTitle`** 18/700, sayı yok; **`DebtGateRow`** simgeli kapı satırı.
- Aşağıdaki 23 Kasım bölümünün özet sütunu (`DebtTotalColumn`) ve gri şeridi
  (`DebtScopeStrip`) kalktı.

## Kişi sayfası, kayıt sayfası ve paneller · 27 Kasım 2026 (akşam)

Kararlar `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6.25–§6.40 (panolar
19–37). Ortak parçalar `debt_person_parts.dart`; aşağıdaki 23 Kasım
bölümünün koyu bakiye kartı ve `⋮` menüsü kalktı.

- **Renk kuralı (§6.31):** yeşil ↙ alacak tarafı (satış, verilen borç,
  tahsilat), kırmızı ↗ borç tarafı (alım, alınan borç, ödeme). Tutarlar
  renksiz ve işaretli; bu sayfalarda mavi yoktur.
- **`DebtSideMark`**: baş harf ya da simge + sağ altta taraf rozeti
  (`AppSizes.sideBadge` 18, ok `sideBadgeIcon` 10). Kişinin ve kaydın her
  satırında.
- **`DebtSummaryCard`** + **`DebtInfoCell`**: üstte işaret, tür, kalan;
  altta kartın devamı gri bölüm, iki hücre, simge `AppSizes.infoCapsule`
  (24) kapsülde. Kişide tek yönlüyse `Gecikmiş` / `Sıradaki vade`, iki
  yönlüyse yalnız `Alacağınız` / `Borcunuz` (kartta net). Kayıtta türe göre:
  taksitlide `Ödenen` / `Sıradaki taksit`, kredide `Kalan anapara` /
  `Sıradaki taksit`, tek ödemelide `Vade` / `Gecikmiş` ya da `Kalan gün`.
- **`DebtPersonActions`** + **`DebtQuickTile`** (`AppSizes.quickTile` 52):
  2×2 kısa kutu (`Tahsilat · Para aldım`, `Ödeme · Para verdim`, `Satış ·
  Veresiye`, `Alım · Vadeli`), sol sütun yeşil sağ sütun kırmızı, sağda iki
  satır boyu `Diğer`. Kayıt sayfasında tarafın rengiyle `Tahsilat` / `Ödeme`
  + `İndirim`; kredide tek ortalı `Taksit öde`.
- **`DebtActionSheet`** (`Diğer işlemler` ve genel `Ne oldu?`; 27 Kasım
  gecesinden beri görünen başlık yok, ad yalnız ekran okuyucuda): iki sütun,
  başlıkları `↙ Alacak tarafı` / `↗ Borç tarafı`; `Ne oldu?`da en altta tam
  satır `Kredi çektim`.
- **`DebtOpenLineRow`**, **`DebtLedgerRow`** (veresiye defteri satırı:
  kişinin hesabına etkisiyle `+₺1.200` / `−₺500`, altında `Kalan ₺…`),
  **`DebtRowsCard`** (satırlar kutu içinde), **`DebtMoreRow`** (kartın son
  satırı gizli kalanları söyler: `2 taksit daha · son taksit 15 Mart 2027 ›`),
  **`DebtTodayLabel`** (bölüm başlığının sağında soluk `Bugün 27 Kasım`).
- **Ödeme panelinde kısayollar kutudur** (`AppPayAmountBlock`, §6.37): eşit
  genişlikte, üstte ad, altta kuruşsuz tutar, seçili koyu ve tikli. Tek
  kısayolda kutu yoktur: tutar dolu, altında soluk `Vadenin tutarı ₺…`,
  değişince `Geri al`. **Ortak bileşendir**, Tekrarlayanlar'ın ödeme paneli
  de aynı görünür.
- `Kişiyi düzenle` ve `Kaydı düzenle` Tekrarlayanlar'ın düzenleme sayfası
  kalıbındadır: yönetim satırları (`Kişiyi pasife al`, `Kişiyi sil`, `Kaydı
  iptal et`) kaydet düğmesinin üstünde; ödeme planı satırları (`Ödeme şekli`,
  `Taksit sayısı`, `İlk taksit`) Tekrarlayanlar'ın panellerini açar.

## Borç ve alacak · 23 Kasım 2026

Tarif ve denetim `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md`; ortak
parçalar `lib/features/debt_book/presentation/debt_book_parts.dart`.

- **Satır** (`DebtRowFrame`): Planlananlar satırının dili — 36 dp baş (kişide
  baş harf dairesi `PersonInitials`, kayıtta ikon kapsülü; takvimde
  `AppDateLeaf`), `titleSmall` tek satır, tutar 16/700 renksiz, alt yazı 13
  soluk; kapsam alt yazının **sonunda**. Gecikme alt yazının başında gider
  renginde ve `gecikmiş` kelimesiyle; renk yalnız gecikmeye ayrılır.
  **Büyük yazıda tutar başlığın altına iner**; normal yazıda satırın en çok
  %60'ını alır ve sığmazsa küçülür (başlık sıfıra itilmez).
- **Bölüm kartı** (`DebtSectionCard`): bölümün satırları tek kartta, ayırıcı
  yazının başladığı yerden (`indent`).
- **Özet**: iki eşit sütun (`DebtTotalColumn`: yön ikonu `call_received` /
  `call_made` + etiket 13, tutar 22/700 sığmazsa küçülür, gecikmiş 13/600
  gider renginde); kapsam görünürse Planlananlar'ın gri şeridi
  (`DebtScopeStrip`).
- **Koyu kart** (`DebtInkCard`): kişi ve kayıt sayfasının özeti, plan
  ayrıntısının kartı; koyu zeminde gecikme zıt temanın gider rengidir.
- **Alan notu** (`DebtFieldNote`): kayıt engellemeyen bilgi için kutusuz tek
  satır (ikon + soluk cümle); `AppInlineNotice` kutusu formda fazla baskındı.
- `AppSectionEmpty` kendi kartını çizer; dışına kart sarılmaz.

### Kişi sayfası canlı veride · 23 Kasım 2026

- Hareket satırı (`ActivityTile.hideParty`): sayfanın gösterdiği kişinin adı
  alt yazıdaki yerden düşülür (`Ayşe Terzi → Nakit kasa` yerine `Nakit
  kasa`); başlık kişinin adıysa kaydın kısa türü yazılır.
- Seçili hareket süzgeci tek kaldırılabilir çiptir (`InputChip`, parçalar
  `·` ile); süzgece uyan hareket yoksa `AppNoResultsView` (`filter`).
- Sayfa sonu `Daha eski hareketler` metin eylemidir; yüklenirken yerinde
  dönen gösterge.
- İşlem ayrıntısında `İndirim yap` çerçeveli düğmedir ve iptalin üstünde
  durur (yalnız kişinin hesabındaki satış ve alımda).

### Kişinin menüsü ve `Kapananlar` · 23 Kasım 2026 (Faz 8)

- Kişi ve kayıt sayfasının `⋮`'ı `PopupMenuButton`dır; geri alınamaz eylem
  (`Kişiyi sil`, `Kaydı iptal et`) hata renginde ve menünün sonunda.
- `Düzenle` ve `Açılış bakiyesi` `AppFormSheet` panelleridir
  (`counterparty_manage_sheets.dart`); kişinin türü `AppFilterSegments`
  (türü boş eski kişide hiçbir dilim seçili gelmez), açıklayıcı not
  `DebtFieldNote`.
- `Kapananlar` sayfası (`DebtClosedPage`): `AppPageHeader` + tek
  `DebtSectionCard`; satır `DebtRowFrame` (ikon kapsülü, başlık, bedel, alt
  yazı `Kapandı 20 Kasım 2026 · kişi`). Boşsa `AppNoResultsView`
  (`filter`), aşağı çekince yenilenir.
- Yeni kayıt formu belge önerisiyle açılınca belgenin uyarıları formun
  başında `AppInlineNotice` (ikon `error_outline`) olarak durur.

## Planlananlar yeniden, ortak takvim ve kapsam menüsü · 24 Kasım 2026

Kullanıcının emülatör incelemesinden (kararlar `stages/06.3-planlananlar/README.md`
"24 Kasım 2026 incelemesi"); kareler `tasarim-onizleme/planlananlar-inceleme-2026-11-24/`.

- **`AppScopeMenuButton`** (`app_scope_selector.dart`): kartın başlığındaki
  `Hepsi ⌄`. Menü seçim alanının menüsüdür (`AppAnimatedMenu` +
  `AppPickMenuRow` + `AppPickMenuContent`): simge, ad, alt yazı (`İşletme ve
  şahsi birlikte`, `Yalnız işletme kayıtları`, `Yalnız şahsi kayıtlar`), 264 dp,
  düğmenin sağ kenarına hizalı. Planlananlar'ın dönem kartı ve Borç ve
  alacak'ın toplam kartı kullanır. `AppPickMenuContent` seçim alanının menü
  satırı içidir (önceden özeldi).
- **`AppCalendarDialogFrame`** (`app_range_calendar.dart`): takvim penceresinin
  ortak çerçevesi; Planlananlar'ın tarih aralığı ve Kart Hareketleri'nin ekstre
  seçicisi kullanır. Başlık ortalı (seçim büyük, ay ya da ekstre küçük, iki
  yanda ‹ ›; kullanıcı sola yaslı iki satırlık başlığı beğenmedi), isteğe bağlı
  ara parça (ekstre / özel aralık), ızgara, `Vazgeç` / `Seç`. `gridDays`
  dönemin ızgara günlerini kurar.
- **`AppRangeCalendarGrid`**: gün adları 12/600 soluk, altında 1 dp kenar
  çizgisi ve 4 dp boşluk; `today` verilirse bugünün günü ince halkalı.
- **Planlananlar ekranı** (son hâl, 24 Kasım 2026; kareler
  `tasarim-onizleme/planlananlar-uygulama-2026-11-24/` 360 ve 412): Özet'in
  Yaklaşanlar kartının büyük hâli, İşlemler'in kopyası değil. Başlıkta filtre
  simgesi (kapalıyken `tune`, tür seçiliyken `filter_alt`; İşlemler ile aynı;
  kişi sayfasının `Hareketler` başlığı da öyle). Dönem kartının gri başlığında
  36 dp takvim kapsülü ve dönem (18/700; bu yıl içinde uzun `24 Kasım – 23
  Aralık`, yıl atlayınca kısa ve yıl sonda `24 Kas – 21 Şub 2027`), tür
  seçiliyse altında mavi `Yalnız vergiler ✕`; sağda `AppScopeMenuButton`.
  Gecikenler: kapalıyken 60 dp gider tonlu şerit (saat, `N geciken kayıt` /
  `En eskisi 15 Kasım`, bilinen ödeme toplamı, ok); açılınca aynı kartın beyaz
  gövdesinde zaman çizelgesi. Kayıtlar aylara ayrılır (`Kasım · 6 kayıt` ve
  tek kart). Zaman çizelgesi (F): gün yaprağı (18/700, kısa ay 12) ve nokta
  **günün ilk satırında bir kez**, adın ilk satırıyla hizalı; aynı günün
  devamında çizgi sürer, nokta yok; günler ince ayraçla ayrılır, çizgi
  ayracın içinden kesintisiz geçer (bugün dolu nokta, gecikmede kırmızı).
  Özet'in Yaklaşanlar kartı da aynı kuralı izler (gün ve nokta bir kez,
  günler arası ayraç); ad `titleSmall` en çok iki satır, alt satır `bodySmall`
  tek satır (`Yarın · Tekrarlayan gelir`, gecikmede kırmızı `9 gün gecikti` +
  kısa tür), sağda tutar 16/700 ve altında onay fiili (13/600 nötr mavi:
  `Ödedim ›`, `Tahsil ettim ›`, `Ekstreyi öde ›`, `Karta yansıt ›`; günü
  gelmemiş kart taksidinde eylem yazılmaz, satır planı açar; 360 dp'de tutar
  sütununu genişletmez). Satırlar arasında çizgi yok.
- **Tekrarlayan ödeme paneli** (`planning/presentation/recurring_pay_sheet.dart`):
  Borç ve alacak'ın `Tahsilat` / `Ödeme` paneliyle aynı kalıp (`AppFormSheet`:
  başlık `Ödeme`/`Tahsilat`, altında `plan · vade`; `Planı görüntüle ›`; `Tutar`
  yerine tekrarlayanın kendi paneli: başlık planın adı, açıklama `Tekrarlayan
  ödeme · vade 20 Kasım · 4 gün gecikti`, `Planı görüntüle ›` başlığın parçası
  (`AppFormSheet.headerAction`, `AppSheetLink`, nötr mavi); `Ödenen tutar`
  (altında sabit not `Planın tutarı …; farklıysa değiştirin.`, çip yok),
  `Gün`, `Hesap ya da kart`; düğme `Ödemeyi kaydet` / `Harcamayı kaydet` /
  `Geliri kaydet`. Eski `Gerçekleştir` paneli kalktı.
  Vergi'nin `Ödedim` panelinde `Vergi takibi ›` aynı bağlantıyla.
- **Özet:** bütçe kutusunda ad tek satır (`…`); tek bütçede yazı halkaya ortalı;
  boş bütçe yazısı tek satır. Yaklaşanlar satırı 56 dp. Kategori kartında iki
  başlık 13 sp, çizgi Varlık durumu tonunda, toplam ve fark 18 sp;
  karşılaştırma yoksa aynı düzende `Gider yoktu`; geçmiş ayda `Ekim toplamı`.

## Tekrarlayanlar ve abonelik parçaları · 24 Kasım 2026

- **`ServiceMark`** (`features/planning/subscriptions/service_catalog.dart`):
  hizmet logosu; listede olmayan hizmette `name` verilirse **`ServiceInitial`**
  (26 Kasım 2026): dolu zeminde beyaz baş harf, Türkçe büyük harf (`i` → `İ`),
  renk adın arama anahtarından sabit seçilir (yedi ton; yeşil ve kırmızı yok,
  para anlamı taşırlar). Ad yoksa ortak abonelik simgesi. Köşe
  `AppRadius.logoRatio` ile boyuta oranlıdır. Katalog ve logolar tek yerde
  (`assets/services/`, `service_catalog.dart`); App Store simgeleri şimdilik,
  lisans yayından önce.
- **Hizmet seç** (26 Kasım 2026): iki sütun kutu, logo `AppSizes.catalogLogo`
  (32), ad 16 sp, en küçük boy `AppSizes.catalogTile` (60; iki satıra inen ad
  tam bu boya sığar, kutular eşit kalır). En altta **`AppDashedAddBox`**
  (`core/widgets/app_dashed_add_box.dart`): kesik çizgili ortalı `+ başlık` ve
  altında soluk açıklama, köşe ve boy hizmet kutusuyla aynı
  (`+ Listede olmayan hizmet` / `Adını yazarak ekleyin`). Aramada sonuç yoksa
  aynı alan aramanın hemen altında durur: Hizmet seç (`“Ad” adıyla ekle`),
  Tekrarlayanlar (`“Ad” adıyla plan ekle`) ve Abonelikler (`“Ad” adıyla
  abonelik ekle`); sonuçlar nerede çıkıyorsa ekleme de orada.
- **`RecurringIdentityCard`**, **`RecurringStrip`**, **`RecurringDueTimeline`**,
  **`RecurringManageRow`**, **`RecurringRowsCard`**, **`RecurringEmptyRow`**
  (`features/planning/presentation/recurring_parts.dart`): ayrıntının kimlik
  kartı ve şeridi, açık vadelerin zaman çizelgesi (gün yaprağı ve nokta; tek
  satırda nokta çizilmez), yönetim satırı.
- **`AppFormSheet`**: `header` (panelin başlık parçası, örn. logolu başlık) ve
  `fullWidthSubmit` (tam genişlik düğme) eklendi.
- **`AppFirstUseView.secondaryLabel`**: iki düğmeli ilk kullanım.
- **`RecurringTrialTag`** (`recurring_parts.dart`): `Deneme` etiketi;
  Tekrarlayanlar satırı ve Planlananlar'ın deneme bitişi satırı kullanır.
- Renk: `AppFinanceColors.trialContainer` / `onTrialContainer` (deneme
  etiketi ve şeridi). Tarih: `DateText.dayShortMonthYear`.

## Ay şeridi · 26 Kasım 2026

- **`RecurringStripCard`**, **`RecurringMonthStrip`**
  (`features/planning/presentation/recurring_month_strip.dart`): Tekrarlayanlar
  ve Abonelikler'in özet kartı. Başlık satırı 18 sp (başlık solda, soluk söz
  ve tutar sağda), altında şerit: 3 dp çizgi, 10 dp nokta, 16 dp bugün çizgisi,
  12 sp gün yazıları, 24 dp işaret (1,5 dp çerçeve, köşe `logoRatio`), eğik
  sap `borderStrong`. Kart boyu her ay aynıdır. Yerleşim ve işaret seçimi
  `RecurringMonthStrip.of` içindedir. Başlık `Expanded`, tutar sağa yaslı.
- **`RecurringStarAction`** (`recurring_plan_detail_page.dart`): ayrıntının
  başlığında kalem simgesiyle (`Düzenle`, simge düğmesi) yan yana yıldız;
  ikisi aynı boyda. Abonelikte `AppAnimatedMenu` (260 dp, sayfa kenarına
  hizalı): soluk `Özet şeridinde göster` başlığı ve iki 48 dp satır.
  Yıldız değişince 300 ms içinde %125'e büyüyüp döner; "animasyonları
  kapat" açıksa hareket yoktur.
- Pano: `tasarim-onizleme/tekrarlayanlar-test-2026-11-25/48`, `49`, `50`,
  `51` (yıldızın yeri), `52` (şeritten seçim; reddedildi).

## Ödeme paneli ve ortak seçim ayarları · 25 Kasım 2026

Kullanıcının emülatör incelemesinden; panolar ve kareler
`tasarim-onizleme/tekrarlayanlar-test-2026-11-25/`.

- **Ödeme ve tahsilat paneli parçaları** (`lib/core/widgets/app_pay_parts.dart`):
  `AppPayHeader` (işaret, ad, durum; sağda gri zeminli `AppPayLinkPill`
  `Plan ›` / `Abonelik ›`), `AppPayAmountBlock` (gri blokta 32'lik düzenlenir
  tutar; kısayollar ayrı çip satırı değil, bloğun altında doğal satır:
  eşitse `✓ Plan tutarı`, değilse mavi bağlantı ya da `Plan tutarına dön`),
  `AppPayGroup` + `AppPayRow` (kenarlıklı liste grubu, 36'lık simge
  kapsülü, küçük etiket + kalın değer), `AppPayDayRow` (gün satırı, takvim)
  ve `AppPayDayTiles` (gecikmiş ödemede `Bugün · Vade günü · Başka gün`
  kutucukları; seçili beyaz zemin, koyu çerçeve). Tekrarlayan ödeme paneli
  ve Borç ve alacak'ın Tahsilat/Ödeme paneli aynı parçalarla kurulur.
- **`AppAccountField.asRow`**: kapalı alan grubun satırıdır (simge, etiket,
  ad, alt yazı, bakiye, ok); menü aynıdır. Seçilmemişte `Seçin` yazar.
- **Eylem satırının altı 20 dp** (25 Kasım; 27 Kasım'da yerini sistem payı kuralına bıraktı, aşağıda) (`AppSheetInsets.actions`; kullanıcı kararı):
  16'da düğme hareket çizgisine yapışıyordu, sistem payının tamamı (32)
  çizgi kaybolunca altta boşluk bırakıyordu. Tam genişlik düğmenin üstüne
  ayrıca pay eklenmez (gövdenin 16'sı yeter).
- **Açılır alanlar:** simgeli değer bütün seçim alanlarında 12 dp'den başlar
  (`AppAccountField.contentStart`, kategori ve ortak seçim alanı); ok 36 dp'lik
  alanda durur (`suffixIconConstraints`), bakiye oka yakın, sağa hizalı ve
  büyüdükçe sola uzar. Menü ile alan arasındaki 8 dp alanın durduğu yüzeyin
  rengiyle dolar (`AppAnimatedMenu`); saydamken alttaki alanın başlığı
  aradan görünüyordu.
- **`RecurringIdentityCard` iki katlı (D1):** üstte işaret, küçük etiket
  (`Abonelik`, kategori), büyük tutar ve dönem; altta kartın devamı olan gri
  bölümde eşit genişlikte iki hücre (`Ödeme günü`, `Kaynak · Şahsi`),
  simgeler iki satırı kapsayan beyaz kapsülde; durum şeridi gri bölümün
  içinde.
- **`RecurringDueTimeline`:** tek vadede tarih yaprağı satırın dikey
  ortasında; çok vadede başlıkla aynı hizadan başlar.
- Planlananlar satırında eylemi olmayan ama açılan satır (günü gelmemiş kart
  taksidi) tutarın sonunda aynı satırda `›` taşır; okun ucu diğer tutarlarla
  aynı kenarda biter. Geçmiş ödeme satırlarının oku yönetim satırlarıyla
  aynı hizada.

## Tekrar panelleri · 25 Kasım 2026

`lib/features/planning/presentation/recurring_repeat_sheets.dart`; panolar
`tasarim-onizleme/tekrarlayanlar-test-2026-11-25/23`, `24`, `27`.

- **`showRecurringChoiceSheet`**: az seçenekli soru (Sıklık, aboneliğin
  Yenilenme ve Hatırlatma'sı) seçim menüsünün satırıyla (`AppPickMenuRow`):
  simge, ad, örnekli alt yazı; seçili gri zemin ve soldaki çubuk; dokununca
  kapanır, düğme yok.
- **`RecurringDueSheet`** (Vade): başlık ve tek satır soru, üstte gri zeminde
  sonuç cümlesi (`Her ayın 25'i · ilk ödeme 25 Kasım`); gün ızgarası gri
  takvim kutusunda; haftalıkta yedi yuvarlak gün; yıllıkta 4 × 3, seçilen
  aylarda 6 × 2 (çoklu) ay hapları; 29–31'de `Ayın son günü · O ayı atla`
  kutucukları; `İlk ödeme` kutucukları; düğme `Vadeyi kaydet`.
- **`showRecurringEndSheet`** (Bitiş): `Süresiz` ve `Belirli bir vadede
  bitsin` kartları; ikincisinde planın vadeleri (`1. ödeme` …), beşinciden
  sonrası `Daha ileri` (dönem gezgini: haftalık ve günlükte ‹ ay ›, diğerlerinde ‹ yıl ›; altında yalnız o dönemin vadeleri; sonuç satırı baştan durur, panel zıplamaz); altta sonuç
  (`toplam N ödeme`); ön değer yok. Düzenlemede yalnız vadeler (`Son vade`).
- **`AppChoiceTile`** (`app_pay_parts.dart`): ödeme günü, ilk vade ve son vade
  kutucuğu; seçili beyaz zemin ve koyu çerçeve.

## Panelin alt boşluğu, ortak seçim parçaları, borç-alacak kaydı · 27 Kasım 2026 (gece)

- **Panelin en altındaki düğmenin altı sistem payıdır** (kullanıcı kararı,
  telefon testine kadar; `AppSheetInsets.actionsBottom` / `actionsOf`).
  Hareket çizgisi payın ortasında durduğundan düğme–çizgi boşluğu çizgi–ekran
  kenarı boşluğuna eşit olur (Pixel 8'de pay 24 dp). Payı olmayan yüzeyde 20
  dp, üç düğmeli gezinmede (pay > 32) pay + 12. Böyle bir panel altını
  `SafeArea` ile ayrıca korumaz (`SafeArea(bottom: false)`); `SafeArea` + 24
  düğmeyi 48 dp yukarıda tutuyordu. `AppFormSheet`, onay paneli
  (`textActionBottomOf`, 4 dp az), ayrıntı gövdesi (`AppSheetInsets.detail`),
  kart ekstresi ve taksit ayrıntısı bu kuralı okur. Sayfaların (panel değil)
  altı `AppSheetInsets.actions` ve `SafeArea` ile kaldı.
- **Seçim panellerinin parçaları ortaktır** (`core/widgets/app_choice_parts.dart`):
  `AppSheetTitle` (22/700 + soru 14 soluk), `AppChoiceSummary` (gri, 14/600,
  12 köşe), `AppChoiceLabel` (14/600), `AppChoiceNote`, `AppRadioCard` (16
  köşe, ad 15/600, alt yazı 12), `AppMonthDayGrid`; kutular `AppChoiceTile`.
  Tekrarlayanlar'ın Vade / Bitiş / Tekrar panelleri ve borç-alacağın `Kaydı
  düzenle` panelleri bunlarla kurulur (borç-alacak kendi büyük ve kalın
  kopyalarını kurmuştu; kutuda 16/700). `Başka` kutusu kalem simgeli `Başka
  sayı`; elle yazılınca `Elle yazıldı · 12 taksit`.
- **Kartın son satırı** (`DebtMoreRow`, `DebtSectionCard.footer`): üstünde
  boydan boya çizgi, ortalı siyah yazı (`2 taksit daha` kalın, `· son taksit
  15 Mart 2027` soluk) ve yazının hemen yanında ok.
- **`Taksitler` sayfası** (`DebtSchedulePage`): ilerleme kartı (`1 / 6 taksit
  alındı`, kalan, taksit başına parça: kapanan yeşil, geciken kırmızı, kalan
  gri; altta yalnız geciken sayısı), yıllara bölünmüş tarih yapraklı satırlar,
  ilk gelecek taksidin önünde `Bugün · 27 Kasım` çizgisi. Kapanan taksit
  soluk; durumu yeşil tik + kapandığı gün + hesap. Tutar üst satırda.
- **İndirim paneli** (`DebtDiscountSheet`) ödeme panelinin dilinde: kayıt
  başlığı ve işareti, `İndirim · kalan ₺…` (satış/alımda `bedel`), gri tutar
  bloğu, gün, taksitli kayıtta `Önce düşeceği taksit`, `Satışın geliri ·
  Satış gününde azalır`, tek satır not, `İndirimi kaydet`. Kişi hapı yok.
- **Filtre paneli** (`AppFilterSheet`) de alt boşluk kuralını okur
  (`SafeArea(bottom: false)` + `actionsOf`; önceden `SafeArea` + 16 dp ≈ 40
  dp); başlığın üstü ve altı `AppSheetInsets.header`, gövde 8 dp'den başlar
  (form panelleriyle aynı aralık).
- **Sonuç yok, bölüm içinde** (`AppNoResultsView(inSection: true)`): bölüm
  başlığının (süzgeç düğmesiyle) altında ve altında başka satır olabilen
  yerde üstte ve altta eşit 48 dp. Borç-alacağın beş listesi (ana sayfa,
  Kişiler, Aktif olmayan kişiler, kapananlar, kişinin hareketleri) süzgeç
  boş kalınca bunu çizer: `Bu filtreye uyan … yok`, seçili süzgeçler
  cümlede, `Filtreyi temizle` hepsini sıfırlar (kapsam dahil).
- **Boş liste kalan alanı doldurur** (`core/widgets/app_fill_list.dart`,
  27 Kasım 2026): `AppFillList` listenin altına `SliverFillRemaining` koyar;
  `AppEmptyFill` boş süzgeç bloğunu ve alt satırı yerleştirir. Alt satır
  (`Kapanan alacaklar`, `Aktif olmayan kişiler`) kalan alanın dibinde,
  ekranın alt kenarından 40 dp yukarıda; kısa ekranda alan kendi boyu kadar
  uzar ve sayfa kayar, satır görünmez kalmaz. Blok üstü dolu sayfada
  (borç-alacak ana sayfası) başlıktan sabit aralıkla (30 dp + bölüm içi 48),
  üstü kısa sayfada (Kişiler, Aktif olmayan kişiler, kapananlar, kişinin
  hareketleri) kalan alanda göze göre ortalı (üstte 1, altta 2 pay); kapananlar ve Aktif olmayan kişiler'de açıklama satırı dipte durur. Kişi oluştururken de not yazılır.
- **Özet kartının gri bölümü tek bilgide tek satırdır** (`DebtSummaryCard`;
  pano 41 G2): solda simge ve ad, sağda değer; iki bilgide iki hücre.
- **Kişinin satış/alım ayrıntısı** (`ActivityDetailSheet`, `chargeStatus`
  olduğunda): başlığın altında kategori ve kapsam (`Satış geliri · İşletme`),
  `Kayıt` bölümünde tarih ve karşı taraf; `İndirim yap` ve `İptal et` yan
  yana. İşlemler'deki öbür ayrıntılar değişmedi (ortak panel İşlemler turunda
  ele alınacak).
- **`AppFilterSwitchRow`** (`app_filter_sheet.dart`): filtre panelinin
  sonundaki görünüm anahtarı; bölümlerden ince çizgiyle ayrılır, ad bölüm
  başlığının yazısıyla ve açıklamasız, satırın tamamı dokunulabilir. İlk
  kullanımı `İptal edilenleri göster` (İşlemler, kişinin hareketleri; ortak
  seçim `CancelledVisibility`). İşlemler'in paneli de artık `AppFilterSheet`.
- **İptal edilen satır** (`ActivityTile`, `DebtLedgerRow`): soluk, tutar
  üstü çizili; altında `İptal edildi` çipi yoktur (30 Kasım 2026). Ekran
  okuyucu cümlesi `İptal edildi` der.
- **Son alan ile düğme** (30 Kasım 2026): tam genişlik düğmeli panelde
  (`AppFormSheet.fullWidthSubmit`) son alanla düğme arası gövdenin alt payıdır
  (16); son öğe `AppFormField` ise kendi alt boşluğu düşer. Sayfa formunda
  son öğe ile `Kaydet` arası `AppGaps.section`; son alan `AppFormField`'a
  sarılmaz (`Avans aldım / verdim`).
- **Yukarı açılan menü** (`AppAnimatedMenu`): alanın üst çizgisinin üstüne
  taşan başlığı örtmemek için 8 dp daha yukarıda biter; alanla menü arasındaki
  dolgu şeridi yalnız aşağı açılışta çizilir.
- **Peşin tahsilatın ayrıntısı** (`paidWithTitle` dolu `Tahsilat` / `Ödeme`):
  `Karşı taraf`ın altında aynı satır dilinde `Satış` (etiket simgesi) ya da
  `Alım` (çanta simgesi) ve `Koltuk takımı · 30 Kas`. Satırın kendisi
  değişmez.
- **Kişi oluştur** (`CounterpartyEditPage.create`): Kişiler başlığındaki
  simgeyle açılır; ad, kapsam, uygulamadan önceki bakiye, `Kişiyi oluştur`.
  Not ve kişi yönetimi yalnız düzenlemededir; not alanı tek satırdır.

## Satır kuralı ve kaydın işareti · 28 Kasım 2026

Kararlar `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6.45 (panolar
`tasarim-onizleme/borc-alacak-2026-11-28/` 45–49).

**İçerik (`ActivityTile`, kişi sayfası `debtLedgerRow`, liste `DebtBookItem.kindLabel`):**

- Başlık kaydın adıdır; yoksa İşlemler'de kişi, kişi sayfasında tür. Ödeme,
  tahsilat ve silmenin açıklaması ad değil nottur: satıra girmez, ayrıntıdadır.
- Alt satır `Tür • kişi • hesap`; başlıkta ya da sayfanın kendisinde olan
  tekrar yazılmaz. Kişiyle ilgili satırda kategori yazılmaz (ayrıntıda). Vade
  satırda yazılmaz. Taksit ödemesinde kişi yazılmaz (başlık kaydın adı).
- Tür adları `Ne oldu?` panelinin adlarıdır.

**Tutarın yeri (`ActivityTile._fitted`, ölçerek seçilir; sırayla ilk tutan):**

| Düzen | Ne zaman | Görünüm |
|---|---|---|
| A | Alt satır tutarın yanına sığıyor | Tutar sağda, satırın ortasında (bugünkü) |
| A2 | Alt satır bölünüp tutarın yanına sığıyor | Tutar sağda ortada |
| B | Sığmıyor, tam genişlikte tek satır sığıyor, tutarın altında not yok | Tutar başlığın yanında, alt satır altında tam genişlikte |
| B3 | B de iki satıra iniyor (ya da üç bilgili satır) | Tür tutarın yanında; kalanı alt satırda tam genişlikte; tutar ilk iki satırın ortasında |
| B+ | Hiçbiri tutmuyor | Ayraçtan bölme (11 Kasım kuralı) |

Üç bilgili satır (kredi, kişili borç para: tür • kişi • hesap) her ekranda
türü ayrı satırda yazar. Tutarın altında not (komisyon, kesinti, faiz,
masraf) varsa tutar sütunu başlığın hizasındadır. Büyük yazıda (`usesLargeText`)
ve üste hizalı, durum satırlı ya da alt satır simgeli kullanımda (kategori
sayfası, kart hareketleri) bugünkü düzen sürer.

**Kapsam simgesi:** `showScope` (İşlemler'de kapsam süzgeci yokken ve
`ScopeController.isVisible`) alt satırın başında dükkân (İşletme) ya da kişi
(Şahsi), `AppTextSizes.body` boyunda, soluk. Kapsamı olmayan kayıtta
(ödeme, transfer, borç para) çizilmez.

**Kaydın işareti (`AppRecordMark`, `core/widgets/app_record_mark.dart`;
`activityMark`):**

| Tür | İşaret |
|---|---|
| Veresiye satış / vadeli alım | etiket / çanta |
| Taksitli satış / alım | halka + etiket / çanta (açılışta boş) |
| Kredi | halka + banka |
| Taksit ödemesi / tahsilatı | halka (kapanan taksit kadar dolu) + ↗ / ↙ |
| Tahsilat / ödeme | ↙ / ↗ |
| Avans aldım / verdim | ₺'li para + saat |
| Borç aldım / verdim | ₺'li para + dönen ok (taksitlide halka + ₺) |
| Alacağı sildim / Borç silindi | `money_off` (ikisi aynı, renk yön) |
| Kişisiz fatura | makbuz |
| Abonelik | hizmet logosu (`ServiceMark`) |

Ayrıntı paneli ve iptal onayı da aynı işareti çizer (`activityLeadingMark`;
abonelikte hizmet logosu, 30 Kasım 2026). Kayıt sayfası türü listeyle aynı
adla yazar (`debtRecordKind`, `debtRecordIcon`).

El sıkışma yalnız bölümün simgesidir (menü, `İşlem ekle`). `Ne oldu?`
seçenekleri aynı işaretin zeminsiz küçüğünü çizer (`DebtActionGlyph`); kişi
sayfasında kapsül gri, taraf rozeti üstünde (`DebtSideMark.mark`).

## Kredi formu, banka seçici ve yeni kişi · 30 Kasım 2026

Kararlar `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6.48 (panolar
`tasarim-onizleme/borc-alacak-2026-11-30/` 50–54).

- **`DebtPersonField`** (kişi alanı; kredide etiketi `Banka`): hesap alanının
  ölçüsü — baş harf `PersonInitials.field` (`AppSizes.fieldMark` 32, hesap
  alanının simgesiyle aynı), ad 15/600, isteğe bağlı soluk alt satır
  (`detail`), içerik 8 + 40 + 8; alan öbür alanlarla aynı boyda
  (`AppSizes.fieldHeight`; 40 dp daire alanı 72 dp'ye çıkarıyordu). Bütün
  borç-alacak formlarında.
- **Yeni kişi (Y1, `DebtPersonPickerSheet`):** `AppSheetTitle` (`Yeni kişi` ·
  `Adını kontrol edin ve kapsamını seçin.`), adın yanında baş harf (yazdıkça
  değişir), düzeltilebilir `Ad`, `AppChoiceLabel('Kapsam')` ve iki
  `AppRadioCard` (`İşletme · Müşteri, tedarikçi, banka, usta`; `Şahsi · Aile,
  arkadaş, komşu`), `Kişiyi ekle`.
- **Banka seçici (B1, `banks: true`):** `Bankalarınız` (açık kredisi olan ya
  da adı bilinen bir bankayla eşleşen kişiler; `Açık kredi var`), `Diğer
  bankalar` (`bankCatalog`, `features/debt_book/data/bank_catalog.dart`;
  seçilen banka İşletme kapsamlı yeni kişi olur), aranınca `Kişiler` ve
  `“…” ekle`. Katalog yalnız `Kredi çektim`te.
- **`CreditEntryFormView`:** banka, `CreditKindTiles` (dört eşit kutu,
  `fieldHeight`, simge 20, ad `labelMedium`; üst etiket parçalı düğmeninki),
  `Kredinin adı` (türün ön değeri, yazılan ad ezilmez), `Kapsam` açılır alanı
  (türden ön değer: İhtiyaç ve Konut Şahsi, İşletme İşletme; Taşıt'ta
  kullanıcı seçer; açıklama satırı yok); `Çekilen para` (tutar, `Paranın
  yattığı hesap`, gün); `Geri ödeme` (boşken etiket `Taksit tutarı (faiz
  dahil)`, yazılınca `Taksit tutarı`; sayı; ilk taksit — ön değer bir ay
  sonra); kart: `Masraf kesildi` (tutar, kategori), `Uygulamadan önce
  oluştu`. `Taksitli` anahtarı yok.
- **`CreditPreviewCard` (Özet):** kaydedilince açılacak kayıt sayfasının dili:
  üstte `DebtSummaryCard` (halka + banka, `Geri ödenecek · N taksit`, büyük
  tutar; gri bölümde `Hesaba geçen` ve `Faiz ve masraflar`, sunucudan;
  uygulamadan önce oluşmuşta ilk ve son taksit), altında `Taksitler` kartı
  (`DebtSectionCard`: ilk üç taksit gün yaprağıyla, `N taksit daha · son
  taksit …`; `DebtMoreRow` dokunulmaz satırda oksuz).
- **`Kimden?` / `Kime?` (`DebtPersonPickSheet`):** başlık, `Kişi ara`,
  `Size borcu olanlar` / `Borçlu olduklarınız` tutarlarıyla büyükten küçüğe,
  aranınca `Diğer kişiler` (tahsilat ve ödemede; silmede yok). Bölüm adları
  `DebtGroupLabel`.

## Sayfa geçişi ve banka logoları · 30 Kasım 2026

- **Sayfa geçişi (`AppTheme.pageTransitionsTheme`):** Android'de
  `FadeForwardsPageTransitionsBuilder` (Android 14'ün geçişi: yeni sayfa yandan
  kayarak ve solarak gelir, 450 ms, arkası `surfaces.canvas`); varsayılan kısa
  yakınlaştırma "pat diye" geçiyordu (kullanıcı). iPhone'da
  `CupertinoPageTransitionsBuilder` (sağdan kayar, kenardan çekince kapanır).
  Sekme kökleri geçişsiz kalır (`_sessionPage`).
- **Banka logosu (`PersonInitials`):** adı bilinen bir banka olan kişi
  (`bankEntryOf`, `features/debt_book/data/bank_catalog.dart`) baş harf
  dairesi yerine bankanın logosuyla çizilir — seçici, kişi alanı, Kişiler ve
  kişi sayfası aynı yerden okur. Logolar bankaların App Store'daki resmî
  uygulamalarının simgeleri (100×100, `assets/banks/`, abonelik logoları gibi
  yuvarlatılmış kare; lisansa yayından önce bakılacak). Eşleşme: aynı ad, en
  az beş harflik banka adıyla başlayan ad, ya da en az altı harflik adla
  başlayan banka adı; `Deniz`, `Ingrid` gibi kişi adları bankaya bağlanmaz.

## Formlar F1, tek kartlı özet, seçim panelleri · 30 Kasım 2026 (gece)

- **Satış, alım, borç para formu (F1, §6.49):** kişi alanı; hemen altında
  türe göre soru (`Ne sattınız?` · `Koltuk takımı`, `Ne aldınız?` · `10 koli
  ambalaj`, `Ne için?` · `Araba tamiri`) — kişinin hesabında `(isteğe bağlı)`,
  taksitli ya da kişisiz kayıtta zorunlu; `Açıklama` alanı yalnız avansta
  kalır. Kategori; `Tutar` bölümü (tutar, borç parada `Paranın çıktığı /
  yattığı hesap`, gün, vade); seçenek kartı; taksitlide özet. Taksit tutarı
  etiketi kredideki gibi boşken `(faiz dahil)`. Başlık taksitli seçiliyken
  `Taksitli satış` / `Taksitli alım` (`DebtEntryKind.titleFor`). Taksitli
  satışta kişi zorunlu; kişisiz kayıt alımda ve taksitli borç parada kalır.
- **Tek kartlı özet (`DebtSummaryCard.rows` / `footer`):** yeni kaydın özeti
  (kredi ve taksitli kayıt) tek kart: işaret, tür · taksit sayısı, büyük
  tutar; gri bant (iki hücre) doğal ayırıcı; altında ilk üç taksit gün
  yaprağıyla ve `N taksit daha`. İki ayrı kart kopuk görünüyordu (kullanıcı).
  Özet sunucunun önizlemesi gelince çizilir.
- **Seçim panelleri** (`Ne eklemek istiyorsunuz?`, `Hangi kartı
  ödüyorsunuz?`): pano tur-3/04a'nın ölçüsü — başlık 22/700 tutamacın hemen
  altında, seçenekler `AppCard` (16/14 iç boşluk, simge, ad, alt yazı, ok),
  arası 8; gövde `AppSheetInsets.detail`, panel `SafeArea(bottom: false)`.
  `Ne eklemek istiyorsunuz?` önce başlığın üstüne ve altına fazladan boşluk
  taşıyordu (25 Kasım'daki ilk uygulamadan; 30 Kasım'da düzeltildi).
