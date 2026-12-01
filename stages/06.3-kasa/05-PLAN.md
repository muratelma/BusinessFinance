# Kasa — uygulama planı (1 Aralık 2026)

Tasarım turu (30 Kasım – 1 Aralık, panolar `tasarim-onizleme/kasa-2026-11-30/`
01–42) bitti ya da hangi sayfaların kaldığı belli. Bu belge kararlaşanların
listesini, tasarlanmamış sayfaları ve sunucu ile Flutter işinin sırasını
tutar. Kod bu belgeyle başlar; her faz kendi testleri ve belgeleriyle tek
commit olur (kullanıcı onayıyla).

## 1. Kararlaşanlar (kodun kaynağı)

| Konu | Karar | Pano |
|---|---|---|
| Renkler | Apple: açık zemin `#F2F2F7`, kart `#FFFFFF` kenarsız; koyu `#000000` / `#1C1C1E`. **Uygulama geneli** ayrı karar (backlog 27) | 11 |
| Üst kart (N1) | Tek büyük kart: `Kasada olması gereken` + tutar; sağda girdi/çıktı (kuruş sıfırsa yazılmaz, oklar renksiz, sıfır taraf hiç yazılmaz, dokununca İşlemler `Kasa · Bugün`); balonsuz eğri, güne dokununca o günün kapanışı; iki katlı gün ekseni ve işaretler; nakit işleri (Kasadan öde · Aktar · Kendime aldım) tutarın altında; ince boşluk; `Bugün · 30 Kasım` + `Günler ›`, iki adım kutusu (tutarlar kuruşsuz kuralıyla), tek dolu düğme | 21, 27, 31 |
| Bankadan gelecek | D2 sakin (toplam siyah `Yolda`, `4 tahsilat`), L2 satırın solunda paranın geleceği bankanın logosu (bilinmeyen POS baş harf), satır adı POS (kartla tahsilde kişi), alt satır `28 Kas gün sonu`; dipte büyük eylem satırı (Tahsilat · Hesaba geçti · POS'larım) | 28, 29, 30 |
| Kasada bu hafta | **Kalktı** | — |
| Kendime aldım | İki yerde: ana sayfa nakit işleri ve sayım farkı paneli (A) | — |
| Sayım paneli | Açılışta toplam tutar; altında fiş gibi `Olmalı / Sayılan / Fark` (rozet yok), `Tuttu`; `Banknotla say ›` (banknot adedi, madeni para tek tutar; **çizimi uygulanırken özenle**, `Kasayı say` kadar derli toplu) | 24 |
| Günler | Ay takvimi (pazar dahil; hücrede gün sonu tutarı, 100 bin üstü `112 bin`, milyon `1,25 mn`; işaretler tik / kırmızı aşağı ok / yeşil yukarı ok + açıklama satırı); iki kutu (Gün sonu: `Girilen: 29 / 29 gün`; Sayım farkı: tutar, bölmeli çubuk, `Sayılan: 27 / 29 gün`); `Farkı olan günler` (durum: `Henüz kaydedilmedi · Kaydet ›`, `Gelir olarak yazıldı`, `Kendime aldım`); gün ayrıntısı paneli (kartlı satış POS'lara bölünmüş, banka logolu; `Toplam` Σ simgeli; `Gün sonunu aç`, `Farkı kaydet`) | 33, 37 |
| Boş hâller | Kurulum K-D (örnek önizleme + `Kasanızı kuralım` + soru + seçenekler + düğme, ortada; tutar alanı **pano 41'deki gibi**: kutu 64 dp, yazı `AppTextSizes.amount` 28); ilk gün üst kartı (`Bugün açıldı`, kesik örnek eğri); POS yokken davet kartı (`POS ekle`, çerçeveli); yolda para yok (yeşil tik, son yatış); bu ay fark yok; Günler hiç kayıt yok (örnek gün kutusu) | 40, 42 |
| İşlemler | Filtre paneline **Hesap** bölümü, Dönem'e **Bugün** (sunucu hazır: `accountId`, `dateFrom/dateTo`) | — |

Önceki kararlar geçerli: D1 (hesapta kasa işareti), KY1–KY8 (`03-SENARYOLAR.md`),
D3–D6 (`02-KARARLAR.md`); şema ve sözleşme onayı verildi (30 Kasım 2026).

## 2. Henüz tasarlanmamış sayfalar

Kod başlamadan ya da ilgili faz gelmeden pano yöntemiyle tasarlanır:

| Sayfa | Not |
|---|---|
| Bankadan gelecek `Tümü` sayfası ve filtresi | Yoldaki ve hesaba geçen tahsilatlar; POS, dönem, durum filtresi (K11 kararı) |
| POS ekle / düzenle formu | Kredideki banka seçici (logolu hazır bankalar) — POS'un bankası logonun kaynağı |
| Tahsilat ekle | Bugünkü POS tahsilat formu yeni dille |
| Hesaba geçti (yatış) paneli | Bugünkü yatış paneli yeni dille |
| Gün sonu paneli | Bugünkü panel; yeni dile uyum ve D4 (kasa alanı kalkar) |
| Banknotla say | Pano 18'deki çizim; uygularken toparlanır |
| Hesap sayfasında sayım (KY1) | Karar A (her nakit hesap kendi sayfasından sayılır) verildi, yerleşim çizilmedi: hesap sayfasında `Sayımı gir`in yeri ve sayımdan sonra farkın nerede kaydedileceği. **K2'den beri kasa olmayan nakit hesap (çelik kasa, cüzdan) hiçbir yerde sayılamıyor** (eski seçici kalktı); K3'ün ilk işi. Sunucu hazır (`cash-counts/today?accountId=`, D3 sapması) |
| Kasadan öde · Aktar · Kendime aldım | Var olan formlar; **ön seçim uygulandı (1 Aralık 2026)**: `Kasadan öde` gider formunu, `Aktar` transferi kasa seçili açar. Formların yeni dili kalır |

## 3. Sunucu (K1)

1. **Kasa işareti:** `Account.IsCashRegister` (kullanıcı başına en çok bir;
   süzgeçli tekil indeks), migration (veri kaybettirmez, kolon nullable/false),
   yedek **v18**, hesap uçlarında işaret ve `PUT /accounts/{id}/cash-register`.
   Kurulum: var olan hesabı işaretle ya da `Kasa` adlı nakit hesap aç ve işaretle
   (tek istek, açılış tutarıyla).
2. **D4:** gün sonu isteğinden `cashAccountId` kalkar; nakit satış işaretli
   kasaya yazılır; kasa yoksa `day_closes.cash_register_missing`.
3. **D6 / D3 / D5:** "zaten girilmiş" okumaları kasayı okur; sayım kapsam
   sormaz (işletmesi olanda İşletme); fark kaydı kapsamı testle korunur.
4. **Kasa özeti okuması** (`GET /api/v1/cash-register/overview`): kasada olması
   gereken, bugünün girdi/çıktısı, son 7 günün kapanış bakiyeleri ve gün
   durumları (gün sonu var mı, sayım sonucu), bugünün adımları, yoldaki para
   (toplam, satırlar: POS/kişi, bankası, satışın günü, beklenen gün, gecikme),
   son yatış.
5. **Günler okuması** (`GET /api/v1/cash-register/days?month=`): gün başına
   gün sonu toplamı ve POS'lara bölünüşü, sayım (olmalı, sayılan, fark, fark
   kaydının durumu ve türü); ayın toplamları ve sayılan gün.
6. **POS'un bankası:** `PosDefinition.BankKey` (nullable; banka kataloğundaki
   anahtar). Logo için; eski POS'ta boş (baş harf).
7. Testler: API (sahiplik, kurulum, D4 red, okumaların SQL'e karşı doğruluğu),
   yedek v18 gidiş-dönüş, migration; belgeler (sözleşme, `architecture`,
   `restore-runbook`, `permissions`, `tests`).

**Durum (1 Aralık 2026): K1 uygulandı.** Yedi madde de kodda; ilgili testler
SQL dahil geçti. Uç ve alan adları: `PUT`/`DELETE /api/v1/accounts/{id}/cash-register`,
`POST /api/v1/cash-register` (kurulum: `accountId` ya da `openingBalance`,
isteğe bağlı `name`), `GET /api/v1/cash-register/overview?date=`,
`GET /api/v1/cash-register/days?month=yyyy-MM`; hesapta `isCashRegister`, POS'ta
`bankKey`; gün sonu isteğinde `cashAccountId` yok, kasasızken
`409 day_closes.cash_register_missing`.

### Sapmalar (başlangıç tasarımından; iç tasarım)

| Yazılı olan | Yapılan | Gerekçe |
|---|---|---|
| Yalnız `PUT /accounts/{id}/cash-register` | Ayrıca `DELETE` (işareti kaldırma) ve kurulum için ayrı `POST /api/v1/cash-register` | Hesap formundaki `Kasa olarak kullan` kapatılabilmeli; kurulum yeni hesap açtığı için hesap ucuna sığmıyor |
| Günler: gün başına okuma | Yalnız gün sonu ya da sayımı olan günler döner; takvimi istemci çizer, `elapsedDays` ayın geçen günüdür | Boş günleri göndermek veri taşımıyor |
| Sayım kapsamı (D3) yalnız kasa | Kasa olmayan nakit hesabın sayımında taraf bulunamazsa işletmesi olmayan kullanıcıda `Şahsi` (eskiden `scope_unresolved`) | ADR 0020'nin "işletmesi olmayanda `Şahsi`" kuralı; KY1 (her nakit hesap kendi sayfasından sayılır) için gerekli |
| — | Kasa değişimi iki yazmadır (önce eskisi kalkar) ve tek veritabanı işleminde | Süzgeçli tekil indeks tek `SaveChanges`'ta sırayı garanti etmiyor |

**K2'ye kadar uygulamadaki etki:** bugünkü gün sonu paneli `cashAccountId`
gönderiyor; sunucu artık onu okumuyor. Kasa işaretlenmemiş kullanıcıda nakitli
gün sonu `cash_register_missing` ile reddedilir; kurulum ekranı K2'de gelir.

## 4. Flutter

- **K2:** kurulum (K-D), Kasa ana sayfası (N1 + bankadan gelecek D2/L2 +
  boş hâller), sayım paneli (toplam + banknot), Günler + gün ayrıntısı;
  hesap formunda kasa işareti (KY2'nin sonradan değiştirme yolu); İşlemler
  filtre ekleri. Eski Kasa sayfası, `Son sayımlar` ve geçmiş simgesi kalkar.
**Durum (1 Aralık 2026): K2 uygulandı** (commit edilmedi; kullanıcının
emülatör denemesini bekliyor). Sekiz adım kodda: veri katmanı ve DTO'lar,
gün sonundan kasa alanı (D4), kurulum (pano 40–42), Kasa ana sayfası (pano
21, 27, 31 N1; bankadan gelecek 28–30; boş hâller), sayım paneli (pano 24,
banknot pano 18), Günler ve gün ayrıntısı (pano 33, 37), hesap formunda
`Kasa olarak kullan` ve Hesaplar'da `Kasa`, İşlemler'e `Bugün` ve `Hesap`
süzgeci (girdi/çıktı İşlemler'i `Kasa · Bugün` açar). Panolarla 412 ve 360
dp'de yan yana karşılaştırıldı (`test/screenshots/kasa_k2_screenshot_test.dart`).

### Sapmalar (K2)

| Yazılı olan | Yapılan | Gerekçe |
|---|---|---|
| Gün sonu adımı `₺10.620 · Z 3143` (sunucuda yalnız nakit ve kart ayrı) | Özetin gün sonu adımına `total` ve `zNumber` eklendi (iç tasarım) | İstemci toplama yapmaz; Z no özette yoktu |
| Hesaplar'da `Kasa` etiketi | Hesaplar okumasına (`accounts/overview`) `isCashRegister` eklendi | Hesaplar sayfası hesap ucunu değil bu okumayı kullanıyor |
| Pano 31: girdi/çıktı sağda, eğrinin noktasıyla hizalı | Pano gibi (1 Aralık düzeltmesi: girdi etiketin, çıktı tutarın satırında; sağ uçları eğrinin son noktasının sağ kenarında; `Bugün açıldı` pano 41'deki gibi tutarın satırında, aynı hizada; dokunma alanı yazının kendi boyu, kullanıcı kararı); yalnız büyük yazıda girdi/çıktı tutarın altına iner ve orada 48 dp | İlk uygulamada sağdaki parça satırın yarısını alıp sola kayıyor, etiket tutardan kopuyordu; büyük yazıda yan yana sığmaz |
| Pano 41: ilk günün kartı `Bugün açıldı` + kesik örnek eğri | Örnek eğri geçmiş altı gün düz ve işaretsizken çizilir; `Bugün açıldı` yalnız kasa bu oturumda kurulduysa | Sunucu kasanın açılış gününü göndermiyor; düz çizgi "veri yok"u "hareket yok"tan ayıramaz |
| Pano 37: farkı olan her günde `Kaydet ›` | `Kaydet ›` yalnız güncel sayımda (bugünün sayımı, sonrasında kayıt girmemiş) | Kural: fark yalnız güncel sayıma yazılır (`CashCount.RequiresRecount`) |
| Panolarda kural cümleleri yok | Eski kartın kural cümleleri (yeniden sayım gerekçesi, iptal edilen fark kaydı, önceki sayımın farkı, aynı fark) adımların altında tek kısa satır | Kullanıcı kararları (KS1–KS4, 8 Ekim) ekranda söylenmeli; ilke 3 "tek kısa satır" |
| Banknot sayacı pano 18'deki gibi ince | Sayaç düğmeleri ve adet alanı 48 dp; adet klavyeyle de yazılır; madeni para çerçeveli kutuda (56 dp), altında açıklama yok (kullanıcı, 1 Aralık 2026) | Dokunma kapısı (erişilebilirlik testi); pano 18 turundaki "madeni para açıklaması fazla" notu |

- **K3:** §2'deki sayfaların tasarımı (pano) ve uygulaması: Bankadan gelecek
  Tümü + filtre, POS formu (banka seçici), tahsilat ve yatış panelleri, gün
  sonu paneli uyumu. **Adımların altındaki kural cümleleri** de K3'te
  düşünülür (kullanıcı, 1 Aralık 2026): önceki sayımın farkı ("… sayımında
  eksik çıkmıştı"), sayımdan sonra kayıt girildi / yeniden sayın, fark kaydı
  iptal edildi, fark son sayımdakiyle aynı. Panolarda yoktu; K2'de eski
  kararlardan (KS1–KS4) tek kısa satır olarak kaldı.
- **K4:** Apple renkleri uygulama genelinde (backlog 27; ayrı karar, önce
  bir iki sayfada gösterilir).

## 5. Sıra ve çalışma biçimi

1. **K1 sunucu** — tasarımdan bağımsız; önce bu. Migration ve sözleşme
   değişikliği incelenerek; SQL testleriyle.
2. **K2 Flutter** — tasarımı bitmiş sayfalar. Ölçüler ortak kuraldan;
   pano ile yan yana kare karşılaştırması; kullanıcının emülatör testi.
3. **K3** — kalan sayfalar önce panoyla, sonra kod.
4. **K4** — renkler.
5. Grup 7 (Z okuma) gerçek örnek bekliyor; bu planın dışında.

Her faz sonunda ilgili testler; commit'ten önce tam koşu; dosyalar tek tek
eklenir (paralel çalışma varsa onun yolları dışarıda kalır).
