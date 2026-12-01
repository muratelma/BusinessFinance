# Yapılacaklar

Konuşma sırasında biriken, henüz bir aşama belgesine bağlanmamış işler.
Sıra buradan takip edilir; bir iş alındığında **Alındı**, bitince satır
silinip ilgili aşama belgesine/commit'e geçer.

Bu dosya bir aşama belgesi değildir: kapsamı kullanıcı onaylamadan buradaki
hiçbir madde uygulanmaz. Aktif aşama `stages/README.md` tablosundadır.

## Devralınan açık işler

Kod tabanıyla birlikte gelen, kapanmamış işler. Hepsi önceki repoda kayda
geçmişti; buraya taşındılar çünkü hâlâ geçerliler.

| # | İş | Kaynak | Durum |
|---|---|---|---|
| 4 | **Fiş okumada veri sınırı kararı** — hangi belgenin hangi katmana gönderileceği kararı bilinçli olarak ertelenmişti. Gerçek ve değerli belgeye geçmeden önce alınmalı ve ADR 0011'e işlenmeli | devralınan | Açık |
| 9 | **AGP 9'a çıkma** — bugün `settings.gradle.kts` AGP 8.13.0'a sabit. Flutter 3.44 şablonunun varsayılanı 9.0.1 ama AGP 9 kendi Kotlin desteğini getiriyor ve kendi KGP'sini uygulayan `share_plus` derlenmiyor (12.0.2 ve 13.3.0'da aynı). Eklenti yetiştiğinde sabit kaldırılır | Aşama 06.1 Grup 2 | Kabul edildi, gerekçesi yazılı |
| 10 | **Flutter major yükseltmeleri** — `flutter_secure_storage` 11, `share_plus` 13, `go_router` 18, `win32` 6. Hiçbirini bilinen bir zafiyet sürüklemiyor; `flutter_secure_storage` 11 `compileSdk 37` istiyor ve o da AGP 9'a bağlı (madde 9). Kısıt içi 14 paket yükseltildi | Aşama 06.1 Grup 2 | Kabul edildi, gerekçesi yazılı |
| 12 | **`Kasa` sekmesinde iki yüzen düğme çakışıyor** — `POS tahsilatları` sekmesindeki `Tahsilat` düğmesi ortadaki `İşlem ekle` düğmesinin üstüne biniyor ve alttaki kartın bir kısmını örtüyor. Davranış doğru, yerleşim değil | Aşama 06.1 kabul turu | **Kapandı (1 Aralık 2026)**: Kasa K2'de sayfa yeniden kuruldu; yüzen `Tahsilat` düğmesi yok, tahsilat `Bankadan gelecek` kartının eylem satırında |
| 11 | **xunit 2.9.3 `Legacy` işaretli** — alternatifi `xunit.v3`. Zafiyet değil, yalnız kullanımdan kaldırma uyarısı; paket ürüne girmiyor, yalnız test projelerinde. 1057 testin taşınması davranış riski taşır ve güvenlik kazancı yok | Aşama 06.1 Grup 2 | Kabul edildi, gerekçesi yazılı |

## Konuşmada çıkan açık işler

