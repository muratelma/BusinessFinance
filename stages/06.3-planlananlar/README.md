# Planlananlar, tekrarlayanlar ve abonelikler — giriş kapısı

Aşama 06.3'ün çalışma klasörü. Bu konuda oturum buradan başlar. Tasarım
kararlarının kaynağı Codex'in çalışma belgesidir:
`design/planlananlar/README.md` (17–21 Kasım 2026; panolar
`tasarim-onizleme/planlananlar-*`). O belge tasarım geçmişidir; uygulama
durumu, sıra ve günlük burada tutulur.

İşleyiş kullanıcı tarafından Claude Code'a bırakıldı (22 Kasım 2026).

## Birlikte test (bekliyor; 23 Kasım 2026 kullanıcı kararı)

22 Kasım'ın işi **kullanıcıyla birlikte test edilecek**: `KABUL.md` Aşama 1–6
emülatörde denenir, her ekran panosuyla yan yana konur, kararlar (aşağıdaki S
tablosu) gözden geçirilir. Test sırası ve pano–ekran eşlemesi:
`research/DEVIR-2026-11-22.md`.

**23 Kasım:** test **kaldırılmadı, ertelendi**. Kullanıcı önce borç-alacakta
biraz ilerlemek istiyor; test borç-alacakta bir noktaya gelindiğinde yapılır.
**Akşam kararı:** sonraki oturumda borç-alacağın Faz 8'i bitince bu test
yapılır, ardından borç-alacak aynı şekilde test edilir
(`research/DEVIR-2026-11-23.md`).
Kullanıcı 22 Kasım'daki emülatör gezintisinde tasarım sorunları gördü; bu yüzden
test gerekli. O zamana kadar bu klasördeki kararlar (S2, S10, S19, S26,
kategori karşılaştırması) ve açık kalanlar (S22, S23) olduğu gibi bekler.

## Sınırlar

- Borç-alacak satırlarının anlamı değişmez (`stages/06.3-borc-alacak/README.md`
  "Codex çalışması" maddesi): `debt-installment`, `receivable-installment`,
  `payable-obligation`, `receivable-obligation`, `counterparty-*-due` türleri,
  eylemleri ve hedefleri; `includeCounterpartyDues` bayrağı. Bu satırların
  ekrandaki eylemi borç-alacak Faz 5–7'de bağlanır.
- Özet'teki Yaklaşanlar kartı (21–22 Kasım teslimi) bu işin dışında kalır;
  yalnız Planlananlar'a geçişleri korunur.

## Fazlar

| Faz | İş | Durum |
|---|---|---|
| A1 | Sunucu: özel tarih aralığı, dönem özeti (ödenecek / beklenen giriş / karta yansıyacak, tutarı belirsiz sayısı), seçimden önce gecikenler, tür seçimi | Bitti (22 Kasım) |
| A2 | Flutter: Planlananlar listesi (04 pano), filtre paneli ve takvim (18), boş durumlar (06), yenileme uyarısı (18-01), bilinmeyen türün atlanması | Bitti (22 Kasım); emülatör kabulü bekliyor |
| A3 | Flutter: satırdan ilgili ödeme paneline (dönem, ekstre, vergi, taksit planı) | Bitti (22 Kasım); `…görüntüle` bağlantıları B2 ile |
| B1 | Tekrarlayanlar listesi (09/11 pano, arama, ilk kullanım) | Bitti (22 Kasım); `Abonelikler ›` C ile |
| B2 | Plan ayrıntısı tam sayfa (07 pano): açık vadeler, son iki ödeme, Duraklat/Sürdür, Sil | Bitti (22 Kasım); Düzenle B3 ile, ödeme takvimi sonra |
| B3 | Sunucu: D1 dönemden itibaren tutar, D2 planı sona erdir; Düzenle ve Sona erdir ekranları | Bitti (22 Kasım) |
| C | Abonelikler ve ücretsiz deneme (katalog, form, hatırlatma, teyit) | **Sürüyor (24 Kasım akşam):** sunucu, göçler, yedek v15, Flutter ekranları yazıldı, commit edilmedi; deneme bildirimi ve Planlananlar'daki deneme satırı kalan. Ayrıntı ve sıradaki adımlar `research/DEVIR-2026-11-26.md` |

Sıra: A → B → borç-alacak Faz 4–7 → C. Gerekçe: borç-alacak ekranları A'nın
Planlananlar yapısına bağlı; C yeni bir veri modeli ister ve ötekileri
beklemez.

## Kabul edilmiş davranış (kısa)

- Seçim başlangıcı ve sonu dahil, vadesi seçimdeki açık kayıtlar ana listededir.
  Gecikme bugüne göre belirlenir. Hem seçim başlangıcından hem bugünden önce
  vadesi geçmiş açık kayıtlar `15 Aralık'tan önce gecikenler` gibi tarihli,
  açılır satırdadır ve dönem toplamına girmez (19 Kasım kararı).
- Dönem toplamları ayrıdır: ödenecek, beklenen giriş, karta yansıyacak; yalnız
  ilgili kayıt varsa görünür. Tutarı bilinmeyen ödeme sayıyla belirtilir.
  Toplamlar birbirinden düşülmez.
- Satırın tamamı ve kısa eylem aynı hedefi açar; tek dokunuş mali kaydı
  onaylamaz.

## Kabul

Senin deneyeceğin yerler aşama aşama `KABUL.md`'de.

## Kararlar ve panolardan ayrılan yerler

Her satır: panoda ya da önceki kararda ne yazıyordu, ne yapıldı, neden.
`Soru` sütunu dolu olanlar senin onayını bekler.

