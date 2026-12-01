# Kasa — tasarım ilkeleri ve panolar (30 Kasım 2026)

Kullanıcı (30 Kasım): bugünkü tasarımlar karmaşık ve kötü duruyor. Büyük
uygulama geliştiricilerinin (Apple gibi) tasarımlarını nasıl daha doğal ve
profesyonel yaptığı incelenmeli, Kasa en iyi modern tasarımla kurulmalı.
Bu belge incelemenin sonucunu, Kasa'ya uygulanan ilkeleri ve panoların
listesini tutar. Panolar `tasarim-onizleme/kasa-2026-11-30/`, üreteçleri
`_uretim/` altında; üreteç ayrı bir Flutter paketidir ve uygulamanın
bileşenlerini yalnız okur (öbür oturumun testlerine girmez).

## 1. İncelenenler ve çıkan dersler

| Kaynak | Ne söylüyor | Kasa'ya dersi |
|---|---|---|
| Apple HIG, tasarım ilkeleri | "Önemli olanı bul ve onu iyi yap." Sadelik minimalizm değildir: gerekeni koy, fazlasını koyma. Hiyerarşi tanıdık denetimler ve tutarlı yapıyla kurulur. Süs, işi engellememeli | Sayfanın tek bir sorusu var: **kasada ne var ve bugün ne kaldı?** Geri kalan ikinci plandadır |
| Apple HIG, yerleşim | En önemli öğe üstte ve başta. İlgili öğeler gruplanır (boşluk, kap ya da çizgiyle). Hizalı öğeler ilişkili okunur. Ayrıntı kademeli açılır. Tutarlı boşluk taramayı kolaylaştırır. Büyük yazıda yan yana öğeler alt alta iner | Kart içinde kart olmaz; bir grup = bir kap. Listeler 3–5 satırla başlar, gerisi `Tümü`de |
| Apple, iOS 26 | Hiyerarşi sabit değildir: arayüz bağlama göre öne çıkarır, gizler, sadeleştirir. Davranış aynı kalır, görünüş duruma uyar | Birincil düğme duruma göre değişir (gün sonu → sayım → fark); iş bitince düğme kalkar, sayfa sakinleşir |
| Monzo ana sayfa yenilemesi | Uygulama tasarımını aşmıştı; sadelik "karmaşaya düzen getirmek"tir, bir şey silmek değil. Asıl işler (bakiye, arama) üstte | Kasa'nın bütün işleri kalır, ama dört kat değil iki katlı bir düzende |
| Google, Material 3 Expressive araştırması | Önemli eylemi daha büyük, ayrı renkli ve elin yakınına koymak bulunmasını belirgin hızlandırdı; yaşlı kullanıcılarda fark daha da büyüktü. Bir azınlık daha sakin sürümü tercih etti | Ekranda **tek** dolu düğme; diğer işler sessiz kutular |
| Square, gün sonu | Gün sonu bir kontrol listesidir: açık işler önizlemede gösterilir ve oradan tamamlanır | "Bugün" iki adımlı bir listedir (gün sonu, sayım); sıradaki adım düğmedir |
| Shopify POS, kasa sayımı | Sayılan tutar beklenenle karşılaştırılır; fark varsa önce yeniden sayılır, sonra sebebi yazılır. "Kör sayım": personel beklenen tutarı görmeden sayar | Fark çıkınca `Yeniden say` her zaman yanında durur. Kör sayım sayım paneli (tur 2) için not edildi; karar değildir |

## 2. Bugünkü sayfa neden kötü duruyor

| Sorun | Hangi ilkeyi bozuyor |
|---|---|
| İlk ekranda iki büyük siyah düğme ve iki büyük tutar yarışıyor | Tek odak / hiyerarşi |
| Gün sonu ve sayım iki ayrı kartta, tarih iki ayrı biçimde | Gruplama / tutarlılık |
| POS bölümünde başlık, iç başlık, eylem, liste, son yatış ve `Tümü` iç içe | Kart içinde kart; kademeli açılım yok |
| `+₺0,00` ve `-₺0,00` satırları | Gerekeni koy, fazlasını koyma |
| Her yoldaki satırda kırmızı kapsül; satır adı `12 Kasım gün sonu` | Renk anlam için kullanılır, süs için değil; satırın kimliği yok |
| `Uygulamaya göre kasada`, `Net varlığa dahildir` | Kısa, doğal dil |
| Sayfa üç ekran boyu | Önemli olan ilk ekrana sığmalı |