| # | İş | Kaynak | Durum |
|---|---|---|---|
| 13 | **İşlem adlarının gözden geçirilmesi** — `Cari ödeme`, `Cari tahsilat`, `Borç ödemesi`, `Alacak tahsilatı`, `Kart ödemesi`, `Yükümlülük ödemesi` gibi adlar değişebilir (kullanıcı, 12 Ekim 2026). Bugün `Borç ödemesi` hem borç taksidini hem yükümlülüğün ödenmesini, `Alacak tahsilatı` hem alacak taksidini hem alacağın tahsilini adlandırıyor; hesap sayfasının menüsünde ayrı satır olacaklarsa ayrışmaları gerekir. Adlar tek yerde durur (`ActivityKind.label` / `kindLabel`); değişiklik orada yapılır, sayfalar kopyalamaz. **12 Ekim'de yapılan:** taksit adları (`Borç taksidi ödemesi`, `Alacak taksidi tahsilatı`), yönden okunan cari borçlandırma, etkiden okunan gelir/gider. **Kalan:** (a) `Yükümlülükler` sayfasının adı ve formundaki kelimeler; adaylar `Faturalar` (faturasız borcu dışlıyor), `Tek seferlik borç ve alacaklar` (çok uzun), `Ödeme ve tahsilat takibi`; `Borç ve alacaklar` ile tek sayfada birleşme de bir seçenek. (b) Nakit borcun doğuşu: `Alınan borç` / `Verilen borç` (sunucu borç açılışında yönü göndermeli). (c) Kişi sayfasındaki `Bekleyen faturalar` ve gün sonundaki `Alacak faturası` (a) ile birlikte gözden geçirilir | Aşama 06.3 Grup 8 §3, hesap sayfası kararları | Kısmen yapıldı |
| 14 | **Planlananlar'da `Tek seferlik` seçeneği** — "gelecek ay 20'sinde bir kez 5.000 ödeyeceğim" demenin görünür bir yolu yok. Kayıt ileri güne yazılamadığı için (İT2) bugün tek yol tekrar sınırı 1 olan bir tekrarlayan plandır; çalışır ama dolaylıdır. `Yükümlülükler` karşılığı değildir: o, bugünden doğmuş bir borcu belge gününde tanır. Mevcut plan altyapısıyla yapılabilir görünüyor (sıklık listesinde `Tek seferlik`, sunucuda tekrar sınırı 1); form yerleşimi brifle tasarlanır. İleri tarihli transferin plan yolu olmaması ayrı ve bilerek kabul edilmiş bir sınırdır (İT8) | Aşama 06.3 Grup 8 §3, İT9 | Açık |
| 15 | **Bekleyen kalemi atlamak** — ödenmeyecek bir tekrarlayan kalemi listeden kaldırmanın yolu yok: kalem ya gerçekleşir ya da sonsuza kadar `Gecikmiş` durur. Çalışan planda bütün planı duraklatmak öbür kalemleri de gizler; biten planda (sınırına ya da bitiş tarihine ulaşmış) duraklatma da yoktur ve gerçekleşmiş geçmişi olan plan silinemez. Öneri: kalemde `Bu kalemi atla` (iptal edilmiş kalem; para üretmez, geçmişte görünür). Karar ve tasarım bekliyor (13 Ekim 2026, gerçek API kontrolünde çıktı) |
| 16 | **İade fişi yolu parayı yanlış güne ve hesaba yazıyor** — `_recordRefund` (`app_router.dart`) önce eşleşen gideri iptal ediyor, kısmi iadede kalanı **özgün günle** yeni bir gider formunda öneriyor. (a) Form bırakılırsa iptal kalır, kalan gider hiç yazılmaz. (b) İadenin parasının geldiği gün ve hesap yazılmıyor: 1 Ekim'de A'dan çıkan 10.000, 9.000 olarak yeniden yazılıyor; B'ye 28 Ekim'de gelen 1.000 hiçbir yerde yok. Ayrıca `EfReceiptRefundLookup` yalnız giderleri arıyor; cari alım, borç ve kart harcaması aranmıyor. Doğru yol cari/borç yapısının K13'ü: bedel düzeltmesi + gerçek gününde para iadesi | Dış göz 16 Ekim 2026 (Codex), `research/cari-borc-alacak/YAPI-ONERISI-2-2026-10-14.md` §7 | **16a yapıldı** (16 Ekim 2026; eski harcama formun kaydında iptal edilir, form bırakılınca hiçbir şey değişmez). **16b açık:** ADR 0021 dalga 3 |
| 17 | **Arayüz metinlerinin Türkçe gözden geçirilmesi** — açıklamalar ve bazı başlıklar çeviri kokuyor (kullanıcı, 11 Kasım 2026). Sebep metinlerin ekran ekran, kod yazılırken, bağlamdan kopuk yazılması. Plan üç adım: **(1) Liste:** bir betik bütün metinleri (başlık, açıklama, düğme, hata mesajı) durdukları ekranla birlikte tek tabloya döker; sonraki adımlar buna dayanır. **(2) Sözlük ve üslup kuralı:** hangi kelime kullanılır (kayıt / veri, hesap / kasa), hitap, cümle uzunluğu; örnek olarak kullanıcının beğendiği Türkçe uygulamaların (banka, cüzdan) metinleri alınır; kelime kararları kullanıcınındır. **(3) Ekran ekran yeniden yazım:** her metin için eski → önerilen → gerekçe tablosu; metin çevrilerek değil "kullanıcı bu ekranda ne yapıyor" sorusundan Türkçe yazılır; kullanıcı işaretler, onaylananlar topluca uygulanır. Tablo dosya olduğu için ikinci görüşe (başka bir model ya da insan) verilebilir; yayından önce Türkçe yazan bir editörün okuması en güvenilir son kontroldür. Tam otomasyon önerilmedi (metnin doğruluğunu kural değil kulak söyler); en fazla sözlükte yasaklanan kelimeleri yakalayan bir test eklenebilir. Birkaç oturum sürer; madde 13 (işlem adları) bununla birlikte ele alınır | Kullanıcı, 11 Kasım 2026 (taşma denetimi sırasında) | Açık — ileride |