| # | Yer | Panoda / önce | Yapılan | Neden | Soru |
|---|---|---|---|---|---|
| S1 | Planlananlar satırı | Tutar siyah (04) | Aynen: tutar renksiz, paranın yönü alttaki etki satırında | Pano öyle; renk Özet'te kalır | — |
| S2 | Gecikenler satırı | `Geciken ödemeler · 8 Aralık öncesi` | `N geciken kayıt · 8 Aralık öncesi`; tutar yalnız ödemelerin toplamı | Seçimden önce gecikenler tahsilat da içerebiliyor; "ödemeler" yanlış olurdu | Başlık uygun mu? |
| S3 | Tutarı belli olmayan vergi | `Tutar bekliyor` (04) | Satırda `Tutar bekliyor`; dönem kartında `Tutarı eksik: N ödeme` | Uygulamanın genel metni (`Tutar ödemede girilecek`) satırı iki satıra bölüyordu | — |
| S4 | Gün başlığı | Yalnız tarih (04) | Tarih + soluk gün adı (`25 Kasım Çarşamba`) + `Bugün` / `Gecikmiş` | İşlemler'in gün başlığıyla tutarlı; vadeyi haftaya yerleştirmek kolay | — |
| S5 | Kısa eylem | Mavi (04) | Mavi (uygulamanın nötr mavisi) ve `›` | İlk denemede siyahtı, dokunulabilir olduğu anlaşılmıyordu | — |
| S6 | Kaynak yazımı | `İşletme hesabından ödenecek` | `Garanti Vadesiz · Hesaptan ödenecek` | Hesap adına Türkçe ek eklemek (`Kasasından`, `kartına`) birçok adda yanlış çıkıyor | — |
| S7 | Eylemsiz satır | — | Kişinin vadesi ve eski yükümlülükte alt satır ve eylem yok | Borç-alacak ekranları bağlanana kadar ödeme yolu yok; çalışmayan eylem gösterilmez (19 Kasım kararı) | — |
| S8 | Kapsam seçimi | `Hepsi ⌄` dönem kartında (04) | Aynen; açılır menü uygulamanın genel kapsamını değiştirir | 20 Kasım kararı | — |
| S9 | Tür menüsü | 7 tür (18-02) | Tüm türler, Tekrarlayan, Kart ekstresi, Kart taksidi, Borç ödemesi, Alacak tahsilatı, Vergi; tür sunucuda süzülür | Liste ile toplam aynı seçimden gelsin; istemci para toplamaz | — |
| S10 | Ekstre ödemesi | Ödeme paneli Planlananlar'ın üstünde (05) | Kartın sayfası açılır, ödeme seçimi üstünde gelir; kapanınca Planlananlar'a dönülür | Kart ödeme formu kart sayfasının içinde; ikinci bir form yazmak yerine aynısı kullanıldı (19 Kasım kararı: ödeme ilgili özelliğin formuyla) | Kart sayfasının arkada kısa görünmesi sorun mu? |
| S11 | Vergi ödemesi | `Ödedim` paneli | Planlananlar'ın üstünde açılır | 19 Kasım kararı | — |
| S12 | Planlananlar'a giriş | — | Diğer → Planlama'ya `Planlananlar` ve `Tekrarlayanlar` eklendi | Önceden yalnız Özet'ten girilebiliyordu | — |
| S13 | Özet · Hesap bakiyeleri | Bütün hesaplar | En çok 5 hesap (bakiyesi en büyük), başlıkta sayı | Senin önerin (22 Kasım) | — |
| S14 | Özet · eksi bakiye | — | Renklenmiyor | 2 Ekim kararı: nakit hesabın eksiye düşmesi uyarı değildir | — |
| S15 | Özet · Kategori giderleri | `En büyük pay` | Aynı yerde önceki aya göre fark; önceki ayda gider yoksa `En büyük pay` | Senin kararın (22 Kasım): kart uzamasın | — |
| S17 | Tekrarlayanlar · `Abonelikler ›` | Aramanın sağında (09) | Yok | Abonelik modeli Faz C'de; çalışmayan bağlantı gösterilmez | — |
| S18 | Tekrarlayanlar · simge rengi | Gider çoğunlukla gri (09) | Gider gri, gelir yeşil, duran plan soluk | İlk denemede bütün giderler kırmızıydı, gecikme öne çıkmıyordu | — |
| S19 | Tekrarlayanlar · yer | Kendi sayfası (09) | `/more/recurring` kendi sayfası; `Planlama ve raporlar`daki sekme aynı listeyi çizer | Raporlar'ın ayrılması (19 Kasım kararı) ayrı iş; iki görünüm ayrışmasın | Planlama ve raporlar'dan Tekrarlayanlar ve Yaklaşanlar sekmeleri kaldırılıp sayfa `Raporlar` olsun mu? |
| S20 | Tekrarlayanlar · satıra dokunma | Plan ayrıntı sayfası (07) | Şimdilik duraklat / sürdür / sil paneli | Ayrıntı sayfası B2 | — |
| S21 | Plan ayrıntısı · Düzenle | Sağ üstte `Düzenle` ve `Hangi vadeden itibaren?` (07) | Yok | Bugünkü sunucu bekleyen kalemleri tutar eşitliğiyle değiştiriyor (S3–S4); dönemden itibaren değişiklik (D1) gelmeden düzenleme açılırsa eski bekleyenler sessizce değişebilir | — |
| S22 | Plan ayrıntısı · geçmiş | Ödeme gününe göre, farklıysa vade ayrıca (19 Kasım) | Vade gününe göre | Kalem listesi ödeme gününü taşımıyor; sunucuya eklenmesi B3'te | — |
| S23 | Plan ayrıntısı · ödeme takvimi | `Ödeme takvimi ›` (17) | Yok | Ayrı iş; şimdilik gecikenler ve ilk gelecek vade | — |
| S24 | Plan ayrıntısı · sil | — | Yalnız hiç ödemesi olmayan planda `Planı sil` | Sunucu ödemesi olan planı zaten reddediyor; çalışmayan eylem gösterilmez | — |
| S25 | Özet kartı | Siyah kart (07) | Aynen; tutar düz metin | Para bileşeni koyu zeminde görünmüyordu | — |
| S26 | Düzenle · ritim | Sıklık, ödeme günü, bitiş formda (10. pano) | **26 Kasım 2026'dan beri uygulandı:** tür düzenlemede yok; sıklık ve vade var (abonelikte yenilenme ve sıradaki ödeme) | Ritim değişince dönemden itibaren değişiklik kalkar, ödenmemiş eski vadeler için not çıkar | Kullanıcı: evet (26 Kasım) |
| S27 | Düzenle / Sona erdir · vade seçenekleri | Planın herhangi bir vadesi | Açık vadeler (bekleyenler ve sıradaki) | İstemci ritmi hesaplamaz; ileri bir vadeden itibaren değişiklik için o vade sıradaki olunca yapılır | — |
| S28 | Sunucu · şema | — | Yeni tablo ya da kolon yok | D1 önceki dönemleri eski hâliyle üretir, D2 `endDate`'i kullanır | — |
| S16 | Özet · Yaklaşanlar alt satırı | `7 günde ödenecek · N ödeme` | Satır hep var, `· N ödeme` yalnız görünmeyen ödeme varsa | Senin kararın (22 Kasım) | — |

## 24 Kasım 2026 incelemesi — bulgular ve öneriler

Kullanıcı emülatörde Özet'i ve Planlananlar'ı inceledi (kabul Aşama 1 bitti,
Aşama 2 sırasında). Kareler: `tasarim-onizleme/planlananlar-inceleme-2026-11-24/`.
Panolarla karşılaştırma: `planlananlar-revizyon-2026-11-20/04`, `05-fatura-vergi`,
`18-05-takvim`.

### Kendi başına düzeltilenler (karar verilmiş)

- Özet · Bütçeler: boş yazı tek satır; tek bütçede yazı halkaya ortalı; kutuda
  ad tek satır ve `…` (kullanıcı seçimi C, pano
  `tasarim-onizleme/ozet-butce-bosluk-2026-11-24/`).