## 3. Kasa'nın tasarım ilkeleri

1. **İlk ekran tek soruyu cevaplar:** kasada ne kadar olmalı, bugün ne kaldı.
   Cevap tek bir kartta durur; altında tek dolu düğme.
2. **Uygulamanın onaylı diliyle akraba:** kişi sayfasının özet kartı (büyük
   tutar + gri alt bölüm) ve kısa işlem kutuları (Ü3) Kasa'da aynı
   anatomiyle kullanılır. Yeni bir kart türü icat edilmez.
3. **Duruma göre öne çıkan:** düğme sıradaki işi söyler; iş bitince kalkar.
   Uyarı yalnız gerektiğinde ve tek kısa satırdır.
4. **Bir grup, bir kap:** bölüm başlığı (18/600) + tek kart + satırlar; iç
   başlık ve kart içinde kart yok.
5. **Renk yalnız anlam:** yeşil giren, kırmızı çıkan ya da gecikme, mavi
   yoldaki para. Satırlar nötrdür; geciken satırın yalnız alt yazısı kırmızı.
6. **Kademeli açılım:** liste en çok 5 satır; tümü ayrı sayfada.
7. **Sıfır ve boş yazılmaz;** hiç kullanılmayan özellik her gün uyarı
   vermez, sessiz bir giriştir (KY4).
8. **Ölçü ortak kuraldan** (brif 10 §8); 360 dp ve 2.0× yazıda taşma yok.

## 4. Panolar

