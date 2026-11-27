# Borç, alacak ve cari — ekran tasarımı (Faz 4, 23 Kasım 2026)

İçerik ve davranış `02-TASARIM.md` §6'dadır; bu belge **nasıl göründüğünü**
söyler: bilgi hiyerarşisi, yerleşim, ortak bileşen ve ölçü adları, durumlar,
erişilebilirlik. Ölçüler ortak kuraldan gelir (`documentation/design-system.md`);
kuraldan ayrılan yer "Ortak kuraldan ayrılanlar" tablosundadır.

Görsel dilin kaynağı uygulamanın en yeni ekranlarıdır: Planlananlar (dönem
kartı, satır), plan ayrıntısı (koyu özet kartı, açık vade kartı) ve kredi kartı
sayfası. Kareler: `tasarim-onizleme/borc-alacak-2026-11-23/`.

Sunucu sözleşmeleri hazırdır (`documentation/debt-api-contract.md`); ekranda
görünen her toplam sunucudandır, istemci toplama ve çıkarma yapmaz.

## 1. Başvuru incelemesi

Kaynaklar `01-ARASTIRMA.md` §3 ve §6'dadır; burada ekran ekran hangi kalıbın
alındığı ve hangisinin alınmadığı yazılır. Uygulamalar cihazda denenmedi;
kalıplar yardım sayfaları, mağaza görselleri ve yaygın bilinen ekranlardan.

### 1.1 Liste

| Başvuru | Kalıp | Karar | Gerekçe |
|---|---|---|---|
| Khatabook, OkCredit | Üstte iki toplam (`alacağınız` / `vereceğiniz`), altında kişi listesi, satırda kişinin tutarı | **Alındı** | Esnafın ilk sorusu "toplam ne kadar, kimde" |
| Khatabook, OkCredit | Her satırdaki tutar tarafına göre yeşil/kırmızı | Alınmadı | Bizde taraf sekmeyle ayrılır; her tutarı boyamak kırmızıyı gecikmeden ayırt edilemez yapar. Renk yalnız gecikmeye ayrılır |
| Splitwise | Kişiler listesinde tutarın yanında küçük `size borçlu` / `borçlusunuz` etiketi | **Alındı** (`Kişiler` sekmesi) | İki yönlü kişide renk tek başına tarafı anlatmaz |
| Apple HIG — listeler | Bölümlenmiş, gruplanmış liste; bölüm başlığı | **Alındı** | `Geciken · Yaklaşan · Diğer` |
| Banka uygulamaları (Kredilerim) | Kredi satırında `kalan` + `3/12 taksit` + sıradaki gün | **Alındı** (kayıt satırı) | Taksitli kaydın kişiden farklı okunması gerekir |
| Khatabook | Arama alanı her zaman açık | Alınmadı | Özet, sekme ve arama birlikte ilk satırı ekranın üçte birine itiyordu; arama başlıkta ikon, dokununca alan olur |

### 1.2 Kişi sayfası

| Başvuru | Kalıp | Karar | Gerekçe |
|---|---|---|---|
| Khatabook, Splitwise | Üstte kişinin bakiyesi büyük yazıyla, altında eylem | **Alındı** | İlk bakışta okunacak tek sayı |
| Apple Card | Bakiye koyu kartta, ödeme eylemi kartın hemen altında; taksitler kartın sayfasında ayrı satırlar | **Alındı** | Plan ayrıntısının koyu kartıyla aynı dil; taksitli kayıt K14 |
| Khatabook | Altta sabit iki renkli düğme (`Verdim` / `Aldım`) | Alınmadı | Bizde sayfanın altında yüzen alt çubuk var; ikinci bir sabit şerit onunla yarışır (`design-system.md` "Gezinme"). Yeni borçlandırma `+`tan gelir, düğmeler yalnız para hareketidir (K6) |
| Khatabook | Her harekette yürüyen bakiye sütunu | Alınmadı | İşlem sonrası bakiye ayrıntı panelinde sunucudan gelir; satır başına bakiye listede sıralama (giriş anı / gün) karışıklığı yaratır ve ikinci bir hesap yolu olur |
| Splitwise | `Hatırlat` düğmesi | Sonra | `02-TASARIM.md` §8 |

### 1.3 Tahsilat / ödeme paneli

| Başvuru | Kalıp | Karar | Gerekçe |
|---|---|---|---|
| Apple Card ödeme ekranı | Önerilen tutarlar (`Tamamı`, `Asgari`) tek dokunuşla | **Alındı** | `Tamamı`, `Gecikmiş` (sunucudan) |
| Khatabook `Aldım` | Tutar önce, sonra gün ve not; tek adım | **Alındı** | Tek panel, tek adım (§6.3) |
| Apple HIG — veri girişi | Ön değerle doldur, yazdırmak yerine seçtir, hatayı yazarken söyle | **Alındı** | Gün bugün, yer son kullanılan; fazla tutar uyarısı alanın altında |

### 1.4 Yeni kayıt

| Başvuru | Kalıp | Karar | Gerekçe |
|---|---|---|---|
| Wallet (BudgetBakers) | `Borç verdim` / `Borç aldım` cümle biçiminde seçenek | **Alındı** | `Ne oldu?` paneli; seçenekler kullanıcının ağzından |
| Apple HIG — modallık | Kısa, tek amaçlı modal; modalın üstüne modal açma | **Alındı** | Seçim paneli kapanır, form tam sayfa açılır |
| Ön muhasebe formları | Bütün alanlar baştan açık | Alınmadı | İsteğe bağlı bloklar (`Peşin / avans`, `Taksitli`, `Uygulamadan önce`) kapalı satır olarak durur, açılınca genişler |

### 1.5 Kayıt sayfası

| Başvuru | Kalıp | Karar | Gerekçe |
|---|---|---|---|
| Apple Card taksitleri | Toplam, ödenen, kalan; ilerleme çubuğu; sıradaki taksit | **Alındı** | Koyu özet kartında |
| Banka kredi ayrıntısı | Ödeme planı tablosunun tamamı | Kısaltıldı | K18: sıradaki üç taksit, gerisi `Tümünü göster` |

## 2. Ortak dil

- **Sayfa iskeleti:** `AppPageHeader` (geri oklu, 22/600), gövde
  `AppPageInsets.list`, kartlar arası `AppGaps.card`, bölüm arası
  `AppGaps.section`, bölüm başlığı `AppSectionHeader`.
- **Satır** (liste, kişi sayfasındaki kayıtlar): Planlananlar satırının dili.
  Baş 36 dp (`AppSizes.rowButton`): kişide baş harfli daire (`cardMuted`
  zemin, `ink` 13/600), kayıtta ikon kapsülü (`AppIconCapsule`, taksitli
  `event_repeat`, kişisiz `receipt_long`). Başlık `titleSmall` tek satır,
  tutar 16/700 renksiz; alt satır 13 soluk. Bir bölümün satırları tek kartta,
  ayırıcı yazının başladığı yerden.
- **Renk:** tutarlar renksizdir; taraf sekmeden, ikon ve etiketten okunur
  (`call_received` alacak, `call_made` borç — işlem ayrıntısıyla aynı
  ikonlar). Kırmızı yalnız gecikmedir ve her zaman `gecikmiş` kelimesiyle
  yazılır.
- **Koyu özet kartı** (kişi ve kayıt sayfası): plan ayrıntısının kartı
  (`surfaces.ink`, `AppRadius.card`, 16 iç boşluk). Üstündeki yazı
  `onInverseSurface`; ikincil yazı %80. Gecikme kırmızısı koyu zeminde
  zıt temanın gider rengidir (aydınlık temada `AppFinanceColors.dark.expense`).
- **Tutar biçimi:** `MoneyText.format`, iki basamak.

## 3. Ekranlar

### 3.1 `Borç ve alacak` (liste)

**İlk bakış:** iki toplam ve varsa gecikmiş. **İkinci bakış:** gecikenler,
kişiler.

```
‹  Borç ve alacak                 🔍  +
┌─ Toplam ─────────────── Hepsi ⌄ ─┐   (yalnız kapsam görünürse başlık şeridi)
│ ↙ Alacağınız     │ ↗ Borcunuz     │
│ ₺16.000,00       │ ₺4.700,00      │   22/700
│ ⏱ ₺2.000 gecikmiş│                │   13, gider rengi
└──────────────────────────────────┘
[ Alacaklar | Borçlar | Kişiler ]        AppSegmentRail
( Yalnız gecikenler )                     yalnız seçili tarafta gecikme varsa
Geciken
┌ AT  Ayşe Terzi              ₺3.500 ┐
│     ₺2.000 gecikmiş · İşletme      │
└────────────────────────────────────┘
Yaklaşan  30 gün içinde
┌ ...                                 ┐
Diğer
┌ ...                                 ┐
┌ Kapananlar                     3  › ┐
```