| 18 | **Panelde klavye eylem satırını örtüyor** — `AppFormSheet` gövdesi klavye kadar pay bırakıyor ama `Vazgeç` / `Kaydet` satırı ekranın altında kalıyor; Pixel 8'de tutarı yazdıktan sonra `Kaydet`e basmak için önce klavyeyi kapatmak gerekiyor (bütün form panelleri). Panelin eylem satırı klavyenin üstüne çıkmalı mı, karar ve deneme bekliyor | Borç-alacak Faz 6 emülatör denetimi, 23 Kasım 2026 | Açık |
| 19 | **İşlemler'in toplu düzenlemesi** (kullanıcı, 27 Kasım 2026; toplu yapılacak): (a) Tekrarlayan ve abonelik kayıtlarının satırları yeni işaretleri (hizmet logosu, kendi eklenen hizmetin baş harfi, kategori simgesi) değil eski simgeleri gösteriyor. (b) Süzgeç bölümü yeniden düzenlenecek (çipler, `38 planlanan işlem` bandı; bandın köşesi hap biçimli arama ve çiplerle uyumsuz). (c) Tahsilat gibi bazı ödemelerin İşlemler'de görünmediği daha önce fark edilmiş ve kural yazılmıştı; o kaydın yeri bu notu yazarken bulunamadı. İşin ilk adımı kaydı bulmak (`stages/06.3-butunsel-duzenleme.md`, `stages/06.3-borc-alacak/`, `research/DEVIR-*`), bulunamazsa kullanıcıya sormak. Tasarım pano yöntemiyle | Kullanıcı, 27 Kasım 2026 | Açık |
| 20 | **En alttaki boşlukların teste bağlanması** — 27 Kasım gecesi panellerin kuralı kondu (`AppSheetInsets.actionsBottom`: düğmenin altı sistem payı; telefon testine kadar); kalan: mimari test, sayfaların altı ve iPhone. Önceki not: panellerin ve sayfaların en alt boşluğu (eylem satırının altı, `Vazgeç`in altı, sistem çubuğu payı) en iyi hâli bulunup bir mimari teste bağlanacak; bugün `AppSheetInsets.actions` (20 dp) ve `textActionBottom` (16 dp) var, ekranların onları kullandığını denetleyen test yok. iPhone turunda özellikle bakılacak | Kullanıcı, 27 Kasım 2026 | Açık |
| 21 | **Tekrarlayanlar'da `Tümü`nün yeri** — kişi ve kayıt sayfalarında (borç-alacak) bölüm başlığının sağında tarih (`Bugün 27 Kasım`) durur, gizli kalanlar kartın son satırında söylenir (`2 taksit daha · son taksit 15 Mart 2027 ›`; pano `tasarim-onizleme/borc-alacak-2026-11-27/30` Y1). Tekrarlayanlar'ın plan ayrıntısında `Geçmiş ödemeler` bugün başlığın sağında `Tümü ›` taşıyor; aynı kalıba geçirilecek (`5 ödeme daha ›`), başlığın sağına tarih gelecek | Kullanıcı, 27 Kasım 2026 | Açık — ileride |
| 22 | **Borç-alacak seçeneklerinin ve satırlarının yazıları** — `Ne oldu?` ve `Diğer işlemler` panellerindeki ad ve alt yazılar (`Borç verdim · Geri alacağım`, `Avans aldım · Satıştan düşülecek`, `Alacağı sildim · Beklemiyorum`, `Kredi çektim · Bankadan, taksitle`…), kişi sayfasındaki kutuların alt yazıları ve Planlananlar'daki borç-alacak türlerinin adları (`Alacak taksidi`, `Kişiden tahsilat`, `Ödenecek`…) ayrıntılı incelenecek. Şimdilik 360 dp'de hiçbir satırı taşırmayan en kısa ve anlaşılır hâlleri uygulanır; Planlananlar satırları değişmez, ayrıntı açılan paneldedir (`05-EKRAN-TASARIMI.md` §6.38–§6.40). Madde 13 ve 17 ile birlikte ele alınabilir | Kullanıcı, 27 Kasım 2026 | Açık — ileride |
| 23 | **İşlemler'deki ortak ayrıntı paneli** — kişinin satış/alım ayrıntısında `Kayıt` bölümü kısaltıldı (kategori başlıkta, düğmeler yan yana; pano 41 D1/D2 önerileri: `Kayıt` bölümünün tamamen kalkması, ödeme durumunun çubuklu tek blok olması). Kullanıcı: ortak panel olduğu için şimdilik girişilmesin; İşlemler turunda bütün ayrıntı panelleri birlikte değerlendirilecek (madde 19 ile) | Kullanıcı, 27 Kasım 2026 | Açık — İşlemler turunda |
| 24 | **Kişinin notunun gösterilmesi** — not `Kişiyi düzenle` ve `Kişi oluştur`da yazılıyor ama hiçbir yerde gösterilmiyor; öneri (pano 41 N1) kişi sayfasında özet kartının altında tek satır, dokununca düzenle. Kullanıcı: satır taşarsa kötü görünür, şimdilik es geçildi | Kullanıcı, 27 Kasım 2026 | Açık — ileride |
| 25 | **Satır kuralının kalanları** — Planlananlar'da kredinin taksidi `Kredi taksidi` yazmıyor (planlanan projeksiyon kredi işaretini taşımıyor); yedek v17 kredi/avans gidiş-dönüş testi, `AddCreditAndAdvanceMarks` migration testi, `MoneyFoundation_*`'a kredi masrafı, Domain `MarkAsCredit` red durumları ve abonelik logosu API testi yazılmadı; kişi sayfasındaki taksitli kayıt satırında halkanın dolu payı; İşlemler ayrıntı panelinin başlığı yeni işareti kullanmıyor (`AppIconCapsule`) (`05-EKRAN-TASARIMI.md` §6.47) | Claude, 28 Kasım 2026 | **Kapandı (30 Kasım 2026)**: `Kredi taksidi` (planlanan satırda `isCredit`), yedek v17 gidiş-dönüş, migration testi, `MoneyFoundation_*` kredi masrafı, Domain red durumları, `serviceKey` API testi, ayrıntı panelinin işareti. Kişi sayfasındaki halkanın dolu payı bilinen sınır olarak kalır (`DEVIR-2026-11-29` §4) |
| 26 | **Özet ve İşlemler'in boş hâlleri** — Kasa'da tasarlanan dille (`tasarim-onizleme/kasa-2026-11-30/40` ve `42`): neye benzeyeceğini gösteren soluk örnek önizleme, kısa cümle, hemen altında bugünün işi; sıfır yazılmaz, boş liste yerine olumlu ya da açıklayan tek kart. Özet'in ilk günü ve İşlemler'in boş/sonuçsuz hâlleri bu dille yeniden tasarlanacak | Kullanıcı, 1 Aralık 2026 | Açık — ileride |
| 27 | **Uygulama genelinde Apple renkleri** — Kasa panolarında kabul edilen zemin ve kart (açık `#F2F2F7` / `#FFFFFF` kenarsız, koyu `#000000` / `#1C1C1E`; pano 11). `AppSurfaces` değerleri değişir, bütün sayfaları etkiler; Kasa kodlanırken mi önce mi yapılacağı ayrı karar | Kullanıcı, 30 Kasım 2026 | Açık — Kasa koduyla birlikte konuşulacak |
| 28 | **Planlananlar'a hesap filtresi** — "Garanti hesabımdan bu ay ne çıkacak?"; sunucuda planlanan okumasına `accountId`. Kasa'daki "Kasada bu hafta" kalkınca Kasa'ya bağlı değil | Claude, 30 Kasım 2026 | **Kapandı (1 Aralık 2026)**: aralık okumasına `sourceId` (hesap ya da kart), filtre panelinde `Hesap` bölümü, etiket tür ile birlikte |

