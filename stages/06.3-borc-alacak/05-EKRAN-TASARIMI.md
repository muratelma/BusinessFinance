# Borç, alacak ve cari — ekran tasarımı (Faz 4, 23 Kasım 2026)

> **Güncel hâl §6'dadır** (30 Kasım 2026, Faz 9 kapanışı). §1–§5 Faz 4'ün ilk
> tarifidir; 27–30 Kasım tasarım turunda (panolar
> `tasarim-onizleme/borc-alacak-2026-11-27/` ve `-11-30/`) liste, kişi sayfası,
> kayıt sayfası, paneller ve formlar yeniden tasarlandı. İkisi ayrıştığında §6
> ve uygulama geçerlidir; ilk tarif gerekçe olarak kalır.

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
seyrek; ay seçiciyle açılan sayfa çoğu zaman boş ay gösterir. **Onaylandı**
(kullanıcı, 30 Kasım 2026): varsayılan dönem `Tümü`, tür `Hepsi`; panelin adı
`Hareketleri filtrele`.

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
- ✔ `Ne oldu?` paneli iki sütun, `Kredi çektim` tam satır (§6.40, uygulandı).
- ○ **Yeni kayıt formu yeniden tasarlanmadı** (23 Kasım hâli): kendi satırı olan kayıtta (taksitli, kişisiz, kredi) zorunlu `Ad`, kişinin hesabına giden kayıtta isteğe bağlı `Not`; seçenekler tek tek.
- ○ `Kredi çektim`: kredi işareti (migration) kullanıcı onayı bekliyor; o zamana kadar taksitli alınan borç formu.

**Kişi sayfası**
- ✔ Uygulandı (§6.25–§6.31): özet kartı, dört kutu + `Diğer işlemler`, açık kalemler, hareketler (defter satırı, son beş, `Tümü` sayfası), `Kişiyi düzenle`.
- ○ Kişi sayfasında kapanmış taksitli kayıtlara ulaşma (§6.26 `Kapanan kayıtlar` satırı soruldu, karar yok).
- ○ Açıklama notları (§6.25 sonu) tasarım sırası bitince.

**Kişiler sayfası**
- ✔ Uygulandı (§6.22–§6.24). ○ `Kişi ekle` düğmesi (kişi formu tasarlanınca).

**Kayıt sayfası**
- ✔ Uygulandı (§6.32–§6.35): özet kartı, kutular, taksitler, ödemeler, `Kaydı düzenle`.
- ✔ Kaydın adı `Kaydı düzenle`de değişir (27 Kasım akşam; `PUT /debts/{id}/name`). ○ Erken kapatma (yeni özellik).

**Tahsilat / Ödeme**
- ✔ Uygulandı (§6.36–§6.37): başlık, durum satırı, kutu kısayollar, `Kişi ›`. Ortak bileşen olduğu için Tekrarlayanlar'ın ödeme paneli de değişti; orada da bakılmalı.

**Açık kararlar**
- ◐ Üstteki `Alacağınız` / `Borcunuz` koyu mu, renkli mi (§6.21).
- ◐ Planlananlar'ın renk kuralı ana kuraldan ayrı (§6.21, ayrı konu).
- ✔ Faz 9 kabul maddeleri (30 Kasım): K15 sapması onaylandı; Faz 8'in iki sapması onaylandı; peşin tahsilat `Tahsilat` kalır, bağlı satış ayrıntıda yazar.

**Sunucu ekleri (uygulamada)**
- ✔ Kişi satırının türü / kayıt sayısı, Göster/Tür/Sıra, açık kalemler, yürüyen bakiye, satışın durumu. ○ Kredi alanı, kayıt adı değiştirme, vadesizlerin en eski kalemden sıralanması.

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

### 6.22 Uygulandı (27 Kasım 2026; commit `b56f717`)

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

### 6.25 Kişi sayfası (panolar 19–20; 27 Kasım 2026, karar bekliyor)

- Pano 19 (A açık kalemler / B tek liste) üzerine kullanıcı: kişi yönetimi
  `Kişiyi düzenle` sayfasına girer; kapsam abonelikteki açılır alan
  (`AppPickField`); üç başlık fazla; kapananların taksitli kayıtların altında
  durması mantıklı değil; kredi kartındaki işlem satırı denensin (sık işlemler +
  `Diğer` paneli); dokununca nereye gidilir, kayıt çoğalınca ne olur.
- Pano 20 önerisi: iki bölüm (`Açık kalemler`, `Hareketler`); taksitli kayıt
  açık kalemde en eski açık taksidinin gününde durur, dokununca kayıt sayfası;
  kapanmış kayıtlar en altta `Kapanan kayıtlar ›` (yalnız varsa). İlk üç açık
  kalem ve son beş hareket; fazlası `Tüm açık kalemler ›` / `Tüm hareketler ›`
  ayrı sayfada (arama, süzgeç, aylara göre). Açık kaleme dokununca satışın
  İşlemler'deki ayrıntısı; harekete dokununca aynı.
- İşlem satırı: A `Tahsilat · Satış · Ödeme · Alım · Diğer`, kalem başlıkta;
  B kredi kartının aynısı (`… · Diğer · Düzenle`). `Diğer`: borç verdim/aldım,
  avans verdim/aldım, taksitli satış ya da alım, alacaktan vazgeçtim.

**Sonra bakılacak açıklama notları** (kullanıcı, 27 Kasım: tasarım sırası
bitince): `Tahsilat önce en eski kalemi kapatır.`; `Alacak ile borç birbirinden
düşülmez; ikisi ayrı ödenir.`; `Taksit kaydın sayfasından ödenir.`;
`Uygulamayı kullanmadan önce kalan hesap. Kasaya ve rapora girmez.`

### 6.26 Kişi sayfası üçüncü tur (pano 21; 27 Kasım 2026, karar bekliyor)

Kullanıcı (pano 20 üzerine): açık kalemler genelde 3–5; vadeli ve vadesiz
ayrılmasın; taksitli kayıt ana listedeki gibi üç satır; sırayla: önce açık
kalemler, sonra hareketler. İşlem kutuları kişiye özel düşünülsün (kredi kartı
değil); satış-alım ve tahsilat-ödeme yan yana; açıklayıcı. Düzenle sağ üstte;
kişi yönetimi kaydet düğmesinin üstünde (Hesabı düzenle gibi).

- Açık kalemler K1 (öneri): ana listenin satırı, tek kart, sıra gecikmiş →
  vadeli → vadesiz; tek kalemde durum gün sayısı (`19 gün gecikti`), taksitli
  kayıtta tutar (`₺1.000 gecikmiş`) ve üçüncü satır. K2: tarih yapraklı tek kart,
  vadesizin yaprağı `—`. Dokununca: satış → İşlemler ayrıntısı; taksitli → kayıt sayfası.
- İşlem kutuları Ü1 (öneri): iki çift (Tahsilat `Para aldım` · Ödeme `Para
  verdim`; Satış `Sonra alacağım` · Alım `Sonra ödeyeceğim`) + yazı satırı
  `Borç para, avans, taksitli kayıt` → `Ayşe Terzi ile başka bir kayıt` paneli
  (gruplu, kişinin adıyla). Ü2: tek sıra, `Para` ve `Yeni kayıt` başlıklı iki grup.
- `Kapanan kayıtlar` satırı (pano 20) soruldu; kişinin bitmiş taksitli ya da
  kişisiz kaydına ulaşmak içindir (karar bekliyor).