- Özet · Yaklaşanlar: satır 60 → 56 dp.
- Özet · Kategori giderleri: iki başlık 13 sp, çizgi Varlık durumu tonunda;
  toplam ve fark aynı boyda, 18 sp (altı haneli fark 360 dp'de 167 dp, sütun
  172 dp). Başlıklar 14 sp'ye çıkamaz: `Geçen ayın aynı gününe göre` 14 sp'de
  180 dp, 360 dp'de kesilir.

### Bulgular

| # | Yer | Ne görülüyor | Neden | Tür |
|---|---|---|---|---|
| İ1 | Özet · Kategori | Önceki ayda gider yoksa `En büyük pay · Ambalaj ve sarf malzemesi · %…` kesiliyor; anlamı da belirsiz | S15'in yedeği; aynı bilgi hemen alttaki listenin ilk satırı | Karar |
| İ2 | Planlananlar · takvim | Üst kısım karışık | Pano (18-05) yalnız ayın günlerini çiziyor; uygulama önceki ve sonraki ayın günlerini de `Eki 26`, `Kas 1`, `Ara 1` etiketleriyle çiziyor. Gün adları rakamlarla aynı ton ve boyda, aralarında boşluk ya da çizgi yok | Panodan sapma (kayıtsız) |
| İ3 | Planlananlar · tekrarlayan satır `Ödeme kaydet ›` | Eski `Gerçekleştir` paneli (yalnız gün) | Pano 05: `Bu dönemin tutarı`, `Ödeme kaynağı`, `Ödeme günü`, `Ödemeyi kaydet`. Sunucu bu alanları zaten alıyor (`RealizeRecurringOccurrenceRequest`: `amount`, `accountId`, `creditCardId`, `paidOn`); istemci yalnız günü gönderiyor | Panodan sapma (kayıtsız) |
| İ4 | Planlananlar · `Tahsil et ›` / kişinin vadesi | Kişinin sayfası açılıyor, tahsilat paneli açılmıyor | Satır yalnız sayfayı açıyor (Faz 8) | Eksik |
| İ5 | Planlananlar · `Ekstreyi öde ›` | Kart sayfası açılıyor, ödeme seçimi üstünde | S10 (kart ödeme formu kart sayfasının içinde) | Karar (S10) |
| İ6 | Planlananlar · gecikenler | Satırlarla karışıyor | Gecikenler kutusu satır kartlarıyla aynı: beyaz kart, aynı ikon kapsülü, aynı başlık boyu. Bir özet değil, bir kayıt gibi okunuyor | Yerleşim |
| İ7 | Planlananlar · satırlar | Karmaşık, göz dinlenmiyor | (a) Satır dört katlı: ad, tür, kaynak · etki, eylem. (b) İki sol kenar: ad ve tür ikonun sağında, alt satır ikonun altından başlıyor; göz zikzak çiziyor. (c) Eylem tutardan uzakta, satırın dibinde. (d) Her gün ayrı kart: kart kenarı, gün başlığı, kart içi çizgi üst üste. (e) İşlemler'in satırından (`ActivityTile`, iki kat) farklı bir dil | Yerleşim |
| İ8 | Planlananlar · dönem kartı | Eski tasarımdan kalma | Gri başlık şeridi + beyaz gövde; ikon yok | Yerleşim |
| İ9 | Planlananlar · filtre | Tarih dönem kartından, tür filtreden; çarpılı etiket yalnız tür için | Dönem iki yerden seçiliyor; filtre panelinde tek gerçek seçenek tür kaldı | Yerleşim |

### Öneriler

- **İ1:** Karşılaştırma yoksa alt bölüm hiç çizilmesin; kartta yalnız toplam
  kalır (halkanın yanında ortalı). En büyük kategori hemen altta zaten ilk
  satırdır. Seçenek: `Geçen ay gider yoktu` yazılsın (bilgi verir ama sayı
  vermez).
- **İ2:** Panoya dönülür: yalnız ayın günleri; gün adları küçük ve soluk,
  altında ince boşluk; seçilen aralık bugünkü gibi. Yerleşim kararı değil,
  panoya uyum.
- **İ3:** Panoya dönülür: tutar (bu dönemin; ön değer kalemin tutarı), kaynak
  (ön değer planın kaynağı), gün (bugün), `Ödemeyi kaydet`. Tekrarlayanlar'daki
  plan ayrıntısında da aynı panel açılır. Sunucu değişmez.
- **İ4:** Satır kişinin sayfasını **tahsilat / ödeme paneli açık** gelecek
  biçimde açar (vergi ve ekstre satırları da paneli açıyor).
- **İ5:** Kart ödeme seçimi Planlananlar'ın üstünde açılsın (pano 05); kart
  sayfası yalnız `Kartı görüntüle ›` ile. S10'un sorusunun cevabı budur.
- **İ6–İ9:** Yerleşim kararıdır; Claude Design'a brif yazılır. Brifin
  getireceği teşhis:
  - Gecikenler bir kayıt değil özet: dönem kartının içinde ya da onun hemen
    altında kırmızı bir şerit (Özet'teki gecikme şeridi gibi), satır kartından
    ayrı bir dil.
  - Satır İşlemler'in satırına yaklaşsın: iki kat (ad · tutar; `tür · kaynak` ·
    eylem), tek sol kenar, eylem tutarın altında.
  - Günler tek kartta, gün başlıkları kartın içinde (İşlemler gibi) ya da
    bugünkü gibi ayrı; biri seçilir.
  - Dönem kartı yeni sayfaların özet kartı dilinde, ikonlu.
  - Filtre: tür, dönem kartının altında çip satırı olur (`Tümü · Ödemeler ·
    Gelirler · Kart · Vergi`), `Filtre` düğmesi ve çarpılı etiket kalkar; dönem
    yalnız dönem kartından seçilir.

### 24 Kasım 2026 (ikinci tur) — kullanıcı kararları ve uygulananlar

Kullanıcı: "Bu oturumda her şeyi sen çiz; panolardan çok en iyi hâli düşün."
Kareler: `tasarim-onizleme/planlananlar-inceleme-2026-11-24/` (`once/`,
`sonra/`, `10-…`, `11-…` takvim), `tasarim-onizleme/ozet-butce-bosluk-2026-11-24/`.