## Notlar (iş değil, kayıt)

- **`Msg 8624`** — `BudgetTransactions` / `CreditCardCharges` üzerinden tek
  satır `DELETE`, cascade grafiği karmaşık olduğu için sorgu planı
  üretilemeden düşüyor. Uygulamayı etkilemiyor: hareket silinmiyor, iptal
  ediliyor. Şema sadeleşirse kendiliğinden düzelir.

## Aşamaya bağlananlar

Konuşmada çıkan ve artık bir aşama belgesine bağlanmış işler; burada iş olarak
durmuyorlar, izleri kayıt olsun diye yazılı:

- Ödenmemiş faturanın tekrarlayan plan olmaya zorlanması → Aşama 03
- Varsayılan kategori setinin ev bütçesi olması → Aşama 01
- `İşlem ekle` menüsünün taşması → Aşama 04
- Ana sekme yapısının işletme kullanıcısına göre kurulmamış olması → Aşama 04
- "Kredi kartı" kelimesinin POS ile ters anlam taşıması → Aşama 04
- Fazla ödenmiş kart bakiyesi (madde 1) → Aşama 06
- Bütçe ekranı iyileştirmeleri (madde 2) → Aşama 06
- Fiş/dekont akışının cihaz kabul turu (madde 3) → Aşama 06
- Varsayılan kapsamın uygulamadan ayarlanamaması (madde 5) → Aşama 06
- Fiş okumada veri sınırı kararı (madde 4) → Aşama 07'nin **açılış kararı**
- Cari, yükümlülük ve borç/alacak sayfalarına (Aşama 06.3) devredilenler
  (kullanıcı, 14 Ekim 2026): işlem ayrıntısında **vade** yok (vadeli alım ve
  satış, ödenmemiş fatura; sunucu akışta göndermiyor); ayrıntı `Borcun` /
  `Alacağın`, kişinin kartı `Sizin borcunuz` / `Size borcu` diyor (hitap
  farkı); vadeli alımın borcu normal giderle ödenirse aynı mal iki kez gider
  sayılır (doğru yol cari ödemedir; ekranın buna yöneltmesi tasarım konusu)