### 6.27 Kişi sayfası dördüncü tur (pano 22; 27 Kasım 2026)

- **Karar (kullanıcı):** açık kalemler K1 (ana listenin satırı, tek kart).
  Açık kaleme dokununca İşlemler'in ortak ayrıntı paneli; satışın ayrıntısına
  `Vade` (gecikmeyle), `Alınan`, `Kalan` satırları eklenir (ortak yapıya; sunucu
  hareket cevabına vade ve ödemelerin en eski kalemden düşülmesiyle alınan/kalan
  eklenir).
- Bugün: A başlığın sağında soluk `Bugün 27 Kasım` (öneri) / B gecikenlerle
  gelecek arasında `Bugün · 27 Kasım` çizgisi.
- İşlem kutuları: Ü3 2×2 kısa kutu (`Tahsilat · Para geldi`, `Ödeme · Para
  gitti`, `Satış · Veresiye`, `Alım · Vadeli`) ve sağda iki satır boyu `Diğer`
  (öneri) / Ü4 tek sıra, iki çift birer kapsülde, sonunda `Diğer`. `+` yazı satırı kalktı.
- İki yönlü kişinin gri bölümü: tarafın simgesi (alacak yeşil ↙, borç ↗), tutar
  kalın, altında durum; gecikme tarafın altında.
- `Diğer` paneli sonra ayrıca bakılacak (kullanıcı).

### 6.28 Kişi sayfası beşinci tur (pano 23; 27 Kasım 2026)

- **Kararlar (kullanıcı):** bugün başlığın sağında (A); kutular Ü3, alt yazılar
  `Para aldım`, `Para verdim`, `Veresiye`, `Vadeli`; tek yönlü kişinin kartında
  gri bölüm (gecikmiş, sıradaki vade) kalkar, bilgi satırlardadır.
- Ayrıntı paneli sırası (öneri): `Kayıt` (tarih, karşı taraf, kategori) ·
  `Ödeme durumu` (vade, alınan, kalan) · `Bu kayıttan sonra` (kişinin bakiyesi).
- İki yönlü kişide alacak ve borç satırları: R1 simgede taraf rozeti; R2
  (öneri) açık kalemler `Alacağınız ₺3.800` / `Borcunuz ₺1.750` başlıklı iki
  küme, kartta yalnız net; R3 yeşil/kırmızı tutar (kırmızı gecikmeyle ve
  gider rengiyle karışır).

### 6.29 Kişi sayfası altıncı tur (pano 24; 27 Kasım 2026)

- **Kararlar (kullanıcı):** kişinin her kaydında satırın simgesinde taraf
  rozeti (alacak yeşil ↙, borç kırmızı ↗); iki yönlü kişinin kartında gri
  bölüm `Alacağınız` / `Borcunuz` (simge, tutar, altında durum); tek yönlü
  kişide gri bölüm `Gecikmiş` / `Sıradaki vade` kalır.