| # | Konu | Durum |
|---|---|---|
| 01 | Sayfanın üstü: durum kartı ve sıradaki iş (A ayrı kart / B tek kart; B'nin K2, K4, K5 ve "iş bitti" hâlleri) | Kullanıcı: kişi sayfasına fazla benzedi, daha yaratıcı olsun; önce sayfanın bütünü |
| 02 | Ana sayfanın bütünü, dört düzen: 1 önce iş (iki adımlı izleyici), 2 dört kutu, 3 para nerede (kasada / bankadan gelecek çubuğu + yapılacaklar), 4 günler (hafta şeridi) | Çizildi, karar bekliyor; öneri 4 |
| 03 | Düzen 4'ün dış göz turundan sonraki hâli: R1 satırlarla, R2 sıralı adımlarla; R2'nin K2, 360 dp ve koyu hâlleri | Çizildi, karar bekliyor; öneri R2 |
| 04 | Üst tutar (kullanıcı: zayıf): Ü1 ortalı + iki hap, Ü2 günün hesabı (günün başı · giren · çıkan), Ü3 koyu kasa kartı | Öneri Ü2 |
| 05 | Bugünün adımları (kullanıcı: sola yaslı, geliştirilebilir): A1 ortalı izleyici, A2 iki kutu; K1 ve K2 | Öneri A1 |
| — | Nakit işleri kartı: kullanıcı iyi buldu, dokunulmadı | — |
| 06 | Bankadan gelecek (kullanıcı: POS'larım ve tahsilat ekleme yok; başlık ile satırlar arasında başlık–satır ilişkisi): B1 eylemler bölüm başlığında, B2 araç çubuğu, B2 boş hâli | Öneri B2 |
| 07 | Ü2 + A1 + nakit işleri + B2 tam sayfa: K1, K2, 360 dp, koyu | Karar bekliyor |
| — | Kullanıcı (pano 04–07): adımlar A2 (iki kutu) A1'den iyi; üst tutar seçenekleri beğenilmedi, alttaki gün kartıyla uyumlu olmalı; bankadan gelecekte alttaki araç çubuğu ayrı bir şey gibi; zemin/kart notu denensin | — |
| 08 | Üst tutar ikinci tur, gün kartıyla (A2) birlikte: T1 kutulu, T2 fiş, T3 tek kart (K1, K2) | Karar bekliyor; öneri T3 |
| 09 | Bankadan gelecek ikinci tur: K1 eylemler başta (iki hap), K2 iki kart (özet + araç çubuğu, ayrı liste), K3 liste satırları | Karar bekliyor; öneri K2 |
| 10 | Zemin ile kart: Z1 bugün (#F7F8F9 + kenar), Z2 #F0F1F4 kenarsız, Z3 Z2 + hafif gölge, Z2 koyu | Karar bekliyor; öneri Z2 (uygulama geneli; ayrı karar) |
| — | Kullanıcı (pano 08–10, 30 Kasım gece): üst kısım daha yaratıcı olmalı (T3'te sağ boş), bankadan gelecekte K2'nin iki kartı kötü, Z2 ile Apple renkleri sorulsun, ana sayfaya eklenecek özellikler çizilsin | — |
| 11 | Renkler: bugün, Z2, Apple iOS (açık ve koyu), Özet benzeri genel örnekle ve kartelayla | Karar bekliyor; öneri Z2 (uygulama geneli) |
| 12 | Üst kısım üçüncü tur: U1 çubuklu hafta (şerit + grafik tek parça, sağ üstte 7 günlük değişim), U2 halka, U3 eğri; U1'in K2, 360 dp, koyu hâlleri | Karar bekliyor; öneri U1 |
| 13 | Bankadan gelecek üçüncü tur, tek kart: Y1 dağılım çubuğu (gecikti · bugün · sonra) + dipte eylem satırı, Y2 başlıkta düğmeler, Y3 hap düğme; Y1 koyu | Karar bekliyor; öneri Y1 |
| 14 | Özellikler: tam sayfa (U1 + Bu hafta + nakit işleri + Y1), Ö2+Ö3 Bu hafta kartı, Ö4 banknot sayacı (sayım paneli), Ö5 Günler (ayın farkı), Ö6 Hatırlatmalar'da gün sonu | Karar bekliyor |
| — | Kullanıcı (pano 11–14): Apple renkleri (açık ve koyu) kullanılsın; U3'ün eğrisi beğenildi; bankadan gelecekte dağılım çubuğu iyi değil, çoğu gün "bugün" vardır; Bu hafta satırları gerçek veride nasıl; sayım önce toplam tutar, banknot isteğe bağlı, bozuk para; Günler bu haftayla başlar, Tümü aylara bölünür | — |
| 15 | Üst kısım: V1 eğrili hafta (eğri kart genişliğinde, günler eğrinin ekseni), V2 sağda eğri; K2, 360, koyu (Apple renkleri) | Karar bekliyor; öneri V1 |
| 16 | Bankadan gelecek dördüncü tur: B1 bugün önde (bugün yoksa sıradaki gün), B2 güne göre gruplu, B3 POS kutuları; B1 koyu | Karar bekliyor; öneri B1 |
| 17 | Bu hafta: H1 özet kutuları + en yakın üç kayıt (uzun adlar, çok kayıt, tek taraf), H2 yalnız liste | Karar bekliyor; öneri H1 |
| 18 | Sayım: S1 toplam tutar (açılış), tuttu hâli, S2 banknotla (madeni para tek tutar), koyu | Karar bekliyor |
| 19 | Günler: G1 bu hafta (dönem özeti + günler), G2 Tümü (aylara bölünmüş), G3 dönem seçici (ortak filtre paneli), koyu | Karar bekliyor |
| 20 | Önerilerle tam sayfa: V1 + H1 + nakit işleri + B1, açık ve koyu (K2) | Karar bekliyor |
| — | Kullanıcı (pano 15–19): eğri iyi ama üst kısım değil ("bu hafta ₺1.220" belirsiz; girdi/çıktı sağa); tahsilatlarda "bugün" çoğu gün 0, çok yazı ve sayı; Bu hafta satırları iki kayıt gibi okunuyor, tek taraf kötü, Planlananlar bağlantısı kayboldu; sayımda fark rozeti büyük tutarda kötü, madeni para açıklaması fazla; Günler satırları karmaşık, Tümü'de ay ayrıntısı kendini tekrar ediyor, "satış" belirsiz | — |
| 21 | Üst kısım: tek sayı, sağda giren/çıkan, balonsuz eğri, iki katlı gün ekseni; güne dokununca o günün kapanışı; K2, büyük tutar 360 dp, koyu | Karar bekliyor |
| 22 | Bankadan gelecek: C1 toplam + sıradaki gün (önerim), C2 toplam başlıkta, C3 tek satır özet; satırın adı POS, altında hangi gün sonundan geldiği | Karar bekliyor; öneri C1 |
| 23 | Kasada bu hafta: W1 her satır tek kayıt, tutar işaretli, dipte iki toplam, başlıkta Planlananlar; uzun adlar, yalnız ödeme, koyu | Karar bekliyor |
| 24 | Sayım: sonuç fiş gibi (olmalı, sayılan, fark), rozet yok; tuttu, büyük tutar 360 dp, koyu | Karar bekliyor |
| 25 | Günler: dönem özeti (gün sonu toplamı, sayım farkı), satırda gün · gün sonu tutarı · sayım; Tümü aylara bölünmüş tek liste | Karar bekliyor |
| 26 | Önerilerle tam sayfa, açık ve koyu (K2) | Karar bekliyor |
| 27 | Girdi/çıktı: kuruş (hep, hiç, 10.000 üstü, sıfırsa yok) ve okların rengi | **Karar (kullanıcı):** kuruş sıfırsa yazılmaz (`debtWholeAmount` kuralı), oklar renksiz. Üst kısım pano 21'in önerisiyle kabul |
| 28 | Bankadan gelecek renk: D1 mavi aile, D2 sakin, D3 toplam başlıkta; "Sıradaki" kalktı | Öneri D2; satır simgesi soruldu → pano 29 |
| 29 | Bankadan gelecek satır simgesi: L1 işlemin simgesi, L2 paranın geleceği bankanın logosu, L3 kişinin baş harfi | **Karar (kullanıcı):** L2 ve D2. Dipteki eylem satırı (Tahsilat · Hesaba geçti · POS'larım) büyüsün. POS formuna da kredideki gibi hazır banka listesi (logolu) gelir |
| — | Kullanıcı: "Kasada bu hafta" kalkar (kasaya bağlı plan az; Planlananlar ve Özet zaten gösteriyor). Planlananlar'a hesap filtresi fikri yapılacaklara. Nakit işlerini başlıksız gün sonunun altına koymak kötü durur; dış göz incelemesi istendi | — |
| 30 | Ana sayfa, dış göz: P2 bugünkü karar (üst kart üç iş) / P1 her kart tek iş: Kasa kartı (durum, hafta, dipte nakit işleri) + Bugün bölümü + Bankadan gelecek; K2, gün sonu kullanmayan (KY4), koyu | Karar bekliyor; öneri P1 |
| — | Kullanıcı: P1 yerine P2 (tek büyük kart) beğenildi, daha iyisi istendi. **Kararlar:** "Kendime aldım" iki yerde kalır (ana sayfa + fark paneli, A); girdi/çıktıya dokununca İşlemler "Kasa · Bugün" süzülmüş açılır; İşlemler'in filtresine Hesap bölümü ve Dönem'e Bugün eklenir (sunucu hazır: `accountId`, `dateFrom`/`dateTo`) | — |
| 31 | Tek büyük kart, nakit işlerinin yeri: N1 tutar ve haftanın hemen altında, Bugün ince boşlukla; N2 kartın altında yuvarlak düğmeler; N3 kartın dibinde; N1 K2 ve koyu | **Karar (kullanıcı): N1.** Adım kutularındaki tutarlar da girdi/çıktının kuralına bağlanır (kuruş sıfırsa yazılmaz: `₺10.620 · Z 3143`, `₺120 eksik`) |
| — | Kullanıcı: sayım (pano 24) iyi; Günler (25) beğenilmedi, senaryolarla yeniden düşünülsün | — |
| 32 | Günler, senaryolar G1–G5 (ay içinde kaç kez eksik; geçmiş gün sonunu düzeltme; gün sonu kullanmayan; kapalı günler; hangi gün çok satılıyor): ay takvimi (hücrede gün sonu tutarı ve sayım işareti, ay okla gezilir), ayın iki sayısı, farkı olan günler; güne dokununca gün ayrıntısı; kuaför hâli; liste karşılaştırması; koyu | Karar bekliyor; öneri takvim |
| — | Kullanıcı (pano 32): mantık iyi; fazla çıkan gün kırmızı olmamalı; alttaki iki sütunlu özet kötü duruyor; farkı olan günlerin açıklamaları kötü; simge ve logo denensin | — |
| 33 | Günler ikinci tur: işaretler biçimle (tik tuttu, kırmızı aşağı ok eksik, yeşil yukarı ok fazla) + işaret açıklaması; A takvim + simgeli iki kutu (gün sonu çubuklu, sayım farkı eksik/fazla sayılı); B halkalı özet üstte; farkı olan günlerde satır kaydın durumunu söyler (Henüz kaydedilmedi · Kaydet, Gelir olarak yazıldı, Kendime aldım); gün ayrıntısında kartlı satış POS'lara bölünür, banka logolarıyla | Karar bekliyor; öneri A |
| 34–36 | Günler üçüncü/son tur: pazar dahil (özet ayın geçen günlerini sayar: "Girilen: 29 / 29 gün"); büyük tutar hücrede "112 bin", "1,25 mn"; "Kaydet ›" tutarla aynı sağ hizada; sayım kutusu: büyük tutarın yanında eksik/fazla sayısı, çubuk tuttu/eksik/fazla/sayılmadı, altta "Sayılan: 27 / 29 gün"; gün ayrıntısında "Toplam"ın önünde Σ simgesi (yazı normal), sayım bloğu önceki hâli. 35 kusurlu (sayım başlığı kesiliyordu), 36 son hâl | Karar bekliyor |
| 37 | Günler son hâli: sayım kutusunda eksik/fazla sayıları kalktı (büyük farkta sığmaz; bilgi çubukta ve farkı olan günlerde) | **Karar (kullanıcı):** Günler kabul (takvim, A) |
| 38 | İlk kurulum (KY2): nakit hesap varsa seçim ekranı (İşletme ve kapsamı boş nakit hesaplar + Yeni kasa hesabı; şahsi cüzdan listelenmez), yoksa "Kasada şu an ne kadar para var?"; kasanın ilk günü (tek nokta, not, önceki günler soluk, sıfır giren/çıkan yazılmaz) ve üçüncü günü (eğri açılış gününden); POS yoksa bankadan gelecek çizilmez | Karar bekliyor |
| — | Kullanıcı (pano 38): düğmeler neden en altta; içerik ortalansın; boş hâller özellikle düşünülsün | — |
| 39 | İlk kurulum ikinci tur: K-A ortada tek blok, K-B alttan panel, K-C sayfanın boş hâli (üç özellik satırı) | 40 ile yerini aldı |
| 40 | Boş hâller: kurulum K-D (kasa kartının örnek önizlemesi + "Kasanızı kuralım" + soru + seçenekler + düğme, ortada); bankadan gelecek yolda para yok (yeşil tik, son yatış banka logosuyla, eylemler kalır; POS yoksa bölüm yok); Günler bu ay fark yok ("Fark yok", "Bu ay her sayım tuttu"); Günler hiç kayıt yok (boş takvim + açıklayan kart + "Bugünün gün sonunu gir") | Karar bekliyor; öneri K-D |
| — | Kullanıcı (pano 40): "Kasada olmalı" iyi değil; tutar alanı fazla büyük; kasa seçildikten sonraki sayfa ve POS yokken boş hâl; Günler'in hiç kayıt yok hâli; üst kartın boş hâli | — |
| 41 | Tutarın adı (öneri "Kayıtlara göre kasada"; denenen "Kasada beklenen", "Kasadaki para"); kurulum yeni cümle ve 28'lik tutar alanı; ilk gün üst kartı ("Bugün açıldı", kesik örnek eğri, geçmiş günler soluk); POS yokken bankadan gelecek davet kartı (logolar, "POS ekle" çerçeveli, "Kartla satış yapmıyorum" gizler); Günler hiç kayıt yok (sade takvim + örnek gün kutusu ve parçalarının adı + bugünün işi) | Karar bekliyor |
| 42 | Boş hâller son hâli: tutarın adı **`Kasada olması gereken`** (kullanıcı), POS davet kartında yalnız `POS ekle`; tutar alanı 42'de 56 dp çizildi ama kullanıcı **41'deki hâlini** seçti (kutu 64, yazı 28), yeniden çizilmedi | **Karar (kullanıcı):** boş hâller kabul. Plan `05-PLAN.md` |
| 43 | KY1, kasa olmayan nakit hesabın sayımı (K2'de seçici kalkınca boşta kaldı): A bakiye kartının dibinde gri şerit (son sayımın günü ve sonucu, `Say ›`; fark çıktıysa `Farkı kaydet ›`), B başlıkta simge, C hesap ayarlarında satır; A 360 dp | Karar bekliyor; öneri A |

## Kaynaklar

- Apple, Human Interface Guidelines — Design principles:
  https://developer.apple.com/design/human-interface-guidelines/design-principles
- Apple, Human Interface Guidelines — Layout:
  https://developer.apple.com/design/human-interface-guidelines/layout
- Monzo, How we built the new Home screen:
  https://www.monzo.com/blog/how-we-built-the-new-home-screen
- Google Design, Expressive Material Design research:
  https://design.google/library/expressive-material-design-google-research
- Square, Close of day / cash drawer: https://squareup.com/help/article/6566 ,
  https://square.com/help/us/en/article/5152
- Shopify, Balancing a cash drawer: https://www.shopify.com/blog/balancing-a-cash-drawer ;
  Register shifts: https://help.shopify.com/manual/sell-in-person/setup/register-shifts

## 5. Dış göz turu (pano 02 → 03, 30 Kasım)

Dört düzen ilk kez gören biri gibi incelendi. Bulgular ve yapılan:

| Bulgu | Neden sorun | Pano 03'te |
|---|---|---|
| Kırmızı iki anlamda: kasadan çıkan para ve sorun (gecikti, eksik) | Göz sorunu ayırt edemiyor; kasadan çıkan para bir aktarım da olabilir, gider değildir | Giren/çıkan renksiz, okla; kırmızı yalnız sorun |
| Ekranda beş renk rolü aynı anda (yeşil, kırmızı, mavi, siyah, gri kapsüller) | Renk uyumu dağılıyor, hiçbiri öne çıkmıyor | Kural: kırmızı = sorun, yeşil = tuttu, mavi = yalnız bankadan gelecek toplamı, siyah = tek birincil düğme ve seçili gün |
| Geciken satırda dolu kırmızı kapsül | Sayfanın en güçlü rengi küçük bir satırda; düğmeyle yarışıyor | Kapsül nötr; yalnız `8 gün gecikti` kırmızı |
| Şeritteki noktalar yalnız renkle ayrılıyor | Bilgi yalnız renkle taşınmaz (brif §8) | Tik (tuttu), ünlem (fark), boş halka (sayılmadı) |
| Yuvarlak nakit düğmeleri gri zeminde içi boş halkalar | Soluk; dört ayrı nesne gibi | Tek kartta üç hücre (bir grup, bir kap) |
| Tutar sol kenarda kartlardan 4 dp içeride | Hizasız öğe ilişkisiz okunur | Başlıkla aynı hizada |
| 360 dp'de POS satırlarının alt yazısı kesiliyor | Gün bilgisi kayboluyor | Beklenen gün sağda, tutarın altında |
| Bankada toplam, hap, satırlar ve son yatış aynı katmanda | Dört seviye tek kartta | Toplam başta, son yatış ve işaretleme gri alt şeritte |

Uygulamanın genel paletine dair not (Kasa'ya özel değil): açık temada zemin
`#F7F8F9` ile kart `#FFFFFF` çok yakın; kartları yalnız 1 px kenar ayırıyor.
Değiştirmek bütün uygulamayı etkiler; şimdilik yalnız not.