- **Başlık:** `Borç ve alacak`, eylemler `Ara` (search) ve `Borç veya alacak
  ekle` (`+`). İlk kullanımda `+` gizlenir (ekleme ortadaki düğmede).
- **Özet kartı:** iki eşit sütun, arada ince dikey çizgi. Etiket 13 soluk +
  yön ikonu (16), tutar 22/700 (`AppTextSizes.metric`), altında varsa
  `⏱ ₺… gecikmiş` (13/600, gider rengi). Kapsam görünen kullanıcıda kartın
  üstünde Planlananlar'ın dönem kartındaki gri şerit: `Toplam` + kapsam menüsü
  (`Hepsi ⌄`; uygulamanın genel kapsamını değiştirir, Planlananlar'daki gibi).
  Kapsam görünmeyen kullanıcıda şerit yoktur.
- **Sekmeler:** `AppSegmentRail` (`Alacaklar · Borçlar · Kişiler`), özetin
  altında `AppGaps.block`. Sekme değişince kaydırma başa döner.
- **`Yalnız gecikenler`:** tek `FilterChip`, sayfanın kenar payında, üstünde
  ve altında `AppGaps.notice` (`AppFilterStrip` kullanılmaz: o şerit kenardan
  kenara kayan çipler içindir ve tek çipi 16 dp içeri itiyordu). Seçili
  sekmenin tarafında gecikmiş tutar yoksa çizilmez. Açıkken yalnız `Geciken`
  bölümü kalır.
- **Bölümler:** `Geciken`, `Yaklaşan` (yanında soluk `30 gün içinde`),
  `Diğer`. Boş bölüm çizilmez.
- **Kişi satırı alt yazısı** (`·` ile; `Hepsi`de **sonda** kapsam, Planlananlar
  satırındaki gibi): gecikmiş varsa `₺2.000 gecikmiş` (gider rengi, 600);
  yoksa `Vade 30 Kasım` (sıradaki vadenin tutarı kalandan küçükse `Vade 30
  Kasım · ₺1.500`); vade yoksa `Vadesiz`. Tutarın tamamı avanssa `Alınan
  avans` / `Verilen avans`.
- **Kayıt satırı:** başlık açıklama, yoksa kişi; alt yazı `3/12 taksit ·
  sıradaki 15 Aralık` (kişisizde `Vade 15 Aralık` ya da `Vadesiz`); gecikmişse
  `₺500 gecikmiş` başa gelir. Ay her satırda uzun yazılır (`Aralık`).
- **`Kişiler` sekmesi:** bütün kişiler ada göre, tek kart. Satır öbür
  satırlarla aynı iki katlıdır: sağ üstte tutar, onun altında (alt yazı
  satırının sağında) soluk `size borçlu` / `borçlusunuz`. İki yönlü kişide
  ikinci taraf satırın en altında sağa yaslı tek satırdır (`₺400,00
  borçlusunuz`, tutar 700). Bakiyesiz kişide sağda soluk `Hesap kapalı`. Pasif kişi bu sekmede yoktur, yalnız aramada `Pasif`
  etiketiyle.
- **Liste sonu:** seçili tarafta kapanan kayıt varsa `Kapananlar` satırı
  (56 dp kart satırı, sağda sayı ve `›`; Tekrarlayanlar'daki `Duraklatılan ve
  bitenler` satırının aynısı).
- **Arama:** başlıktaki ikon başlığı arama alanına çevirir (Tekrarlayanlar'ın
  arama alanı: `cardMuted`, 48 dp, `AppRadius.field`); özet ve sekmeler
  gizlenir, sonuç tek kartta kişiler ve kayıtlardır. `✕` aramayı kapatır.

**Durumlar:**

| Durum | Görünüm |
|---|---|
| Yükleniyor | `AppLoadingView` |
| İlk kullanım (hiç kişi ve kayıt yok) | `AppFirstUseView` (`rows`), `Henüz borç ya da alacak yok` · `Veresiye, borç para ya da krediyi ekleyin.` · `Borç veya alacak ekle`; özet ve sekmeler çizilmez |
| Seçili tarafta açık tutar yok | `AppSectionEmpty`: `Açık alacağınız yok.` / `Açık borcunuz yok.`; `Kapananlar` satırı varsa altında kalır |
| Arama boş | `AppNoResultsView` (`search`): `“…” için sonuç yok` · `Aramayı temizle` |
| Hata | `AppErrorView` + `Tekrar dene` |
| Oturum düştü | `AppUnauthorizedView` |
| Eski veri (yenileme başarısız) | Liste yerinde kalır, üstte Planlananlar'ın yenileme uyarısı |

**Erişilebilirlik:** özet her sütunu tek cümle okur (`Alacağınız 16.000 lira,
2.000 lirası gecikmiş`). Satır tek düğmedir: ad, kapsam, tutar, durum. Sekme
seçili olduğunu söyler (`AppSegmentRail`).

### 3.2 Kişi sayfası

**İlk bakış:** kişinin bakiyesi ve gecikmiş. **İkinci:** eylem. **Üçüncü:**
taksitli kayıtlar ve hareketler.

```
‹  Ayşe Terzi                     +  ⋮
┌──────────────────────────────────┐   koyu kart
│ İşletme · cari hesap             │   13, %80
│ Alacağınız                       │   15/600
│ ₺8.000,00                        │   28/700
│ ⏱ ₺2.000 gecikmiş · Vade 30 Kas  │   13
│ Taksitli kayıtlar dahil          │   13, %80 (yalnız kayıt varsa)
└──────────────────────────────────┘
[        Tahsilat        ]               48 dp dolu düğme
Taksitli kayıtlar
┌ ⟳  Mobilya takımı           ₺4.500 ┐
│     3/12 taksit · sıradaki 15 Ara  │
└────────────────────────────────────┘
Hareketler                      Filtre
┌ ActivityTile × n                    ┐
```

- **Başlık:** kişinin adı (uzunsa iki satır), eylemler `+` (yeni kayıt, kişi
  dolu) ve `⋮` (`Düzenle`, `Açılış bakiyesi`, `Pasife al`).
- **Koyu özet kartı:** üst satır kişinin türü (`İşletme · cari hesap`,
  `Şahsi`; K12, kapsam görünmeyen kullanıcıda satır yok). Bir taraf açıksa:
  etiket 15/600, tutar 28/700 (`AppTextSizes.amount`), altında gecikmiş ve
  sıradaki vade. İki taraf açıksa iki eşit sütun, tutarlar 22/700. Hiçbiri
  açık değilse `Hesap kapalı` (22/700) ve `Bakiye yok`. Taksitli kayıt varsa
  son satır `Taksitli kayıtlar dahil`.
- **Eylemler:** yalnız açık taraf: `Tahsilat` (alacak) ve/veya `Ödeme`
  (borç); tam genişlik 48 dp dolu düğme, ikisi varsa iki eşit dolu düğme (aynı
  eylemin iki yönü; `design-system.md` "Bir ekrandaki eylem grupları"). Hesap
  kapalıysa düğme yoktur; avans `+`tan yazılır. Pasif kişide `+` yeni
  borçlandırma seçeneklerini kapatır, düğmeler açık kalır ve kartın altında
  `AppInlineNotice`: `Pasif kişi. Yeni satış ve alım yazılmaz; tahsilat ve
  ödeme yazılır.`
- **Taksitli kayıtlar:** listenin kayıt satırı; altında 4 dp ilerleme çizgisi
  yok (kayıt sayfasında var).
- **Hareketler:** `AppSectionHeader` + sağda altı çizili `Filtre`
  (`AppTextAction.underlined`). Filtre paneli `AppFilterSheet`: `Dönem` (Tümü /
  ay), `Tür` (`Hepsi · Satış ve alım · Tahsilat ve ödeme`), iki yönlü kişide
  `Taraf` (`Hepsi · Alacak · Borç`). Seçili filtre listenin üstünde
  kaldırılabilir çiptir. Satırlar ortak `ActivityTile`, tek kartta, tarih alt
  yazıda (kredi kartı sayfasının `Hareketler` bölümü gibi; gün başlığı bu
  kart dilinde ağır duruyordu), en yeni üstte, kaydırdıkça yüklenir. **Başlık
  kişinin adını tekrar etmez:** sunucunun başlığı kişinin adıysa yerine
  kaydın kısa türü yazılır (`Tahsilat`, `Ödeme`, `Veresiye satış`, `Vadeli
  alım`; `personMovementTitle`).

**Sapma:** K15 "ay seçici" diyordu; hareketler varsayılan olarak **tüm
zamanları** gösterir, ay filtrenin bir seçeneğidir. Gerekçe: kişide hareket
seyrek; ay seçiciyle açılan sayfa çoğu zaman boş ay gösterir.

**Durumlar:** yükleniyor (kart yerinde iskelet yok, `AppLoadingView`); hata;
hareket yok (`AppSectionEmpty`: `Henüz hareket yok.`); filtre boş
(`AppNoResultsView` `filter`, `Filtreyi temizle`); kişi bulunamadı
(`AppErrorView`: `Kişi artık bulunamıyor.`).

**Erişilebilirlik:** koyu kart tek cümle (`Ayşe Terzi. Alacağınız 8.000 lira,
2.000 lirası gecikmiş. Sıradaki vade 30 Kasım.`).

### 3.3 Tahsilat / ödeme paneli

`AppFormSheet`. Başlık `Tahsilat` / `Ödeme`, başlığın altında soluk tek satır
`Ayşe Terzi · alacağınız ₺3.500` (yalnız hesabın tutarı; kısayolla aynı
sayı).

1. `Tutar` (`TurkishAmountInputFormatter`). Altında çipler: `Tamamı ₺3.500`,
   varsa `Gecikmiş ₺2.000` (`ActionChip`; seçilen çip tutarı yazar).
2. Tutar hesabı aşıyorsa alanın hemen altında tek satır soluk not (ikon
   `info_outline`, kutu değil): `Kalandan fazla; fazlası kişinin sizdeki
   alacağı olur.` (ödemede `… sizin alacağınız olur.`). Kayıt engellenmez.
   Not fark tutarını yazmaz: tutar ile kısayol yalnız **karşılaştırılır**,
   istemci çıkarma yapmaz (kalan zaten başlığın altında ve `Tamamı` çipinde).
3. `Gün` (`AppDateField`, `lastDate` bugün).
4. `Hesap` (`AppAccountField`): tahsilatta hesaplar ve `POS` grubu, ödemede
   hesaplar ve `Kredi kartı` grubu. Ön değer kişiyle son kullanılan, yoksa
   varsayılan hesap.
5. `Açıklama (isteğe bağlı)`.
6. Yalnız ödemede ve tutar kalandan küçükken: `Kalanı indirim say` satırı
   (başlık, altında soluk `Kalan tutar alım indirimi olarak kapanır.`, sağda
   anahtar; tutar yazılmaz, aynı gerekçe).

Eylem satırı `Vazgeç` · `Kaydet`. Ret `AppFormSheet.errorMessage`.

### 3.4 Yeni kayıt

**`Ne oldu?` paneli** (`AppAdaptiveSheet`, ayrıntı paneli biçimi): beş satır,
her biri ikon kapsülü + başlık + soluk alt yazı (`02-TASARIM.md` §6.4
tablosu). Kişi sayfasından açılınca başlığın altında kişinin adı. Pasif kişide
satış, alım ve borç para satırları soluk (%45) ve dokunulmaz; alt yazının
yerinde `Pasif kişiye yeni kayıt yazılmaz`. İkonlar ayrıdır: satış
`sell_outlined`, alım `shopping_bag_outlined`, borç verme
`volunteer_activism_outlined`, borç alma `account_balance_outlined`, avans
`swap_horiz` (ilk denemede aynı taraftaki iki seçenek aynı ok ikonunu
taşıyordu).

**Form** (tam sayfa, alt çubuk yok): başlık seçilen satırın adı. Alanlar
`AppFormField` aralığıyla: avansta en üstte `Aldım · Verdim` rayı; `Kişi`
(baş harf dairesi ve ad; kişi sayfasından açılınca kilitli, okusuz), `Tutar`,
`Gün`, `Kategori` (satış/alım; kapsamı `AppCategoryField` kendisi gösterir ve
iki kapsama açık kategoride sorar) ya da `Giren hesap` / `Çıkan hesap` (borç
para, avans), `Vade (isteğe bağlı)` (taksitli değilse), `Açıklama (isteğe
bağlı)`. Altında tek kartta üç **kapalı satır** (en az 56 dp; başlık, soluk
ipucu, sağda anahtar; satırın tamamı dokunulur):

| Satır | Açılınca |
|---|---|
| `Peşin / avans alındı` (satış) · `Peşin ödendi` (alım) — ipucu `Bugün alınan kısım` / `Bugün ödenen kısım` | `Alınan tutar` / `Ödenen tutar`, `Giren hesap` / `Çıkan hesap`; satışta altında tek satır not: `Satış bugünün geliri olur. İş bitince yazmak isterseniz yalnız avansı kaydedin.` (uygulamanın "siz" diliyle; §7a'daki taslak "sen" diliydi) |
| `Taksitli` — `Kendi takvimiyle takip edilir` | `Taksit sayısı`, (borç parada) `Taksit tutarı` (K17: bankanın tutarı yazılır), `İlk taksit günü`; altında gri kutuda sunucunun takvim önizlemesi: ilk üç taksit ve `12 taksit · son taksit 23 Kasım 2027` |
| `Uygulamadan önce oluştu` — `Yalnız kalan tutar yazılır` | Tutar `Kalan tutar`, gün `İtibarıyla` olur; hesap ve kategori alanları ile `Peşin` satırı kalkar; not: `Hesap bakiyesi ve raporlar değişmez.` |

`Kaydet` formun sonunda, tam genişlik 48 dp. Kişi seçicisi (arama,
`"…" kişisini ekle`, yeni kişinin türü) Faz 7'de bağlanır; karede alanın
kapalı hâli çizildi.

### 3.5 Kayıt sayfası (taksitli ya da kişisiz)

```
‹  Mobilya takımı                    ⋮
┌──────────────────────────────────┐   koyu kart
│ Ayşe Terzi ›          İşletme    │
│ Kalan                            │
│ ₺4.500,00                        │   28/700
│ ███████░░░░░  3/12 taksit ödendi │   6 dp çubuk
│ Sıradaki 15 Aralık · ₺500        │
└──────────────────────────────────┘
[        Tahsilat kaydet        ]
Takvim
┌ [15 Ara] 4. taksit         ₺500  ┐  sıradaki üç; takvim yaprağı
│ [15 Oca] 5. taksit         ₺500  │
│ [15 Şub] 6. taksit         ₺500  │
│ Tümünü göster        12 taksit › │
└──────────────────────────────────┘
Tahsilatlar                            (borçta `Ödemeler`)
┌ [14 Kas] Tahsilat          ₺500  ┐  alt yazıda paranın yeri;
│          Ana POS                 │  dokununca ayrıntı ve geri al
```

- Kişi adı kartın içinde dokunulur bağlantıdır (kişi sayfası); kapsam aynı
  satırın sağında. Kişisiz kayıtta kapsam satırın başındadır.
- Çubuk `incomeFill`/`expenseFill` değil kartın yazı rengindedir (iz %20);
  ödenmişlik bir gelir ya da gider değildir. Oran çizimdir; altında
  `3/12 taksit ödendi` yazar.
- Sıradaki taksit gecikmişse satır `4. taksit gecikti · 15 Kasım` olur
  (koyu zeminde zıt temanın gider rengi). Kişisiz tek ödemede `Vade 10 Ocak`
  ya da `Vadesi geçti · …`; takvim bölümü çizilmez.
- Takvim ve ödeme satırları ortak takvim yaprağıyla (`AppDateLeaf`) başlar;
  alt yazısız satırda yaprak ve başlık ortalanır. Gecikmiş taksitin yaprağı
  gider tonundadır, alt yazısı `Gecikti`; kısmen ödenmiş taksitte `₺200,00
  ödendi` (sunucunun `paidAmount`'u).
- Faizli kayıtta kart `Kalan anapara` satırını da taşır; düğme `Taksit öde`.
  `Kalan anapara` sunucudandır (`remainingPrincipal`, 23 Kasım 2026'da
  eklendi: açık taksitlerin planlı anapara payı); istemci taksitlerden
  toplamaz. Ödenen tutar yazılmaz (sunucu göndermiyor); sayı olarak yalnız
  taksit adedi yazar.
- `⋮`: `Planı değiştir`, `İndirim`, `Kaydı iptal et` (hata renginde).
- Kalan sıfırsa kartta `Kapandı`, düğme çizilmez.

## 4. Ortak kuraldan ayrılanlar

| Yer | Kural | Seçilen | Gerekçe |
|---|---|---|---|
| — | — | — | Bu turda yok; çıkarsa buraya yazılır |

## 5. Denetim bulguları

Yöntem `03-PLAN.md` Faz 4: kareler dosyadan açılır, her ekran denetim
listesinden geçer (tek ana eylem, ilk bakışta en önemli sayı, tekrar eden
bilgi, tek kelime taşması, renk tek başına anlam, boş ve hata durumu, doğal
Türkçe). Önem: **kusur** (yanlış ya da okunmaz), **zayıf** (doğru ama daha iyi
olabilir), **tercih**.

| Tur | Ekran | Bulgu | Önem | Sonuç |
|---|---|---|---|---|
| 1 | Liste | Kişiler sekmesinde tutar ve tarafın adı alt alta, alt yazı onların altına itiliyor: satırlar üç-dört kat, iki yönlü kişi beş kat | kusur | Düzeltildi: taraf adı alt yazı satırının sağında, ikinci taraf tek satır |
| 1 | Liste | Kapsam bazı satırlarda başta, gecikmeli satırda gecikmeden sonra: aynı listede sıra değişiyor | zayıf | Düzeltildi: kapsam her satırda sonda |
| 1 | Liste | `Yalnız gecikenler` çipi içerikten 16 dp içeride (`AppFilterStrip` kendi kenar payını ekliyor) | kusur | Düzeltildi: çip kenar payında, üstte ve altta 8 |
| 1 | Liste | Taksitte `15 Ara`, kişide `18 Aralık`: ay iki biçimde | zayıf | Düzeltildi: uzun ay |
| 1 | Kişi sayfası | Hareketlerde başlık kişinin adı (`Ayşe Terzi`), sayfanın başlığını tekrar ediyor | kusur | Düzeltildi: kaydın kısa türü |
| 1 | Panel | Fazla tutar notu iki satırlık mavi kutu; formun en baskın öğesi oluyor | zayıf | Düzeltildi: tek satır soluk not, tutar yazmaz |
| 1 | Panel | `Kalanı indirim say` `SwitchListTile`: başlığı test motorunda fontsuz çiziliyor (cihazda değil), satır form dilinden ayrı | zayıf | Düzeltildi: alanlarla aynı yazı kademesiyle kurulan satır |
| 1 | Hepsi | Düğmeler ve başlık eylemleri soluk: karede geri çağırma verilmemişti | — | Kare hatası; düzeltildi |
| 2 | Liste, 360 dp | `₺1.250.700,00` sütuna sığmak için küçülüyor (`FittedBox`); iki sütunun tutarı farklı boyda | tercih | Kaldı: yedi haneli borçta tutar kırpılmadan tek çözüm |
| 2 | Kişi sayfası, karanlık | Koyu kart karanlık temada açık renge döner ve altındaki dolu düğmeyle aynı tonda durur | tercih | Kaldı: plan ayrıntısının kartıyla aynı davranış; ayrı yüzey rengi kararı kredi kartı yüzünün açık işiyle birlikte (`design-system.md` "Kredi kartları sayfası") |
| 2 | Hepsi | Büyük yazı (1.3–2.0) bu turda ölçülmedi | — | Faz 5–6'nın taşma testlerinde (`03-PLAN.md`) |

**İkinci turun sonucu (23 Kasım):** kusur yok. Kareler `412/`, `360/`,
`412-karanlik/`.

Yeni kayıt ve kayıt sayfası (aynı gün, ikinci bölüm):

| Tur | Ekran | Bulgu | Önem | Sonuç |
|---|---|---|---|---|
| 1 | Kayıt sayfası | Takvim satırında 48 dp yaprak, tek satırlık başlık üstte: satırın altı boş kalıyor | kusur | Düzeltildi: alt yazısız satırda baş ve başlık ortalanır |
| 1 | Kayıt sayfası | Kartın üst satırında kapsam ortada kalıyor (iki `Spacer`) | kusur | Düzeltildi: kişi solda, kapsam sağda |
| 1 | Kayıt sayfası, liste, kişi sayfası | `AppSectionEmpty` zaten kart çiziyor; dışına bir kart daha sarılmış, iç içe iki kenar | kusur | Düzeltildi (üç yerde) |
| 1 | `Ne oldu?` | Satışla borç verme, alımla borç alma aynı ok ikonunu taşıyor | zayıf | Düzeltildi: beş ayrı ikon |
| 1 | Form | Satış notu "sen" diliyle (`istersen … kaydet`), uygulamanın geri kalanı "siz" | kusur | Düzeltildi |
| 1 | Form | Borç alırken taksitli açılınca taksit tutarı sorulmuyor (K17) | kusur | Düzeltildi: `Taksit tutarı` alanı |
| 2 | Kayıt sayfası | Kişisiz kayıtta kapsam etiketi sağda yalnız duruyor | zayıf | Düzeltildi: satırın başında |
| 2 | Form | `Uygulamadan önce` notu ipucunu tekrar ediyor | zayıf | Düzeltildi: `Hesap bakiyesi ve raporlar değişmez.` |
| 2 | Form | Kilitli kişi alanı (baş harf dairesiyle) öbür alanlardan 16 dp yüksek | tercih | Kaldı: daire kişiyi listedeki satırla aynı tanıtır |

**Faz 4'ün sonucu:** beş ekranın tarifi yazılı, 20 kare × 3 çıktı, iki turun
sonunda kusur yok. Kullanıcı ekranlara emülatörde, sunucuya bağlandıktan
sonra bakacak (23 Kasım kararı); K15 sapması da o incelemede değerlendirilir.


## 6. Liste — üçüncü tur karar haritası (27 Kasım 2026)

Pano 02 beğenilmedi (devir `research/DEVIR-2026-11-27-borc-alacak.md` §3).
Kullanıcının yönü: sayfa **cari hesabın, yükümlülüklerin ve borç-alacağın ortak
sayfasıdır**; ölçüt "en az seçenek" değil **en iyi tasarım**; kararlar
senaryolarla denenir; parçalar ayrı tasarlanır, kararlar bütün olarak verilir.

### 6.1 Çalışma yapısı

1. **Karar haritası** (bu bölüm): listenin bütün kararları, seçenekleri,
   önerisi ve neyi etkilediği. Tek tek kesinleşmez; set olarak onaylanır.
2. **Konu panoları:** her pano tek konuyu çözer, diğerleri haritadaki
   önerisinde sabit kalır ve panoda "sabit" diye yazar.
3. **Bütün panosu:** seçilenler birleşir; açılış, süzgeç paneli, süzülmüş,
   kapananlar, 360 dp. Koddan önceki son bakış. Sonraki bir konu önceki kararı
   bozarsa harita güncellenir ve değişen karar yazılır.

Ana kural: **kartı değiştiren kartın üstünde durur, yalnız listeyi daraltan
süzgeçte durur.**

### 6.2 Sayfanın üstlendiği üç eski ekran ve soruları

| Eski ekran | Kaldığı soru | Eski denetim |
|---|---|---|
| Cari hesap (İşletme kişileri) | Kim borçlu, ne kadar, kim gecikti; vadesiz veresiye ne zamandır açık; kapanmış hesaplar | `Tümü · Açık hesap · Kapanmış` |
| Yükümlülükler (tek ödemeli, çoğu kişisiz fatura) | Hangi faturalar ödenmedi, hangisi gecikti, hangileri yaklaşıyor, ödenenler | `Yaklaşan · Geciken · Kapanan` sekmeleri |
| Borçlar (kredi, taksitli satış, borç para) | Kalan, sıradaki taksit, ilerleme | Yok |

### 6.3 Gerçek veride bulunan sorun: `Yaklaşan (30 gün)` bölümünün tutarı

Test hesabı, İşletme, Borçlar: bugünkü `Yaklaşan` bölümünde Toptancı Gıda
₺8.750 (30 Kasım) ve İşletme kredisi ₺133.100 (sıradaki taksit 15 Aralık)
duruyor; bölüm toplamı ₺141.850. **30 gün içinde gerçekten ödenecek tutar
₺14.800**dür (₺8.750 + ₺6.050 taksit). Hepsi görünümünde pano 02 başlığı
₺183.700 yazıyordu, gerçek ₺19.450. Satırın tutarı kalan toplamdır; onu bir
gün penceresinin altında toplamak yanlış bir sayı üretir. Gün sorusunun doğru
cevabı vadedeki parçaların toplamıdır ve bu sayı **planlanan görünümde zaten
var** (kişi vadeleri `includeCounterpartyDues`, türler `Borç ödemesi` /
`Alacak tahsilatı`, dönem 7/30/90).

### 6.4 Senaryolar

| # | Kim | Soru | Yeni tasarımda cevap | Durum |
|---|---|---|---|---|
| 1 | Cari | En büyük alacağım kimde? | Alacaklar, `Sıra: Tutara göre` → Demir İnşaat ₺10.400 | Karşılanıyor |
| 2 | Cari | Kim gecikti, ne zamandır? | Liste vade sırasında, gecikmişler üstte en eskiden (Örnek Elektrik 48 gün); ya da karttaki `gecikmiş`e dokun | Karşılanıyor |
| 3 | Cari | Vadesiz veresiye ne zamandır açık? (Ayşe Terzi ₺2.950, Mehmet Usta ₺1.400) | Bugün satırda yalnız `Vadesiz` yazıyor; bakiyenin yaşı yok | **Eksik**: sunucuya en eski açık kalemin günü; vadesizler bu güne göre dizilir, satır yaşı yazar |
| 4 | Cari | Yalnız cari hesaplar | Kapsam `İşletme` (kartın üstünde) | Karşılanıyor |
| 5 | Cari | Kapanmış cari hesaplar | Bakiyesi sıfır kişi bir "kayıt" değildir; `Kapananlar` yalnız kapanmış taksitli/kişisiz kaydı tutar | Kişiler sayfasının işi (Kişiler turu) |
| 6 | Yükümlülük | Ödenmemiş faturalarım | Borçlar, `Tür: Kişisiz` → Su faturası, Toptancı faturası | Karşılanıyor |
| 7 | Yükümlülük | Bu ay hangi faturalar/ödemeler var, ne kadar? | Kartın altındaki `30 gün içinde · ₺14.800 ›` → Planlananlar, `Borç ödemesi`, 30 gün | Yeni kapı (L3) |
| 8 | Yükümlülük | Ödediğim faturalar | `Durum: Kapanmış` + `Tür: Kişisiz`; ya da en alttaki `Kapananlar ›` | Karşılanıyor |
| 9 | Borç | Kredilerim ne durumda? | Borçlar, `Tür: Taksitli` → Garanti, Ziraat | Karşılanıyor |
| 10 | Borç | Kardeşime verdiğim borç | Arama ya da `Kişiler ›` | Karşılanıyor |
| 11 | Hepsi | Şahsi borçlarım | Kapsam `Şahsi` | Karşılanıyor |
| 12 | Hepsi | Kayıt çoğalınca eski bir kapanmış kaydı bulmak | `Kapanmış` görünümü kapanış ayına göre gruplu + arama | Karşılanıyor; sunucuda kapananlar şimdilik sayfasız |

### 6.5 Karar haritası

| # | Karar | Seçenekler | Öneri | Etkilediği |
|---|---|---|---|---|
| L1 | Yön | Kart çifti sekme olur (pano 02) / ayrı sekme şeridi | Kart çifti sekme; `Kişiler ›` hapı aramanın yanında (pano 01–02, itiraz yok) | L2 |
| L2 | Üst kart | Kapsamla değişir, süzgeçle değişmez; seçili tarafta `₺… gecikmiş` (kırmızı yazı, bant yok), dokununca `Gecikmiş` süzgeci | Böyle | L5, L9 |
| L3 | 30 gün | **a)** süzgeçte gün seçeneği; **b)** listede `Yaklaşan` bölümü (bugünkü); **c)** kartın altında kapı satırı `30 gün içinde · ₺14.800 ›` → Planlananlar (`Borç ödemesi` ya da `Alacak tahsilatı`, 30 gün); **d)** hiçbiri | **c.** a ve b satırın kalan tutarını gün penceresine koyar (§6.3); c doğru sayıyı tek kaynaktan gösterir. Sayı sunucudan, planlanan görünümle aynı kaynaktan | L2, satır |
| L4 | Liste düzeni | **A** tek liste vade sırası, başlıksız; **B** aya göre gruplar; **C** üç bölüm | **A**: gecikmiş (en eski üstte) → vadeli (yakından uzağa) → vadesiz (en eski açık kalemden). Kırmızı yalnız satırda | L5, L6, satır |
| L5 | Süzgeç `Durum` | `Açık · Gecikmiş · Kapanmış`, tek seçim | Böyle; varsayılan `Açık` | L4, L8 |
| L6 | Süzgeç `Sıra` | `Vadeye göre · Tutara göre` (+ `Ada göre`?) | İki seçenek; ada göre arama ve Kişiler sayfası karşılar | L4 |
| L7 | Süzgeç `Tür` | `Kişi hesabı · Taksitli · Kişisiz`, çoklu | Böyle; adlar satır turunda doğal Türkçeyle son hâlini alır | Satır |
| L8 | Kapananlar | Süzgeçte / altta bağlantı / ikisi | **İkisi**: en altta sessiz `Kapananlar · 6 ›` aynı görünümü açar (24 Ekim: menüdeki erişim fark edilmemişti). Kapanmış görünümde kapanış ayına göre gruplu, satırda kapanış günü | L5 |
| L9 | Süzülmüş toplam | Bölüm başlığında / tek sonuç satırı / yok | Süzgeç varken listenin üstünde tek satır `Gecikmiş · 3 kayıt · ₺13.600` + `Temizle` (sunucudan) | L2, L4 |
| L10 | Süzgeç girişi | Başlıkta simge (Planlananlar, İşlemler) | Ayar simgesi; seçim varken dolu huni; panel `AppFilterSheet` | — |
| L11 | Arama | Seçili yönde mi, her yerde mi; süzgeçle ilişkisi | Seçili yönde, açık ve kapanmış birlikte (kapanmış satır işaretli); süzgeç korunur ama `Durum` aramada uygulanmaz | L5 |
| L12 | Kapsam | Kartın üstünde (Planlananlar'daki menü) / süzgeçte | Kartın üstünde: hem kartı hem listeyi değiştirir | L2 |

Değerlendirilip eklenmeyen süzgeçler: tutar aralığı, oluşturulma tarihi,
hesap/kart, kategori. Hiçbir senaryo bunları istemedi.

### 6.6 Sunucuya gerekecekler (henüz yapılmadı)

- Kişi satırına en eski açık kalemin günü (vadesizlerin sırası ve yaşı; §6.4/3).
- Seçili kapsam ve yönde 30 gün içinde vadesi gelen toplam, planlanan
  görünümle aynı kaynaktan (L3).
- Süzülmüş toplam (L9) ve sıra (L6) sunucuda; kapananlarda sayfalama ileride.
- Önceden yazılanlar: kişi satırının baskın türü ve son hareket günü (devir §5).

### 6.7 Pano sırası

1. **Pano 03 · iskelet ve süzgeç** (L2–L5, L8–L10 birlikte; satır pano 02'deki gibi sabit). Çizildi: `tasarim-onizleme/borc-alacak-2026-11-27/03-liste-iskelet-ve-suzgec.png`; kullanıcının değerlendirmesini bekliyor.
2. Pano 04 · satır içeriği (L7 adları, vadesiz yaşı, kalabalığın azalması).
3. Pano 05 · bütün panosu.

### 6.8 Planlananlar'daki kişi vadeleri (kullanıcı, 27 Kasım; incelendi)

| Bulgu | Neden (koddan) | Öneri |
|---|---|---|
| Kişi satırı ne olduğunu söylemiyor: başlık kişi, alt yazı yalnız `Kişiden tahsilat` (Selin Arslan borç para, Yıldız Kuaför veresiye satış; ikisi aynı görünüyor) | Sunucu kişi vadesinde açıklamayı ve kaydın türünü göndermiyor (`EfPlannedActivityRepository.ListCounterpartyDuesAsync`: `Description: null`) | Alt yazı borç-alacak satırının diliyle: `Borç verdiniz`, `Veresiye satış · Saç bakım ürünleri` |
| `Hepsi`de kapsam yazmıyor (Selin Arslan Şahsi) | Aynı okuma kapsamı göndermiyor | Öbür planlanan satırlar gibi sonda `Şahsi` |
| `Tahsil ettim` paneli ₺0 ile açılıyor | `openCounterpartySettle` vadenin tutarını panele vermiyor (`initialAmount` var, kullanılmıyor) | Panel vadenin tutarıyla dolu açılır (tekrarlayan ödeme paneli gibi) |
| Panelin başlığı yalnız `Tahsilat`; Planlananlar'dan açılınca kimden olduğu görünmüyor | `AppPayHeader` başlığı sabit | Başlık kişinin adı ve baş harfi, durum satırında `Kişiden tahsilat · vade 1 Aralık` |

Uygulama: pano 03 kararından sonra, ayrı küçük iş olarak (Tahsilat/Ödeme rötuşuyla birlikte).

### 6.9 Pano 03 reddedildi, iki yeni yön (27 Kasım 2026)

Kullanıcı pano 03'ü beğenmedi: bölüm başlığı olmaması kötü, başlığın altındaki
`Açık bakiye · bugün` yazısı saçma, genel görünüm "tamam" dedirtmiyor; uygulamadaki
kalıpları kopyalamak yerine abonelik ay şeridi gibi yaratıcı bir çözüm istendi.
L4 (başlıksız liste) ve L12'nin yeri değişti; pano 05 iki yön gösterir:

- **A · zaman şeridi:** yön rayının yanında kapsam; kartta `Alacağınız ₺…`,
  altında şerit (solda gecikenler kırmızı zeminde, `Bugün`, 30 günün çizgisinde
  vadesi gelenlerin baş harfi ya da simgesi; yakın olan eğik sapla kayar) ve dört
  parça (`Gecikmiş · 30 gün içinde › · Daha sonra · Vadesiz`, toplamı verir).
  Liste aynı parçaların renkli noktalı başlıklarıyla bölümlü.
- **B · tutar çubuğu:** büyük toplam, dört parçalı çubuk, ay başlıklı liste.

Sunucu eki: dört parçanın tutarı (vadeye düşen parçalarla; kredinin kalanı
`Daha sonra`), şeridin vadeleri. Pano: `05-liste-iki-yon.png`.

### 6.10 Bağlanan yapı ve pano 06 (27 Kasım 2026)

Pano 05 de beğenilmedi; yapı kullanıcıyla sohbette bağlandı:

- Kayıtlar kapsayıcıdır: kişi hesabı (kapanmaz, bakiyesi sıfırlanır; geçmişi
  kişi sayfasında Hareketler), taksitli kayıt ve kişisiz tek ödemeli kayıt
  (kapanır; kendi kayıt sayfası). Kayıt içindeki en acil parçanın bölümünde durur.
- Bölümler `Gecikmesi olanlar · Vadesi gelmemiş · Vadesiz`; başlıkta sayı yok.
  En altta `Kapanan alacaklar` / `Kapanan borçlar`: yalnız kapanmış taksitli ve
  kişisiz kayıtlar. Bakiyesi sıfırlanan kişi Kişiler sayfasında (`Bakiyesi
  olmayanlar` gibi bir bölüm; Kişiler turunda).
- 30 gün konusu bu sayfadan çıktı (Planlananlar karşılıyor); `Daha sonra` yok.
- Üst: iki kutucuk özet ve yön seçici; sağ üstte yalnız `+`; arama ve `Kişiler ›`
  eski yerinde. Listenin denetimi ilk bölüm başlığının sağında, seçili kapsamı
  yazar (`Hepsi`); paneli Kapsam, Tür, Sıra (Durum bölümlerle karşılandığı için yok).
- Satır iki satır: ad + kalan; kısa tür (+ `Hepsi`de kapsam) + durum. Gecikmede
  gün değil gecikmiş tutar (kapsayıcıda birden çok gecikme olabilir).
- Kişi sayfası eksiği: kişinin kapanmış taksitli kayıtları sayfadan kayboluyor
  (sayfa yalnız açıkları okuyor); kişi sayfasına `Kapananlar` gerekir.
- Açık: 360 dp'de kişili taksitli satırın ikinci satırı kesiliyor (satır turu).

Pano: `06-liste.png`.

### 6.11 Üst kısım seçildi (27 Kasım 2026)

- Pano 07: **C · seçici ray** (gri rayın içinde iki taraf, seçili olan beyaz ve
  hafif gölgeli; ikisinde de toplam görünür).
- Pano 08: gecikme satırı **4 · etiket ve değer** (tutarın altında ince ayraç,
  solda soluk `Gecikmiş`, sağda kırmızı kuruşsuz tutar). Gecikme yoksa aynı
  satır `Gecikme yok` der (soluk, tutarsız); satır kalkmaz, iki taraf aynı boyda kalır.
- Süzgece `Göster: Hepsi · Vadesi gelmemiş · Vadesiz · Kapananlar` eklenecek;
  `Gecikmesi olanlar` eklenmez (liste zaten onunla başlar).
- Sıradaki: satır içeriği (Mobilya takımı ve kredi satırlarındaki yoğunluk).

### 6.12 Satır ve adlar (pano 09, 27 Kasım 2026; karar bekliyor)

Adlar `Ne oldu?` seçeneklerinden türer; kişisiz kayıt aynı olayın adını alır:

| Kayıt | Eski ad (pano 06) | Öneri |
|---|---|---|
| Veresiye sattım (kişi hesabı ya da kişisiz) | Veresiye | Veresiye satış; birden çoksa `2 veresiye satış` |
| Vadeli aldım (kişili ya da kişisiz; eski "fatura") | Vadeli alım / Fatura | Vadeli alım |
| Borç verdim | Borç para | Verilen borç |
| Borç aldım | Borç para | Alınan borç |
| Avans | Verilen / Alınan avans | Aynı |
| Taksitli, alacak tarafı | Taksitli satış | Taksitli satış (borç verdimse Taksitli alacak) |
| Taksitli, borç tarafı | Kredi | Taksitli borç (kredi olduğunu başlık söyler) |
| Birden çok türü olan kişi hesabı | — | `3 kayıt` (ayrıntı kişi sayfasında) |

Düzenler: A iki satır + kapsam simgesi; B kapsam yazıyla, taksitli üç satır;
C (öneri) kapsam simgesi + taksitli üç satır, kişili taksitlide ikinci satır kişi.
Kapsam simgesi kapsam menüsündekiyle aynı (dükkân İşletme, kişi Şahsi); türü
bilinmeyen eski kişide simge yok. Pano: `09-satir.png`.

### 6.13 Kişili taksitli, kredi ve taksit satırı (27 Kasım 2026; öneri)

- **Kişili taksitli kayıt:** ana listede bugünkü gibi kendi satırı (dokununca
  kayıt sayfası). Kişi sayfasında `Hareketler` ve `Taksitli kayıtlar` iki
  bölüm; taksitli kayıtlar açık ve kapanmış birlikte. Kişinin taksitli dahil
  toplamı kişi sayfasının üstünde ve Kişiler sayfasında (sunucu bugün de
  taksitliyi kişi toplamına katıyor). Kişi sayfası turunda çizilir.
- **Kredi:** bugün `Borç aldım` + `Taksitli`, banka ve kredi adı yalnız
  açıklamada. Öneri: `Ne oldu?`ya `Kredi çektim`; banka kişi olarak seçilir
  (aynı bankanın kredileri bir kişide), kredinin adı (İhtiyaç, İşletme, Konut,
  Taşıt ya da serbest), taksitli her zaman açık. Satırda başlık kredinin adı,
  ikinci satır banka. Sunucuda kaydın kredi olduğunu taşıyan bir alan gerekir
  (migration; ayrıca onaylanacak). Değerlendirilen: taksitli tikinin altına
  `Banka kredisi` tiki (gömülü kalır); kişisiz taksitli borcu kendiliğinden kredi
  saymak (kişisiz taksitli alımı yanlış adlandırır).
- **Taksit satırı (pano 11):** taksitli kayıt üç satır; üçüncü satır her taksit
  için bir benek (ödenen dolu) + `0/6 taksit`; benekler sığmazsa yalnız yazı.
  Sıradaki taksidin tutarı ve toplam kaydın sayfasında.
- **Kapsam simgesi olmayan satırlar:** türü girilmemiş eski kişiler; yeni kişi
  eklerken tür her zaman seçili (`DebtPersonChoice`), yenilerde boş kalmaz.

### 6.14 Takip listesi (27 Kasım 2026; her turda güncellenir)

Kullanıcı bağlamdan koptuğunu söyledi; takip burada tutulur. ✔ karar verildi,
◐ öneri var / karar bekliyor, ○ sırada.

**Liste**
- ✔ Üst kısım: C seçici ray; gecikme satırı 4 (etiket + değer, kuruşsuz).
- ✔ Bölümler: Gecikmesi olanlar · Vadesi gelmemiş · Vadesiz; sayı yok; en altta Kapanan alacaklar / borçlar (yalnız taksitli ve kişisiz kayıtlar).
- ✔ Listenin denetimi ilk başlığın sağında (seçili kapsamı yazar); panel Kapsam · Göster (Hepsi, Vadesi gelmemiş, Vadesiz, Kapananlar) · Tür · Sıra.
- ✔ Satır: iki satır, kapsam simgesi; adlar §6.12 tablosu.
- ✔ Kredi: `Kredi çektim` (banka kişi, kredinin adı); sunucu alanı ayrıca onaylanacak.
- ◐ Taksitli satır: simgenin çevresinde halka (ödenen pay) + üçüncü satır `6 taksit kaldı · Nisan 2027’de biter`; pano 13 (ana sayfanın bütün panosu) onay bekliyor.
- ✔ Satır başlığı: kendi satırı olan kayıtta zorunlu `Ad`, kişi hesabında `Not` (kullanıcı onayı; formda çizilecek).
- ◐ Süzgeç paneli pano 13'te (Kapsam · Göster · Tür (Kredi eklendi) · Sıra). ○ Boş, arama ve süzülmüş hâller uygulamada.

**Formlar (`+`)**
- ○ `Ne oldu?` seçenekleri tek tek (Veresiye sattım, Vadeli aldım, Borç verdim, Borç aldım, Avans, Kredi çektim).
- ◐ Kendi satırı olan kayıtta (taksitli, kişisiz, kredi) `Açıklama` yerine zorunlu `Ad` (Tekrarlayanlar'daki `Plan adı` gibi, örnekli); kişinin hesabına giden kayıtta isteğe bağlı `Not`.

**Kişi sayfası**
- ○ `Hareketler` ve `Taksitli kayıtlar` iki bölüm; taksitli kayıtlar satır olarak, açık ve kapanmış; üçten çoksa `Tümü ›`; dokununca kaydın sayfası.
- ○ Kişinin toplamı (taksitli dahil) üstte.

**Kişiler sayfası**
- ◐ Pano 15: açık hesaplar + `Hesabı kapalı ve pasif kişiler ›` ayrı sayfa; iki yönlü kişide net; süzgeç.

**Kayıt sayfası**
- ○ Taksit takvimi, sıradaki taksidin tutarı, ödenen ve toplam.

**Tahsilat / Ödeme**
- ○ Planlananlar'dan açılınca tutar dolu, başlıkta kişi, satırda tür ve kapsam (§6.8).

**Sunucu ekleri (uygulamada)**
- Kişi satırının türü / kayıt sayısı; kredi alanı; kayıt adı; kişi sayfasında kapanmış taksitliler; Göster/Tür/Sıra süzgeci; gecikmiş tutar kuruşsuz gösterim istemcide.

### 6.15 Pano 13 üzerine (27 Kasım 2026)

- Bölüm adı `Gecikmesi olanlar` kalır (`Gecikmişi olanlar` değerlendirildi; `gecikme` adı daha doğal).
- Süzgeç sırası: Kapsam · **Tür** · Göster · Sıra (açılır alan aşağı açılsın diye Tür yukarı).
- Süzgeç panelindeki `✕` yalnız bu panelde var (`AppFilterSheet`); öbür paneller aşağı
  kaydırılarak ya da dışına dokunarak kapanır. `✕` ortak bileşenden kalktı (kullanıcı onayı;
  Planlananlar, İşlemler ve kart hareketleri de değişti; commit edilmedi).
- Üst/alt boşluklar (durum çubuğu, yüzen alt çubuk) panoda çizilmez, uygulamada
  kontrol edilir (kullanıcı, 27 Kasım).
- Sıra (kullanıcı, 27 Kasım): önce **Kişiler sayfası** ve **`+` (Ne oldu?)** ana görünümleri
  tasarlanır; sonra ana sayfa, Kişiler ve `+` birlikte uygulanır; en son ayrıntı
  sayfaları (kişi, kayıt, tahsilat/ödeme).

### 6.16 Kişiler sayfası (pano 14; karar bekliyor)

- K1 (öneri): `Bakiyesi olanlar` (ada göre; ikinci satırda ana listedeki tür adı
  ve kapsam simgesi, sağda yön: yeşil `↙ Size borçlu`, soluk `↗ Borçlusunuz`;
  tutar taksitli dahil) ve `Bakiyesi olmayanlar` (tek satır, sade). Süzgeç ilk
  başlıkta: Kapsam, Sıra (Ada göre · Tutara göre). Başlıkta `Kişi ekle`.
- K2: rehber (harf başlıkları, bakiyesi olmayan soluk ve aynı yerde).
- Pasif kişiler: yalnız aramada (bugünkü kural), `Pasif` etiketiyle.
- İki yönlü kişi (veride yok): iki tutar iki satırda; sunucu `owedToYou` / `owedByYou`.

### 6.17 Kişiler ve kapananlar ayrıntısı (pano 15; karar bekliyor)

- **İki yönlü kişi:** ana listede iki sekmede ayrı tutarla (bugün de böyle); kayıtlar
  birbirinden düşülmez. Kişiler sayfasında büyük tutar net, ikinci satırda iki taraf
  (`₺10.400 alacak · ₺1.200 borç`), sağda netin yönü. Kişi kartındaki `Size borcu /
  Sizin borcunuz / Net` kuralıyla aynı.
- **Kişiler:** `Hesabı açık` listesi; en altta `Hesabı kapalı ve pasif kişiler · 6 ›`
  (pano 01'deki yapı) **ayrı sayfa** açar (öneri). Karşılaştırma: yerinde açılan liste.
  Ayrı sayfa: kendi araması ve süzgeci, iki bölüm (Hesabı kapalı, Pasif).
- **Kapananlar** aynı kalıp: ana sayfanın altındaki satır ayrı sayfa açar; ay ay,
  satırda tür ve kapandığı gün; süzgeç Kapsam ve Tür.
- **Kişilerin süzgeci:** Kapsam · Göster (Hepsi, Size borçlu olanlar, Borçlu
  olduklarınız) · Sıra (Ada göre, Tutara göre).
- **Ana sayfanın süzgeci:** Kapsam · Tür · Göster · Sıra.

### 6.18 Kişiler, ikinci tur (pano 16; karar bekliyor)

- Kişiler A–Z harf başlıklarıyla (yalnız bakiyesi olanlar); `Hesabı açık` başlığı
  yok. Süzgeç ilk harf satırında. `Tutara göre` seçilince harfler kalkar, tek
  başlık `Hesabı açık`.
- İki yönlü kişi tek satırda iki tutar göstermez: ikinci satırda `Alacak ve borç`,
  büyük tutar ve sağdaki yön netin; iki taraf kişi sayfasında.
- Alttaki satır `Bakiyesiz ve pasif kişiler · 6 ›` (360 dp'de tek satır); sayfa
  başlığı `Bakiyesiz ve pasif`, bölümler `Bakiyesiz` ve `Pasif`.
- Kapalı ile pasif: `Bakiyesiz` bir durumdur (yeni kayıtla hesap kendiliğinden
  açılır); `Pasif` kullanıcının kararıdır (yeni satış ya da alım yazılamaz,
  tahsilat/ödeme yazılır; bakiyesi olan kişi de pasife alınabilir; geri alınır).
  Bakiyesi olan pasif kişi A–Z listesinde kalır (parası bekliyor) ve `Pasif`
  etiketi taşır; bakiyesi olmayan pasif kişi alttaki sayfada.
- Kapanan borçlar: tutar soluk ve ince; alt yazı `Ödemesi biten taksitli ve kişisiz kayıtlar.`

### 6.19 Ad ve ikinci satır kararları (27 Kasım 2026)

- Alttaki satır `Hesabı kapanan ve pasif kişiler` (A); 360 dp'de sığıyor (pano 17).
  Sayfa başlığı olarak 360'ta kesiliyor; başlık için öneri `Kapanan ve pasif kişiler`
  (sığıyor), bölümler `Hesabı kapananlar` ve `Pasif`. `Bakiyesiz` kalktı.
- Kişi satırının ikinci satırı (kullanıcı onayı): tek tür → tam ad (`Veresiye satış`);
  aynı türden birkaç → sayı + kısa ad (`3 satış`); iki tür → iki kısa ad
  (`Satış ve alım`); üç ve fazlası → `N kayıt`. Kısa adlar: satış, alım, borç para,
  avans, taksit. Sağda netin yönü. Sunucu kişi satırında kayıt türlerini gönderir.
- **Karar (kullanıcı, 27 Kasım):** alttaki satır ve sayfa başlığı `Aktif olmayan kişiler`;
  bölümler `Hesabı kapananlar` ve `Pasif kişiler`. Kişiler sayfası tasarımı tamam.

### 6.20 `+` · Ne oldu? (pano 18; karar bekliyor)

Bugün beş satır: Veresiye sattım, Vadeli aldım, Borç verdim, Borç aldım (ipucu
"kredi"), Avans aldım / verdim (formda yön seçilir). Öneri:
- Avans ikiye ayrılır (`Avans verdim` alacak, `Avans aldım` borç); formdaki yön sorusu kalkar.
- `Kredi çektim` eklenir (§6.13).
- `Tahsilat yaptım` / `Ödeme yaptım` (öneri): kişi seçilir, var olan Tahsilat/Ödeme
  paneli açılır; kişiyi önce bulmak gerekmez.
- Düzen: N1 yöne göre gruplu liste; N2 (öneri) iki sütun, her alacak seçeneğinin
  karşısında borç karşılığı, kredi tam genişlik, altta tahsilat/ödeme çifti.
- İpuçları 360 dp'de tek satır: Tahsil edeceğim, Sonra ödeyeceğim, Geri alacağım,
  Geri ödeyeceğim, İş ya da mal öncesi, Bankadan taksitle, Kişiden para aldım,
  Kişiye para verdim.
- Kişi sayfasından açılınca kişi hazır gelir; pasif kişide yeni satış/alım/borç soluk.

### 6.21 Renk ve uygulama sırası (27 Kasım 2026)

- **Renk (kullanıcı):** panoda üstteki `Alacağınız` yeşil, `Borcunuz` kırmızı; **uygulamada koyu**
  (kullanıcı, 27 Kasım: kırmızı gecikmeyle karışabilir; ikisi karşılaştırılıp seçilecek).
  Seçili taraf beyaz zemin ve kalın yazıyla. Diğer her yer tasarlandığı gibi
  (Kişiler'de `Size borçlu` yeşil). Renkler ayrıca karşılaştırılacak.
- **Ayrı konu (takip):** Planlananlar'ın renk kuralı ana kuraldan ayrı (ödeme renksiz,
  karta yansıyan mavi); İşlemler'de gelir yeşil, gider kırmızı, nötr mavi (ADR 0008).
- `Ne oldu?` ve `Tahsilat yaptım / Ödeme yaptım` kişi ve kayıt sayfalarıyla birlikte
  düşünülecek (kullanıcı). Kişi sayfasındaki `⋮` menüsü tek bir yönetim paneline
  döner (Tekrarlayanlar'daki gibi; kişi sayfası turunda).
- **Sıradaki: uygulama** — ana sayfa (pano 13), Kişiler (pano 16 + §6.19), Aktif olmayan
  kişiler, Kapanan alacaklar/borçlar.

**Uygulama için sunucu farkı (ekleme; sözleşme kırılmaz):**
- `debt-book` bölümleri: `overdue · dated · undated` (bugünkü `upcoming` 30 gün ve
  `other` yerine). Bölüm ve sıra sunucudan.
- Taksitli satırda son taksidin günü (`lastDueDate`); ödenen taksit `installmentCount −
  openInstallmentCount`.
- Kişi satırında ve Kişiler'de açık kalemlerin türleri (`kinds`: satış, alım, borç para,
  avans, taksitli sayıları) — ikinci satırın adı istemcide bu kuralla kurulur.
- Kişiler'de net (`net`, `side`); istemci çıkarma yapmaz.
- Kredi işareti (migration) `Kredi çektim` ile birlikte; o zamana kadar kişisiz taksitli
  borç `Taksitli borç` yazar.

### 6.22 Uygulandı (27 Kasım 2026; commit edilmedi, emülatör incelemesi bekliyor)

- **Sunucu:** `debt-book` bölümleri `overdue · dated · undated`; satırda
  `openCharges`, `openLoans`, `openingOpen`, `lastDueDate`; kişide `netAmount`,
  `netSide` ve açık kalem sayıları; kapananlarda `scope`. Veritabanı değişmedi.
- **Uygulama:** ana sayfa (seçici ray, arama + `Kişiler ›`, üç bölüm, ilk
  başlıkta süzgeç: Kapsam · Tür · Göster · Sıra, satır ve taksit halkası,
  `Kapanan alacaklar/borçlar`), Kişiler (harf başlıkları, süzgeç, `Aktif olmayan
  kişiler`), kapananlar sayfası (aylara göre, aramalı). Süzgeç panelinde `✕` yok
  (ortak bileşen).
- **Bilerek bırakılanlar:** Kişiler'de `Kişi ekle` düğmesi (kişi ekleme ayrı bir
  akış; kişi formu tasarlanınca), kapananlar sayfasında süzgeç (Kapsam, Tür),
  `Kredi` türü (migration, `Kredi çektim` ile), vadesizlerin en eski kalemden
  sıralanması (bugün büyük tutar üstte).
- Emülatörde gerçek API ile bakıldı; bulunup düzeltilen: `Emre (kardeşim)` baş
  harfi `E(`, taksit satırının sağa yaslanması, kapananlarda başlığı tekrar eden
  kişi adı, avans satırının yönsüz `Avans` yazması.

### 6.23 Emülatör incelemesi, ilk tur (27 Kasım 2026; commit edilmedi)

- Üst kutucukta gecikmiş tutarı kutucuğun sağ kenarında (yazı ile tutar alanı eşit bölüyordu, tutar ortada kalıyordu).
- Kişi renkleri: ad kendi rengini alır, ama sayfada önceki iki kişiyle aynıysa sıradaki renge geçer (`ServiceInitial.distinctTones`, `DebtPersonTones`). Bilinen sınır: kaymış bir kişinin rengi kişi sayfasında farklı olabilir.
- `Aktif olmayan kişiler`: bütün pasif kişiler (bakiyesi olan da; o Kişiler listesinde de `Pasif` etiketiyle kalır), süzgeç Kapsam · Göster (Hepsi, Hesabı kapananlar, Pasif kişiler), simgeli alt yazı (`DebtFootnote`).
- Kapananlar: süzgeç Kapsam · Tür (Hepsi, Taksitli, Kişisiz), satırda kapsam simgesi, simgeli alt yazı.
- Test hesabı: türü boş eski kişiler ve kayıtları silindi; yerine türü dolu kişilerle `3 satış`, `2 satış`, `Satış ve alım`, `3 kayıt`, hesabı kapanan, pasif ve kapanmış kayıt örnekleri yazıldı.
- Taksit satırı `son taksit Mart 2027` kalır (kullanıcı, 27 Kasım; pano 13'teki `… biter` yazımı alınmadı).

### 6.24 Aktif olmayan kişiler, satırlar (27 Kasım 2026; commit edilmedi)

- Hesabı kapanan kişi: soluk, ikinci satır `Son hareket 25 Ekim` (sunucu `lastActivityDate`; iptal edilmemiş satış/alım, tahsilat/ödeme, borç para, vazgeçme, kişili kaydın açılışı ve ödemesi arasında en geç gün; veritabanı değişmedi).
- Pasif kişi bu sayfada bütünüyle soluk: daire, ad, tutar ve yön yazısı gri; `Pasif ·` yazılmaz (bölüm başlığı söyler). Kişiler listesinde bakiyesi olan pasif kişi bugünkü gibi `Pasif · …` etiketiyle kalır.
- Sayfa açıkken kişi sayfasındaki değişiklik (yeniden etkinleştirme) listeye yansır; önceden açıldığı anın kopyasını gösteriyordu.