Madde 6, 7 ve 8 **kapandı** (Aşama 06 Grup 8, 28 Ağustos 2026): sunucunun
İngilizce hata metni artık ekrana düşmüyor (üç katmanlı istemci sözlüğü + nötr
yedek), taksit akışındaki kartsız ekran boş durumunu çiziyor ve fiş okuma
belgede yazan KDV'yi öneriyor (analiz sözleşmesine `vat` alanı eklendi).

Madde 3 **kapandı** (Aşama 06 Grup 6, 27 Ağustos 2026): fiş/dekont akışının
altı yolu Pixel 8'de koşuldu; turda çıkan iki kusur düzeltildi, üçü bu tabloya
6, 7 ve 8. madde olarak yazıldı. Madde 5 **kapandı** (Aşama 06 Grup 4, 27 Ağustos 2026): varsayılan kapsam artık
hesap, kart ve kategori formundan ayarlanıyor. Madde 1 **kapandı** (Aşama 06
Grup 5, 27 Ağustos 2026): kart borcu kırpılmıyor, alacaklı bakiye net varlığa
giriyor. Madde 2 **kapandı** (Aşama 06 Grup 7, 27 Ağustos 2026): kapsamı belirsiz
kayıt önce on maddelik bir öneri listesine döndü, liste kullanıcıyla onaylandı ve
maddelerin hepsi uygulandı. Kalan maddeler tabloda **Durum** sütunuyla birlikte duruyor; aşamaya
bağlanmak alınmak değildir.

## Park edilenler (bu tur değil)

- Gerçek portföy takibi (Borsa/Kripto varlık sınıfı olarak — kategori olarak
  değil; gerekçe `EfCategoryRepository.Defaults` doc yorumunda).
- Harf aralığı (1 Ekim 2026): temada aralığı yazılmamış altı stil (bölüm ve
  satır başlığı, gövde, yardımcı metin, buton) Material 3'ün varsayılan
  aralığını alıyor; tasarım sisteminde bunlar sıfır ve aynı cümle tasarımda
  tek satıra sığarken uygulamada alt satıra kayabiliyor. Vergi takibi'nde
  denendi, kullanıcı fark görmedi ve erteledi. Yapılırsa değer
  `AppTypography.textTheme` ölçeğine yazılır; bütün uygulamayı etkiler.