- Açık: kutularda tahsilat yeşil / ödeme kırmızı mı, ikisi siyah mı (pano 24'te ikisi).

### 6.30 Gri bölüm ölçüsü ve hareketler (pano 25; 27 Kasım 2026)

- **Karar (kullanıcı):** iki yönlü kişide gri bölüm yalnız `Alacağınız` /
  `Borcunuz` ve tutarları; gecikmiş/vade alt satırı yalnız tek yönlü kişide.
- Gri bölüm ölçüsü: bugünkü (kapsül 28, boşluk 12, değer 14), −1 dp, −2 dp
  (kapsül 24, boşluk 10, değer 13; öneri). Uygulamada ortak ölçü adlarıyla.
- Hareketler: H1 İşlemler'in satırı (satış yeşil +, tahsilat mavi); H2
  (öneri) veresiye defteri: tutar kişinin hesabına etkisiyle (`+₺1.200`,
  `−₺500`), altında `Kalan ₺3.650` (o hareketten sonra; sunucu yürüyen bakiyeyi
  verir). Dokununca ortak ayrıntı paneli; son beş + `Tüm hareketler ›`.

### 6.31 Hareketler ve renk kuralı (pano 26; 27 Kasım 2026)

- **Karar (kullanıcı):** hareket satırları kutu içinde kalır (kredi kartındaki
  tam genişlik satır değil); başlığın sağında `Tümü ›`, açılan sayfada filtre
  sağ üstte (kredi kartındaki `CardMovementsPage` gibi).
- Renk önerisi (tek kural): yeşil ↙ = kişinin size borcu tarafı (satış,
  verilen borç, tahsilat); kırmızı ↗ = sizin borcunuz tarafı (alım, alınan
  borç, ödeme). Kutularda sol sütun yeşil, sağ sütun kırmızı. Tutarlar renksiz,
  işaretli; mavi bu sayfada yok. A/B rozet, C simgenin zemini renkli.
- Not: 10 px rozet oku onay işaretine benziyor; uygulamada büyütülür.

### 6.32 Hareketler sayfası başlığı ve kayıt sayfası (panolar 27–28; 27 Kasım 2026)

- **Karar (kullanıcı):** renk kuralı ve rozet (B) kabul; hareketler veresiye
  defteri satırıyla. Rozetin oku büyütülmez (kutulardaki oklarla birlikte onay
  işareti gibi okunmuyor).
- `Tümü` sayfasının başlığı (pano 27): T1 (öneri) başlık `Hareketler`, altında
  baş harfiyle kişi; T2 başlık kişinin adı; T3 yalnız `Hareketler`.
- Kayıt sayfası (pano 28, öneri): kalem başlıkta; kart (halka ya da simge +
  taraf rozeti, tür · kişi bağlantısı, kalan), gri bölüm taksitli alacakta
  `Ödenen` / `Gecikmiş`, faizli kredide `Kalan anapara` / `Sıradaki taksit`,
  kişisiz tek ödemelide `Vade` / `Gecikmiş`. Kutular: tarafın rengiyle
  Tahsilat ya da Ödeme + İndirim (faizli borçta yok). `Taksitler` zaman
  çizgisi (ilk üç açık, faizlide faiz payı), altta `Bütün takvim · N taksit ›`;
  `Tahsilatlar` / `Ödemeler` defter satırıyla. `Kaydı düzenle`: ad, kalan için
  plan (Taksitli / Tek ödeme, taksit sayısı, ilk gün), `Kayıt yönetimi`
  (Kaydı iptal et) kaydetin üstünde.

### 6.33 Kayıt sayfası ikinci tur (pano 29; 27 Kasım 2026)

- **Karar (kullanıcı):** A (taksitli alacak) uygun. C'de ödeme kutusunun alt
  yazısı `Para verdim` (kişi sayfasıyla aynı); D'de plan başlığı yenilenir,
  `Ödenmiş taksit ve ödemeler değişmez` notu kalkar.
- Hareketler sayfası başlığı: S1 aramanın sağında yalnız baş harf dairesi; S2
  (öneri) başlık satırında, filtrenin solunda.
- Taksitler: Tekrarlayanlar'ın `Geçmiş ödemeler` kalıbı; başlığın sağında `Tümü ›`.
- Kredi: B1 (öneri) tek geniş kutu `Taksit öde · 1. taksit · 5 Aralık · ₺2.200`
  ve faiz tutarın altında; B2 `Ödeme` + `Erken kapat` (sunucuda yok, yeni özellik).
  Kişi bağlantısı (Garanti BBVA) kişi sayfasını açar.
- Kaydı düzenle: P2 (öneri) `Kalan ₺5.000 · ödeme planı` başlığı, satır kartı
  (Ödeme şekli, Taksit sayısı, İlk taksit; Aboneliği düzenle gibi); P1 soru
  başlığı ve iki seçim kartı.

### 6.34 Kayıt sayfası üçüncü tur (pano 30; 27 Kasım 2026)

- **Kararlar (kullanıcı):** hareketler sayfası T1, kişi aramanın **altında**;
  bölüm başlığının sağında tarih (`Bugün 27 Kasım`) kalır, `Tümü` başka yerde
  (Tekrarlayanlar'da da aynısı yapılacak); kredi kutusu yalnız `Taksit öde`.
- `Tümü`nün yeri: Y1 (öneri) kartın son satırı gizli kalanları söyler (`2 taksit
  daha · son taksit 15 Mart 2027 ›`); Y2 başlığın kendisi bağlantı (`Taksitler 5 ›`).
- Kaydı düzenle P2 ayrıntısı: satırlar seçimi ve sonucunu yazar (`5 taksit ·
  her biri ₺1.000`, `15 Aralık 2026 · her ayın 15'i`), kartın altında gri sonuç
  (`Son taksit 15 Nisan 2027`; tek seferde `Kalan ₺5.000 tek seferde, 15 Aralık'ta`).
  Paneller Tekrarlayanlar'ın dilinde: `Ödeme şekli` (Bitiş gibi iki seçenek),
  `Taksit sayısı` (gri özet + kutular: üstte taksit başına tutar, altta sayı,
  `Başka`), `İlk taksit` (Vade paneli: ayın günü + ilk taksit kutuları).
  Tutarlar ve son gün sunucunun takvim önizlemesinden.

### 6.35 Kayıt sayfası kararları (27 Kasım 2026)

- Hareketler sayfası: T1, kişi aramanın altında; `4 hareket` sayısı **yok**.
- `Tümü`nün yeri Y1 (kartın son satırı gizli kalanları söyler) yalnız kişi ve
  kayıt sayfalarında; Tekrarlayanlar `docs/backlog.md` madde 21.
- Kredi: tek kutu `Taksit öde`, faiz tutarın altında (kabul).
- Kaydı düzenle: P2 satır kartı ve paneller kabul; kartın altındaki gri sonuç
  satırı (`Son taksit 15 Nisan 2027`) **yok** (kayıt sayfasında zaten görünüyor).
- Sıradaki: tahsilat ve ödeme paneli (§6.8), sonra `Diğer` paneli.

### 6.36 Tahsilat ve ödeme paneli (pano 31; 27 Kasım 2026, karar bekliyor)

- Öneri: başlık kişinin adı (kayıttan açılınca kaydın adı); işaret baş harf +
  taraf rozeti; durum satırı işlem ve durum (`Tahsilat · ₺2.000 gecikmiş`,
  `Ödeme · borcunuz ₺1.750 · vade 5 Ara`, `2. taksit · 12 gün gecikti`); tutar
  alanı `Alınan tutar` / `Ödenen tutar`; gün, hesap, açıklama bugünkü gibi.
- Planlananlar'dan açılınca tutar vadenin tutarıyla dolu, kısayol `Bu vade`,
  sağda `Kişi ›` (Tekrarlayanlar'daki `Plan ›` gibi); kayıttan açılınca sağda kişi
  (`Okan Kaya ›`), kısayollar `2. taksit` ve `Kalanın tamamı`.
- Ödeme kalandan az yazılınca indirim anahtarı tutarı ve kişiyi söyler
  (`Kalan ₺250'yi indirim say · Hakan Oto Servis kalanı istemiyorsa`).

### 6.37 Tahsilat ve ödeme paneli ikinci tur (pano 32; 27 Kasım 2026)

- Kullanıcı: aynı bilgi iki yerde yazılmaz (üstte gecikmiş yazıldıysa
  kısayolda yazılmaz); `Tamamı` satırı daha iyi olmalı; Planlananlar'dan açılan
  panelin üstü kalabalık (bugünkü sadelik iyiydi, kişiye gitme kalsın).
- Kişinin hesabına tahsilat kalem seçmez; tutar **en eski** açık kalemden
  düşer (ADR 0021 T8; kullanıcıya düzeltildi: "en son eklenenden" değil).
- Öneri: başlık ad + tek satır durum (`Tahsilat · alacağınız ₺3.650`;
  Planlananlar'dan `Tahsilat · vade 1 Aralık`); gecikmiş yalnız kısayolda.
  Kısayollar eşit genişlikte hap (ad soluk, tutar kalın ve kuruşsuz; seçili
  koyu ve tikli); alternatif küçük kutu. Kişiye gitme: adın yanında ok (öneri)
  ya da sağda `Kişi ›` hapı. Kısayol satırı ortak bileşendir
  (`AppPayAmountBlock`); Tekrarlayanlar'ın ödeme paneli de değişir.

- **Kararlar (kullanıcı, pano 33):** P1 A (üstte `Tahsilat · alacağınız ₺3.650`,
  gecikmiş yalnız kısayolda); kısayollar **kutu** (üstte ad, altta tutar; büyük
  tutarda taşmaz); kişiye gitmek sağda `Kişi ›` hapı (Planlananlar'daki ortak
  ödeme panelinin `Plan ›` hapı gibi). Tek kısayol (vadenin tutarı) kutu
  değildir: tutar dolu, altında soluk `Vadenin tutarı ₺750,00`; tutar değişince
  yanında `Geri al` (Tekrarlayanlar'daki `Planın tutarı` kalıbı).

### 6.38 Kişi sayfasının `Diğer` paneli (pano 34; 27 Kasım 2026, karar bekliyor)

- Başlık `Ayşe Terzi ile başka bir kayıt`. D1 (öneri) kutularla aynı iki sütun:
  sol `↙ Alacak tarafı` (yeşil), sağ `↗ Borç tarafı` (kırmızı); çiftler
  `Borç verdim · Geri alacağım` / `Borç aldım · Geri vereceğim`, `Avans verdim ·
  İşten düşülecek` / `Avans aldım · Satıştan düşülecek`, `Taksitli satış · Her
  ay tahsilat` / `Taksitli alım · Her ay ödeme`, `Alacağı sildim ·
  Beklemiyorum` / `Borç silindi · Ödemeyeceğim`. D2 dört başlıklı liste.
- Pasif kişide yeni borç doğuranlar soluk; silme ikisi yazılır.
- 360 dp için adlar kısaldı (`Alacaktan vazgeçtim` → `Alacağı sildim`,
  `Borcum silindi` → `Borç silindi`).

- **Kararlar (kullanıcı):** D1; yazılar uygun. Başlıkta kişinin adı olmaz
  (panel kişinin sayfasının üstünde açılır); öneri `Diğer kayıtlar`.

### 6.39 Planlananlar'daki borç-alacak satırları (27 Kasım 2026, gerçek API)

Test hesabında `planned?includeCounterpartyDues=true` sorgusu: bütün vadeli
borç-alacak türleri Planlananlar'da var. Bugünkü adlar (`PlannedKind.label`):

| Kayıt | Tür (sunucu) | Bugün satırda | Eksik |
|---|---|---|---|
| Taksitli satış (Mobilya takımı) | `receivable-installment` | `Mobilya takımı · Alacak taksidi`, `Tahsil ettim` | kaçıncı taksit, kişi |
| Taksitli borç / kredi (İşletme kredisi) | `debt-installment` | `İşletme kredisi · Borç taksidi`, `Ödedim` | kaçıncı taksit, banka |
| Kişisiz tek ödemeli borç (Su faturası) | `payable-obligation` | `Su faturası · Ödenecek` | — |
| Kişisiz tek ödemeli alacak | `receivable-obligation` | `… · Tahsil edilecek` | — |
| Kişinin vadeli kalemi (Ayşe Terzi) | `counterparty-receivable-due` / `-payable-due` | `Ayşe Terzi · Kişiden tahsilat` / `Kişiye ödeme` | hangi kayıt (§6.8), kapsam |

Bilerek girmeyenler (vadesi yok): vadesiz satış/alım (Paça tadilatı), vadesiz
borç para (Annem, Emre), avans, uygulamadan önceki bakiye, planı `Plan yok`
olan kayıt. Unutulan bir vadeli tür bulunmadı.

Öneri (adlar §6.12 ile aynı dil): taksitli satırlar `Taksitli satış · 2/6 ·
Okan Kaya`, `Taksitli borç · 1/12 · Garanti BBVA` (kredi işareti gelince
`Kredi taksidi`); kişi satırları kaydın adıyla (`Veresiye satış · Gelinlik
dikimi`, `Verilen borç`); kişisiz `Vadeli alım` / `Veresiye satış`.
Sunucu: taksit sırası ve kişi adı planlanan satırda; kişi vadelerinde açıklama
ve tür (§6.8).

### 6.40 Planlananlar satırı ve Ne oldu? (pano 35; 27 Kasım 2026, karar bekliyor)

- Planlananlar: başlık aynı kalır (kaydın ya da kişinin adı); değişen alt satır.
  Vadesi gelmemişte `tür · taksit sırası · kişi` ya da `tür · kaydın adı`
  (`Taksitli satış · 3/6 · Okan Kaya`, `Veresiye satış · Saç bakım ürünleri`,
  `Verilen borç · Şahsi`); gecikmede gün ve kısa bilgi (`12 gün gecikti · 2/6
  taksit · Okan Kaya`, `19 gün gecikti · Gelinlik dikimi`).
- Kişi sayfasındaki panelin adı: `Ne oldu?` (kullanıcı: `Diğer kayıtlar` kötü;
  bunlar kayıt değil, olay). Genel `+ · Ne oldu?` ile aynı soru.
- Genel `+ · Ne oldu?` (borç-alacak `+`, İşlem ekle): kişi sayfasının iki
  sütunu, bütün seçenekler: Satış/Alım (Veresiye/Vadeli), Tahsilat/Ödeme, borç
  para, avans, taksitli, `Kredi çektim` (borç tarafı, tek), silme; seçince kişi
  sorulur. Kişi sayfasından açılınca kutulardaki dört seçenek yok, kişi hazır.
  Pano 18 (N1/N2) bunun yerine geçer.

- **Kullanıcı (pano 35–36):** Planlananlar satırları **değişmez**; ayrıntı
  (hangi kayıt, taksit sırası, kişi) satıra dokununca açılan tahsilat/ödeme
  panelindedir (pano 31 P4). Kişi vadesinde tek satışın adını yazmak yanlıştı
  (vade birden çok satıştan oluşabilir). §6.39'daki ad önerisi geri çekildi.
- Kişi sayfasındaki panelin adı `Diğer işlemler` (düğmenin devamı); genel `+`
  paneli `Ne oldu?`. `Kredi çektim` genel panelde en altta tam satır (pano 36).
- `Kredi çektim`in yeri (pano 37): K1 tam satır ortalı, K2 borç sütununda,
  K3 (öneri) ızgaranın altında ortalı yazı bağlantısı `Bankadan kredi çektim ›`.
  Yazılar şimdilik 360 dp'de taşmayan hâlleriyle; ayrıntılı inceleme
  `docs/backlog.md` madde 22.
- **Karar (kullanıcı):** `Kredi çektim` K1 (tam satır, içerik ortalı). Uygulamaya geçildi (27 Kasım 2026).
- **Uygulandı (27 Kasım 2026 akşam):** §6.25–§6.40'ın tamamı. Sapmalar: `Kaydı
  düzenle`de ad salt okunurdu — aynı akşam kullanıcının emülatör incelemesiyle
  sunucuya ad değiştirme yolu eklendi ve alan açıldı; `Kredi çektim`
  şimdilik taksitli alınan borç formunu açar (kredi işareti migration onayı
  bekliyor); taksit sayısı panelinde 2–6 ve `Başka` (elle yazılır).

### 6.41 Mobilya takımı incelemesi (panolar 38–40; 27 Kasım 2026 akşam, karar bekliyor)

- **Kaydın adı** `Kaydı düzenle`de değişir (kullanıcı emülatörde gördü; `PUT /api/v1/debts/{id}/name`).
- **Paneller kalın** (kullanıcı): borç-alacak `Ödeme şekli` / `Taksit sayısı` / `İlk taksit` panelleri Tekrarlayanlar'ın parçalarını değil kendi kopyalarını kullanıyor: kutuda 16/700 (ortak `AppChoiceTile` 15/700), soru 16 (14), seçenek kartı 20 köşe ve 16 ad (16 köşe, 15/600), bölüm adı 16 (14/600), özet 14 `titleSmall` ve 16 köşe (14/600, 12 köşe). Öneri (pano 38): Tekrarlayanlar'ın parçaları ortak bileşen olur, borç-alacak panelleri onlarla kurulur; `Başka` kutusu kalem simgeli `Başka sayı`, elle yazılınca `Elle yazıldı · 12 taksit`.
- **Takvim sayfası sade** (pano 39): A kredi kartının taksit ayrıntısı gibi; B (öneri) başlık `Taksitler`, üstte ilerleme (`1 / 6 taksit alındı`, kalan, parçalı çubuk: alınan tarafın renginde, geciken kırmızı), yıllara bölünmüş tarih yapraklı satırlar, arada `Bugün` çizgisi; alınan taksit soluk ve kasasını yazar; satıra dokununca açık taksitte ödeme paneli, alınanda geri alma.
- **İndirim paneli eski** (pano 40): ödeme panelinin dili (kayıt başlığı, `İndirim · kalan ₺5.000`, kişi hapı, gri tutar bloğu, gün satırı). İ2 (öneri) sonucu da yazar: indirim ödeme gibi **en eski açık taksitten** düşer (sunucu `Debt.ApplyDiscount` → `Allocate`), satışın geliri satış gününde azalır.
- **Kararlar ve uygulama (kullanıcı, 27 Kasım gecesi):** paneller Tekrarlayanlar'ın ortak parçalarıyla (`app_choice_parts.dart`); `Kaydı düzenle` sırası `Ödeme şekli → İlk taksit → Taksit sayısı` (kullanıcı önerisi: sayı panelinin özeti son taksidi ilk günden hesaplar; ilk iki satır tek satır), ilk taksit satırında alt yazı yok (ritim hep aylık), bugünden önceki gün seçilemez. Takvim B: başlık `Taksitler`, kapanan taksitte `Alındı` yerine yeşil tik + gün + hesap; tutar üst satırda kalır (kullanıcı). Kartın son satırı: boydan boya çizgi, ortalı siyah yazı, `son taksit` yazılı, ok yazının yanında (başka bir yapay zekânın önerisindeki kart içi başlık alınmadı: uygulamanın bölüm başlığından ayrışırdı). İndirim İ2, kişi hapı yok (panel kişiye zaten ulaşılan iki sayfada açılır: kayıt ve kişi sayfası). Alt boşluk kuralı: düğmenin altı sistem payı (`AppSheetInsets.actionsBottom`).
- Bulunan hata: kayıt sayfası hesap adlarını eklerken kaydın kopyasında adı düşürüyordu; `Kaydı düzenle`de `Ad` boş açılıyordu (düzeltildi, test eklendi).

### 6.42 Genel inceleme (pano 41; 27 Kasım 2026 gece)

- **Uygulandı:** süzgeç boşken ortak `sonuç yok` görünümü ve `Filtreyi temizle` (beş liste; bölüm içi 48/48 dp, kullanıcı: `Kapanan alacaklar` düğmeye yakındı); filtre panelinin altı ve üstü ortak kuralda; `Kaydı iptal et`, `Kişiyi pasife al` ve `Kişiyi sil` onayı düzenle sayfasının üstünde açılır, sayfa yalnız onaylanınca kapanır (önce kapanıyordu).
- **Karar bekliyor (pano 41):** G tek bilgili gri bölüm (G1 kaldır / G2 tek satır, öneri G2); D satış ayrıntısı (D1 `Kayıt` bölümü kalkar, gün ve kategori başlıkta, düğmeler yan yana / D2 ödeme durumu çubuklu tek blok, öneri D2); K1 Kişiler başlığında kişi ekle; N1 not tek satır alan ve kişi sayfasında kartın altında tek satır (bugün not hiçbir yerde görünmüyor).
- Not: ayrıntıdaki `Borcun kapandı; ₺10.400 alacağın var.` cümlesi doğru (kişiye bu satıştan önce ₺2.000 borçluydunuz) ama anlaşılmıyor; D önerisinde `Önceki ₺2.000 borcunuz bu satıştan düşüldü.`
- **Kararlar ve uygulama (kullanıcı, pano 41 üzerine):** boş süzgeçte alt satır kalan alanın dibinde (ekranın altından 40 dp; emülatörde birlikte ayarlandı), blok ana sayfada başlıktan 78 dp, öbür sayfalarda kalan alanda ortalı (1:2); kapananlar ve Aktif olmayan kişiler'de açıklama dipte; Kişiler'de dipte `Aktif olmayan kişiler`. G2 uygulandı. D: yalnız kategori başlığa çıktı, tarih ve karşı taraf kaldı, düğmeler yan yana (ortak ayrıntı paneli İşlemler turunda). K1: `Kişi oluştur` sayfası (başlık `Kişi oluştur`, düğme `Kişiyi oluştur`, uygulamadan önceki bakiye ve not). Not tek satır; kişi sayfasında gösterilmesi ertelendi.
- **Panel başlığı kalktı (kullanıcı, 27 Kasım gece):** `Ne oldu?` (`+`) ve `Diğer işlemler` (kişi sayfası) panellerinde görünen başlık yok; `Alacak tarafı` / `Borç tarafı` başlık görevini görür, ekran okuyucu paneli adıyla duyurur. Kişinin adı eklenmedi (arkadaki kişi sayfası görünüyor).
- **Bulunan eksik:** `İşlem ekle → Borç veya alacak` hâlâ eski `Ne oldu?` listesini (`DebtEntrySheet`, beş satır) açıyor; `+` ile aynı panele bağlanması `Ne oldu?` ve kredi işine girer.

### 6.43 İsim testi (pano 42; 27 Kasım 2026 gece, gerçek API)

Sentetik hesapta 13 seçenek açıklamalı ve açıklamasız yazıldı (`_uretim/isim_testi_veri.py`, cevaplar `isim-testi-veri.json`); ekranlar kendi bileşenleriyle çizildi.

- **Kişinin hesabına gidenler** (satış, alım, borç para, avans, tahsilat, ödeme, silme): açıklama kişi sayfasında açık kalemin ve hareketin, İşlemler'de satırın başlığı; boşsa kişi sayfasında tür adı (`Veresiye satış`), İşlemler'de kişinin adı. Ana listede görünmez.
- **Ayrı kayıtlar** (taksitli satış/alım, kredi, kişisiz): açıklama kaydın adı (ana liste, kayıt sayfası, Planlananlar); boşsa kişinin adı ve ana listede kişinin hesabıyla karışır (`Garanti BBVA · Taksitli borç`, `Okan Kaya · Taksitli alacak`). Kişisiz kayıtta açıklama sunucuda zorunlu (`debt.description_required`).
- **Tutarsızlık (sunucu):** kişili taksitli kaydın ve kredinin açılış hareketi (`debt-opening`) açıklamayı yok sayar: İşlemler'de `Okan Kaya` / `Garanti BBVA`, kişi sayfasında `Borç / alacak açılışı`. Kişisiz faturada (`obligation`) açıklama başlık.
- **Ödemede açıklama başlık oluyor:** `Havale ile`, `İlk taksit elden` satırın adı gibi yazıyor; ödemenin açıklaması ad değil nottur.

Öneriler (karar bekliyor): A1 açılış hareketinin başlığı kaydın adı (sunucu düzeltmesi); A2 ayrı kayıtta `Ad` zorunlu ve formun en üstünde; A3 kişinin hesabına giden satış/alım/borç parada türe göre soru (`Ne sattınız?`, `Ne aldınız?`, `Ne için?`) isteğe bağlı, tutarın altında; A4 tahsilat/ödeme/silmede açıklama not olarak kalır, satırın başlığı tür adı (`Tahsilat`), not alt satırda.

### 6.44 İsim önerileri öncesi / sonrası (panolar 43–44; karar bekliyor)

- **Kişisiz kayıt** yalnız `Alım (Vadeli)` ve taksitli formlarda kişi boş bırakılınca açılır (02-TASARIM K1, §6.4: kişisiz fatura). Hata değil. Taksitli satışın kişisiz açılabilmesi anlamsız; kredi kişisiz açılınca banka adı ada yazılıyor (kullanıcının `İşletme kredisi · Ziraat` kaydı): form işinde taksitli satışta ve kredide kişi zorunlu önerilecek.
- **A1 (hata):** açılış satırının başlığı kişinin adı (`EfFinancialActivityRepository`, `debt-opening` iki yer; taksit ödemesi satırı doğru). Öneri: başlık kaydın adı, kişi alt satırda (sunucu alt satıra kişiyi de yazmalı; yoksa kişi satırdan kaybolur).
- **A2:** ayrı kayıtta `Ad` zorunlu, formun en üstünde.
- **A3:** satış/alım/borç parada tutarın altında türe göre soru (`Ne sattınız?`, `Ne aldınız?`, `Ne için?`), isteğe bağlı.
- **A4:** tahsilat, ödeme ve silmede başlık kişi (İşlemler) ya da tür (kişi sayfası), açıklama alt satırın başında not. Senaryo bulgusu: avans sunucuda tahsilat/ödeme olduğu için avansın açıklaması da (`Düğün paketi kaporası`) nota iner. Arama açıklamada da aradığı için etkilenmez.

### 6.45 Satır kuralı (pano 45; 28 Kasım 2026, karar bekliyor)

Kullanıcı A1–A4 yönünü onayladı; açıklama ödeme, tahsilat, avans ve silmede satıra girmez (yalnız ayrıntı), satış/alım/borç parada kısa cevap başlıktır. Kullanıcı kararları: avans işareti sunucuda tutulur (formdan otomatik, kullanıcı işaretlemez; veritabanı değişikliği serbest); kredi bu kurala göre sonra; Planlananlar alt satırı tek bilgi kalır; kapsam Kişiler'deki gibi küçük simgeyle (dükkân / kişi) uygulama genelinde.

- **Kural:** başlık ad ya da kişi (kişi sayfasında tür); 2. satır `Tür • kişi/hesap/vade`; 3. satır yalnız taksitli, kredi, kişili borç para ve adlı vadeli kayıtta (plan, hesap ya da vade). Kapsam simgesi 2. satırın başında, yalnız kapsamı olan kayıtta ve süzgeç yokken.
- **Taşma ölçüsü (pano 45, `_uretim/satir1_test.dart`):** tutar sağ sütunda kalırsa (V1) 412 dp'de 3, 360 dp'de neredeyse bütün ikinci satırlar kesiliyor. 2. ve 3. satır tutarın altına uzanırsa (V2) 360 dp'de yalnız `Taksitli alım • Beyaz Eşya Mağazası` sığmıyor (ayraçtan bölünür). Öneri V2.
- **Bulgu:** bugün `Borç aldım` satırında ok ters (`Dükkan Kasası → Emre`; para Emre'den geldi). Kuralla ok kalkar.
- **Simgeler:** `event_repeat` Tekrarlayan planın simgesi, taksitli kayıtta da kullanılıyor; el sıkışma hem taksitli açılış hem `Borç silindi`; avans kutusu POS yatışıyla, banknot nakit hesapla, banka binası banka hesabı/vergi ile aynı. Adaylar panoda.

**İkinci tur (pano 46, `_uretim/satir2_test.dart`; kullanıcı: tutarlar hep üste çıkmasın, yalnız gereken satırda; vade satırdan çıkar, ayrıntıda; Planlananlar'da kişi ödeme panelinde; simge seçimi bana bırakıldı).** Dinamik kural: A tutar sağda ortada (alt satır sığıyorsa); B tutar başlığın yanında, alt satır tutarın altına uzanır (A'da sığmıyor ve tutarın altında not yoksa; tam genişlik de yetmezse orada ayraçtan bölünür); C tutarın altında not (komisyon, faiz, masraf) varsa A düzeni, alt satır ayraçtan bölünür. Ölçü: 412 dp'de 23 senaryonun 4'ü B, 360 dp'de çoğu B. Kalan kesilme: transfer yolu (`Dükkan Kasası → İş Bankası`) ayraç taşımadığı için 360'ta kesiliyor; ok da bölme noktası olabilir. Simge seti: halka taksitli plan (içi ne olduğu: etiket, çanta, banka; taksit ödemesinde halka sırası kadar dolu, içi ok), avans `more_time`, borç para `currency_exchange`, silme ikisi `money_off`, el sıkışma yalnız bölümün simgesi; abonelikte hizmet logosu (sunucu akışa `serviceKey` gönderir).

**Üçüncü tur (pano 47, `_uretim/satir3_test.dart`).** Kullanıcı önerisi: alt satır sığmazsa önce tür tek başına, kalanı alt satırda; sığarsa tutar sağda ortada kalsın. Kural olarak: en az satır; eşitlikte tutar yerinde kalır. Test verisinde tetiklenmedi (`Emre (kardeşim) • Dükkan Kasası` 360'ta tutarın yanına ~180 dp ister, ~150 dp var); kısa adlarda tetiklenir. Notlu satırda (faiz, komisyon, masraf) tutar başlık, not ikinci satır hizasında daha düzgün. Simge denemeleri: avans lira + artı/eksi, lira + saat; satış/alım etiket/çanta, ters etiket, etiket + ok.

**Düzeltme (pano 48):** kullanıcının önerisi yanlış anlaşılmıştı. Doğrusu (B3): tür tek başına ikinci satırda tutarın yanında, kalanı üçüncü satırda tam genişlikte (tutarın altına uzanır), tutar ilk iki satırın ortasında. 360 dp'de borç para, kredi ve taksitli alımda devreye giriyor, kesilme yok. Sıra: A (tek satır, tutar yanında) → A2 (alt satırlar tutarın yanına sığıyor) → B (tutar başlıkta, tek alt satır tam genişlikte) → B3 → B+ (ayraçtan bölme); notlu satırda tutar başlık hizasında.

**Dördüncü tur (pano 49, `_uretim/satir4_test.dart`).** Kullanıcı: 412'de de üç bilgili satırda tür ayrı satırda olsun mu? Öneri: üç bilgili satır (tür • kişi • hesap; bugün kredi ve kişili borç para) ekran genişliğinden bağımsız üç satırdır; üçüncü satır tutarın yanına sığarsa tutar üç satırın ortasında (412'de kredi), sığmazsa tutar ilk iki satırın ortasında, üçüncü satır tam genişlikte (412'de borç para, 360'ta ikisi). İki bilgili satır sığmazsa tutar başlıkta, alt satır altında (B) kalır. Büyük yazıda (erişilebilirlik) bugünkü düzen (tutar alta) geçerli. Simge: avans ₺'li para + saat, borç para ₺'li para + dönen ok (hazır `currency_exchange` simgesinde $ var); satış/alım etiket/çanta (kullanıcı onayı).

**Karar (28 Kasım 2026, kullanıcı).** A1–A4 ve satır kuralı kabul:
- Başlık: kaydın adı; yoksa İşlemler'de kişi, kişi sayfasında tür. Alt satır `Tür • kişi • hesap`; başlıkta ya da sayfada olan tekrar yazılmaz. Ödeme, tahsilat, avans ve silmede açıklama satıra girmez (ayrıntıda). Kişiyle ilgili satırda kategori satırda yok (ayrıntıda). Vade satırda yok. Tür adları `Ne oldu?` panelinin adlarıdır.
- Tutar düzeni (sırayla, ilk tutan): A alt satır tutarın yanına sığar → tutar sağda ortada; A2 alt satırlar bölünüp tutarın yanına sığar → tutar ortada; B tutar başlıkta, tek alt satır tam genişlikte; B3 tür tutarın yanında, kalanı tam genişlikte alt satırda, tutar ilk iki satırın ortasında; B+ ayraçtan bölme (ok da bölme noktası). Üç bilgili satır (kredi, kişili borç para) her ekranda üç satır (tür ayrı). Tutarın altında not (faiz, komisyon, masraf) varsa tutar başlık hizasında. Büyük yazıda bugünkü düzen.
- Kapsam: Kişiler'deki dükkân/kişi simgesi alt satırın başında; yalnız kapsamı olan kayıtta ve kapsam süzgeci yokken; uygulama genelinde.
- Simgeler (`Ne oldu?`, İşlemler, kişi sayfası aynı): satış etiket, alım çanta, taksitli halka + etiket/çanta, kredi halka + banka, taksit ödemesi halka (sırası kadar dolu) + ok, tahsilat/ödeme ok, avans ₺'li para + saat, borç para ₺'li para + dönen ok, silme ikisi `money_off`, kişisiz fatura makbuz, abonelik hizmet logosu; el sıkışma yalnız bölümün simgesi.
- Avans işareti sunucuda (formdan otomatik). Kredi bu kurala göre sonra ele alınır. Planlananlar alt satırı tek bilgi (tür); kişi ödeme panelinde.

### 6.46 Kredi (28 Kasım 2026; inceleme, karar bekliyor)

Bugün: `Kredi çektim` taksitli borç formunu açar; sunucuda kayıt `Debt` (kaynak nakit, yön borç, plan taksitli), banka kişidir. Var olanlar: çekilen tutar, toplam geri ödeme ya da taksit tutarı (K17; oran türetilir, kullanıcıdan alınmaz), taksit sayısı, ilk taksit günü (ödemesiz dönem dahil), parayı alan hesap, kapsam, uygulamadan önce ödenmiş taksitler, erken kapama (`Kalanı indirim say`), taksidi kartla ödeme, anapara/faiz ayrımı (faiz gider), ödemenin taksitlere dağılımı (`DebtPaymentAllocation`: hangi taksidi kapattığı bilinir).

Eksikler:
- **Kredi işareti yok:** kayıt kredi mi, bir kişiden alınan taksitli borç mu ayırt edilemez; satır, liste süzgeci (`Tür: Kredi`), Planlananlar (`Kredi taksidi`) ve simge (halka + banka) bunu ister. Öneri: `DebtAgreements.IsCredit` (eski kayıtta boş; uydurulmaz), `Kredi çektim` işaretler.
- **Açılış masrafı yok:** dosya/tahsis ücreti kesilince hesaba çekilen tutardan az para geçer; bugün kullanıcı ya çekilen tutarı yazar (hesap 500 fazla görünür, kasa farkı) ya da net tutarı yazar (borç eksik görünür). Öneri: transfer masrafındaki gibi kaydın parçası `OpeningFee` + gider kategorisi (`Banka masrafı`); hesaba çekilen − masraf geçer, masraf o gün gider; akışta tutarın altında `masraf ₺500`.
- **Formda kredi dili yok:** `Kişi` yerine `Banka` (zorunlu), `Ad` zorunlu (öneri çipleri: İhtiyaç, Taşıt, Konut, İşletme kredisi), `Çekilen tutar`, `Taksit tutarı` ve `Taksit sayısı`, `İlk taksit günü`, `Paranın geçtiği hesap`, `Masraf` (isteğe bağlı); sunucu önizlemesi toplam geri ödemeyi ve `faiz ve masraflar` toplamını gösterir (tutar türetilmez, kullanıcının iki sayısının farkıdır). Form tasarım turunda.
- **Kapsam dışı (ilk sürüm):** eşit olmayan taksit planı (K17), değişken faiz, KMH ve rotatif (hesabın eksi bakiyesi), kredi kartı nakit avansı (kart), sigortanın ayrı kaydı (taksit tutarına dahilse faiz ve masraflar içinde görünür).
- **Taksit ödemesinin sırası:** ödeme taksitlere dağıtıldığı için tek taksidi kapatan ödemede `3. taksit` yazılabilir; birden çok ya da yarım taksitte `Taksit ödemesi`; halka o ödemeyle kapanan taksit sayısı kadar dolu.

### 6.47 Uygulandı (28 Kasım 2026; commit yok)

Önceki tur `d9c5692` ile commit edildi (tam testler temiz). Bu turda §6.45–§6.46
kararları uygulandı; ayrıntı `documentation/financial-activity-api-contract.md`
"Satır kuralının alanları", `debt-api-contract.md` "Kredi, açılış masrafı ve
avans", `design-system.md` "Satır kuralı ve kaydın işareti".

- **Sunucu:** akış satırında `counterpartyName`, `installmentCount`,
  `installmentNumber`, `installmentsClosed`, `serviceKey`, `isAdvance`,
  `isCredit` (sayfa okunduktan sonra eklenir); açılışın başlığı kaydın adı ve
  yönü (A1); migration `AddCreditAndAdvanceMarks` (geliştirme ve
  `BusinessFinanceApiSqlTests` veritabanına uygulandı); kredi işareti ve açılış
  masrafı (hesap, gelir/gider, akış, kategori parçası, kullanım denetimi);
  avans işareti; liste satırında `isCredit`, `sourceType`; yedek v17.
- **İstemci:** `ActivityTile` satır kuralı ve tutar düzeni (A/A2/B/B3/B+),
  kapsam simgesi (İşlemler), `AppRecordMark` ve `activityMark`; `Ne oldu?`
  işaretleri (`DebtActionGlyph`; `Borç silindi` el sıkışma değil); kişi sayfası
  satırı aynı kural ve işaretle (gri kapsül + taraf rozeti); ana listede
  `Tür • kişi` ve halkanın içinde türün simgesi; `Kredi çektim` `isCredit`,
  avans formu `isAdvance` gönderir. Tür adları: `Alacağı sildim` / `Borç
  silindi`, `Avans aldım / verdim`, `Kredi`, `N. taksit`.
- **Kontroller:** `flutter analyze` temiz; ilgili Flutter testleri geçti (425;
  yeni 10); sunucu Domain 417, Application 439 geçti; API borç/akış/yedek
  testleri SQL ile geçti (92 + kredi 3 + yedek). **Bu turun tam koşusu
  yapılmadı** (commit'ten önce).
- **Kalan (backlog 25):** Planlananlar'da `Kredi taksidi`; yedek v17 gidiş-dönüş,
  migration, `MoneyFoundation_*`, Domain red ve `serviceKey` testleri; ayrıntı
  panelinin başlık işareti; formda kredi masrafı alanı ve A2/A3 (form turu).
- **Kullanıcı testi bekliyor:** emülatörde İşlemler (360/412 satırları), kişi
  sayfası, ana liste, `Ne oldu?` simgeleri; yeni bir `Avans verdim` ve `Kredi
  çektim` kaydı (eski kayıtlarda işaret yok).

### 6.48 Yeni kişi paneli ve kredi formu (panolar 50–51; 30 Kasım 2026, karar bekliyor)

Kullanıcı: kişi ekleme paneli iyi değil; eski kayıtlara kredi işareti konmaz, yeni kayıtlarla test edilir. Üreteç `tasarim-onizleme/borc-alacak-2026-11-30/_uretim/kredi1_test.dart`.

- **Yeni kişi (pano 50):** Y1 (öneri) Tekrarlayanlar panellerinin dili: `AppSheetTitle` (`Yeni kişi` + `Adını kontrol edin ve kapsamını seçin.`), adın yanında baş harf, ad düzeltilebilir alan, kapsam iki `AppRadioCard` (`İşletme · Müşteri, tedarikçi, banka, usta`; `Şahsi · Aile, arkadaş, komşu`), `Kişiyi ekle`. Y2 kapsam parçalı düğme. Bugünkü not (`Tür listeyi böler…`) kalkar; ön değer kuralı değişmez.
- **Kredi formu (pano 51):** başlık `Kredi çektim`; `Taksitli` anahtarı ve `Açıklama` yok. Sıra: `Banka` (kişi alanı), `Kredinin adı` + çipler (İhtiyaç, Taşıt, Konut, İşletme), `Kapsam`; `Çekilen para` (tutar, giren hesap, gün); `Geri ödeme` (taksit tutarı ve yardım satırı `Bankanın her ay çekeceği tutar; faiz içindedir.`, taksit sayısı, ilk taksit günü, ön değer bir ay sonra); kart: `Masraf kesildi` (masraf + kategori), `Uygulamadan önce oluştu`; özet (sunucu önizlemesi): hesaba geçen, geri ödenecek, faiz ve masraflar, takvimin ilk üç satırı. Banka seçici bugünkü kişi seçicisi, başlık `Banka`.

**Kullanıcı (50–51):** Yeni kişi **Y1**. Kredi: banka seçicide tüm kişiler çıkıyor, yalnız bankalar nasıl gösterilir; tür çipleri iyi değil; kişi alanı büyük duruyor; `Giren hesap` durumu anlatmıyor. İkinci tur (üreteç `kredi2_test.dart`):
- **Banka seçici (pano 52, B1 öneri):** üstte `Bankalarınız` (kredisi olan ya da adı katalogdaki bir bankayla eşleşen kişiler), altında `Diğer bankalar` (uygulamanın bildiği banka adları; abonelikteki hizmet kataloğu gibi). Katalogdan seçilen banka kişi olarak eklenir, kapsamı `İşletme`. Arama bankaları ve kişileri birlikte süzer; hiçbiri değilse `“…” ekle` → Yeni kişi (Y1).
- **Kredi formu (pano 53):** T1 (öneri) `Kredi türü` dört kutu (İhtiyaç, Taşıt, Konut, İşletme); seçilince ad `<Tür> kredisi` olarak dolar (değiştirilebilir) ve kapsam türden gelir (İşletme → İşletme, diğerleri → Şahsi; çiple değiştirilebilir, `Kredi türünden geldi; değiştirebilirsiniz.`). T2 tür açılır alan. Banka alanı öbür alanlarla aynı boyda (24 dp baş harf, `AppSizes.infoCapsule`). `Giren hesap` → `Paranın yattığı hesap`.

**Kullanıcı (52–53):** B1 ve T1 kabul; kutular çok büyük, kapsam kötü; kişi alanı 56 dp'den yüksek. Ölçüm: formdaki kişi alanı 80 dp (öbür alanlar 56); içindeki 40 dp daire tek başına alanı 72'ye çıkarıyor. Üçüncü tur (pano 54, `kredi3_test.dart`): tür kutuları alan boyunda (56; uygulamada yeni ad `AppSizes.fieldHeight`), simge 20, ad 12; üst etiket parçalı düğmeninki (13 soluk); kapsam `Kişi oluştur`daki açılır alan, altında `Kredi türünden geldi`; banka alanında 24 dp baş harf (alan 56). Banka listesi (B1) yalnız `Kredi çektim`te; öbür seçicilerde eklenmiş bankalar sıradan kişi gibi görünür.

**Karar ve uygulama (30 Kasım 2026, kullanıcı):** Y1, B1, T1 (alan boyunda), kişi alanı 56 dp bütün formlarda, `Borç aldım` açıklaması `Bir kişiden aldığım para`. Banka listesi yalnız `Kredi çektim`te; eklenmiş bankalar öbür seçicilerde sıradan kişi. **Kapsam türden yalnız İşletme (İşletme) ve Konut (Şahsi) için gelir; İhtiyaç ve Taşıt iki kapsamda da olabilir, kullanıcı seçer** (kullanıcı: diğerleri hem işletme hem şahsi olabilir). Özet bölümü kayıt sayfasının `Taksitler` kartının diliyle yeniden kuruldu (üç sayı + gün yapraklı ilk üç taksit + `N taksit daha`; kullanıcı: "daha iyi yapılabiliyorsa uygula"). Sunucu: önizleme `principal` ve `openingFee` alır, `netToAccount` ve `interestAndFees` döner. Kod: `CreditEntryFormView`, `CreditKindTiles`, `CreditPreviewCard`, `DebtPersonField`, `PersonInitials.small`, `bank_catalog.dart`, `AppSizes.fieldHeight`, `AppTextSizes.glyphRatio`. Commit yok.

**Dördüncü tur (30 Kasım 2026, kullanıcı, emülatör):** banka/kişi alanı hesap alanının ölçüsüne getirildi (32 dp baş harf `AppSizes.fieldMark`, ad 15/600; alan yine 56 dp; kullanıcı: logo öbür logolu satırlardan küçük). `Enpara.com` → `Enpara`. Kapsamın ön değeri: İhtiyaç ve Konut Şahsi (bankanın bireysel ürünleri), İşletme İşletme, Taşıt'ta kullanıcı seçer; `Kredi türünden geldi` satırı kalktı (kullanıcı: alan hemen altta, açıklama gereksiz). Taksit tutarı: boşken etiket `Taksit tutarı (faiz dahil)`, yazılınca `Taksit tutarı`; yardım satırı kalktı (kullanıcı önerisi). Özet "çok beyaz" bulundu: kaydedilince açılacak kayıt sayfasının diliyle yeniden kuruldu (`DebtSummaryCard`: halka + banka, `Geri ödenecek · N taksit`, büyük tutar, gri bölümde `Hesaba geçen` / `Faiz ve masraflar`; altında `Taksitler` kartı). `İşlem ekle → Borç veya alacak` borç-alacağın `Ne oldu?` paneline bağlandı; `Kimden?`/`Kime?` paneline arama ve `Diğer kişiler` geldi (kullanıcı: tam sayfa açılıyor, arama yok). Banka logoları kullanıcıya soruldu (karar bekliyor).

### 6.49 Satış, alım ve borç para formları (pano 55; 30 Kasım 2026, karar bekliyor)

Kredi formunun diliyle: kişi alanı (hesap alanının ölçüsü), türe göre soru, `Tutar` bölümü (tutar, borç parada hesap, gün, vade), seçenek kartı (peşin, taksitli, uygulamadan önce), taksitlide kayıt sayfası dilinde özet; `Açıklama` alanı kalkar. Çelişki: A2 (ayrı kayıtta ad zorunlu, en üstte) ile A3 (kişinin hesabında soru isteğe bağlı, tutarın altında) tek alanda birleşmeli — taksitli açılınca aynı kayıt ayrı kayda döner. **F1 (öneri):** soru kişinin hemen altında, taksitlide zorunlu. **F2:** A3 yazıldığı gibi tutarın altında. Üreteç `_uretim/formlar1_test.dart`.

Aynı tur (uygulandı, commit yok): sayfa geçişi Android'de `FadeForwards`; `İşlem ekle → Kart ödemesi` kartın ödeme panelini, `→ Tekrarlayan plan` `Ne eklemek istiyorsunuz?` panelini açar; banka logoları (App Store simgeleri, `assets/banks/`) kişinin işaretinde.

**Karar ve uygulama (30 Kasım 2026 gece, kullanıcı):** F1 kabul; uygulandı (soru kişinin altında, ayrı kayıtta zorunlu; `Tutar` bölümü; `Paranın çıktığı / yattığı hesap`; taksitlide özet). Kullanıcı: özetteki iki ayrı kart yerine tek bütün kart — `DebtSummaryCard`'a satırlar eklendi, gri bant ayırıcı; kredi formu ve taksitli kayıt aynı özeti kullanır. Kart ödemesi kısayolu: kullanıcı uyarının geçmediğini, tekrar tekrar dokunulabildiğini ve "karta dokunun"un anlaşılmadığını söyledi; ana sayfaya atmak yerine tek kartta doğrudan panel, birden çok kartta `Hangi kartı ödüyorsunuz?` paneli, bir kez. `Ne eklemek istiyorsunuz?` panelinin ölçüsü pano tur-3/04a'ya getirildi (fark 25 Kasım'daki ilk uygulamadan geliyordu, bu turda dokunulmamıştı).

**Kullanıcı (30 Kasım 2026 gece):** taksitli formun başlığı `Taksitli satış` / `Taksitli alım` (önce `Veresiye satış` kalıyordu); §6.44'teki öneri onaylandı: taksitli satışta kişi zorunlu (kredide banka zaten zorunlu).