| Konu | Karar (kullanıcı) | Uygulanan |
|---|---|---|
| Ödeme yeri | Ödeme, ait olduğu özelliğin kendi panelinde ve Planlananlar'ın üstünde yapılır; sayfaya gidilmez; çift ödemeye dikkat | Kişi → `Tahsilat`/`Ödeme` paneli, kayıt → ödeme paneli, ekstre → kartın ödeme seçimi, taksit → plan paneli, vergi → `Ödedim`, tekrarlayan → yeni panel. Düğmeler kayıt sürerken kapalı. **S10 bu kararla kapandı** |
| Tekrarlayan ödeme paneli | Eski `Gerçekleştir` paneli kötü | Tutar (bu dönemin), gün, hesap/kart; Vergi'nin `Ödedim` dili; sunucu alanları zaten vardı (`amount`, `accountId`, `creditCardId`). Plan ayrıntısı ve Planlama da aynı paneli açar |
| `Planı görüntüle` | Panellerde en iyi yere | Başlığın sağında, ilk satırla hizalı (`TaxSheetTitleAction`) |
| Vergi paneli | `Tanımdan geldi.` silinsin | Silindi (iki yerde de aynı panel) |
| Takvim | Kart Hareketleri ile ortak; en iyi hâli | `AppCalendarDialogFrame`: seçim üstte, ay satırı ve oklar ayrı, gün adları ayrı katman, bugün halkalı. Komşu ay günleri ve `Eki 26` etiketleri kaldı (kullanıcı: kötü değil) |
| Kapsam menüsü | Kart ekle'deki açılır menünün tasarımı | `AppScopeMenuButton` (simge + alt yazı); Borç ve alacak da kullanır |
| Dönem kartı | Yeni dil, yanında simge | Takvim kapsülü + dönem menüsü (7/30/90 gün, tarih aralığı) |
| Filtre | Tek çarpılı satır doğal değil | `Filtre` paneli kalktı; tür kartın altında çip satırı |
| Gecikenler ve satırlar | Karmaşık; en profesyonel hâli | Gecikenler gider tonlu başlıklı ayrı kart; satır iki kat, tek sol kenar, eylem tutarın altında, kısa fiil. Tutar rengi: ödeme renksiz (S1'den sapma: pano siyahtı, etki satırı vardı), gelir yeşil, karta yansıyan mavi. **S2:** başlık `N geciken kayıt` kaldı |
| Özet · kategori | `En büyük pay` yersiz; boş kalmasın | Karşılaştırma yoksa aynı düzende `Geçen ay bu güne kadar / Gider yoktu` (geçmiş ayda `Önceki ay`); geçmiş ayda başlık `Ekim toplamı` (hata düzeltmesi). Toplam ve fark 18 sp |

Testler: `flutter analyze` temiz, `flutter test` 1318 geçti, `dart format`
temiz. Ekran görüntüsü testi `test/screenshots/planlananlar_screenshot_test.dart`.
Kalan: S19, S26, kategori karşılaştırmasının kalıcılığı; kabul Aşama 2'nin
yeni maddeleri (`KABUL.md` "Aşama 2b").

**Aynı gün, üçüncü tur (kullanıcı düzeltmeleri):** takvim başlığı eski ortalı
hâline döndü (gün adı ayrımı ve bugün halkası kaldı; çizgi 1 dp, ortak kenar
rengi — değerlendirme: yeterli, kalınlaştırılmadı). `Filtre` paneli geri geldi;
yalnız seçili türün çarpılı etiketi dönem kartının içine taşındı (tür çipleri
kalktı). Tekrarlayan ödeme paneli Borç ve alacak'ın `Tahsilat`/`Ödeme`
paneliyle aynı kalıba geçti (Vergi dilinden değil); `Planı görüntüle ›`
başlığın yanından alana alındı (uzun ad iki satıra düşüyordu). Vergi panelinde
`Vergi takibi ›`. Satırlar İşlemler'in gün bloğu ve `ActivityTile` ölçüsünde;
gecikenler şeridi küçüldü. Kareler `sonra-2/`, takvim `13-takvim-eski-yeni-2.png`.

**Aynı gün, dördüncü tur (pano → onay → uygulama):** kullanıcı önce panoyu
gördü (`tasarim-onizleme/planlananlar-oneri-2026-11-24/`), sonra onayladı:
Planlananlar Özet'in Yaklaşanlar dilinde zaman çizelgesi; aynı günün satırları
için **C** (gün, günün satırlarının ortasında); gecikenler şeridi 60 dp, saat
simgesi; eylemler onay fiili (`Ödedim`, `Tahsil ettim`, `Ekstreyi öde`, `Karta
yansıt`, `Planı gör`); dönem bu yıl içinde uzun, yıl atlayınca kısa ve yıl
sonda; tarih menüsü kalktı; filtre simgesi (Planlananlar ve kişi sayfası);
ad iki satıra iner. Ödeme panelinde `Planı görüntüle ›` başlığın parçası ve
mavi. Kareler `tasarim-onizleme/planlananlar-uygulama-2026-11-24/`.

**Aynı gün, beşinci tur:** aynı günde üç kayıtta C'nin tarihi ortadaki satıra
ait gibi okunuyordu; kullanıcı panodan **F**'yi seçti (gün ve nokta günün ilk
satırında, günler ayraçla), Planlananlar'a ve deneme olarak Özet · Yaklaşanlar'a
uygulandı (Aşama 1.4'teki "aynı günün iki kaydında da tarih" kuralı değişti).
Aynı ayda tarih iki uçta ay adıyla (`24 Kasım – 30 Kasım`). Tekrarlayan ödeme
paneli borç panelinden ayrıldı: başlık plan adı, `Tekrarlayan ödeme · vade …`,
tutarın altında sabit plan tutarı notu, olayı söyleyen düğme. Not: borç
panelindeki `Tamamı` çipi ve yazılan tutarla güncellenmeyen `kalan` Faz 9'da
ele alınacak. Yaklaşanlar/Planlananlar POS göstermez (K5) — kullanıcı sordu,
karar değişmedi. Kareler `tasarim-onizleme/planlananlar-uygulama-2026-11-24/F/`.

**Aynı gün, altıncı tur:** ödeme sonrası satır ekran yenilenmeden gitmiyordu: kişiye ödeme/tahsilat (`counterpartyLedgerChanged`) ve kart ödemesi (`cardPaymentChanged`) planlama sinyalini kaldırmıyordu; ikisine de `planning` eklendi. İki satırlık satırda tutar ve eylem dikey ortada; ay başlığındaki sayı kartın sağ kenarında biter. Tekrarlayan ödeme panelinin daha iyisi Tekrarlayanlar işinde ele alınacak (kullanıcı).

## 24 Kasım 2026 · Tekrarlayanlar turu ve sonraki oturum

**Kullanıcı kararı:** Planlananlar şimdilik bitti. Tekrarlayanlar abonelikle
birlikte tamamlanacak, borç-alacak testine (Faz 9) ondan sonra geçilecek ve
buraya dönülmeyecek. Abonelik (Faz C) **bir sonraki oturumda**.

**Bu oturumda yapılan:** plan ayrıntısında `Planı duraklat` ve `Planı sona
erdir` düğmelerinin altındaki açıklamalar kaldırıldı (kullanıcı: "direkt
kaldır").

**Öneri panosu (onay bekliyor):**
`tasarim-onizleme/tekrarlayanlar-inceleme-2026-11-24/01-plan-ayrintisi-oneri.png`

| # | Konu | Bugün | Öneri |
|---|---|---|---|
| T1 | Özet kartı | Siyah kart, ritim ve tutar düz yazı | Kategori ayrıntısındaki `AppSummaryCard`: `Aylık gider · her ayın 15'i`, büyük tutar, `Ziraat vadesiz · Şahsi` |
| T2 | Yönetim | Alt alta üç düğme (`Planı duraklat`, `Planı sona erdir`, `Planı sil`) ve sağ üstte `Düzenle` | Sağ üstte üç nokta menüsü: `Planı düzenle`, `Planı duraklat`/`Planı sürdür`, `Planı sona erdir`, `Planı sil` (kırmızı); kişi sayfasının `⋮` menüsüyle aynı yer. Alttaki düğmeler kalkar |
| T3 | Açık vadeler | Dört katlı eski kart (`Tekrarlayan ödeme`, `Hesaptan ödenecek`, `Ödeme kaydet ›`) | Planlananlar'ın zaman çizelgesi: gün yaprağı, `Kasım vadesi`, `9 gün gecikti` / `21 gün sonra`, tutar ve `Ödedim ›` |
| T4 | Geçmiş boşken | `Henüz ödeme yok.` | Simgeli tek satır `Henüz ödeme yok. Ödediğiniz vadeler burada listelenir.` |
| T5 | Planı düzenle | Alttan açılan panel: üstte iki satırlık açıklama, `13/200` sayacı, sağda `Değişiklikleri kaydet` | Gider ekle ile aynı **sayfa**: alanlar aynı sırada, `Tutar` sağda `TRY`, açıklama yalnız `Hangi vadeden itibaren` alanının altında tek satır (`Önceki vadeler ve geçmiş ödemeler değişmez.`), sayaç yok, tam genişlik `Kaydet` |

**Kullanıcı (aynı gün):** üç nokta menüsü de iyi değil; abonelikte logo görmek istiyor; plan ayrıntısı ve abonelik için ortak, daha iyi bir tasarım yapılıp birlikte düzeltilecek, sonra abonelik eklenecek. **Ortak ayrıntı önerisi:** `tasarim-onizleme/tekrarlayanlar-inceleme-2026-11-24/02-ortak-ayrinti-oneri.png` (A abonelik kartla, B ücretsiz deneme, C normal plan): başlıkta ad ve `Düzenle`; beyaz özet kartında solda logo (abonelik) ya da kategori simgesi, ritim ve büyük tutar (`/ ay`), denemede turuncu `Ücretsiz deneme · 3 gün kaldı`, altta iki hücre (sıradaki ödeme ya da deneme bitişi; ödeme kaynağı ve kapsam); açık vadeler Planlananlar'ın zaman çizelgesiyle; geçmiş liste ve `Tümü ›`; en altta **yönetim liste grubu** (Codex 18. pano): plan için `Planı duraklat` / `Planı sona erdir` / `Planı sil`, abonelikte `Takibi duraklat` / `Aboneliği iptal ettim` (D2), denemede `Denemeyi iptal ettim`. Açıklama yazısı yok. Logolar `design/planlananlar/hizmet-simgeleri/` (App Store simgeleri, `kaynaklar.json`); ticari kullanım için marka/lisans sorusu açık. Sonraki oturum bu panoyu kullanıcıyla değerlendirerek başlar.

**Tekrarlayanlar ve abonelik — tam öneri seti (24 Kasım, oturum sonu; onay bekliyor).** Kareler `tasarim-onizleme/tekrarlayanlar-inceleme-2026-11-24/`, üreteçler `_uretim/` (test klasörüne kopyalanıp `flutter test` ile çizilir):
- `02-ortak-ayrinti-oneri.png` — plan ve abonelik için ortak ayrıntı (logo / simge, özet kartı, zaman çizelgesi, geçmiş, yönetim liste grubu).
- `03-liste-oneri.png` — Tekrarlayanlar (üstte `Kasım'da ödenecek`, logolu satırlar, `Abonelikler ›` logolu düğme), Abonelikler (`Aboneliklere aylık`: yıllıklar aya bölünür, deneme sayılmaz), ilk giriş (iki eşit yol). Özet toplamları **sunucudan yeni alan** ister; istemci toplamaz.
- `04-olusturma-oneri.png` — `+` önce `Tekrarlayan plan` / `Abonelik` sorar; plan formu tam sayfa (Gider/Gelir, ad, tutar, kaynak, kategori; tekrar ayarları tek grupta: Sıklık, Vade günü, İlk vade, Bitiş); vade günü seçicisi (ay sonu ayarı yalnız 29–31'de); logolu hizmet kataloğu; abonelik ücretli ve deneme formları.
- `05-duzenle-ve-odeme-oneri.png` — plan ve abonelik düzenleme (oluşturmanın aynısı, `Değişiklik hangi vadeden geçerli` en sonda tek satır notla); tekrarlayan ve abonelik ödeme panelleri (başlıkta simge/logo, ad, vade durumu, mavi bağlantı; tam genişlik ve olayı söyleyen düğme).
- Kural: asıl girdiler (tutar, kaynak, kategori) Gider ekle'nin alanlarıdır; liste grubu yalnız tekrar/tarih/kapsam ayarları içindir. Eski `Tekrarlayan plan ekle` paneli (dokuz alan alt alta, açıklama paragrafı, ay sonu davranışı ve tekrar sınırı hep açık) bunların yerini alır.

**Form panelleri — genel değerlendirme (kullanıcı istedi; uygulanmadı):**
bugün aynı iş için üç kabuk var: tam sayfa form (Gider/Gelir ekle: tam genişlik
`Kaydet`), alttan panel (`AppFormSheet`: sağda `Vazgeç` + düğme, üstte
açıklama paragrafı) ve Vergi'nin büyük tutarlı paneli. Öneri tek kural:
1. **Dört ve daha çok alan** (ekle, düzenle) → tam sayfa form, Gider ekle
   düzeni; altta tam genişlik düğme; geri ok vazgeçer.
2. **Üç ve daha az alan, bir olayı onaylama** (ödeme, tahsilat, ödedim) →
   alttan panel; başlık olayın adı, altında tek satır bağlam, varsa mavi
   bağlantı; düğme olayı söyler (`Ödemeyi kaydet`).
3. Açıklama paragrafı yok; gerekiyorsa ilgili alanın altında tek satır.
4. Karakter sayacı yalnız sınıra yaklaşınca.
5. Tutar alanı her yerde aynı (`TRY` sağda, binlik ayraç).
Bu kural uygulanırsa etkilenen yerler: plan düzenle, Tahsilat/Ödeme
(borç-alacak, Faz 9'da), tekrarlayan ödeme paneli, vergi `Ödedim`.

**Faz C · abonelik — sonraki oturumun başlangıcı.** Kararlar ve panolar
`design/planlananlar/README.md` (12, 16, 17, 18; D1–D6, S6–S11) içinde.
- Verilmiş: hizmet kataloğu (ad + logo, kategori değil); Tekrarlayanlar'da
  aramanın sağında `Abonelikler ›` ve ayrı Abonelikler sayfası; form önce
  hizmet → sıklık → `Aylık ücret`/`Yıllık ücret` → kaynak → kapsam;
  "Deneme sürümündeyim" seçilince bitiş günü ve `Devam edeceğim` / `İptal
  edeceğim`; deneme hatırlatması para hareketi değildir, toplama girmez;
  ücretli döneme geçiş teyitle; `Aboneliğimi iptal ettim` sona erdirmedir,
  duraklatma değil (D2); deneme sonrası ücreti kullanıcı girer (D6).
- Açık (ilk iş bunlar): **veri modeli** (abonelik ayrı kayıt mı, tekrarlayan
  plana `hizmet`, `deneme bitişi`, `niyet` alanları mı; öneri: plana nullable
  alanlar — vergi planındaki `TaxKind` gibi; migration ve yedek sürümü
  gerekir); deneme bitişinden kaç gün önce bildirim ve bildirim izni yokken
  görünüm; katalogdaki hizmet listesi ve logo kaynağı (lisans); Yaklaşanlar'da
  `Deneme bitişi` satırı (tutarsız).

## 24 Kasım 2026 akşam · Tekrarlayanlar ve abonelik uygulaması (yarıda)

Panolar `tasarim-onizleme/tekrarlayanlar-inceleme-2026-11-24/tur-3/`; cihaz
kareleri `tasarim-onizleme/tekrarlayanlar-uygulama-2026-11-24/`. Kararlar,
yapılanlar, kontroller ve kalanlar tek yerde: `research/DEVIR-2026-11-26.md`.

Kısaca kararlar: abonelik planın alanıdır (ayrı kayıt değil); "Abonelikler"
kategorisi rol 5 ve iki kapsama açık; geçmişi olan plan da silinir (yumuşak
silme, ödemeler İşlemler'de kalır ve iptal edilebilir); "Sona erdir" ayrı
eylem değil, bitiş Düzenle'de; abonelikte duraklatma yok; vade günü ve ilk
vade tek panelde; kapsam formda liste satırı.

### Sapmalar (bu tur)

| Yazılı / önce | Yapılan | Neden |
|---|---|---|
| Plan formunda `Toplam tekrar sınırı` | Kalktı; bitiş tarihi var | Panoda yok; iki sınır aynı işi görüyordu |
| Plan ayrıntısında `Planı sona erdir` | Düzenle → `Bitiş` (açık vadelerden son vade) | Kullanıcı: sona erdir gerekli mi; silme gelince fazlalık |
| Vade panelinde "Sonraki ayın 1'i" | "O ayı atla" | Sunucunun ay sonu davranışları `clamp-to-last-day` ve `skip-invalid-period` |
| Geçmişi olan plan `409 recurring.has_realized_history` | Yumuşak silme | Kullanıcı kararı (24 Kasım) |
| GPT notu: ad eşitliğiyle kategoriye dokunulmaz | Rolsüz "Abonelikler" göçle role bağlanır | 13 Ekim rol göçünün yöntemi; aksi halde "Abonelikler (2)" açılıyordu (cihazda görüldü). Kullanıcıya söylenecek |
| Özet hücresi "Abonelik 4 · biri denemede" | Yok | Abonelik sayısı Abonelikler sayfasında; hesaptan/karttan ayrımı Planlananlar'ın dönem özetinden |

### 25 Kasım 2026 · Kontroller ve kapanış

Devir notunun §0 kontrolleri koşuldu. Bulunup düzeltilenler: zaman
çizelgesindeki ölçek dışı `11` dp boşluk (`design_tokens_test`; `step10`),
iki analiz notu, biçim farkı; yedek testi hâlâ v14 bekliyordu.
`AddSubscriptionsAndPlanRetirement`ın geri dönüşü silinmiş ya da abonelik
bilgisi taşıyan planı sessizce kaybettiriyordu: diğer göçler gibi
`THROW 50027` ile durur. Eksik kalıcı testler eklendi (iki göç testi, zincir,
yedek v15 ve v14 benimseme). Belgeler güncellendi (sözleşme, izinler, mimari,
akışlar, tasarım sistemi, testler, runbook v15, `CLAUDE.md`).

Eksik kalan deneme işi yazıldı: planlanan görünümde yalnız istenirse dönen
tutarsız `subscription-trial-end` satırı (hiçbir toplama ve sayaca girmez;
`type=recurring` onu kapsar), Planlananlar'da `Ücretsiz deneme bitiyor` +
`Deneme` etiketi (dokununca abonelik ayrıntısı) ve hatırlatmalar açıkken
bitişten seçilen gün önce ayrı bildirim. Özet'in Yaklaşanlar'ı bu satırı
istemez. Bildirimin devam metni panodaki tutarı yazmaz ("Devam ederseniz
ücretli dönem başlar."): satır para taşımadığı için tutar gelmiyor.
Hâlâ yok: deneme bilgisini (bitiş, hatırlatma, niyet) sonradan düzenleme.

## 25 Kasım 2026 (öğleden sonra) · Kullanıcının emülatör incelemesi

Kareler ve panolar `tasarim-onizleme/tekrarlayanlar-test-2026-11-25/`
(üreteçler `_uretim/`). Kullanıcı kararları ve yapılanlar:

- **Ödeme paneli yeniden tasarlandı** (pano 01, gün seçimi 03 → kutucuklar):
  logo + `Plan ›` hapı, büyük tutar bloğu ve altında plan tutarı satırı,
  gün ve kaynak tek liste grubunda, gecikmede `Bugün · Vade günü · Başka gün`
  kutucukları. **Borç ve alacak'ın Tahsilat/Ödeme paneli de aynı parçalarla**
  (kullanıcı: "borç alacağa da uygula"); düğmesi `Tahsilatı kaydet` /
  `Ödemeyi kaydet` (onaylandı); kartla ödemede `Kart borcunuza eklenir`
  notu kalktı (onaylandı).
- **Panellerin eylem satırının altı 20 dp** (kullanıcı; 32 önerisi
  reddedildi: iPhone'da hareket çizgisi kaybolunca altta boşluk kalıyordu).
- **Eski `Planlama ve raporlar` → `Raporlar`** (seçenek a).
- **Devam niyetli deneme tek satır** (karar bana bırakıldı): ödeme satırı
  `Deneme bitiyor · ilk ödeme`.
- **Kart taksidi** satırında tutarın sonunda `›`; **geçmiş ödeme** satırı
  ödemenin İşlemler ayrıntısını açar (pano 02'deki `›` eksikti).
- **Ayrıntı kartı D1** (pano 11, 14): iki katlı kart; gri bölümde eşit iki
  hücre, kapsam kaynak hücresinin başlığında.
- **Kapsam** abonelik formunda açılır seçim alanı, alt yazısız; **simgeli
  seçim alanları 12 dp'den başlar** (genele yayıldı); **açılır alanların oku
  36 dp'lik alanda**; **menü boşluğu** yüzey rengiyle dolar.
- Sunucu: planlanan tekrarlayan satır `serviceKey` taşır (panel logosu).

Sıklık, Bitiş ve Vade panelleri uygulandı (pano 23, 24, 27; seçilen aylar Vade paneline taşındı, bitişin ön değeri yok, ayrıntı kartında hücreler eşit — kullanıcı). Sıradaki:
hatırlatma alanı, hizmet logoları, iptal onayı, arama çubuğu ve özet kartı,
zaman çizgisi, tutamaç boşluğu; en sonda bütün tasarımların nesnel incelemesi.

### 25 Kasım 2026 akşam · oturum kapanışı

Commitler `4a48fcd`, `dc1b7c0`, `6002427` (Daha ileri: dönem gezgini). Pano 37 (deneme ve hatırlatma, tek kart) ve 38 (hizmet seçimi A/B) kullanıcının değerlendirmesini bekliyor; sonraki oturum onlarla başlar. Kuyruk ve ortam: `research/DEVIR-2026-11-27.md`.

### 26 Kasım 2026 · hizmet seçimi, baş harf, hatırlatma günü

Kullanıcı kararları (panolar `39`–`41`):

- **Deneme kartı** şimdiki hâliyle kalır (pano 37 reddedildi); hatırlatma
  panelinde seçeneklerin alt yazısı hatırlatmanın günüdür (`1 Aralık Salı`).
  Günü geçmişe düşen seçenek listelenmez; bitiş değişince geçmişe düşen
  hatırlatma en erken geçerli güne çekilir.
- **Hizmet seç** iki sütun kalır (pano 38 B reddedildi); kutular büyüdü: logo
  32 dp, ad 16 sp, en küçük boy 60 dp. 56 dp önerildi, reddedildi: iki satıra
  inen ad (`YouTube Premium`; 360 dp'de `Microsoft 365`) 60 dp eder, 56'da
  kutular iki farklı boy olurdu.
- **Listede olmayan hizmet** her zaman en altta; kesik çizgili ortalı alan,
  başlık + açıklama (`Adını yazarak ekleyin`), köşe ve boy hizmet kutusuyla
  aynı (boy telefonda denendi: 44 dp küçük, 66 dp büyük bulundu). Aramada sonuç
  yoksa aynı alan `“Ad” adıyla ekle` / `“Ad” listede yok`.
- **Düzenlemede ritim** (S26 kapandı): planda Sıklık ve Vade, abonelikte
  Yenilenme ve Sıradaki ödeme (deneme değilse) ile kendi eklenen hizmetin adı
  düzenlenir. Yeni ilk vade son ödemeden sonra ve bugünden başlar; ritim
  değişince `Değişiklik hangi vadeden geçerli` kalkar, yeni ilk vadeden önceki
  ödenmemiş vadeler için not çıkar. Deneme bilgisinin düzenlenmesi sunucu
  değişikliği ister; açık kalanlarda.
- **Ritim değişikliği sunucuda denendi** (Spor salonu vadesi 1 → 10, Netflix
  28 Kasım → 5 Aralık; kareler `42/`). İki hata bulundu ve düzeltildi:
  üretilmemiş sıradaki vade silinecekler arasında sayılmıyordu; gelmemiş vade
  için de "Ödenmemiş" yazıyordu.
- **`Değişiklik hangi vadeden geçerli`** tek açık vade varken çizilmez.
- **Deneme sorusu hatırlatma gününden başlar** (kullanıcı önerisi): bitişten
  önce `Deneme 18 Kasım'da bitiyor`, sonra `… günü bitti`; iki niyette de.
  Soru dururken açık vadeler gizlidir, cevap verilince döner.
- **Özet kartı = ay şeridi** (panolar 47–50; 47 A/B/D ve 48 F/K reddedildi,
  E seçildi). Yıldızla logo seçimi kullanıcı önerisi; yıldız sunucuda
  (migration `AddRecurringStars`, yedek v16), şerit başına en çok 6 (412
  dp'de altı rahat, 360 dp'de beş; ölçüm pano 50). Yıldız yoksa ücreti en
  yüksekler; işaretlere dokunulmaz. Sınır mesajı yıldız bildirimiyle aynı
  biçimde.
- **Yıldızın yeri ve sayısı** (27 Kasım 2026; pano 51, 52): pano 52'deki
  şeritten seçim paneli mantıklı bulundu ama kalabalık; **D** seçildi:
  başlıkta yıldız ve kalem simgesi. **İki ayrı yıldız**: abonelikte yıldız
  iki satırlı menü açar (Tekrarlayanlar / Abonelikler), planda tek dokunuş.
  Exxen sorunu (yıldızlanıp şeritte görünmeyen kayıt) bu tasarımda çözüldü:
  biten, duraklatılan ve günlük planda yıldız yok ve sınırda yer tutmazlar;
  bu ay vadesi yoksa bildirim söyler; ilk yıldızda şeridin yalnız
  yıldızlıları göstereceği söylenir; sınırda yer tutanlar adlarıyla yazılır.
  Bildirimi üste almak önerildi; önerim altta kalması (başlığı örter,
  uygulamanın bütün bildirimleri altta), karar kullanıcıda.
- **Şerit kartında tutar sağa yaslı** (kullanıcı, 27 Kasım): `Flexible` +
  `Spacer` boşluğu bölüp tutarı ortada bırakıyordu.
- **Şeritte ayın sonu** (kullanıcı, 27 Kasım): 29 ve 30'a logo konamıyordu,
  işaretler sessizce nokta kalıyordu. İşaretler küme olup günlerinin
  ortasına oturur, kenardaki küme içeri kayar; hiçbiri düşmez.
- **Yıldıza hareket** (27 Kasım): değişince bir an büyüyüp döner; bildirim
  altta kalır (kullanıcı onayladı).
- **Onay paneli** (27 Kasım; panolar 53, 54): uygulama genelindeki onay
  kutusu alttan açılan panel oldu (A). 22 çağrı taşındı; açıklamalar sonuç
  satırlarına bölündü, kural cümleleri not oldu, peşin sorusu iki seçenekli
  tek panel. Kişi silmede kaydı olan kişiye doğrudan `Pasife al` sunulur
  (kullanıcı kararı). `Vazgeç`in altındaki ek boşluk kaldırıldı (kullanıcı). Ayın son günü gerçek gün sayısı.
- **`Eklediklerim` grubu** önerildi, reddedildi: aynı özel hizmeti yeniden
  açmak nadir, liste kalabalıklaşır.
- **Kendi eklenen hizmet** her ekranda adının baş harfiyle görünür (dolu zemin,
  beyaz harf; pano 40 B). Abonelikler hapındaki üç logo yalnız katalog
  hizmetlerinden seçilmeye devam eder.
- **Aramada sonuç yoksa** Tekrarlayanlar ve Abonelikler de aynı alanı
  aramanın hemen altında gösterir (ortadaki boş görünüm kalktı). Kullanıcı
  ortaya almayı sordu; üstte kaldı: klavye alt yarıyı kapatır, sonuçlar
  aramanın altında çıkar. Abonelikler'deki ekleme artık adı
  taşır (önceden kataloğu boş açıyordu): katalogdaki ad o hizmetin formunu,
  diğeri listede olmayan hizmeti açar.

## Günlük

### 22 Kasım 2026 — klasör açıldı, A1 başladı

- Özet düzeltmeleri `0040302` ile commit edildi (`ozet-tamamlama`).
- A1 sunucu tasarımı: planlanan uca isteğe bağlı `from` / `to`. Verilirse
  `daysAhead` yerine aralık kullanılır; cevap `period` özetini taşır. Eski
  istemci aynı cevabı alır.

### 22 Kasım 2026 (devam) — A1 ve A2

- **Sunucu:** planlanan uca `from`, `to`, `type`; cevapta `period` (üç ayrı
  toplam, tutarı belirsiz ödeme sayısı, seçimden önce gecikenler). Eski
  istemcinin okuması değişmedi. Sözleşme `financial-activity-api-contract.md`.
- **Ekran:** 04 panosundaki dönem kartı, gecikenler satırı, gün kartları ve
  satır dili; filtre paneli (tür menüsü, dönem, takvim); boş durumlar; yenileme
  uyarısı; bilinmeyen türün atlanması. Kart Hareketleri'nin takvim ızgarası ve
  dönem satırları ortak bileşene alındı (`AppRangeCalendarGrid`,
  `AppDateRangeDialog`, `AppFilterRadioRow`, `AppFilterRangeRow`).
- **Sapma:** satırdaki tutar renksiz (panodaki gibi); paranın yönü alttaki etki
  satırında yazılı. Gecikenler satırının başlığı `N geciken kayıt` (panoda
  `Geciken ödemeler`): seçimden önce gecikenler tahsilat da içerebiliyor.
- **Kalan (A3):** satırdan ödeme panellerinin kendisi (ekstre için kart ödeme
  formu, vergi için Ödedim paneli, taksit planı) ve `…görüntüle` bağlantıları;
  bugün ekstre ve taksit Kartlar'a, vergi Vergi takibi'ne gidiyor.
- **Not:** emülatördeki API (5284) bu değişiklikten önce açılmış; yeni aralık
  ve toplamlar API yeniden başlatılınca görünür.

### 22 Kasım 2026 (devam) — kendi değerlendirmem ve A3

- **Gözden geçirme (cihazda, gerçek API):** toplamlar Özet'le tutuyor. Düzeltilen
  beş yer: eylem rengi (S5), bilgi satırında tekrarlanan tür (S7), uzun
  belirsiz tutar metni (S3), eski yükümlülükte kişi simgesi (fatura simgesine
  döndü), gün adı (S4).
- **A3:** vergi satırı `Ödedim` panelini aynı ekranda açar (S11); ekstre satırı
  kartın ödeme seçimini, günü gelmemiş taksit taksit planını açar, kapanınca
  Planlananlar'a dönülür (S10). Kart sayfası yüklenirken artık
  `Kart artık bulunamıyor` yerine yükleniyor gösterir.
- **Kabul listesi** `KABUL.md` (Aşama 1–3) yazıldı.
- **Sıradaki:** B1 Tekrarlayanlar listesi.

### 22 Kasım 2026 (devam) — B1

- Tekrarlayanlar kendi sayfasında (`/more/recurring`, `RecurringPlansPage`);
  liste (`RecurringPlanList`) Planlama'nın sekmesiyle ortak. Satır, sıra,
  arama, sonuçsuz aramadan adla ekleme, ilk kullanım, duraklatılan ve
  bitenler ayrı sayfada. Diğer → Planlama'ya Planlananlar ve Tekrarlayanlar.
- Kendi değerlendirmem: gider simgeleri griye alındı (S18). Duraklatma
  metni bekleyen kalemlerin de listelerden kalktığını söylüyor (B9).
- Kabul: `KABUL.md` Aşama 4. Sıradaki: B2 plan ayrıntı sayfası.

### 22 Kasım 2026 (devam) — B2

- Plan ayrıntısı (`RecurringPlanDetailPage`, `/more/recurring/:planId`): özet,
  açık vadeler ve ödemesi, geçmiş (son iki + `Tümü`), duraklat / sürdür, sil.
  Planlananlar'ın gün panelinde `Planı görüntüle ›`. Eski duraklat/sil paneli
  kalktı; yönetim ayrıntı sayfasında.
- Kendi değerlendirmem (cihazda): özet kartında tutar görünmüyordu (S25),
  bölüm başlıkları kenara yapışıktı; ikisi düzeltildi.
- Kabul: `KABUL.md` Aşama 5. Sıradaki: B3 (sunucu: D1 dönemden itibaren
  tutar/kaynak, D2 planı sona erdir; ardından Düzenle formu).

### 22 Kasım 2026 (devam) — B3

- **Sunucu:** `PUT` planına `effectiveFrom` (D1): önceki dönemler eski hâliyle
  üretilip korunur, değişiklik o vadeden itibaren. `POST …/{id}/end` (D2):
  son vadeye kadarki dönemler bekler, sonrası silinir, plan tamamlanır
  (duraklatılmış sayılmaz). Domain `RecurringTransaction.EndAfter`. Şema
  değişmedi. API testleri ve sahiplik denemesi eklendi.
- **Ekran:** ayrıntıda `Düzenle` (formun düzenleme kipi) ve `Planı sona
  erdir` paneli. Kendi değerlendirmem: tutar alanı ilk açılışta binlik
  ayırmıyordu, düzeltildi; sona erdirme cümlesi aya göre değişen ek
  (`Kasım'daki`/`Aralık'taki`) yerine eksiz kuruldu.
- **Kalan:** S22 (geçmişte ödeme günü), S23 (ödeme takvimi), S26 (ritim
  düzenlemesi). Sıradaki: borç-alacak Faz 4 (ekran tasarımı) — Faz C
  (abonelik) borç-alacaktan sonra.

