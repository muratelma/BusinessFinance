# Kimlik ve İzin Akışları

## Akış okuma sözleşmesi

Kritik akışlarda aktör Flutter istemcisindeki kullanıcıdır. Başlangıç koşulu
yerel SQL ve API'nin hazır, Android APK'nın veya yerel web istemcisinin doğru
`API_BASE_URL` ile çalışmasıdır. Web denemesi ayrıca yapılandırılmış Development
CORS origin'ini ister. Başarı sonucu yalnız JWT'deki current user'a ait verinin
kalıcılaşıp görünmesidir. `[TB]` güven sınırı geçişini, `ALLOW/DENY`
yetkilendirme kararını gösterir.

## API başlangıç ve hata pipeline'ı

```text
HTTP request
  -> Global exception boundary
  -> HTTPS redirection
  -> Development CORS (yalnız yapılandırılmış yerel web origin'i)
  -> route/endpoint
  -> Application use case
  -> HTTP response

Beklenmeyen exception
  -> güvenli 500 ProblemDetails
  -> kararlı server.unexpected_error kodu + traceId
  -> exception mesajı response'a girmez
```

OpenAPI yalnız Development ortamında `/openapi/v1.json` adresinden sunulur.
Use case DI kayıtları API composition root'unda tutulur; Application katmanı DI
framework'ü veya ASP.NET Core bağımlılığı almaz.

## Kayıt

```text
POST /api/v1/auth/register (email + parola + hasBusiness + username JSON)
  -> RegisterRequest -> RegisterUserCommand
  -> RegisterUserUseCase
  -> kullanıcı adı normalize edilir ve kurala bakılır (Usernames)
     -> kural dışı: 400 authentication.invalid_username, hiçbir şey yazılmaz
  -> IIdentityAccountService
     -> ad alınmışsa 409 authentication.username_taken
  -> Identity UserManager
  -> parola politikası + hash + normalize e-posta
  -> UserProfile (hasBusiness) yazılır
  -> 201 RegisterResponse (UserId + e-posta)
```

**Kullanıcı adı** (Aşama 06.4, 8 Kasım 2026) Identity'nin `UserName`'idir:
3–30 karakter; İngilizce harf, rakam, nokta, alt çizgi ve tire; büyük-küçük
harf fark etmez, küçük harfle saklanır (`Usernames`, istemcide
`AuthValidation.username`). Türkçe harf yoktur ("yılmaz" ile "yilmaz" iki
ayrı kişi olurdu); `@` yoktur (girişteki tek alan e-postayı kullanıcı adından
bu işaretle ayırır). `username` isteğe bağlıdır: gönderilmezse kullanıcı adı
e-postadır; uygulama her zaman gönderir. Şema değişmedi; kullanıcı adından
önce açılmış hesaplara `BackfillUsernamesFromEmail` e-postanın `@` öncesinden
ad yazdı.

Kayıt formu adı alandan çıkınca ve `Hesap oluştur`'a basınca sorar:

```text
GET /api/v1/auth/username-availability?username=  (anonim)
  -> normalize + kural (kural dışı: 400 authentication.invalid_username)
  -> 200 { username, available }
  -> IP başına dakikada 30 istek (girişin 10'luk hakkını tüketmez)
```

Cevap kesin değildir; kayıt anında ad alınmışsa kayıt
`authentication.username_taken` ile reddedilir ve kişi forma döner.

Parola yalnız doğrulama/hash girdisidir; response veya Domain finans nesnesine
girmez. Identity kullanıcı ve parola hash'i EF Core store üzerinden SQL
Server'da kalıcıdır.

`hasBusiness` onboarding'in tek sorusudur ve **hiçbir özelliği kapatmaz**:
yalnız hangi varsayılan kategori setiyle başlanacağını ve kapsam boyutunun
arayüzde görünüp görünmeyeceğini belirler. Gönderilmezse "işletmesi yok"
sayılır. Profil kayıtla aynı akışta yazılır; sonraya bırakmak, kişisel setle
başlayan bir esnafa işletme kalemlerini bir daha hiç veremezdi çünkü set yalnız
hiç kategorisi olmayan kullanıcıya bir kez uygulanır.

İlk `GET /api/v1/categories` çağrısı seti kurar. `GET /api/v1/profile` istemciye
kapsam boyutunu gösterip göstermeyeceğini söyler; `PUT /api/v1/profile` cevabı
değiştirir ve yalnız arayüzü etkiler — kategoriler olduğu gibi kalır.
`Cari hesap` kapısı ve onu açan `hasCounterpartyLedger` işareti 23 Kasım
2026'da istemciden kalktı (ADR 0022, K5/K12): cari, `Borç ve alacak`
sayfasının `İşletme` görünümüdür ve sayfa herkese açıktır.

## Profil ön ayarlı ana gezinme

```text
hasBusiness = true   -> Özet · İşlemler · Kasa      · Diğer
                         Diğer -> Bütçeler

hasBusiness = false  -> Özet · İşlemler · Bütçeler · Diğer
                         Diğer -> Kasa
```

Üçüncü dal aynı shell geri yığınını korur; yalnız etiketi, ikonu ve gösterdiği
ekran profil cevabına göre değişir. Bu bir yetki veya özellik bayrağı değildir.
Profil cevabı sonradan değişirse ana hedef ile `Diğer` altındaki hedef yer
değiştirir; ikisi de erişilebilir kalır (ADR 0013 ve ADR 0015).

## Kasa sayfası (Aşama 06.3 Kasa K2, 1 Aralık 2026)

Kasa sayfası yalnız **kasa olarak işaretli hesabı** gösterir (D1-c); seçici,
`Son sayımlar` ve geçmiş simgesi kalktı. Renkleri Apple paletidir (yalnız
Kasa'da; `AppSurfaces.apple`).

```text
Kasa -> GET /api/v1/cash-register/overview?date=<cihazın günü>   (tek okuma)
     -> kasa yoksa: kurulum (KY2; pano 40–42)
        "Kasanızı kuralım" + örnek önizleme
        nakit hesap varsa: "Kasa olarak hangi hesap kullanılsın?" (adaylar +
          "Yeni kasa hesabı") -> "Bu hesabı kullan"
        yoksa ya da "Yeni kasa hesabı": "Kasada şu an ne kadar para var?" -> "Kasayı aç"
        -> POST /api/v1/cash-register {accountId | openingBalance}
     -> tek büyük kart (pano 31 N1):
        "Kasada olması gereken" + tutar; bugünün girdi/çıktısı (kuruş sıfırsa
          yazılmaz, sıfır taraf yazılmaz; dokununca İşlemler "Kasa · Bugün")
        haftanın eğrisi + iki katlı gün ekseni (sayım işareti: tik / kırmızı
          aşağı ok / yeşil yukarı ok / boş halka); güne dokununca o günün
          kapanışı; ilk günlerde kesik örnek eğri
        nakit işleri: Kasadan öde (gider formu kasa seçili) · Aktar (transfer,
          kasa çıkan hesap) · Kendime aldım
        "Bugün · <gün>" + "Günler ›": iki adım (Gün sonu, Kasa sayımı) ve
          sıradaki işin tek dolu düğmesi; iş bitince düğme kalkar
        hiç gün sonu girmemişte (KY4) yalnız sayım + sessiz "Günün satışını gir"
     -> "Bankadan gelecek": "Yolda" toplamı, satırlar (banka logosu, POS adı ya
        da kişi, "<gün> gün sonu", beklenen gün ya da "N gün gecikti"), dipte
        Tahsilat · Hesaba geçti · POS'larım; "Tümü" tüm tahsilatlar sayfası
        yolda para yoksa "Bütün POS paraları hesaba geçti" + son yatış
        POS yoksa davet: "Kartla satış yapıyor musunuz?" + "POS ekle"
```

## Gün sonu kasa sayımı

```text
Kasa -> "Kasayı say" (ya da sayım adımı)
     -> panel (pano 24): "Kasada ne kadar var?" tek büyük alan
        altında fiş gibi Olmalı / Sayılan / Fark (ya da yeşil "Tuttu")
        "Banknotla say ›" -> banknot adedi (−/+ ya da klavyeyle), madeni para tek tutar
          -> "Bu tutarı kullan" toplamı ilk sayfaya taşır
     -> POST /api/v1/cash-counts          (kapsam sorulmaz; D3)
     -> fark yalnız gösterilir; bakiye/rapor değişmez
     -> kullanıcı "Farkı kaydet" der ve sebep/kategori seçer
     -> POST /api/v1/cash-counts/{id}/adjustment
     -> tek gelir/gider kaydı doğar

Kasa -> "Günler ›"
     -> GET /api/v1/cash-register/days?month=yyyy-MM     (ay okla gezilir)
     -> takvim (pazar dahil; hücrede gün sonu tutarı: 99.999'a kadar tam,
        "112 bin", "1,25 mn"; sayım işareti), iki kutu (Gün sonu: Girilen
        N / M gün; Sayım farkı: tutar, bölmeli çubuk, Sayılan N / M gün)
     -> "Farkı olan günler": durum ("Henüz kaydedilmedi", "Gelir olarak
        yazıldı", "Kendime aldım"); "Kaydet ›" yalnız güncel sayımda
     -> güne dokununca ayrıntı: gün sonu POS'lara bölünmüş (logolu), Σ Toplam,
        "Gün sonunu aç"; sayım Olmalı / Sayılan / Eksik-Fazla
     -> hiç kayıt yoksa örnek gün kutusu + "Bugünün gün sonunu gir"

Hesap formu -> "Kasa olarak kullan"    (etkin, şahsi olmayan nakit hesap)
     -> PUT | DELETE /api/v1/accounts/{id}/cash-register
Hesaplar -> kasa hesabının altında "Kasa"
```

İstemci kaydedilen farkı hesaplamaz; paneldeki fiş yalnız tam aritmetikli
bir önizlemedir. Günler'deki fark sayımın yazıldığı anki gözlemdir (sunucudaki
`ExpectedAtCount`). Aynı gün ikinci sayım öncekini iptal eder; geçmiş gözlem
silinmez. Sayım tuttuysa düzeltme eylemi yoktur.

Sayımdan sonra kasaya hareket girerse (ör. dün tarihli bir fiş sonradan
girildi) `today` cevabı **sayımdan bu yana değişimi** (`changeSinceCount`)
ayrıca taşır: farkı kaydedilmiş sayımda güncel bakiye − sayılan tutar,
kaydedilmemiş sayımda güncel bakiye − sayım anındaki beklenen. Sıfırdan
farklıysa kart "oturdu" demez; adımların altında tek kısa satır durur
(K2'den beri; pano 31 kartında ayrı durum ve değişim satırı yok). Uygulama kaydın sayımdan sonra
**girildiğini** bilir, olayın ne zaman **olduğunu** bilmez (kayıtlarda saat
yok). Bu yüzden açık farkı olan sayım artık güncel değilse (`requiresRecount`)
kart farkı **yazmaz ve kaydettirmez**: `Fark` satırı ve `Farkı kaydet` düğmesi
kalkar, `Yeniden say` tek dolu düğme olur ve adımların altında "Sayımdan
sonra kasaya kayıt girildi. Farkı görmek için kasayı yeniden sayın." yazar (kullanıcı kararı,
8 Ekim 2026; eskiden düğme açık kalıyor, 900 sayılıp 1.000 beklenirken
sonradan girilen 200 liralık satış yüzünden 100 yerine 300 liralık gider
yazılıyordu). Sonradan girilen kayıt farkı kapattıysa satır "Sayımdan sonra
kayıt girildi; kasa yine uygulamayla aynı." der. Sunucu hesaplar, istemci çıkarma yapmaz.

Kasa ekranı `FinancialDataChanges.cash` hedefini dinler ve hesapları
yükselten her olay bu hedefi de yükseltir: başka bir ekranda girilen nakit
gider, transfer, cari tahsilat, yükümlülük kapatma, tekrarlayan kalem ya da
içe aktarım ya da kasa işaretinin değişmesi Kasa'yı kendiliğinden yeniler.

## Gün sonu

Gün sonu günün satışını toplamla yazar (ADR 0019 T1–T2); kasa sayımından ayrı
bir iştir. Yeni bir kayıt türü üretmez: nakit satış kasaya bir gelir, her POS'un
kartlı satışı bir POS tahsilatı olur.

```text
İşlem ekle -> Gün sonu      (işletme profilinde; "POS tahsilatı"nın yerinde)
Kasa -> "Gün sonunu gir" (bugünün 1. adımı)
     -> panel: Gün · Nakit tutarı · ana POS (diğerleri açılır) · Toplam (isteğe bağlı)
        (her taraf yalnız kendi tutarı yazıldıysa kayıt üretir; boş alan
         gönderilmez ve toplamdan hesaplanmaz)
     -> POST /api/v1/day-closes/preview        (her değişiklikte; hiçbir şey yazmaz)
        -> "Gün içinde girilenler": önce hazır işaretli nakit/kart kayıtları
           (nakit boşsa nakit kayıtları ve aşağıdaki soru gizli; kartlılar görünür)
           "İşaretli kayıtlar yazılan tutarın içindedir; tekrar kaydedilmez."
        -> "Bunlar yazdığınız nakit tutarın içinde mi?": seçimsiz iki dilimli ray
           "Hepsi içinde" / "Hiçbiri"; tahsilat, veresiye satış ve alacak faturası
           cevapsız -> içinde -> değil -> içinde; karışık cevaplarda ray seçimsiz
           hazır işaretli kaydın yalnız değişen işareti, sorulan her kaydın cevabı
           gönderilir (recordOverrides); satırlarda saat yazılmaz
        -> aynı kişinin/faturanın satış ve tahsilatı dahilse o kayıtların altında
           soru: "İkisi ayrı ayrı" (overlaps: 0), biri öbürünün içinde
           (overlaps: maximumOverlap) / "Bir kısmı ikisinde de var"
           ("İkisinde de sayılan" alanı); seçenek tutarları sunucudan gelir
           satır seçimi değişince o sorunun cevabı unutulur; duran kayıtların
           cevapları liste yenilenince korunur (DayCloseAnswers)
        -> "Yazılacak": yalnız yazılan alanın kartı; "Yeni nakit satış", kasa ve
           kategori; "Nakit tutarı" / "Zaten kayıtlı" ve sunucunun deductions dökümü;
           POS kartında satış, komisyon ve hesaba geçiş günü, varsa kayıtlı tutar
           cevapsızken sayı yerine seçim açıklaması; kaydet kapalı, uyarı kutusu yok
        -> toplam nakit + karttan farklıysa fark bildirimi (neden tahmin
           edilmez; fark kaydedilmez); kayıt engellenmez
        -> engel (blockerCode) ilgili alanın yanında söylenir, kayıt gönderilmez
     -> "Kategoriyi değiştir": satış kategorisi (seçili gelir; sunucu
        seçemediyse alan kendiliğinden açılır). Kasa sorulmaz (D4): nakit satış
        kasa olarak işaretli hesaba yazılır; işaret yoksa önizleme
        day_closes.cash_register_missing der ve panel "Kasayı kur" sunar
        (kurulum sayfası; bitince önizleme yeniden istenir)
     -> POST /api/v1/day-closes {clientRequestId, date, cashAmount?, posAmounts,
                                 totalAmount?, recordOverrides, overlaps, isAdditional}
     -> nakit kasaya girer; kart parası yolda, komisyon gider yazılır

Gün zaten kapalı
     -> panel: "Bu günün gün sonu girildi" + "Ek gün sonu" kutusu; alanlar kilitli
     -> kutu işaretlenince alanlar açılır; kayıtlar bu kez işaretsiz gelir
     -> Kasa kartındaki "Ek gün sonu gir" paneli kutu işaretli açar

Kasa -> Gün sonu kartı -> "Nakit ₺… · Kart ₺…" satırı        (günün toplamı)
İşlemler -> gün sonunun yazdığı ya da saydığı kayıt -> ayrıntı -> "Gün sonunu gör"
     -> GET /api/v1/day-closes/day?date=…
     -> günün ayrıntısı: günün Nakit ve Kart toplamı (yazılan + sayılan)
        -> "Gün sonu": yazdığı kayıtlar ("Yazıldı · …") ve saydığı kayıtlar
           ("Sayıldı · nakit/kart"), altında "Gün sonunu geri al"
        -> "Ek gün sonu": aynı düzen, altında "Eki geri al"
        -> "Gün sonunun dışında": tek tek girilmiş, sayılmamış kayıtlar
     -> geri al -> görünür onay -> DELETE /api/v1/day-closes/{id}
     -> yazdığı kayıtlar birlikte iptal olur; saydığı kayıtlar serbest kalır
        (yeniden listelenir, tek başına iptal edilebilir); gün sonu kaydı kalır
     -> ek duruyorsa ana gün sonunda düğme yoktur: "önce ek gün sonunu geri alın"
     -> ürettiği tahsilat hesaba geçtiyse 409: "Önce yatışı geri alın."
     -> günde gün sonu kalmadıysa panel kapanır
```

Gün sonu, düştüğü kayıtları sahiplenir: sayılan kayıt sonraki panellerde (ek
gün sonu dahil) listelenmez ve İşlemler'de `Hareketi iptal et` sunmaz
("Gün sonunda sayıldı; tek başına iptal edilemez"). İşlemler satırının alt
yazısında gün sonunun yazdığı kayıt `Gün sonu` diye okunur.

Sayılan POS tahsilatının Kasa'daki ayrıntısı da `Kaydı iptal et` sunmaz: "Gün sonunda
sayıldı. İptal için gün sonunu geri alın." (tahsilat cevabındaki
`countedInDayCloseId`'den okunur).

Gün sonundan gelen gelir İşlemler'de, POS tahsilatı Kasa'da tek başına iptal
sunmaz; ikisi de nedenini söyler. Kasa kartı `FinancialDataChanges.cash`
hedefini dinler: başka ekrandan geri alınan gün sonu kartı kendiliğinden
yeniler. Z numarası ve birkaç günlük Z'nin arayüzü Z okumayla (Grup 7) gelir.

## POS tahsilatı ve hesaba geçiş

```text
Kasa -> POS tahsilatları bölümü -> POS'larım          (ADR 0019 T4)
     -> GET /api/v1/pos-definitions
     -> + : ad, banka hesabı, satış kategorisi, komisyon oranı (%),
            komisyon gider kategorisi (oran varsa), geçiş günü, iş günü seçeneği
            -> POST /api/v1/pos-definitions        (tanım para hareketi yazmaz)
     -> satırdaki yıldız -> ana POS: PUT .../{id}/default
            (tahsilat formunda seçili gelen; kullanıcı başına bir tane, ilk eklenen kendiliğinden)
     -> satır -> düzenle: PUT .../{id} | Pasife al / Etkinleştir: PATCH .../{id}/active
              | Sil: DELETE .../{id} (tahsilatı varsa 409, pasife alma yönlendirmesi)

Kasa -> POS tahsilatları bölümü -> + Ekle
     tanım var  -> ana POS (yoksa ilk POS) seçili gelir -> brüt + tahsilat günü
                   -> GET /api/v1/pos-definitions/{id}/preview?grossAmount&settlementDate
                      (komisyon, hesaba geçecek net, beklenen gün; istemci hesaplamaz)
                   -> POST /api/v1/pos-settlements {posDefinitionId, grossAmount, settlementDate}
     tanım yok ya da "Elle gir" (kendi grup başlığı altında)
                -> banka hesabı + gelir kategorisi + brüt + tarih/vade
                -> komisyon: yok | tutar | oran (yalnız biri)
                -> POST /api/v1/pos-settlements
     -> brüt gelir ve komisyon gideri tanınır; hesap değişmez

Kasa -> POS tahsilatları -> "Hesaba geçenleri işaretle"   (yolda tahsilat varken)
     ya da yoldaki satır -> ayrıntı -> "Hesaba geçti"      (yalnız o tahsilat seçili)
     -> yoldaki tahsilatların seçimi (günü gelmişler seçili gelir;
        bir yatış tek hesaba düşer, başka hesabın tahsilatı seçilemez)
     -> GET /api/v1/pos-deposits/preview?settlementIds=…[&depositedAmount=…]
        (beklenen toplam, kesinti, dolu gelecek kesinti kategorisi; istemci hesaplamaz)
     -> yatan tutar (beklenenle dolu gelir) + yattığı gün
        yatan < beklenen  -> "Kesinti" ve kategori (POS'un komisyon kategorisi seçili)
        yatan > beklenen  -> alanın altında uyarı, kayıt gönderilmez
     -> POST /api/v1/pos-deposits {clientRequestId, settlementIds, depositedAmount,
                                   depositDate, deductionCategoryId?}
     -> hesap tam olarak yatan tutar kadar artar; gelir yazılmaz;
        eksik kalan kısım kesinti gideri olarak yazılır

Hesaba geçmiş satır -> ayrıntı -> "Yatışı gör"
     (ya da İşlemler'de "POS parası hesaba geçti" satırı)
     -> GET /api/v1/pos-deposits/{id}
     -> yatan, beklenen, kesinti, gün, hesap, kapattığı tahsilatlar
     -> "Yatışı geri al" -> görünür onay -> DELETE /api/v1/pos-deposits/{id}
     -> tahsilatlar yeniden yolda, kesinti gideri iptal, yatış kaydı kalır;
        satış ve komisyon tanınmış olarak kalır

Yoldaki satır -> ayrıntı -> "Kaydı iptal et" -> yıkıcı onay
     -> DELETE /api/v1/pos-settlements/{id}
     -> satış, komisyon ve yoldaki tutar birlikte düşer;
        kayıt silinmez, iptal edilir ve listeden kalkar
     hesaba geçmiş tahsilatta iptal sunulmaz: önce yatış geri alınır
     (doğrudan çağrı 409 pos_settlements.deposit_locked)
```

```text
Kasa -> "Kendime aldım" -> tutar, gün
     -> şahsi etiketli hesap varsa: "Şahsi hesaba aktar" (seçili) | "Şahsi gider"
        -> aktar: POST /api/v1/transfers (kasa -> şahsi hesap; gelir/gider yok)
        -> gider: POST /api/v1/transactions (scope: personal, kategori kullanıcıdan)
     -> şahsi hesap yoksa: yalnız şahsi gider; "Şahsi cüzdan aç" -> Hesaplar

Kasa -> "Farkı kaydet" (eksik) -> "Neden eksik?"
     -> Gider       -> kategori -> POST /cash-counts/{id}/adjustment
     -> Bilmiyorum  -> kategori -> aynı uç, description: "Kasa farkı"
     -> Kendime aldım -> aynı panel: "Şahsi hesaba aktar" | "Şahsi gider"
                      -> aynı uç, tookForMyself: true + personalAccountId | categoryId
                      -> sunucu aktarımı ya da şahsi gideri yazar ve sayıma bağlar
Fazla çıkan farkta sebep sorulmaz; gelir kategorisi seçilir.
```

Fark panelindeki üç cevap da **sayımın açıklamasıdır** (KS2, 8 Ekim 2026):
tutar farkın tamamı, gün sayımın günüdür; ikisi de sorulmaz ama panel ne
yazılacağını söyler (`₺100,00, 8 Ekim tarihine yazılır.`). `Kendime aldım`
eskiden ayrı bir istekle yazılıyor, sayım bundan haberdar olmuyor ve geçmişte
"açık" kalıyordu. Parayı başka bir gün ya da farklı tutarda alan kullanıcı
Kasa'daki ayrı `Kendime aldım` girişini kullanır ve kasayı yeniden sayar; panel
bunu da söyler.

Fark için yazılan kayıt (gelir/gider ya da aktarım) sonradan iptal edilirse
sayım **yeniden açılmaz** (KS3): durum `Fark kaydı iptal edildi` olur, bağ
durur, kart `Yeniden say` der ve aynı sayıma yeni fark kaydı
`cash_counts.recount_required` ile reddedilir.

Kasa sayım kartı önceki sayımın farkını **geçmiş bilgisi** olarak gösterir
(KS4): `24 Eylül sayımında eksik çıkmıştı`, kaydı iptal edildiyse altında `Fark
kaydı iptal edildi`. Satır yalnız o fark için **duran bir kayıt yoksa** ve bugün
kasa tutmuyorsa çıkar; "kaydedilmemiş fark" denmez, çünkü o ifade kasada bugün
de eksik varmış gibi okunuyordu. Bugünkü fark ondan düşülmez; aynı
fark yeniden sayıldıysa kart `Fark son sayımdakiyle aynı.` der ve `Farkı kaydet`
öne çıkmaz. İşletme profilinde `Şahsi` etiketli nakit hesap Kasa'da görünmez
(Hesaplar'da durur); etiketsiz hesap görünür.

Özet'in Net varlık kartındaki `Yolda` satırı (`Kartla gelecek`) dokununca Kasa'yı
`POS tahsilatları` bölümüne kaydırılmış açar; en erken beklenen gün yazılır, geçmişse `gün · Gecikti` olur. Yaklaşanlar
ve Planlananlar POS göstermez (Aşama 06.3 K5).

`Yolda` toplamı net tutardır ve liste tarih aralığından bağımsızdır. POS hedefi
yalnız banka hesabıdır; kasa hesabı seçilemez. Ekranda brüt, komisyon ve net
ayrı okunur.

## Giriş ve session oluşturma

```text
POST /api/v1/auth/login (email + parola)
  -> email alanında "@" yoksa kullanıcı adıyla, varsa e-postayla aranır
  -> Identity doğrulaması
  -> aktif ApplicationUser
  -> kısa ömürlü imzalı access token
  -> rastgele refresh token + SHA-256 hash
  -> hash taşıyan RefreshSession
  -> 200 access token + ham refresh token response'u
```

Bilinmeyen e-posta, bilinmeyen kullanıcı adı, yanlış parola ve pasif kullanıcı
aynı genel credential hatasına gider; bulunamayan hesap da sahte bir parola
denetiminden geçer, süre farkı hesabın varlığını söylemez. `email` alanının adı
sözleşmeyi kırmamak için değişmedi; e-posta ya da kullanıcı adı taşır. Ham refresh token yalnız istemciye döner; repository sessionı
hash ile bulur.

## Token yenileme

```text
POST /api/v1/auth/refresh (ham refresh token)
  -> SHA-256 hash
  -> session lookup
  -> aktif mi, süresi geçerli mi, kullanıcı aktif mi?
  -> yeni access + refresh token
  -> eski session revoke + yeni session ekle (rotation)
```

Revoke edilmiş token tekrar kullanılırsa reuse kaydedilir ve kullanıcının bütün
aktif refresh sessionlarını kapatma işlemi istenir. Gerçek persistence'ta
rotation tek transaction olmalıdır.

## Çıkış

```text
POST /api/v1/auth/logout
  -> refresh token -> hash -> session lookup -> revoke -> 204
```

Token bilinmiyorsa veya önceden revoke edilmişse de çıkış idempotent başarıdır.
Mevcut access token kendi kısa ömrü bitene kadar geçerli olabilir.

## Auth rate limit

```text
Auth request
  -> remote IP partition
  -> 1 dakikada ilk 10 istek geçer
  -> 11. istek: 429 ProblemDetails / rate_limit.exceeded
```

Kuyruk yoktur. Proxy/load balancer güven ayarları bulut aşamasında eklenmeden
forwarded IP header'larına güvenilmez.

## Sahiplik kontrollü hesap okuma/değiştirme

```text
AccountId request'i
  -> doğrulanmış JWT sub claim'i
  -> ICurrentUser.UserId
  -> Get/Deactivate use case
  -> repository: AccountId AND UserId
  -> eşleşme varsa DTO veya Domain Deactivate + scoped update
  -> eşleşme yoksa NotFound
```

Request'te UserId alanı bulunmadığı için istemci başka kullanıcı ID'si seçemez.
Repository eşleşmeyi hem kaynak ID'si hem current-user ID'siyle yapar. Admin
bypass yolu yoktur.

## Hesap oluşturma ve listeleme API akışı

```text
POST /api/v1/accounts
  -> JWT authorization
  -> CreateAccountRequest string allow-list dönüşümü
  -> CreateAccountUseCase + current-user sub
  -> owner ataması + EF Core repository + SQL Server
  -> 201 AccountResponse + Location

GET /api/v1/accounts?pageNumber=1&pageSize=20&isActive=true&type=bank
  -> JWT authorization
  -> current-user sub
  -> owner scope -> filter -> sort -> pagination
  -> 200 items + pagination metadata
```

Request ve query içinde `UserId` kabul edilmez. Owner-scoped davranış hem hızlı
API testlerinde hem gerçek SQL integration testinde doğrulanmıştır. Liste ve
detay DTO'larındaki güncel bakiye açılış bakiyesi ile iptal edilmemiş hareketlerden
hesaplanır.

## Transaction liste ve detay akışı

```text
GET /api/v1/transactions + bearer token
  -> page/date/account/category/type/sort validation
  -> hatalı filtre: 400 ProblemDetails
  -> WHERE UserId = current user
  -> optional tarih/account/category/type filtreleri
  -> date DESC, id DESC; sonra Skip/Take
  -> 200 TransactionListResponse + pagination

GET /api/v1/transactions/{id}
  -> TransactionId + current UserId
  -> 200 detail veya varlık sızdırmayan 404
```

## Finansal hareket yazma ve iptal akışı

```text
Bearer JWT sub
  -> CreateTransactionRequest (amount string, TRY, yyyy-MM-dd)
  -> AccountId + current UserId ile aktif hesap
  -> CategoryId + current UserId ile aktif kategori
  -> Domain: sahiplik + gelir/gider tür uyumu + pozitif Money
  -> EF Core SaveChanges
  -> 201 TransactionResponse

DELETE /transactions/{id}
  -> TransactionId + current UserId
  -> Cancel(UTC now), fiziksel silme yok
  -> aynı istek tekrarlanırsa ilk iptal zamanı korunur
  -> bakiye/rapor sorgularında iptal edilen hareket dışlanır
```

## Aylık bütçe ve rapor akışı

```text
POST /api/v1/budgets
  -> current user'a ait aktif Expense category
  -> user + category + year + month uniqueness
  -> pozitif TRY limit
  -> 201

GET /api/v1/budgets?year&month
  -> [ayın ilk günü, sonraki ayın ilk günü)
  -> iptal edilmemiş giderler, kategori + KAPSAM çiftiyle SUM
  -> spent / remaining / exceeded
  -> her satır kendi scope'unu taşır; liste kapsam anahtarıyla filtrelenmez

DELETE /api/v1/budgets/{id}
  -> BudgetId + current UserId
  -> gerçek silme; bütçe bir olay değil, kullanıcının kendine koyduğu sınır
  -> hiçbir harcamaya, bakiyeye veya rapora dokunmaz
  -> başkasının bütçesi ve var olmayan bütçe aynı 404'e gider
  -> silindikten sonra o kategori aynı ay yeniden bütçelenebilir
     (tekil indeks user+category+year+month o kategoriyi kapatıyordu)

GET /api/v1/reports/monthly veya /api/v1/dashboard
  -> owner-scoped aylık income/expense SUM
  -> expense GROUP BY category
  -> tüm zaman hareketlerinden account balance
  -> tek MonthlyReportResponse
```

## Finansal akış ve yan etki haritası

```text
Authenticated request
        │
        ├─ POST /transfers
        │     ├─ current user ile source + destination bul
        │     ├─ Domain: farklı/aktif/aynı owner/TRY
        │     └─ tek Transfer kaydı
        │           ├─ source balance -amount
        │           ├─ destination balance +amount
        │           └─ monthly report ±0
        │
        ├─ POST /credit-cards/{id}/charges
        │     ├─ owner card + expense category
        │     ├─ active ve limit kontrolü
        │     └─ CardCharge → debt +amount, report expense +amount
        │
        ├─ POST /credit-cards/{id}/payments
        │     ├─ owner account + card
        │     ├─ active account ve debt kontrolü
        │     └─ CardPayment → account -amount, debt -amount, report ±0
        │
        └─ POST /installment-plans/{id}/items/{sequence}/realize
              ├─ owner plan + planlı item
              └─ tek SQL transaction
                    ├─ item realized/chargeId
                    └─ CardCharge → debt/report +item amount
```

### Transfer oluşturma ve iptal

API para/tarih sözleşmesini çözdükten sonra use case kaynak ve hedef hesabı ayrı
owner-scoped sorgularla bulur. Domain iki hesabın farklı, aktif, aynı kullanıcıya
ait ve TRY olmasını zorunlu tutar. Tek `Transfer` yazılır. Liste/detay yalnız
current user verisini döndürür. İptal aynı satıra UTC iptal zamanı yazar;
tekrarlanan iptal aynı sonucu verir. Bakiye projection'ı iptal edilen satırı dışlar.

### Tasarruf hedefinin iki modu

`account-balance`: ilerleme seçilen hesabın bakiyesidir; kullanıcı hiçbir şey
girmez. `manual-contributions`: ilerleme kullanıcının eklediği katkıların
toplamıdır ve **para hareket etmez** — hiçbir hesaptan çıkış olmaz, tutulan şey
"şu kadarını ayırdım" notudur.

İki mod ekranda birbirinin aynısı görünüyordu ve manuel katkı gerçek bir para
hareketi sanılıyordu. Artık üç yerde de açıkça yazılı: hedef kartında mod
rozeti ve tek cümlelik açıklama (bakiye modunda izlenen hesabın adıyla),
katkı formunda tutar alanının altında, hedef oluştururken mod seçicinin
altında. Uyarı eylemin yapıldığı yerde tekrarlanıyor: kartta yazması yetmiyor,
kullanıcı tutarı yazarken görmeli.

### Borç faizi

Borcun faizi gerçek bir maliyettir: ödenen faiz gider, tahsil edilen faiz
gelirdir. Ayrım sözleşme anında sabitlenir (`PrincipalPortion` /
`InterestPortion`) ve taksit ödendiğinde o dönemin toplamlarına girer.

**Faiz kalıcı bir hareket üretmez.** Taksit ödemesi hesabı zaten tutarın
tamamı kadar düşürüyor; faiz için ikinci bir `BudgetTransaction` yazmak aynı
parayı bakiyeden iki kez düşerdi. Rapor faizi doğrudan taksit satırından
okur.

Faiz kategori dağılımında da görünür: ödenen faiz kullanıcının
`Faiz ve finansman gideri` kategorisine yazılır. Bu satır olmadan gider
**toplamı** faizi içeriyor ama **kategori listesi** içermiyordu ve aradaki
fark açıklamasız kalıyordu. Kategori kanonik adla bulunur; kullanıcı onu
yeniden adlandırdıysa faiz toplamda doğru kalır ama kovasız görünür — uydurma
bir kimlikle satır üretmek daha kötü olurdu, istemci o kimlikle filtreleyip
boş sonuç alırdı.

**Feed'de tek satır kalır.** Taksit tek para hareketidir; anapara ve faiz onun
bölünmesidir, ayrı kayıt değil. Ayrı yazılsaydı işlemler toplamı hesaptan çıkan
parayla tutmazdı (2.600 + 100 = 2.700). Çift taraflı muhasebede de tek yevmiye
kaydının ayrı ayaklarıdır:

```text
Borç  Borç anaparası   2.500
Borç  Faiz gideri        100
      Alacak  Banka             2.600
```

Bunun görünür karşılığı: satırın tutarı 2.600, alt satırında `faizi ₺100,00`
yazar ve ayrıntı panelinde `Anapara` / `Faiz (gider)` kırılımı durur. Sözleşme
iki payı da taşır (`principalPortion`, `interestPortion`); anapara istemcide
çıkarılmaz çünkü istemci para aritmetiği yapmaz.

Anapara/faiz ayrımı olmayan taksitler tamamı anapara sayılır. Yerel
veritabanındaki böyle kayıtlar, oranları paradan yeniden çözülerek
doldurulmuştur; bu bir şema migration'ı değil, sentetik veri üzerinde tek
seferlik onarımdır (anüite hesabı SQL'de ifade edilemez).

### Geçmiş listelerinin sınırı

Kart hareketleri ve transferler tarih filtresi ve üst sınır olmadan tüm geçmişi
çekiyordu. İkisi de her gün büyüyen kayıtlar; bu ilk aylarda görünmez, sonra
sessizce yavaşlar.

Sınır **iki katmanlı**, çünkü tek başına ikisi de yetmez:

```text
GET /api/v1/credit-cards/{id}/activity?from=&to=&all=
GET /api/v1/transfers?from=&to=&all=

tarih penceresi   -> kullanıcının ne gördüğünü belirler (varsayılan son 3 ay)
satır tavanı      -> pencere ne kadar genişse genişlesin sorguyu sabitler
hasMore           -> kırpma olduysa bildirilir
```

Varsayılanı **sunucu** koyar: istemci alan göndermeyi unutursa sessizce
sınırsız sorguya dönmemeli. "Tümü" ayrı ve açık bir niyettir (`all=true`) ve
yalnız tarih sınırını kaldırır — satır tavanı orada da geçerlidir, aksi hâlde
bu seçenek sorunun kendisini geri getirirdi. Kırpma sessiz değildir: `hasMore`
ile bildirilir ve ekran "hepsi bu" iddiasında bulunmaz.

**Borç listesi bilerek sınırlanmadı.** Borç bir hareket değil sözleşmedir:
günlük değil, kasıtlı olarak oluşur ve sayısı yavaş büyür. Daha önemlisi
yükümlülük listesini kırpmak, kullanıcının ödemesi gereken bir borcu
gizlemek olurdu — yavaş bir sorgu, eksik bir borç listesinden iyidir.

### Kart harcaması, ödeme ve ekstre

Harcama akışı aktif owner kartı ile aktif owner gider kategorisini doğrular ve
mevcut borç + yeni tutarın limiti aşmasını reddeder. Ödeme akışı aktif owner banka
hesabını ve owner kartı doğrular; kart pasif olsa da borç kapatma devam eder, fakat
borcu aşan ödeme reddedilir. Her iki kaydın iptali geçmişi silmeden yapılır.

Ekstre GET çağrısı `year/month/asOf` alır. Repository dört owner-scoped toplam
üretir: önceki bakiye, dönem harcaması, kesime kadar ödeme ve kesim sonrası ödeme.
Domain dönem sınırı, son ödeme tarihi, ekstre/kalan borç ve ödeme durumunu hesaplar.
Bu çağrı veri yazmaz.

`GET /api/v1/credit-cards/{id}/statements/current` kesim tarihi geçmiş **en son**
dönemi bulup aynı projection'ı döndürür; kartın ilk kesimi henüz gelmemişse
`statement: null` gelir ve bu bir hata değildir. Ayrı uç nokta olmasının nedeni
maliyet: bir ekstre beş toplam sorgusudur, kart listesi DTO'suna gömülseydi her
kart için tekrarlanırdı. Kart **detayı** tek kart gösterdiği için orada tek çağrı
düşer.

Asgari ödeme ekstre projection'ının parçasıdır: `minimumPayment` ekstre borcunun
karta ait `minimumPaymentRate` yüzdesiyle çarpımıdır (kuruşa yukarı yuvarlanır,
ekstre borcunu aşamaz), `remainingMinimumPayment` ise kesim sonrası ödemelerle
erir. Oran koda gömülü değil kart başına saklanır: asgari oranı bankası ve limiti
belirliyor, yönetmelik değişince koda gömülü bir sabit sessizce yanlış tutar
gösterirdi. Varsayılan %20, kart formundan değiştirilebilir.

Ekstrenin **ödeme eylemi yoktur**: ekstre kalıcı bir kayıt değil, kesim ve ödeme
tarihlerinden hesaplanan bir görünümdür, ödemenin bağlanacağı bir satır yoktur.
Uygulamadaki `Ekstreyi öde` ve `Asgariyi öde` kısayolları yalnız mevcut kart
ödemesi panelini o tutarla önceden doldurur; tutar düzenlenebilir kalır çünkü
kısmi ödeme meşrudur. Ödemenin dönemle ilişkisi yine yalnız tarih üzerinden
kurulur.

### Gecikmiş yükümlülük uyarısı

Planlanan projection'da `ScheduledDate` için **alt sınır yoktur**: vadesi
geçmiş ama hâlâ gerçekleşmemiş kayıt hangi ufuk istenirse istensin döner ve
`timing = overdue` taşır. Bu bilinçli — gerçekleşmemiş bir taksit kart borcu,
ekstre ya da gider üretmez (onaysız para hareketi olmaz), ama gerçekten
yapılmış bir harcamanın `Gerçekleştir` unutulduğu için sessizce kayıt dışı
kalmaması gerekir.

Özet ekranı bu satırları en üstte bir uyarı bandında sayar. Bant **tutar
toplamı göstermez**: istemci finansal toplamı ikinci kez hesaplamaz ve API de
aynı gerekçeyle planlanan listesinde toplam vermez. Taşıdığı bilgi sayı ve en
eski vadedir; ikisi de sayma işidir.

Hangi satırın kullanıcının **borcu** olduğunu sunucu `isPaymentObligation` ile
bildirir (`PlannedActivityRules.IsPaymentObligation`). Tekrarlanan gelir ve
tahsil edilecek alacak planlanan hareketlerdir ama yükümlülük değildir; ayrımı
istemcinin `effect` ve `actionKind`'dan yeniden türetmesi aynı kuralın ikinci
bir kopyasını doğururdu.

Açık tek seferlik yükümlülük de aynı hatta yer alır. Vade geçtiyse ödenecek yön
Özet bandını besler; tahsil edilecek yön planlanan listede kalır fakat borç
sayılmaz. Settlement oluştuğunda kalıcı bir durum bayrağı güncellenmez, güncel
projection satırı artık üretmez.

### Planlanan satırın eylemi

Her planlanan satır `actionKind` taşır (`realize`, `pay-card`, `pay-debt`,
`collect-debt`, `pay-obligation`, `collect-obligation`) — hangi işin yapılacağını
sunucu söyler, istemci tahmin etmez.
Yanında `actionTargetId` ve `actionSequence` gider: `plannedActivityId`
planlanan **satırı** tanımlar, yazma uç noktaları ise sahibi olan aggregate'i
adresler ve ikisi çoğu türde farklıdır.

| Tür | `actionTargetId` | `actionSequence` |
|---|---|---|
| Tekrarlanan | occurrence kimliği; **üretilmemişse plan kimliği** | — |
| Kart taksidi | taksit planı kimliği | taksit sırası |
| Kart ekstresi | kart kimliği | — |
| Borç/alacak taksidi | borç kimliği | taksit sırası |
| Tek seferlik yükümlülük | borç kimliği (yükümlülük tek ödemeli borçtur) | — |
| Kişinin vadesi | kişi kimliği | — |

Uygulamada eylem ikiye ayrılır ve ayrımı kaydın kendisi belirler.
`realize` gövde istemez — onay dışında sorulacak bir şey yoktur, tutar ve tarih
zaten kayıtta — bu yüzden listede tek dokunuşla, açık onayla tamamlanır.
Ödeme ve tahsilat hangi hesaptan yapılacağını sorar; formu bu listeye
kopyalamak yerine kullanıcı o kaydın kendi ekranına gider. Engelli
(`readiness = needs-attention`) satırda buton kapalıdır; nedeni
`attentionCode`'dan üretilen cümleyle satırda zaten yazılıdır.

**Borç ve alacak satırları kendi sayfasını açar** (23 Kasım 2026, Faz 8).
Taksit ve tek ödemeli kayıt (`debt-installment`, `receivable-installment`,
`payable-obligation`, `receivable-obligation`) kayıt sayfasını
(`/more/debt-book/records/{id}`), kişinin vadesi
(`counterparty-*-due`) kişi sayfasını (`/more/debt-book/people/{id}`)
açar; ödeme orada yazılır (K6). Eski `Diğer > Yükümlülükler` ekranı ve
`Ödenmemiş fatura` formu kalktı: aynı kayıt `İşlem ekle > Borç veya alacak >
Vadeli aldım` ile, kişisiz de yazılır.

**Para hareket etmeden önce açık onay istenir ve kaynak adıyla yazılır.**
Gerçekleştirme kaynağı **sormaz** — tekrarlayan planın kaynağı kuruluşta
seçilir ve kayıt onu zaten taşır — ama onay penceresi paranın hangi hesaptan
çıkacağını söyler. Satırda kaynak yazmıyordu ve tek dokunuş para hareket
ettiriyordu; kullanıcı onayladığı şeyi görmeden onaylıyordu.

Ayrı bir "üret" adımı **yok**. `Bugüne kadar üret` düğmesi kaldırıldı: tek işi
gerçekleştirilebilir bir satır üretebilmekti ve başka hiçbir şey önceden
üretilmiş occurrence'a bağlı değil. `POST /occurrences/generate` sözleşmede
duruyor; çağıranı artık `RealizeDueRecurringUseCase`.

Eylemin adı iki ekranda da **`Gerçekleştir`**. `Onayla` ardından başka bir adım
gelecekmiş izlenimi veriyordu; oysa adım tek.

**Tekrarlayan kalem ödendiği güne yazılır** (kullanıcı kararı, 12 Ekim 2026).
`Gerçekleştir` vadesi gelmemiş satırda da çıkar ve bir panel açar: panel
tutarı, kaynağı ve vadeyi gösterir, **günü sorar** (`Ödeme günü`, gelirde
`Tahsilat günü`). Ön değer bugündür, geçmiş bir gün seçilebilir, ileri bir gün
seçilemez. Kirayı 11'inde ödeyip 12'sinde giren kullanıcı 11'ini seçer; kayıt
vadeye değil o güne yazılır. İki listede de aynı paneldir (`İşlemler →
Planlanan` ve `Planlama → Yaklaşanlar`).

**Sıra atlanırsa onay sorulur.** Kullanıcı Aralık kirasını Kasım beklerken
gerçekleştirmek isterse panelden sonra `Önceki kalem bekliyor` onayı çıkar:
"Bu plandan daha önceki bir kalem hâlâ bekliyor. Bunu gerçekleştirirseniz
önceki kalem bekliyor olarak kalır." `Yine de gerçekleştir` aynı günle yazar,
`Vazgeç` hiçbir şey yazmaz. Onay isteği sunucudan gelir ve sayfada hata olarak
gösterilmez. Vadesi gelmiş kalemde ve vergide sorulmaz.

**Günü gelmemiş kart taksidinde eylem hiç çizilmez** — gri de çizilmez. Kapalı
bir buton "bir şey eksik" der ve kullanıcıyı eksiği aramaya gönderir; oysa
eksik bir şey yoktur, yalnız gün gelmemiştir. Taksit kendi gününe yazılır ve
banka onu ekstresine o gün yansıtır; kural sunucuda da vardır
(`installments.not_due_yet`). Kart borcunu erken ödemek ayrı bir kayıttır.

**Olmuş kaydın günü ileride olamaz.** Gelir/gider, kart harcaması ve ödemesi,
transfer, cari kayıt ve borç başlangıcı formlarında takvim bugünde biter;
sunucu da aynı kuralı uygular (`*.date_in_future`). Vade, plan başlangıcı, ilk
taksit tarihi ve hedef tarihi sınırlanmaz. İleride yapılacak bir ödeme plandır:
tekrarlayan plan, taksit planı ya da vadeli bir borç.

**Henüz üretilmemiş tekrarlanan satır plan kimliğini ve tarihini gönderir**
(`POST /api/v1/recurring-transactions/{planId}/occurrences/realize`); sunucu
eksik occurrence'ı kendi üretip gerçekleştirir. Önceki hâlde `actionTargetId`
`null` geliyor, istemci butonu kapatıyor ve üretme düğmesi başka bir ekranda
duruyordu: ufuktaki her ileri tarihli satır kalıcı olarak kapalıydı. Üretmek bir
kullanıcı kararı değil, sistemin idempotentlik için tuttuğu defter işidir; karar
gerçekleştirmektir.

### Taksit planı ve gerçekleştirme

Plan create çağrısı `ClientRequestId` taşır. Aynı kullanıcı ve request ID daha
önce varsa mevcut plan döner. Yeni planda toplam 2–60 item'a dört ondalıkla
bölünür ve fark son item'a taşınır. Planlama rapor yan etkisi üretmez.

Gerçekleştirme owner plan içindeki sequence'i bulur. Item zaten gerçekleşmişse
bağlı charge döner; değilse item state değişimi ile `CreditCardCharge` aynı
`SaveChangesAsync` içinde yazılır. Böylece item gerçekleşmiş görünüp charge'ın
eksik kalması veya tersinin oluşması önlenir.

### Flutter finans akışı

`/more/cards` authenticated shell içindedir. `FinanceController` ilk açılışta
hesap, gider kategorisi, kart/activity ve plan verilerini repository üzerinden
yükler. 401 ayrı unauthorized state'e; diğer ağ/API hataları retry içeren error
state'e gider. Form submit sırasında controller ikinci dokunuşu reddeder, başarıdan
sonra snapshot'ı API'den yeniden yükler. Flutter validation yalnız erken geri
bildirimdir; finans kararları backend'de tekrar uygulanır.

## Tekrarlayan plan, upcoming ve rapor akışı

```text
POST /recurring-transactions
  -> current user'a ait aktif account + türe uygun aktif category
  -> tarih/sıklık/ay-sonu + opsiyonel bitiş tarihi/occurrence sayısı invariant'ları
  -> RecurringTransaction (henüz finans hareketi değil)

POST /recurring-transactions/occurrences/generate
  -> current user due planları
  -> occurrence key üret
  -> owner + key unique constraint
  -> aynı throughDate retry: duplicate yok
  -> bitiş tarihi veya occurrence sayısından önce dolan sınırda plan pasif
  -> gerçekleşmiş/planned geçmiş occurrence satırları korunur

POST /recurring-transactions/occurrences/{id}/realize
  -> occurrenceId + current UserId
  -> planned mı?
  -> aynı SQL transaction: occurrence realized + BudgetTransaction
```

```text
GET /upcoming-payments?asOfDate&daysAhead
  -> recurring planned + closed card statement + unrealized installment
  -> overdue / today / upcoming
  -> dueDate sonra source type ile deterministik sıra

GET /reports/advanced?year&month&asOfDate&trendMonths&daysAhead
  -> owner-scoped projection ve aggregate'ler
  -> net varlık + dönem karşılaştırması + trend
  -> bütçe sapması + gelecek yük + hesap/kart dağılımı
```

Plan formu **iki sınırı da** taşır: isteğe bağlı bitiş tarihi ve isteğe bağlı
toplam tekrar sınırı. İkisi birden verilebilir; sunucu önce dolanı uygular ve
form bunu alanın yardımcı metninde yazar. Form yalnız sayacı gönderip tarihi
sabit boş bıraktığı sürece "31 Aralık'ta bitsin" diyen kullanıcı planı elle
kapatmak zorunda kalıyordu.

Flutter “Daha fazla > Planlama ve raporlar” rotasında bu endpointleri tek
repository snapshot'ında birleştirir. İlk çağrıda loading; boş koleksiyonlarda
feature-specific empty; 401'de unauthorized; ilk yükleme hatasında retry görünür.
Önceden başarılı snapshot varken yenileme hatası oluşursa veri silinmez, stale
banner'ı gösterilir. Grafik değerleri ayrıca görünür metin listesinde sunulur.

## Flutter oturum ve korumalı istek akışı

```text
Uygulama açılır -> restoring ekranı
  -> secure storage'dan tek session kaydı
  -> geçerli access token: authenticated shell
  -> süresi yaklaşmış token: single-flight refresh + atomik token rotation
  -> refresh başarısız/geçersiz: local session temizlenir -> login

Korumalı API isteği -> bearer access token
  -> 2xx: DTO -> Repository -> ViewModel -> View
  -> ilk 401: tek refresh -> isteği bir kez tekrar et
  -> ikinci 401: tekrar döngüsü yok -> unauthorized/login
```

Register cevabı token taşımaz; istemci başarılı kayıttan hemen sonra aynı
e-posta ve parolayla giriş yapar (7 Kasım 2026'dan beri; önceden e-posta giriş
formuna aktarılıyor, kişi parolasını ikinci kez yazıyordu). Logout sunucu çağrısı başarısız olsa bile local token `finally`
sınırında temizlenir. Parola hiçbir zaman secure storage'a yazılmaz.

## Giriş akışı (Nomiva, Aşama 06.4)

Açılış, giriş, hesap oluşturma, parola sıfırlama ve "Bir adım kaldı" **tek
ekrandır** (`lib/features/auth/presentation/auth_flow.dart`). `/login`,
`/register` ve `/password-reset` aynı sayfa anahtarıyla bu ekrana açılır;
paneller ekranın içinde yatay kayar, üstteki siyah bölüm ve logo yerinde
kalır.

```text
Uygulama açılır -> telefonun açılış ekranı (koyu, ortada Nomiva işareti)
  -> açılış perdesi işareti aynı yerde devralır (en az 1 sn sabit)
  -> oturum kontrolü
     -> oturum var: işaret Özet'in verisi gelene kadar durur (1,2 sn'den
        sonra altında bekleme halkası; en çok 6 sn), hafifçe büyüyerek
        silinir, Özet yaklaşarak verisiyle belirir (700 ms)
     -> oturum yok: işaret yerinden kalkar, ad + slogan + dalga -> giriş
Giriş -> e-posta ya da kullanıcı adı + parola -> Giriş yap
  -> düğme daralıp bekleme göstergesine döner
  -> hata: düğme geri açılır, uyarı formun içinde
  -> kabul: düğme dönmeye devam ederken "işletmem var" bilgisi, avatar
     işareti ve Özet'in verisi yüklenir (HomePrefetch, en çok ~5 sn)
  -> Özet'in zemin rengi düğmeden yayılır, ekranı kaplayınca oturum açılır
     ve Özet hafifçe yukarı kayarak tam hâliyle belirir (480 ms; yükleme
     ekranı ve sonradan değişen sekme görünmez)
Google ile devam et -> Google'ın hesap penceresi -> sunucu doğrularken Google
  düğmesinde bekleme halkası -> daire Google düğmesinden yayılır -> Özet
Hesap oluştur -> kullanıcı adı + e-posta + parola (hesap henüz açılmaz)
  -> Bir adım kaldı: İşletmem var (varsayılan kapalı) -> Devam et
  -> kayıt + giriş -> Özet
  -> sunucunun reddi: kişi yazdıklarıyla birlikte forma döner, uyarı orada
Parolamı unuttum -> yazılan adres sıfırlama paneline taşınır
```

- **Açılış oturuma göre ayrılır** (kullanıcı kararı, 10 Kasım 2026). Her
  soğuk açılışta telefonun kendi ekranı koyu zeminde Nomiva işaretini
  gösterir; uygulamanın ilk karesi (`LaunchCurtain`, `lib/app/`) işareti aynı
  yerde ve aynı boyda çizer, geçişte dikiş yoktur. Oturum açıksa işaret kısa
  bir geçişle Özet'e bırakır; oturum kapalıysa giriş ekranı işareti yerinden
  devralır ve uzun açılışı (ad, slogan, dalga, form) oynatır. Sabit işaret en
  az 1 saniye görünür: hızlı telefonda hemen kaybolmasın diye; yavaş
  telefonda zaten daha uzun durur, süre uzatılmaz. Arka plandan dönüşte ve
  çıkış yaptıktan sonra perde yoktur; çıkıştan sonra giriş ekranının
  açılışı işaretin belirmesiyle başlar. Animasyon sürerken ekrana dokunmak
  onu bitirir; hareketi azaltma ayarı açıksa form hemen gelir.
- **Geçiş oturumdan önce oynar.** Oturum açıldığı anda yönlendirici giriş
  ekranını kaldırır; bu yüzden `AuthController.login` sunucu girişi kabul
  ettikten sonra `onVerified` geri çağrısını bekler, oturumu ondan sonra
  açar.
- **Giriş her zaman Özet'te açılır** (9 Kasım 2026): çıkış yapılan ya da
  oturumun düştüğü sayfaya dönülmez. Dönülseydi aynı telefonda başka bir
  hesapla giren kişi öncekinin sayfasında açılırdı.
- **Hesap `Devam et`'te açılır**, ilk adımda değil: vazgeçen kişi yarım hesap
  bırakmaz ve onboarding sorusu kayıt isteğiyle birlikte gider.
- **Geri hareketi** (Android geri tuşu, iPhone'da kenardan çekme) bir önceki
  panele döner; uygulamadan yalnız giriş panelindeyken çıkılır.
- **Kullanıcı adı** (8 Kasım 2026): giriş alanı "E-posta ya da kullanıcı adı"
  der ve ikisini de kabul eder. Kayıtta kullanıcı adı sorulur (3–30 karakter;
  a–z, rakam, nokta, alt çizgi, tire), alandan çıkınca ve `Hesap oluştur`'a
  basınca sunucuya "alınmış mı" diye sorulur; alınmışsa "Bu kullanıcı adı
  alınmış." alanın altında çıkar ve ikinci adıma geçilmez. Sunucuya
  ulaşılamazsa kişi bekletilmez; kayıt adı reddederse forma döner.
- **Hata cümleleri** "siz" diye konuşur (`AuthValidation`; "sen"li deneme
  kullanıcı kararıyla geri alındı, 8 Kasım 2026). Parola kuralı tek satırdır:
  "12+ karakter; büyük/küçük harf, rakam, sembol."
- **Hata zamanlaması** mobil formların yaygın kuralıdır ("reward early,
  punish late"): yazarken denetlenmez; alandan çıkınca (boş değilse) ya da
  düğmeye basınca denetlenir. Hata görünürken değer kurala uyduğu anda yazı
  kalkar; uymuyorsa aynı yazı durur, başka hataya dönmez. Gönderim
  reddedilince imleç ilk hatalı alana gider ve alan ekrana kaydırılır; klavye
  açıkken alanın altındaki hata yazısı klavyenin üstünde kalır. Hata çıkınca
  ya da kalkınca alan boyu yumuşakça değişir.
  "ya da" ayırıcısının altında Google (her platformda) ve Apple (yalnız
  iPhone'da) düğmeleri vardır. Apple basılınca formun içinde "Apple ile giriş
  henüz hazır değil" der (ücretli Apple geliştirici hesabından sonra).
- **Google ile giriş** (9 Kasım 2026): giriş ya da hesap oluşturma panelinde
  Google'a basılır, Google'ın hesap seçme penceresi açılır. Pencere kapatılırsa
  (dışına dokunmak ya da geri) hiçbir şey söylenmez, düğme yeniden basılır.
  Uygulama Google'ın kimlik belirtecini sunucuya götürür
  (`POST /api/v1/auth/google`); sunucu imzayı ve hangi istemciye verildiğini
  Google'ın anahtarlarıyla doğrular.

  ```text
  Google -> hesap seç
    -> Google'a bağlı hesap var: oturum açılır, Özet
    -> aynı e-postalı hesap var: hesap Google'a bağlanır, Özet
       (hesabın e-postası doğrulanmamışsa parolası kaldırılır ve açık
       oturumları kapanır; hesap e-postanın gerçek sahibine geçer)
    -> hesap yok: hiçbir şey yazılmaz, "Bir adım kaldı"
         kullanıcı adı (e-postanın @ öncesinden, boş bir adla dolu) +
         İşletmem var (kapalı) -> Devam et -> hesap açılır, Özet
         Vazgeç -> Google'a basılan panele döner, iz kalmaz
  ```

  Google'la açılan hesabın parolası yoktur ve e-postası doğrulanmış sayılır
  (Google doğruladı). Parola isterse `Parolamı unuttum` ile koyar; sıfırlama
  her adrese aynı cevabı verdiği için "bu hesap Google ile açıldı" denmez.
  Google e-postayı doğrulamadıysa (Gmail dışı adresle açılmış Google hesabı)
  var olan hesaba bağlanmaz: `authentication.google_email_unverified`. Alınmış
  kullanıcı adı alanın altında söylenir. Belirtecin süresi (bir saat) dolarsa
  kişi girişe döner ve Google'a yeniden basar. Çıkışta Google oturumu da
  kapanır; aynı telefonda başka bir Google hesabı seçilebilir.
  `Vazgeç` `Devam et`'in hemen altındadır, öbür bağlantılar gibi altı çizili
  ve biraz büyük (14); teslimdeki yerinde düğmeden kopuk kalıyordu.

## Flutter ekran akışı

```text
Dashboard -> kapsam anahtarı + backend aylık toplamları ve hesap bakiyeleri
İşlemler -> filtre/sayfalama -> ekle veya onayla iptal et
Bütçeler -> ay seç (oklar veya dönem seçici) -> bütçe ekle / limiti güncelle
         -> bütçeyi sil (açık onay) / harcamalarını gör
         -> boş ayda "geçen ayın bütçelerini kopyala"
Diğer -> Hesaplar / Kategoriler / İşletmem var / Çıkış
Ana işlem düğmesi -> /transactions/new -> aktif hesap + uygun aktif kategori
```

## Kapsam anahtarının akışı

```text
Kayıt -> hasBusiness -> UserProfile (sunucu)
Oturum açıldı -> ScopeController.ensureLoaded()
  -> cihazdaki kopya (anahtar konumu + son bilinen cevap) okunur, ekran çizilir
  -> GET /api/v1/profile -> cevap tazelenir ve cihaza yazılır
  -> profil düşerse: cihazdaki kopya geçerli kalır, boyut kaybolmaz

Anahtar dokunuşu -> ScopeController.select
  -> cihaza yazılır
  -> dinleyen ekranlar (özet, feed, planlanan) yeniden okur
  -> okuma isteklerine `scope` query parametresi eklenir

Cevap "hayır" -> anahtar hiç çizilmez, hiçbir istekte `scope` gitmez
Çıkış -> ScopeController.forget -> seçim ve cevap cihazdan silinir
```

Anahtar **Özet ekranının başlığının altındadır** ve uygulamanın tek kapsam
denetimidir; feed ve planlanan görünüm onu uygular ve başlıklarında yazar ama
değiştirmez. Bölünmeyen bölümler (net varlık, hesap bakiyeleri) filtre açıkken
toplam gösterdiklerini ekranda yazar.

`Diğer -> İşletmem var` anahtarı `PUT /api/v1/profile` çağırır ve dönen cevabı
uygular; kategorilere dokunmaz.

## Özet ekranının ayı okuma biçimi

```text
GET /api/v1/dashboard?year&month[&scope]
  -> filtresizse: toplamlar + scopeBreakdown (business, personal)
  -> filtreliyse: yalnız o tarafın toplamları, scopeBreakdown yok

Kapsam boyutu görünmüyor      -> tek sayı: `Bu ayın neti`
Anahtar `Hepsi`               -> `İşletme neti` (hero)
                                 `Şahsi net` + `Bu ayın neti`
Anahtar `İşletme` / `Şahsi`   -> o tarafın neti, adı yazılı
```

Üç sayının üçü de sunucudan gelir; istemci aralarında çıkarma yapmaz. Şahsi
tarafın adı sayının yönünden bağımsız olarak `Şahsi net`tir. Hesaplanan
şey nakit esaslı **işletme netidir**; "kâr" kelimesi kullanılmaz.

## POS tahsilatının ve yatışının birleşik akıştaki satırları

```text
13 Ağustos  POS yatışı                      975,00   nötr   (kapsam taşımaz)
            Ziraat POS • Ziraat Vadesiz     kesinti ₺7,50
10 Ağustos  Akşam servisi                +1.000,00   gelir  (kapsam taşır)
            Satış geliri • Ziraat POS       komisyon ₺17,50
```

İki satır, dört değil: komisyon satışın, kesinti yatışın **parçasıdır** ve
tutarın altında yazılır. Satış tahsilatın, yatış satırı yatışın kimliğini
taşır. Yatış satırı bankanın gerçekten yatırdığı tutarı gösterir (beklenen
982,50 idi). Satışa dokunmak komisyonu, neti, hesabı ve geçiş gününü tek
panelde gösterir; yatışa dokunmak yatış ayrıntısını açar.

Aynı günün satırları **giriş sırasına** göre dizilir, en yeni üstte. Üst satır
kaydın ne olduğunu söyler (açıklama; yoksa kategori, kişi ya da türün adı —
hesap adı olmaz); sol alt satır kategori, POS ve hesabı.

Geçiş satırı kapsam taşımadığı için kapsam filtreli okumada düşer — transfer ve
kart ödemesiyle aynı kural. Üç satırın hiçbiri feed üzerinden iptal edilemez;
iptal `Kasa > POS tahsilatları` bölümünden tek eylemle yapılır ve üçünü birlikte
kapatır.

**Gün sonu kasa sayımı feed'de görünmez**: para hareketi üretmeyen bir gözlemdir.
Farkı onaylandığında üretilen düzeltme kaydı normal bir işlem satırı olarak
zaten görünür.

## `İşlem ekle` menüsünün niyet ekseni

Menü tek giriş noktasıdır: alt çubuğun ortasındaki `+` ve İşlemler ekranındaki
eylem aynı launcher'ı açar. Dokuz satır düz bir listede telefonda okunmuyordu;
satırlar **niyet** başlıklarının altında toplandı.

```text
Para girdi   -> Gelir
                POS tahsilatı            (Kasa > POS tahsilatları bölümü)
Para çıktı   -> Gider
                Borç veya alacak         (Ne oldu? paneli; para henüz
                                          hareket etmeyebilir)
Para taşı    -> Hesaplar arası transfer
                Kredi kartı borcu öde
Belge okut   -> Fiş veya fatura okut
                Dekont okut
Plan kur     -> Tekrarlayan işlem planla
```

Eksen kayıt türü değil niyettir: kullanıcı menüyü açarken "bu bir kart ödemesi
kaydı mı" diye düşünmez, "param nereye gitti" diye düşünür.

`Para taşı` ayrı bir başlıktır çünkü transfer ile kart borcu ödemesi **gider
değildir** (ADR 0014): ödemeyi taşır, gelir/gider yazmazlar. İkisini
`Para çıktı` altına koymak menünün kendisine raporu yanlış anlattırırdı.

**Gün sonu kasa sayımı bu menüde yoktur.** Hiçbir para hareketi üretmeyen bir
gözlemdir ve `Kasa` ekranının sayım kartında durur; menüye alınsaydı `İşlem ekle`
işlem olmayan bir şeyi işlem gibi gösterirdi. Hesap/kart açma, CSV içe aktarma
ve borç/taksit planları da aynı gerekçeyle kendi ekranlarındadır: bunlar bir şey
**kurar**, bugün para hareket ettirmez.

Açıklama satırı yalnız yanlış anlaşılabilecek satırlarda durur. `Gelir`,
`Gider` ve `Hesaplar arası transfer` başlığın altında zaten anlaşılıyor;
`POS tahsilatı` ise paranın bugün hesaba geçmediğini yazmak zorundadır.

`POS tahsilatı` menüden seçildiğinde `Kasa` ekranı açılır ve tahsilat formu
doğrudan gelir (`/more/cash?tab=pos`; sekmeler kalktı). Kaydedince kullanıcı
yoldaki parayı aynı ekranın `POS tahsilatları` bölümünde görür; `Vazgeç`
derse geldiği ekrana döner. Bu yoldan açılan `Kasa` alt çubuğun dışındadır ve
başlığında geri ok taşır.

## Kapsamlı işlem ekleme

```text
Gider/gelir formu açılır
  -> seçenekler yüklenir (hesap/kart/kategori + defaultScope alanları)
  -> kaynak seçilir -> çip kaynağın etiketiyle dolar
  -> kaynak kapsamsızsa kategori seçimi çipi doldurur
  -> kullanıcı çipe dokunursa onun seçimi ikisini de yener
  -> Kaydet -> istek gösterilen kapsamı taşır
  -> zincir çözülemediyse: istek gönderilmez, alanın yanında "kapsam seçin"
```

Çip alanın altında **nereden geldiğini** yazar (kaynağın adı, kategorinin
varsayılanı ya da kullanıcının kendi seçimi). Kapsam boyutu görünmeyen
kullanıcıda alan hiç çizilmez; istek kapsam göndermez ve sunucu kategoriden
türetir.

İptal, fiziksel silme değildir; kayıt tarihçede etiketli kalır. Hesap/kategori
pasifleştirme de silme değildir. Offline cache bulunmadığı için ağ hatasında
stale veri gösterilmez; açık hata ve tekrar deneme sunulur.

## Temiz kurulumdan finans ekranına

```text
Aktör: sentetik yerel kullanıcı
Ön koşul: SQL ready + API ready + temiz debug APK

APK -> secure storage boş -> login/register
  -> [TB cihaz/API] geçerli token: ALLOW -> authenticated shell
  -> eksik/geçersiz token: DENY 401 -> login
  -> [TB API/SQL] owner-scoped kayıt ve sorgu
  -> dashboard/işlem/bütçe sonucu

Başarı: session restore edilir ve yalnız current-user finans verisi görünür.
```

## Yetkilendirme ve hata akışı

Korumalı endpoint önce bearer tokenı doğrular. Token yok/geçersizse `DENY 401`;
geçerliyse `ICurrentUser` kullanılır. Kaynak current user'a aitse `ALLOW`, değilse
varlığı sızdırmamak için `DENY 404` veya kaynak seçiminde güvenli `400` döner.
Flutter route guard yalnız navigasyon kolaylığıdır, güvenlik kararı değildir.

```text
API kapalı -> connection/timeout -> güvenli Türkçe hata -> Retry
SQL kapalı -> live=200, ready=503 -> güvenli hata -> SQL start -> ready=200
401 -> tek refresh + tek retry -> başarı
refresh reddi -> local session temizliği -> login
validation -> istek gönderilmez veya 400 ProblemDetails
```

**Ekrandaki cümleyi API değil istemci üretir.** Sunucudan kararlı bir kod gelir
(`budgets.scope_unresolved`), cümle `core/network/api_error_messages.dart`
içinde kurulur ve `ProblemDetails.detail` hiçbir koşulda ekrana yazılmaz.
Karşılığı olmayan kod nötr bir cümleye düşer ("İşlem tamamlanamadı. Lütfen
tekrar deneyin."), sunucunun İngilizce cümlesine değil. Katmanlar ve gerekçe:
`documentation/architecture.md` → "Hata cümlesini istemci üretir".

APK uninstall/install cihaz session'ını temizler, SQL verisini temizlemez; kabul
koşuları benzersiz sentetik kullanıcılarla izole edilir.

## Import, attachment ve restore akışları

```text
CSV seç -> 2 MiB/type/encoding/delimiter/header doğrula
  -> Türkçe banka | İngilizce banka | Özel eşleme profili seç
  -> exact header + encoding + tarih biçimi + ondalık ayırıcıyı gönder
  -> uygulama transaction export'uysa güvenli biçimde durdur
     (type kolonu ile signed amount sözleşmesi aynı değildir; backup'a yönlendir)
  -> staging rows (transaction yok)
  -> owner account/category eşle
  -> duplicate: skip | import-anyway
  -> hazır satır: Atla | Atlamayı geri al (istemcide; atlanan satır gönderilmez)
  -> atlanmamış ready row kimlikleriyle confirm
  -> tek SQL transaction; retry yeni transaction üretmez
```

Önizlemenin başında kalıcı bir not durur: POS parasının hesaba geçişi,
kredi kartı borcu ödemesi ve kendi hesaplar arası aktarım içe aktarılırsa
gelir ya da gider olarak **ikinci kez** sayılır (ADR 0014); bunlar atlanmalı.
Açıklaması bu işlemlere benzeyen satır ("POS", "üye işyeri", "kredi kartı",
"KK ödeme", "virman", "hesaplar arası") ayrıca uyarı taşır. Bu bir ipucudur,
karar değil; "EFT" ve "havale" gibi gerçek gelir/giderde de geçen kelimeler
bilerek listede yok. İçe aktarımın bu satırları kendisinin tanıması ayrı bir
turun işidir (`research/fikir-kaydi.md` F05).

```text

Fiş seç -> 5 MiB + allowlist -> magic byte + threat signature
  -> random object key'e temp write/move
  -> owner+transaction metadata save
  -> save hata: object compensating delete
  -> foreign list/download: 404

Backup seç -> validate (base64/length/SHA-256/strict JSON/graph/re-scan)
  -> Flutter schema+entity count gösterir
  -> kullanıcı ikinci onayı verir
  -> empty-owner kontrolü + GUID remap + Serializable restore
  -> başarı: SQL graph + object content
  -> hata: SQL rollback + bu çağrının object key'lerini sil

CSV (işlem) / CSV (cari defter) / JSON / backup dışa aktar
  -> authenticated binary download
  -> dosya adı + MIME türü + boyut + oluşturulma zamanı
  -> CSV/JSON: sınırlı uygulama içi önizleme
  -> backup: schema + toplam kayıt; payload ekranda gösterilmez
  -> Paylaş: Android sharesheet
  -> Cihaza kaydet: ACTION_CREATE_DOCUMENT -> kullanıcı hedefi seçer
  -> seçilen URI'ye byte yaz; geniş depolama izni isteme
```

Borç taksiti `payable` ise yaklaşan ödemede görünür; ödeme hesabı bakiyesini
azaltır. `receivable` tahsilatı bakiyeyi artırır. İkisi de aylık income/expense
toplamına girmez. Tasarruf hedefi ya bağlı hesabın bakiyesini ya manuel katkıları
izler; iki kaynak hiçbir zaman toplanmaz.

### Fişten gelen karşı taraf önerisi

```text
Fiş okundu -> sunucu adı kullanıcının karşı taraflarıyla eşleştirir (tam ad)
  -> eşleşme yoksa: ad taslakta kalır, uyarı yok
  -> eşleşme varsa: borç/alacak formunda rozet
       "… defterinizde kayıtlı. Bu kayıt aynı karşı tarafa bağlanacak."
       -> kabul: ad olduğu gibi gönderilir, sunucu aynı kişiye bağlar
       -> "Bu kişi değil": ad silinir, imleç alana gider, öneri geri gelmez
       -> ad değiştirilir: rozet düşer
```

Model karşı tarafı **seçmez, önerir** (ADR 0011). Rozetin işi, dolu gelen bir
adı kullanıcının kendi yazdığı sanıp geçmesini engellemek: kayıt var olan bir
kişinin açık bakiyesine eklenir ve yanlış eşleşme iki müşterinin hesabını
birbirine karıştırır.

### Borç / alacak planı oluşturma

*(Karar gerekçeleri ADR 0009'da.)*

```text
Borç / alacak ekle
  -> kişi/kurum adı  -> sunucu karşı tarafı bulur, yoksa kurar
  -> yön (ödenecek | alınacak)
  -> borcu ne doğurdu:  nakit  -> paranın girdiği/çıktığı hesap
                        gider  -> kategori   (yalnız "ödenecek" yönünde)
  -> anapara
  -> elinizde hangisi var:  toplam geri ödeme  |  yıllık faiz %
  -> taksit sayısı, başlangıç tarihi, ilk taksit vadesi, not
  -> sunucu: eksik olanı anüiteyle hesaplar
             taksit = toplam geri ödeme / taksit sayısı (kuruş artığı sonuncuya)
             her taksite anapara/faiz payı yazılır
             vade = ilk vade + n ay
```

#### Para nereye gidiyor

| An | Bakiye | Gelir / gider |
|---|---|---|
| Açılış, kaynak `cash`, borç | hesap **+anapara** | yok |
| Açılış, kaynak `cash`, alacak | hesap **−anapara** | yok |
| Açılış, kaynak `expense` | değişmez | **gider +anapara**, kategorili |
| Taksit ödemesi (borç) | hesap **−taksit** | **gider +faiz payı** |
| Taksit tahsilatı (alacak) | hesap **+taksit** | **gelir +faiz payı** |

Anapara geri ödemesi gider değildir: borç azalır, para azalır, servet değişmez.
Kredi kartı ödemesinin gider üretmemesiyle aynı kural. Gerçek maliyet faizdir.

### Veresiye satış, tahsilat ve iptal

```text
Karşı taraf ekle (ad, isteğe bağlı not)
  -> Borçlandır:  yön (alacak | borç)
                  tutar, tarih, **isteğe bağlı vade**, kategori, açıklama
                  kapsam: açık seçim -> kategorinin varsayılanı
     sonuç: gelir/gider **bugün** yazılır, kasa kıpırdamaz
  -> Tahsilat / ödeme:  hesap, tutar, tarih, açıklama
     sonuç: kasa değişir, gelir/gider **üretilmez**
  -> Tahsilat · Kartla (POS)  (yalnız tahsilatta; ADR 0019 T5)
                  POS (ana POS seçili) ya da "Elle gir": hesap, beklenen gün,
                  isteğe bağlı komisyon; komisyon/net/beklenen gün sunucunun
                  önizlemesinden
     sonuç: cari bugün kapanır, gelir yazılmaz, komisyon gider olur;
            para yolda, Kasa'daki POS listesinde kişi adıyla durur ve
            hesaba yatışla geçer
```

Tek seferlik alacağın kapanışı (`Yükümlülükler > Tahsil et ve kapat`) aynı
`Nasıl ödendi?` rayını taşır; ödenecek faturada ray yoktur. Kartla alınan
tahsilat İşlemler'de cari tahsilatın satırıdır (`Ahmet → Garanti POS`,
tutarın altında komisyon); ayrıntıda POS, komisyon, net ve beklenen gün,
bakiye "değişmedi" (mavi). Yatış ayrıntısı satışla tahsili ayrı satırda
yazar. İptal tahsilatın kendisinden yapılır; para yatışla geçtiyse önce yatış
geri alınır.

Yön kategorinin türünü belirler: alacak doğuran borçlandırma gelir
kategorisi, borç doğuran gider kategorisi ister; tutmayan istek reddedilir.
Tahsilat ne kategori ne kapsam sorar — gelir/gider raporuna hiç girmez.

Vade boş bırakılabilir; geçmiş cari satırlara sonradan tarih uydurulmaz. Vade
seçilirse işlem tarihinden önce olamaz. Cari liste ve ayrıntı `asOfDate`
gönderir; toplam bakiye yanında vadesi geçmiş tutar, ayrıntıda ise
vadesi geçmiş ve vadesi geçmemiş/vadesiz kalan ayrı okunur. Ödemeler belirli
bir satıra tahsis edilmediği için önce gecikmiş borçlandırmayı kapatır.

**Fazla tahsilat ve fazla ödeme** (9 Ekim 2026). Sunucu fazla tahsilatı
kırpmaz: 2.200 liralık satışa 2.500 liralık tahsilat alacağı −300 yapar. Kişinin
kartı bunu eksi alacak diye yazmaz. İki satırın adı değişmez (`Size borcu`,
`Sizin borcunuz`); tutarları sunucunun gönderdiği `owedToYou` ve `owedByYou`'dur
ve eksiye düşmez: fazla alınan 300 lira `Sizin borcunuz ₺300,00` diye, gider
tonunda yazar, `Size borcu ₺0,00` kalır. `Net` satırı tarafı adıyla söyler
(`Net - Borcunuz` / `Net - Alacağınız`; kapanmış caride yalnız `Net`) ve tutarı
eksi işaretsiz yazar. İstemci toplama yapmaz.

**Yanlış yazılan yükümlülük iptal edilir** (9 Ekim 2026). `Yükümlülükler`de
açık kayda dokununca açılan kapanış panelinin altında `Kaydı iptal et` vardır;
kapanmış kayda dokunmak doğrudan iptal onayını açar; iptal edilmiş kayıt yalnız
okunur. Onay kaydı ve tutarını gösterir, tek cümleyle ne olacağını söyler
(açık kayıtta "Giderlerden ve bekleyenlerden düşer.", ödenmişte "Ödemesi de
iptal edilir; para hesaba geri döner.") ve `Kaydı iptal et` / `Vazgeç` sorar.
Sunucu reddederse (kart parası yatışla hesaba geçmiş, tahsilat gün sonunda
sayılmış) sebep alt bantta yazar ve kayıt listede kalır. Aynı iptal İşlemler'de
yükümlülük satırının ayrıntısındaki `Hareketi iptal et` ile de yapılır; onayı
"Ödendiyse ödemesi de iptal edilir." (alacakta "Tahsil edildiyse tahsilatı da
iptal edilir.") der. Kapanış satırında ve kapanışı yatışa ya da gün sonuna
bağlı yükümlülükte bu düğme yoktur (`canCancel` `false`).

**Kişiye bağlı fatura cari bakiyenin dışındadır** (9 Ekim 2026). Kişinin
sayfasında düğmelerin altında ayrı bir `Bekleyen faturalar` bloğu çizilir:
o kişiye bağlı açık yükümlülükler (ad, `Ödenecek` / `Tahsil edilecek`, vade,
gecikmişse `Gecikmiş`) ve altında sunucudan gelen `Ödenecek toplam` /
`Tahsil edilecek toplam`. Blokta **düğme yoktur**; fatura `Yükümlülükler`deki
kendi kapanışıyla kapanır. Cari `Ödeme` ve `Tahsilat` formunun önerdiği tutar
yalnız cari bakiyedir. Bekleyen faturası olmayan kişide blok çizilmez. Cari
borç, faturalar ve borç planlarını birlikte gösteren toplam ve bloğun son
görünüşü cari sayfası çizilirken kararlaştırılır.

Pasif karşı tarafa **yeni borçlandırma yazılamaz** (`409`), **tahsilat
yazılabilir**: aksi hâlde artık iş yapılmayan bir müşterinin kalan borcu
kapatılamaz hâle gelirdi. Hiç hareketi olmayan karşı taraf silinebilir;
hareketi varsa `409` gelir ve kullanıcı pasifleştirmeye yönlendirilir (boş
hesap kuralının aynısı).

İptal iki yönlü çalışır: borçlandırmanın iptali tanınan gelir/gideri ve açık
bakiyeyi birlikte geri alır, tahsilatın iptali parayı kasaya geri koyar ve
açık bakiyeyi yeniden doğurur. İkisi de birleşik feed'de `canCancel: true`
olarak raporlanır.

Fazla tahsilat **kırpılmaz**: taraf eksiye düşer ve bu gerçektir. Sıfır
bakiyeli karşı taraf listeden düşmez, yalnız ayrı okunur
(`?balance=open|settled|all`).

#### Fiş okuma karşı tarafı önerir

Fişten okunan ad kullanıcının kendi karşı taraflarında **tam ad** ile
aranır; bulunan kayıt taslakta `counterpartyId` olarak döner. Bu bir öneri
katmanıdır (ADR 0011): hiçbir şey yazılmaz, karşı taraf kurulmaz ve
kullanıcı öneriyi reddedebilir. Ad her hâlükârda yerinde kalır — reddeden
kullanıcı adsız bir taslakla baş başa kalmamalı. Eşleşme yoksa taslak yalnız
adı taşır; kayıt onaylanırken karşı taraf bulunur ya da kurulur (borç
akışındaki bul-ya-da-oluştur ile aynı yol).

#### Karşı taraf tek kayıttır

Yazılan ad mevcut bir karşı tarafla eşleşirse sözleşme **ona** bağlanır;
eşleşmezse karşı taraf o anda kurulur. Kullanıcı önce "karşı taraf ekle"
adımına gitmez. Cevap hem `counterpartyId` hem `counterpartyName` taşır: ad
artık sözleşmede değil, karşı tarafta durur ve oradan okunur. Aynı ad başka
kullanıcıda ayrı bir karşı taraftır.

Bu ayrımdan önce açılış hiçbir kayıt üretmiyordu; taksitler hesabı
boşaltıyor ama karşılığında hiçbir şey girmemiş görünüyordu.

#### Faiz üçlüsü

Kullanıcı **toplam geri ödemeyi ya da yıllık faizi** girer, ikisini birden
değil. Diğerini sunucu hesaplar (anüite, aylık oran = yıllık / 12). İkisi
birden gelip çelişirse istek `debt.repayment_conflict` ile reddedilir.

Anapara ile toplam kanoniktir, oran türetilmiştir. Tersi olsaydı yuvarlama
kullanıcının yazdığı toplamı değiştirirdi (400,00 → 399,99). İstemci hesabı
tekrarlamaz; sunucunun döndürdüğü değeri gösterir.

#### Açılışı kayıtsız borçlar

```text
Borç listesi
  -> "Bu borcun açılışı kayıtlı değil" notu + Tamamla
  -> nakit mi gider mi + hesap/kategori
  -> POST /api/v1/debts/{id}/opening   (tek kez; ikincisi 409)
```

Bu ayrımdan önce açılmış kayıtların açılışında ne olduğu hiçbir sayıdan
türetilemiyor — yalnız kullanıcı biliyor. Tamamlanana kadar borç ne bakiyeye
ne rapora girer, ve uygulama bunu gizlemez.

Başlangıç ve ilk vade tarihleri seçilebilir. Önceki sürümde ikisi de bugüne
sabitlenmişti ve geçmişte başlamış bir kredi girilemiyordu. İlk vade
başlangıçtan öne çekilemez: kullanıcı başlangıcı ileri aldığında vade tarihi de
birlikte taşınır, böylece sunucunun reddedeceği bir kombinasyon hiç
oluşturulamaz.

## Diğer menüsünün yerleşimi

Claude Design teslimiyle (27 Eylül 2026, 06.2 Grup 1'in ilk adımı) menü
**kullanıcının sorusuna göre** dört gruba ayrıldı; üstte hesap kartı durur:

| Grup | Kapılar |
|---|---|
| (kart) | Hesabım — 64 dp avatar, kullanıcı adı (yoksa `Hesabım`), `Hesap, güvenlik ve oturumlar`; doğrulanmamışsa kırmızı `E-posta doğrulanmadı`, doğrulanmışsa avatarda yeşil tik. E-posta adresi kartta yazmaz |
| Para ve hesaplar | Hesaplar · Kredi kartlarım · (kişisel profilde) Kasa · Borç ve alacak (herkese; `Cari hesap` 23 Kasım 2026'da kalktı, cari bu sayfanın `İşletme` görünümüdür) |
| Kategoriler | Kategori özeti · Kategori yönetimi |
| Planlama | (işletme profilinde) Bütçeler · Planlananlar · Tekrarlayanlar · Tasarruf hedefleri · Raporlar (eski `Planlama ve raporlar`, 25 Kasım 2026; `Yükümlülükler` 23 Kasım 2026'da kalktı) |
| Vergi | Vergi takibi — yalnız işletmesi olana (muhasebeci paketi Aşama 06.3 Grup 2'de, `Vergi takvimi` Grup 3'te kalktı) |
| Ayarlar | Hatırlatmalar · Veri ve yedek |

Üçüncü sekmeden inen hedef (ADR 0015) kendi sorusunun grubuna girer: `Kasa`
paranın durduğu yerlerin yanına, `Bütçeler` planlamaya. `Hesabım` artık liste
satırı değil, menünün tepesindeki karttır; ikinci kapı Özet'in avatarıdır.

Önceki hâlde beş kutu vardı ve biri "İçe aktarma, borç, hedef ve yedek"
diyordu — dört alakasız şeyi sayan bir başlık, gruplamanın yanlış olduğunun
kendi itirafıydı.

Neyin nereye gittiği ve neden:

- **Transfer hesaplara gitti.** İki hesap arasında para taşır; tanımı hesabı
  içerir, hesap olmadan anlamsızdır. Kredi kartıyla tek ortak noktası "hesap
  işlemi değil" olmasıydı — olumsuz bir tanım.
- **Kredi kartı kendi kutusunu aldı.** Hesap para tutar, kart borç tutar; kartın
  kendi yaşam döngüsü var (harcama → ekstre → son ödeme → ödeme) ve hesabın yok.
- **Taksitli harcama karta gitti** (ayrı bir sekmeydi): taksitli alışveriş bir
  kart harcamasıdır.
- **Borç ve hedef Veri Araçları'ndan çıktı.** İkisi de finansal kavram; CSV ve
  yedekle aynı çekmecede durmalarının sebebi yalnız tarihseldi. Ayrıldıklarında
  her ekran yalnız kendi verisini çeker oldu — borç listesi açılırken belge
  listesi yüklenmiyor.

Hızlı ekleme menüsündeki `Transfer`, `/more/accounts?tab=transfers` ile
doğrudan Transferler sekmesini açar; kullanıcıyı Hesaplar'a bırakıp sekmeyi
kendisinin bulmasını beklemek istediği işi bir adım uzatırdı.

## Hesabım akışı (Aşama 06 Grup 1)

Hesaba dair parçalar tek sayfada toplandı. Önceden `Diğer` menüsünün altında
iki ayrı kart olarak duran **işletme cevabı** ve **çıkış** oraya taşındı;
menüde yalnız sayfanın kapısı kaldı.

Sayfaya iki yerden girilir: **Özet ekranının sağ üstündeki avatar** ve
`Diğer` menüsünün tepesindeki hesap kartı. İkisinin birden kalıp kalmayacağına Aşama 06.2 karar verir;
o karara kadar iki kapı bir kusur değil, bilerek bırakılmış geçici hâldir.
İkon `AppBar` action'ıdır ve kapsam anahtarına dokunmaz: anahtar `AppBar`'da
değil, altındaki ayrı barda ve kaydırılan gövdenin dışında durur.

Sayfanın sırası (teslim `design/design_handoff_hesabim`, 10 Kasım 2026; 9 Kasım
turundaki karar panoları K1–K4 bu teslimle kapandı):

| Sıra | Bölüm | Ne yapar |
|---|---|---|
| 1 | Kimlik kartı | 56 dp avatar, kullanıcı adı (yoksa e-posta başlığa çıkar) ve e-posta. Doğrulanmış adreste avatarın sağ altında yeşil tik; doğrulanmamış adreste kartın ikinci satırı `E-postanızı doğrulayın ›` doğrulama panelini açar |
| 2 | Tercihler | `İşletmem var` · `İşletme ve şahsi ayrılır`; kategorilere dokunmaz |
| 3 | Açık oturumlar | Tek oturumda da bölüm durur ve yalnız `Bu cihaz · Şu an açık` yazar (kullanıcı kararı, 10 Kasım 2026; teslimde bölüm hiç çıkmıyordu). Bir ya da iki başka cihaz satır satır yazılır ve `×` ile **onay sorulmadan** kapanır (geri alınabilir iş). Üç ve fazlası tek satıra toplanır (`Diğer cihazlar · n` · `En son … açıldı`) ve `Açık oturumlar` sayfasını açar |
| 4 | Güvenlik | `Parolamı değiştir` (parolasız hesapta `Parola belirle`) ve kırmızı `Hesabımı sil ›` |
| 5 | Çıkış yap | En altta, kenarlı ve kırmızı değil: çıkış yapmak bir şey silmez |

**Açık oturumlar sayfası:** `Bu cihaz` kartı, `Diğer cihazlar · n` başlığı
altında her cihaz `×` ile, ayrı kartta kırmızı `Diğer oturumları kapat` (tek
onayla) ve "Kapatılan cihazda yeniden giriş yapmak gerekir." notu. Toplu
kapatma yalnız bu sayfadadır.

**Hesabımı sil** bir paneldi, sayfa oldu: ne olacağını söyleyen metin (e-posta
kalın), `Verilerinizi yedekleyin` kartı (Veri ve yedek'i açar), `Parolanız` alanı
ve en altta kırmızı `Hesabımı sil`; parola yazılana kadar düğme pasiftir.
Ayrı bir son onay penceresi **yoktur** (kullanıcı kararı, 10 Kasım 2026):
sayfa, yazılan parola ve kırmızı düğme onayın kendisidir; düğme isteği
doğrudan gönderir ve yanlış parola hemen alanın altında yazar. Eskiden araya
giren pencere yanlış parolanın ancak `Sil`den sonra söylenmesine yol açıyordu
(Discord ve Instagram'ın web silme sayfası da parolayı son adımda sorar).
Silinince `Hesabınız silindi` ekranı gelir; geri dönülmez, tek düğme `Giriş
ekranına dön`.

**Kimlik doğrulama silmeden ayrıdır** (kullanıcı kararı, 10 Kasım 2026;
Google'ın "Kimliğinizi doğrulayın" adımı ve GitHub'ın "erişimi onaylayın"ı
gibi). Sayfada `Kimliğinizi doğrulayın` bölümü vardır ve kırmızı düğme her
hesap türünde tek anlam taşır: **siler**. Google penceresi silmez, kimliği
doğrular.

| Hesap | Bölümde | Kırmızı düğme |
|---|---|---|
| E-posta + parola (Google bağı yok) | `Parolanız` | Parola yazılınca açılır |
| Google ile açılmış, parola yok | `Google ile doğrula` | Google ile doğrulanınca açılır |
| Google + parola | `Parolanız`, `ya da`, `Google ile doğrula` | Parola yazılınca ya da Google ile doğrulanınca açılır |

Google ile doğrulanınca bölüm tek satıra döner: `Google ile doğrulandı`,
seçilen hesabın adresi ve `Vazgeç` (parola alanını geri getirir). Pencere
kapatılırsa hiçbir şey olmaz. Başka bir Google hesabı seçildiyse silme
reddedilir, sunucunun cümlesi bölümün altında yazar ve doğrulama düşer.

**Parolamı değiştir** panelinde mevcut parolanın altında `Parolamı unuttum`
vardır (giriş ekranındaki gibi altı çizili): panel mevcut parola alanını kod kutularıyla değiştirir, e-postaya kod
gider (açıklama adresi yazar), kod + yeni parolayla değiştirilir. Kodu doğru
yazmak adresin sahibini kanıtladığı için e-posta da doğrulanmış sayılır;
Hesabım, Diğer ve Özet'teki işaret aynı anda düşer. `Parola belirle`
(parolasız hesap) aynı kod girişini kullanır. Kod girişi üç panelde de tektir
(`_EmailCodeEntry`: altı kutu ve tek durum satırı, sayaç, `Kodu yeniden
gönder`, "az önce gönderildi" hata sayılmaz).

Teslimden bilerek ayrılınan yerler: teslim doğrulamayı **bağlantıyla** ve
"Bağlantı gönderildi · 45 saniye" satırıyla çizdi; uygulamada doğrulama altı
haneli **kodla** yapılır, satır kod panelini açar ve o ara durum yoktur.
Teslimdeki geri sayım panelin içine alındı (aşağıda, doğrulama paneli).
Teslimdeki son onay penceresi kaldırıldı (yukarıda). Ölçüler
ortak kuraldan gelir (başlık 22/600, düğmeler 48 dp, ad 18/700).

Parola pencereleri yeni parolanın dört kuralını yazdıkça işaretler (12+
karakter, büyük ve küçük harf, rakam, simge), alanlarda göz düğmesi vardır;
öbür cihazlardaki oturumların kapanacağı tek bir bilgi satırıyla söylenir.
Hesap açılış tarihi sayfadan kalktı. Özet'teki avatar 32 dp'den 40 dp'ye
çıktı. Hesap bilgisi kullanıcı adını taşır (`username`; kullanıcı adından
önce açılmış hesapta `null`).

(İlk düzen: Claude Design teslimi, 27 Eylül 2026, HesabimV5.) `Diğerlerini kapat` bu
cihaz dışındaki oturumları tek onayla kapatır. Sunucuda toplu bir uç yok;
istemci var olan `DELETE /api/v1/account/sessions/{id}` ucunu her oturum için
çağırır, biri düşerse durur ve listeyi sunucudan yeniden okur.

**Oturum satırı ne olduğunu değil ne zaman açıldığını söyler.** Cihaz adı, IP
ve konum yoktur çünkü sunucu bunları hiç saklamıyor; uydurulmuş bir
"Windows, İstanbul" satırı denetlenemeyen bir güven vaadi olurdu. Bu cihazın
satırında kapatma düğmesi yoktur — kendi oturumunu kapatmak "çıkış yap"tır ve
onun kendi satırı vardır.

**Google ile açılmış hesabın parolası yoktur** (9 Kasım 2026; hesap bilgisi
`hasPassword` taşır). Büyük uygulamaların yolu izlenir:

- `Güvenlik`te `Parolamı değiştir` yerine `Parola belirle` çıkar. Pencere
  açılınca e-postaya 6 haneli kod gider (sıfırlamanın kodu,
  `POST /api/v1/account/password/code`; anonim sıfırlamadan farklı olarak
  postanın gerçekten gidip gitmediğini söyler, gitmediyse ekran "e-posta
  servisi yapılandırılmamış" der); kişi kodu ve yeni parolayı yazar. Sıfırlamadan farkı: bu cihaz açık kalır, öbür oturumlar
  kapanır. Oturum açık diye kod sormadan parola koydurmak, telefonu ele
  geçiren birinin hesabı da ele geçirmesine izin verirdi.
- `Hesabımı sil`in ikinci kapısı parola yerine Google'a yeniden giriştir:
  onaydan sonra Google'ın hesap seçme penceresi açılır; sunucu belirtecin bu
  hesaba bağlı Google hesabına ait olduğunu denetler (başka Google hesabıyla
  `account.reauthentication_failed`). Pencere kapatılırsa hiçbir şey olmaz.

**Parola değişimi kullanıcıyı uygulamadan atmaz.** Sunucu bütün oturumları
kapatır ve cevapla birlikte bu cihaza taze bir token çifti verir; istemci onu
hemen benimser. Kullanıcı ekranda "diğer cihazlardaki oturumlar kapatıldı"
cümlesini görür ve yerinde kalır.

**Hesabı kapatmak iki kapıdan geçer** (ADR 0017): önce ne olacağını söyleyen
açık onay — yedek alma önerisiyle birlikte — sonra parolanın yeniden yazıldığı
panel. İkisinden biri tamamlanmazsa hiçbir istek gitmez. Silme başarılı olunca
istemci çıkış yapar; sunucuda hesap kalmadığı için elindeki token da ölüdür.

## Doğrulama ve parola sıfırlama akışı (Aşama 06 Grup 2)

Kayıt olan kullanıcıya altı haneli bir kod gider ve **hesap kilitlenmez**:
kullanıcı hemen giriş yapar, uygulamanın tamamını kullanır. Doğrulanmamış
adresin karşılığı iki yerde görünen tek bir uyarıdır:

| Yer | Ne gösterir |
|---|---|
| Özet ekranının hesap ikonu | Küçük bir nokta (`Badge`) — uyarının doğal yeri, gidip düzelteceği sayfanın kapısıdır |
| `Hesabım` sayfası | Kimlik kartının ikinci satırı `E-postanızı doğrulayın ›`; doğrulama panelini açar |

Panel açılır açılmaz kod ister; kullanıcı zaten bunun için gelmiştir. Kod
gönderilemiyorsa (sunucuda gönderici yapılandırılmamışsa) bu **söylenir** —
yoksa kullanıcı hiç gelmeyecek bir postayı bekler. `Kodu yeniden gönder` aynı
yolu tekrar çağırır; sunucu 60 saniyeden önceki ikinci isteği reddeder.

Doğrulama paneli (10 Kasım 2026 düzeni): başlık `E-postanızı doğrulayın`,
altında "<adres> adresine gelen 6 haneli kodu yazın." Kod altı ayrı kutuya
yazılır (`AppCodeInput`); yapıştırma çalışır, son rakam yazılınca kod
kendiliğinden denenir. Kutuların altında tek bir durum satırı vardır:
`Kod gönderiliyor…`, `Yeni kodu 0:45 sonra isteyebilirsiniz.` (sayaç kendi
isteğimizden 60 saniye sayar) ve süre dolunca `Kodu yeniden gönder`.
Sunucunun "az önce gönderildi" cevabı (`account.verification_code_too_soon`)
**hata sayılmaz**: kod posta kutusundadır, satır `Kod az önce gönderildi.`
yazar ve 60 saniye sonra yeniden gönderme açılır. Yanlış ya da süresi geçmiş
kod kutuları kırmızıya çevirir ve altında `Kod yanlış ya da süresi dolmuş.`
yazar; yazmaya başlayınca kalkar. Gönderim gerçekten düştüyse durum satırı
hatayı ve `Tekrar dene`yi gösterir. Altta yalnız `Doğrula` vardır (altı
rakam yazılana kadar pasif); `Vazgeç` yoktur, panel tutamaçla ya da dışına
dokunarak kapanır.

**Parolamı unuttum** giriş ekranının hemen altındadır: aranacağı yer,
kaybedildiği yerdir. Tek panel, iki adım — adres yazılır ve kod istenir, sonra
kod ile yeni parola yazılır. İki ayrı ekran, gelen kodu okuyup dönen kullanıcıya
adresini yeniden yazdırırdı.

Birinci adımın cevabı **her zaman aynıdır**: *"Adres kayıtlıysa kod gönderildi."*
Kayıtlı olmayan adres için de bu cümle çıkar; sunucu hangi adresin hesabı
olduğunu söylemiyor, ekran da söylemez. Sıfırlama tamamlanınca kullanıcı giriş
ekranına döner ve yeni parolasıyla girer — bütün oturumlar kapandığı için başka
cihazda açık kalmış bir oturum da düşmüştür.

## Fazla ödenmiş kartın anlatımı (Aşama 06 Grup 5)

Kart borcu artık negatif olabilir. Ekranda bu **eksi borç** diye değil,
**alacak** diye okunur: cümle yönü kendisi söyler, eksi işaretine gerek yoktur.

| Yer | Borçluyken | Alacaklıyken |
|---|---|---|
| Kart listesi satırı | `Borç ₺500,00` | `Kartınızda ₺500,00 alacağınız var` |
| Kart ayrıntısı kutusu | `Güncel borç`, gider tonu | `Kart alacağınız`, gelir tonu |
| Özet → Varlık durumu | `Kart borcu … net varlığı düşürür` | `Kart alacağı … net varlığa eklenir` |
| Planlama özeti | `Kart borcu ₺500,00` | `Kart alacağı ₺500,00` |

Satır hem **adını** hem **yönünü** değiştirir. Yalnız birini değiştirmek iki kez
yanlış olurdu: "Kart borcu −₺500,00, net varlığı düşürür" hem borç olmadığı hâlde
borç der, hem varlığı artıran bir tutarı düşüren diye anlatır.

Kullanılabilir limit o kartta limitin **üstüne** çıkar; para karttadır ve
harcanabilir. Ekstre ise değişmez: ödenecek tutar hiçbir zaman negatif olmaz.

## Varsayılan kapsamın ayarlanması (Aşama 06 Grup 4)

Kaydın tarafını kategori sınırlar; iki tarafa açık kategoride kullanıcının
seçimi, o da yoksa kaynağın (hesap/kart) etiketi belirler (ADR 0020; 8 Ekim
2026'ya kadar hesabın etiketi kategorinin önündeydi). Etiketler üç formdan
kurulur.

| Form | Alan nerede | Ne anlatır |
|---|---|---|
| Hesap ekle/düzenle | Açılış bakiyesinin altında | Paranın tarafı: kaydın tarafını kategori belirler, kategori iki tarafa açıksa bu seçili gelir |
| Kart ekle/düzenle | Asgari ödeme oranının altında | Aynı: harcamanın tarafını kategori belirler |
| Kategori ekle/düzenle | Kategori türünün altında, vergi anahtarının üstünde | Kaydın alabileceği taraf: `İkisi de · İşletme · Şahsi`; `İkisi de` seçiliyse kayıt girerken sorulur |

Alanın **üç** konumu var: `Belirtilmedi · İşletme · Şahsi`. `Belirtilmedi` eksik
veri değil, meşru bir cevaptır — "ben söylemiyorum, kararı bir sonraki halka
versin". Filtrenin `Hepsi`siyle karıştırılmasın diye adı ayrı: orada boşluk
"iki tarafı birden oku" demektir.

Alan yalnız **kapsam boyutunu gören** kullanıcıda çizilir; işletmesi olmayan
kullanıcı üç formda da onu hiç görmez.

Böylece tek hesabına "dükkân kasası" diyen esnaf her kaydı tek tek
işaretlemekten kurtulur: kayıt kategori ne derse desin hesabın etiketini alır.

## Hatırlatma akışı (Aşama 06 Grup 3)

Hatırlatma **cihazda** kurulur: telefonun kendi zamanlayıcısına yazılır,
internet gerektirmez ve geliştirme makinesi kapalıyken de çalışır. Sunucudan
push gelmez (FCM bu aşamada bilerek eklenmedi).

Kapısı `Diğer → Hatırlatmalar`. `Hesabım` içinde değil, çünkü bu bir cihaz
ayarıdır: aynı hesaba başka bir telefondan girildiğinde o telefon kendi kararını
taşır.

| Adım | Ne olur |
|---|---|
| Ekran ilk açıldığında | Yalnız `Hatırlatmaları aç` anahtarı görünür; hiçbir izin sorulmamıştır ve hiçbir bildirim kurulmamıştır |
| Anahtar açılır | Bildirim izni **o an** istenir. Verilirse yaklaşan kayıtlar okunur ve bildirimler kurulur |
| İzin reddedilir | Anahtar kapalı kalır, ekran bunu söyler ve uygulama sessizce çalışmaya devam eder |
| Tür ve saat seçilir | Beş kova (`Ödenecek yükümlülükler`, `Tahsil edilecekler`, `Tekrarlanan kayıtlar`, `Kart ekstreleri`, `Taksitler`) ve tek bir saat. Her değişiklik listeyi baştan kurar |
| Veri değişir (ödeme yapıldı, yükümlülük kapandı) | Planlanan görünüm değiştiği için liste baştan kurulur; kapanan kalemin bildirimi **düşer** |
| Oturum kapanır | Ayar ve kurulu bildirimler unutulur; aynı cihazdan giren ikinci kullanıcı birincisinin hatırlatmalarını devralmaz |

Bildirim **gün başına tektir**: aynı güne düşen kalemler tek satırda toplanır
(`2 ödenecek yükümlülük, 1 kart ekstresi`). Beş kalem beş bildirim olsaydı
kullanıcı ilk gün bildirimleri kapatırdı.

Gövdede **tutar ve karşı taraf adı geçmez** — kilit ekranında görünen bir metin
finansal bilgi taşımamalı. Ne olduğunu söyler, ne kadar olduğunu değil.

Vergi kaleminin kendi kovası yok: kalem tekrarlayan bir plandır ve
planlanan görünüme öyle düşer. Ona ayrı bir kova açmak aynı kaydı iki yerden
hatırlatırdı.

Yaklaşan liste okunamazsa (sunucuya ulaşılamıyor) **kurulu bildirimler olduğu
gibi kalır** ve ekran bunu söyler: dünkü hatırlatmayı silmek, kullanıcıyı
faturasından habersiz bırakırdı.

## Responsive gezinme ve panel akışı

Uygulama tek bir kırılım noktası tanımına dayanır (`AppBreakpoints`, Material 3
pencere sınıfları). Daha önce shell 720 dp, planlama ekranı 700 dp kullanıyordu;
aynı kavramın iki eşiği ekranların birbirinden farklı davranmasına yol açıyordu.

```text
Pencere genişliği
├── < 600 dp   compact    telefon dikey
├── 600–839 dp medium     telefon yatay, küçük tablet
└── >= 840 dp  expanded   tablet ve üzeri
```

Gezinme kabuğu:

```text
compact   -> AppBar + NavigationBar (alt çubuk)
medium    -> NavigationRail (ikon + etiket, daraltılmış)
expanded  -> NavigationRail(extended: true) (etiketler açık)
```

Ray açılan iki kademede sayfa içeriği `AppContentWidth` ile 720 dp'ye
sınırlanır ve ortalanır. Sınır olmasaydı bir işlem satırı 1400 dp ekranda ekran
boyunca uzar, göz satır sonundan satır başına dönerken yerini kaybederdi.

Panel akışı (ayrıntı sheet'i, filtre sheet'i, `İşlem ekle` launcher'ı ve
bütün form panelleri) `AppAdaptiveSheet` üzerinden açılır — veri giren
paneller bunu `AppFormSheet` kabuğuyla sarar:

```text
compact           -> showModalBottomSheet (drag handle, tam genişlik)
medium / expanded -> showDialog (ortalanmış, en fazla 720 dp,
                     yükseklik ekranın %85'i ile sınırlı)
```

İçerik widget'ı iki kademede de aynıdır; yalnız sunum kabuğu değişir ve her iki
yolda da seçilen değer çağırana aynı biçimde döner.

Kart ızgaraları (`AppResponsiveGrid`) sütun sayısını sabit bir eşikten değil
kartın okunabilir en küçük genişliğinden türetir; böylece üç kartın sığdığı bir
ekranda iki sütunda takılı kalınmaz.

## Fiş ile gider ekleme akışı

```text
İşlem ekle -> Fiş veya fatura okut -> ReceiptScanPage
                                 |  kamera | galeri (eşit iki giriş)
                                 |  -> cihazda hazırla (EXIF, 2400 px, q85)
                                 |  -> POST /api/v1/receipts/analyze
                                 v
                    pushReplacement /transactions/new/expense (extra: öneriler)
                                 v
                       mevcut gider formu, önü dolu ve her alan "öneri"
                                 v
                     kullanıcı kaynağı seçer, kontrol eder, Kaydet
```

**Ayrı bir onay formu yazılmadı.** Fişten gelen kayıt, elle girilen giderle
aynı formu ve aynı yazma yolunu kullanır; ikinci bir form zamanla ayrışır ve
aynı finansal kural iki yerde durur. Formun tek farkı, alanların önünün dolu
gelmesi ve her dolu alanın **öneri** olduğunu söylemesidir.

Akışın hiçbir adımı para yazmaz. Analiz uç noktası salt okunurdur; finansal
kayıt yalnız kullanıcı `Kaydet`e bastığında, mevcut transaction veya card-charge
uç noktasından yazılır.

**Ödeme kaynağı her zaman boş başlar ve zorunludur.** Fiş hangi hesaptan ya da
hangi karttan ödendiğini bilmez; yalnız üzerinde `NAKİT`/`KREDİ KARTI` yazdığını
bilir. Bu ipucu listenin **sırasını** değiştirir ve alanın altında bir not
olarak görünür; diğer grup gizlenmez, çünkü kullanıcı fişte yazanın aksine
ödemiş olabilir.

**Okuma başarısız olursa akış tıkanmaz.** Hata ekranında hem `Yeniden dene`
(elde duran fotoğrafı yeniden okutur, kullanıcı fişi tekrar çekmez) hem
`Bilgileri elle gir` (aynı formu boş açar) vardır. Sağlayıcının çalışmaması,
harcamanın kaydedilememesi demek değildir.

Okunamayan alan boş kalır — tahmin edilmez. Hiçbir alanı okunamayan yanıt
"okundu" diye gösterilmez; form bunu ayrı bir notla söyler.

### Rıza kapısı ve belgenin yazılması (Grup 7)

```text
Fiş veya fatura okut -> rıza soruldu mu?
                 hayır -> açıklama ekranı -> Kabul / Bilgileri elle gir
                 evet  -> kamera | galeri -> okuma -> form
form Kaydet -> hesap kaynağı:  POST /api/v1/transactions
            -> kart kaynağı:   POST /api/v1/credit-cards/{id}/charges
                 |
                 +-- Fişi sakla açık ve kaynak hesap ise:
                     POST /api/v1/transactions/{id}/attachments  (ORİJİNAL foto)
```

**Rıza ilk okumadan önce sorulur.** Fiş fotoğrafı işletme, tarih, tutar ve kimi
zaman kart son dört hanesi taşır ve cihazdan çıkıp Google'a gider. Kabul
edilmeden kamera düğmesi bile görünmez; kapı controller'da olduğu için ekranın
bir yerini atlayan ikinci bir yol açılsa da fotoğraf onaysız gitmez. Kabul
edilmezse özellik kapalı kalır, elle giriş bozulmaz. **Rıza kaydı v1'de
cihazdadır**; gerçek kullanıcıya açılırsa sunucuya taşınması gerekir.

**Belge ikinci bir istektir ve kaydın ardından gelir.** Sıra tersine
çevrilemez: belgenin bağlanacağı işlem henüz yoktur. Saklanan **orijinal**
fotoğraftır, analize giden küçültülmüş kopya değil — belge kanıttır.

**Belge eklenemezse gider kalır.** Kullanıcıya yalnız belgenin eklenemediği
söylenir (form kapandıktan sonra görünen uyarı). Fotoğraf uğruna finansal kayıt
geri alınmaz.

**Kart harcamasında fotoğraf saklanamıyor ve sebebi ekranda yazıyor.**
Sunucudaki belge uç noktası bir **işleme** bağlanır
(`/transactions/{id}/attachments`); kart harcamasının böyle bir kimliği yok ve
bu aşamada yeni yazma uç noktası açılmıyor. Anahtar bu durumda kapalı ve
gerekçesi görünür — sessizce yok sayılsaydı kullanıcı fişi sakladığını sanırdı.

**Fişi sakla anahtarı kapalıysa** byte'lar istekten hiç geçmez: dosya hiçbir
yere yazılmaz. Anahtarın son durumu cihazda hatırlanır, varsayılanı açıktır —
belge biriktirmek geri alınabilir (kullanıcı belgeyi siler), kaçırılan fiş geri
gelmez.

### Belge türü kapısı (19 Ağustos 2026)

```text
fotoğraf -> ön işleme (yön, ölçek, hafif kontrast)  [içerik denetimi YOK]
         -> model: önce documentType, sonra alanlar
              purchase_receipt -> doğrulayıcı -> taslak
              bank_document    -> 400 receipt.bank_document  -> Transfer ekranı
              diğer / belge değil -> 400 receipt.not_a_receipt -> elle giriş
         -> hiçbir alan okunamadıysa: 400 receipt.unreadable (tek cümle)
```

Ön işleme adımı **geometrik ve fotometriktir** — yön, ölçek ve yalnız karanlık
fotoğrafta hafif kontrast. Bir fotoğrafın fiş olup olmadığını sormaz ve sormak
için tasarlanmadı; belge türü kararı modelden gelir ve sunucuda kapıya bağlanır.

Dekont ekranında `Yeniden dene` **gösterilmez**: aynı fotoğraf aynı cevabı
getirir. Yerine `Dekont olarak okut` durur — aynı fotoğraf, yalnız yakalama
seçeneği değişir (20 Ağustos 2026; eskiden burada kullanıcıyı boş transfer
ekranına gönderen bir düğme vardı).

## Yakalama seçeneği ve belge başına dallanma

```text
İşlem ekle -> Fiş veya fatura okut -> seçici: Harcama | Gelir
           -> Dekont okut          -> seçici YOK (intent=bank_slip)
                                          |
                    fotoğraf -> POST /api/v1/receipts/analyze (intent ile)
                                          v
                            okunan belgeye göre dallanır:
   ┌──────────────────────────────────────────────────────────────────────┐
   │ alışveriş fişi          -> gider/gelir formu (öneriler)              │
   │ vadeli fatura           -> "Ödediniz mi?"                            │
   │        Ödedim           -> gider formu                               │
   │        Henüz ödemedim   -> yükümlülük formu (gider var, nakit yok)    │
   │ taksitli fiş            -> kart seçimi -> taksit planı formu          │
   │ iade fişi               -> eşleşen harcama -> onayla -> İPTAL         │
   │ banka belgesi (dekont)  -> karar sayfası: "Bu tutar ne?"              │
   │        Harcama          -> gider formu                                │
   │        Kendi hesabıma   -> transfer ekranı                            │
   │        Kart ödemesi     -> kart seçimi -> ödeme formu                 │
   │        Geri bekliyorum  -> alacak formu                               │
   └──────────────────────────────────────────────────────────────────────┘
```

**Menüdeki iki giriş iki ayrı sayfadır.** Alışveriş belgesinde sorulan soru
yöndür ve fotoğraftan **önce** sorulmak zorundadır (aynı kira makbuzu kiracı
için gider, ev sahibi için gelirdir). Dekontta sorulan soru belgedeki tutarın ne
olduğudur ve okuma bitmeden **sorulamaz** — aynı 5.000 TL ödeme de olabilir,
borç verme de, aktarma da. İkisi tek ekranda tek bir seçicide toplanmıştı;
kullanıcı menüde verdiği cevabı ekranda ikinci kez veriyor, dekontta ise karar
sayfası aynı soruyu üçüncü kez sorup cevabı eziyordu.

**Transfer seçeneği kalktı** (20 Ağustos 2026). Kabul ettiği tek belge türü
(`bank_document`, kendi hesaplar arası aktarma) dekont yolunda da okunuyor ve
yön zaten karar sayfasında soruluyordu; buna karşılık gerçek dekontların çoğunu
(`bank_payment`, üçüncü tarafa ödeme) reddediyordu. Sunucudaki `transfer`
niyeti duruyor, istemci artık göndermiyor.

**Yanlış kapı bir hata değil.** Dekont, fiş sayfasında okutulup reddedilirse
ekranda `Dekont olarak okut` çıkar: aynı fotoğraf, yalnız belge sınıfı değişir.

**Dekonttaki işlem ücreti ikinci bir form açmaz.** Ana kayıtla aynı kaynaktan
yazılır (banka ücreti, paranın çıktığı yerden alınır) ve **ayrı bir kayıt**
kalır; ana tutara eklemek belgede yazmayan bir toplam uydurmak olurdu. Ücret
satırı yalnız belgede ücret varsa görünür.

**Ödenmemiş fatura para hareketi üretmez ama gideri tanır.** "Henüz
ödemedim" `Vadeli alım` formunu belgeden okunanlarla açar (K10; 23 Kasım
2026): tutar, belge günü, son ödeme günü (vade), kategori ve belgenin
uyarıları. Belgedeki ad kişilerden biriyle eşleştiyse kişi dolu gelir ve
kayıt kişinin hesabına vadeli alım olur; eşleşmediyse ad kaydın açıklamasıdır
ve kişi seçilmezse kayıt kişisiz yazılır. Form hesap sormaz: kasa ödeme
yapılana kadar değişmez; gider belge gününde rapora girer. Ödeme sonra ayrı
ve nötr nakit olayıdır.

**İade yeni kayıt üretmez.** Sunucu geri verilen harcamayı arar, kullanıcı
görüp onaylar, harcama **iptal edilir** (silinmez). Kısmi iadede kalan tutar
için gider formu açılır ve kalan sunucuda hesaplanır. **Eski harcama formun
kaydında iptal edilir, açılışında değil** (16 Ekim 2026, backlog 16a): form
bunu kaydetmeden önce söyler; vazgeçilirse hiçbir şey değişmez. Kayıtta önce
iptal, sonra yeni gider yazılır; iptal reddedilirse hiçbir şey yazılmaz, yeni
gider yazılamazsa form açık kalır ve yeniden `Kaydet` işi bitirir (iptal
idempotent). İadenin parasının hangi gün hangi hesaba döndüğü bu yolda hâlâ
yazılmıyor; ADR 0021'in üçüncü dalgasında düzelecek (backlog 16b).

**Cari tahsilat ve ödeme formu kaydı içinden yazar** (16 Ekim 2026). Ulaşamayan
ya da reddedilen istekte form açık kalır ve cümleyi gösterir; yeniden gönderim
form açılırken üretilen aynı `clientRequestId`'yi taşır. Zaman aşımında sunucu
kaydı yazmışsa ikinci gönderim ikinci bir para hareketi yazmaz.

**Taksitli fiş tek seferlik tam tutar gideri üretmez.** Kartı kullanıcı seçer,
plan yalnız niyettir; yalnız gerçekleşen taksit kart harcaması ve gider üretir.

**Dekonttan gelen borç/alacak planı kapsam sorar** (Aşama 06 Grup 6). Kayıt
gelir/gider raporunu etkiler ve kapsam taşımak zorundadır; zincir (kaynağın
etiketi → kategorininki) çözülemiyorsa alan zorunludur ve bu **istek gitmeden**
formda söylenir. Kapsamı görmeyen kullanıcıda alan hiç çizilmez.

## Vergi tarafının istemcisi

**Formlarda vergi alanı yoktur** (ADR 0018, Aşama 06.3 Grup 2). Gider, gelir,
kart harcaması ve yükümlülük formlarında KDV bölümü ve indirilebilirlik anahtarı
kalktı; işletmesi olan kullanıcı da görmez ve istekte `vatRate`, `vatAmount`,
`isTaxDeductible` hiç gitmez. Muhasebeci paketi ekranı ve `Diğer` menüsündeki
kapısı da kalktı.

`Diğer` menüsünün `Vergi` grubunda, **yalnız işletmesi olan kullanıcıda**:

- **Vergi takibi** (Aşama 06.3 Grup 3; `Vergi takvimi`nin yerini aldı):
  bekleyenler, tanımlı vergiler ve ödenenler; akışı aşağıda "Vergi takibi"
  bölümündedir. Hazır türler tutar taşımaz; başlangıç günü önerilen günün
  bugünden sonraki ilk düşüşüdür, çünkü geçmişe kurmak ilk kalemi daha
  kurulurken gecikmiş yapardı.

## Bütçenin istemcideki akışı (Aşama 06 Grup 7)

```text
Bütçe kurma
  -> kategori listesi: o ay BÜTÇESİ OLMAYAN aktif gider kategorileri
     (bütçeli olanı seçilebilir bırakmak kullanıcıyı 409'a götürüyordu)
  -> kapsam alanı yalnız boyutu gören kullanıcıda çıkar
     zincir: açık seçim -> kategorinin varsayılanı  (bütçenin hesabı yoktur)
     çözülemezse istek GİTMEZ, alanın yanında söylenir
  -> boyutu görmeyen kullanıcıda hiçbir istekte `scope` gitmez

Geçen aydan kopyalama
  -> önceki ay okunur -> bu ayda karşılığı olan kategori ATLANIR
  -> limit ve kapsam kaynağından alınır; bütçe aya özel olmaya devam eder
  -> sonuç tek cümlede bildirilir ("N bütçe geçen aydan kopyalandı")

Eşik uyarısı
  -> spent / limit >= budgetWarningThreshold ve aşılmamışsa "yaklaştı"
  -> eşik tek yerde (`core/models/budget_threshold.dart`); bütçe kartı
     `Limite yakın` kapsülünü bu eşikte gösterir
  -> ilerleme çubuğu eşikte gider rengine DÖNMEZ; alarm rengi aşıma ayrılmıştır

Bütçe kartı (Claude Design teslimi, 27 Eylül 2026)
  -> liste doluluğa göre dizilir: aşılan en üstte
  -> karta dokunmak harcama dökümünü açar; `Limiti düzenle` ve `Bütçeyi sil`
     bu panelin altındadır (kartta menü yoktur)
  -> `Geçen ayın bütçelerini kopyala` listenin sonunda kenarlı düğme

Harcama dökümü
  -> kanonik feed projection'ının daraltılmış okuması
     GET /api/v1/financial-activities
       ?dateFrom=ayın ilki&dateTo=ayın sonu
       &categoryId=…&effect=expense&includeCancelled=false&scope=bütçenin kapsamı
  -> ikinci bir harcama sorgusu kurulmaz
```

## Fişte KDV ve kartsız taksit yolu

```text
Fiş okundu -> model KDV tutarını okur, ama yalnız "ara toplam + KDV = toplam"
  denetimi için; tutmazsa toplam şüpheli işaretlenir
  -> taslakta KDV alanı YOK; KDV forma hiç ulaşmaz (ADR 0018)

Taksitli fiş -> kart seçimi (/more/cards)
  -> hesabında kart YOKSA: yönlendirme kutusu VE `Henüz kredi kartı yok` boş
     durumu birlikte çizilir
  -> boşluk ölçüsü listenin VERİSİDİR, widget sayısı değil: yönlendirme kutusu
     tek başına listeyi dolu göstermemeli
```

## İşlemler ekranı (Claude Design teslimi, 27 Eylül 2026)

```text
İşlemler
  -> arama alanı: yazma 350 ms durunca sunucuda aranır (`search`)
     boş metin aramayı kaldırır; gelişmiş filtre temizliği aramayı silmez
  -> tür çipleri: Tümü · Hesaplar · Kredi kartları · Transferler · Borçlar ·
     Tekrarlananlar
  -> planlananlar şeridi (30 gün sayısı, "Bakiyeye dahil değil") -> Planlananlar
  -> güne göre gruplu akış: gün başlığı (24 Eylül · Dün) kaydırırken üstte durur
  -> satıra dokun -> işlem detayı paneli
       başlık + tür · kapsam, işaretli tutar + durum kapsülü
       gri blok: Tarih / Kategori / (Hesaplar A → B | Hesap | Karşı taraf) /
       Açıklama / Belge / Bakiye (işlem sonrası; kartta "Kart borcu")
         -> GET /api/v1/financial-activities/{kind}/{id}/balances
            (panel açılırken bir kez; satır yerinde bekler, sunucu hesaplar)
       POS satışında: POS / Komisyon / Net tutar / Hesap / Geçiş günü | Beklenen
       POS yatışında: yatış ayrıntısı (satırın taşıdıklarıyla hemen açılır)
       iptal edilebiliyorsa "Hareketi iptal et" -> onay
         ("Kayıt silinmez; iptal edildi olarak işaretlenir…")
       edilemiyorsa kilit ikonu + gerekçe (plan, taksit, POS)
       iptal edilmişse "Kayıt duruyor; toplamları artık etkilemez."
```

## Vergi takibi (Aşama 06.3 Grup 3, ADR 0018)

```text
Diğer › Vergi › Vergi takibi                       (işletme profilinde)
  GET /api/v1/taxes?asOfDate&daysAhead=30  + hesaplar, kartlar, vergi kategorileri
  tanım yok  -> "Ödediğiniz vergiyi tek tutarla yazın" + "Vergilerimi tanımla"
  tanım var  -> Bekleyenler (gecikenler ve 30 gün) · Vergilerim · Ödenenler
  alt şerit  -> "Vergi ödemesi ekle"
     POST /api/v1/tax-payments {clientRequestId, tutar, gün, hesap|kart, kategori, not?, closes[]}
     bekleyen varsa vadesi gelmiş ve geçmiş olanlar seçili gelir
  satır "Ödedim" -> POST /recurring-transactions/{plan}/occurrences/realize
     {scheduledDate, amount, paidOn, accountId|creditCardId}; gider ödeme gününe
  satır       -> bekleyen ayrıntısı: [Tutarı gir] -> .../occurrences/amount  [Ödedim]
     tutar paneli ayrıntının yerine açılır; kapanınca ayrıntı (yeni tutarla) geri gelir
  Ödenenler: son 5 ödeme; hepsi "Tümü"nde (sayfa sayfa, ay başlıkları altında)
  Ödenenler satırı -> ödeme ayrıntısı -> "Ödemeyi geri al"
     POST /api/v1/tax-payments/{id}/undo; kalem(ler) yeniden bekler
  Vergilerim › + Ekle -> tür listesi (tek seçim) -> tanım formu -> POST /recurring-transactions
  Vergilerimi tanımla -> tür listesi (çoklu) -> POST /api/v1/taxes/plans (hepsi ya da hiçbiri)
  Vergilerim satırı -> GET /api/v1/taxes/plans/{id}: gecikenler + sıradaki 3, geçmiş
     Düzenle -> PUT /recurring-transactions/{id}; ritim değişirse bekleyenler yeniden kurulur
     Duraklat / Sürdür -> PATCH .../active;  Sil -> DELETE (ödenmiş kalemi yoksa)
```

Her yazma `FinancialDataChanges`'e bildirilir: ödeme ve geri alma
`taxPaymentChanged` (feed, özet, bütçe, hesap ya da kart, planlama; hesap
yükselince Kasa da), tanım değişiklikleri `taxPlansChanged` (özet, planlama).
Ekran feed ve planlama hedeflerini dinler: gider formundan vergi kategorisiyle
girilen ödeme de Ödenenler'e düşer. Planlananlar'da ve Planlama'daki yaklaşan
listede vergi kalemi "Ödedim →" ile bu ekrana gelir; orada gerçekleştirilmez.

## Masraflı transferin sunucu yolu — 13 Ekim 2026

Transfer isteği masraf ve masraf kapsamı alabilir. Önizleme sunucuda çıkan
hesap, toplam çıkış ve masrafın kategori/kapsamını döner. Masraf rol kategorisi
kullanılır; çıkan hesap etiketsizse işletme kullanıcısının kapsam seçimi
olmadan kayıt yazılmaz. Transfer ve gider tek yazmada kaydedilir; transfer
iptali ikisini birlikte kaldırır, masraf bağımsız iptal edilemez. Dekonttan
okunan transfer masrafı yeni transfer sayfasının Masraf alanına gelir.

## Kategori, hesap ve transfer sayfaları — 13 Ekim 2026

`Diğer › Kategoriler › Kategori özeti` ve Özet'in kategori kartı aynı sayfaya
ay/kapsamla gider. Gelir/gider rayı, kapsam (görünüyorsa) ve hesap/kart
çipi sunucu okumasını değiştirir; kategori satırı kendi sayfasını aynı seçimle
açar. Kategori sayfasında kapsam çipi yoktur; kişi ve kaynak menüsü kesişimlidir.
Sonradan kapanan fatura kendi gününde kalır ve ödeme günü/hesabını gösterir.
Kategorisiz geçmiş ortak ayrıntıyı açar, kategori atama eylemi yoktur.

`Diğer › Hesaplar` tek listedir; hesabın satırı hesap sayfasını, `tune` mevcut
hesap ayarlarını açar. Bakiye kapsamdan etkilenmez; geçmiş ayda ay sonu ve
bugünkü bakiye ayrıdır. Giren/Çıkan/Tümü ve Tür menüsü hareketleri daraltır.
Mavi Yolda kutusunun en yakın kaydı ortak ayrıntıyı, çoklu kayıt bağlantısı
`/more/accounts/{id}/in-transit` listesini açar. Para yatınca satış bu listeden
çıkar ve hesap hareketinde POS yatışı görünür.

`Hesaplar › Transfer yap`, `İşlem ekle › Transfer` ve dekontun transfer yolu
aynı `/more/transfer` sayfasıdır. Tarih, çıkan/giren hesap, tutar, isteğe bağlı
masraf ve açıklama sorulur. Önizleme hazır değilse veya gerekli masraf kapsamı
seçilmediyse kaydedilemez. Sunucu toplam çıkışı/kategoriyi/kapsamı verir;
başarılı yazma ve geri geldiği yere döner. Diğer dekont yollarındaki ücret
ayrı gider kalır; kategori adla değil banka masrafı rolüyle bulunur.

Her okuma loading/empty/error/401 ve son alınan veri hâllerini taşır; ay/filtre
değişimi eski yanıtı geçersiz kılar. Yazma sonuçları `FinancialDataChanges`
ile ilgili okumalara bildirilir; masraflı transfer bütçeyi de yeniler.

## Hesap ayarları ve pasif hesap düzeltmesi — 13 Ekim 2026

Hesap ayarları düğmesi ve Hesap ekle, Navigator altındaki sayfa context'iyle açılır. Bir formun hesap alanındaki `Hesap ekle` ise Hesaplar sayfasına gitmez: ekleme formu doğrudan açılır, `Kaydet` açıldığı forma döner ve yeni hesap o alanda seçili gelir; yazılan tutar ve diğer alanlar kalır. Vazgeçilirse form olduğu gibi kalır (28 Ekim 2026). Ayarlar rotası beklerken yükleme, sunucu hatasında tekrar deneme, 401'de oturum sonu gösterir. Form mevcut AccountFormPage'dir; başarılı yazma aynı hesap sayfasına döner. Pasif hesaplar ikonlu karttan açılır; bakiyeleri toplamın içinde kalır. Transfer kaydı sürerken kapsam dahil giriş değiştirilemez.

Nötr işlemin parçası rapora etkiliyorsa ayrıntı bunu yazar: transfer masrafı ve tahsilat komisyonu gider, taksit faizi yönüne göre gelir/giderdir. “Gelir/gider raporunu etkilemez” açıklaması yalnız böyle bir parçası olmayan nötr kayıtta kullanılır. Yolda kutusu güncel ayın Tümü/Giren görünümündedir; geçmiş ay ve Çıkan görünümünde ayın hesap hareketleri kalır.

## Kategori seçimi ve formdan kategori ekleme — 28 Ekim 2026

Gelir ekle, Gider ekle ve POS tahsilatının `Elle gir` panelinde kategori ortak
seçiciyle seçilir. Alana dokunulunca form kayar, alan başlığın altına gelir ve
menü altında açılır; alttaki alanlar ekranın dışına itilir. Satıra dokunmak
seçer, menüyü kapatır ve formu eski yerine döndürür; geri tuşu yalnız menüyü
kapatır. İki kapsama açık kategoride kapsam menüde, kategorinin altındaki
`İşletme` / `Şahsi` satırıyla seçilir; formda ayrı bir kapsam sorusu yoktur ve
hesabın kapsamı ön değer olmaz. Kapsamı seçilmemiş iki kapsama açık kategoriyle
(fişten gelen öneri) `Kaydet` istek göndermez, alanın altında `Kapsam seçin.`
yazar. Kalabalık listede arama ve sunucudan gelen `Son kullanılanlar` (en çok
dört kategori + kapsam çifti) çıkar; son kullanılan satırı kategoriyi ve
kapsamı birlikte seçer. Arama sonuç vermezse `+ "…" ekle` kategori formunu ad ve
türle dolu açar; kaydedince forma dönülür ve yeni kategori seçili gelir, iki
kapsama açıksa menü onunla yeniden açılır. Vazgeçilirse form olduğu gibi
kalır. POS tahsilatında kapsam sorulmaz: yalnız işletmenin ve iki kapsama açık
kategoriler listelenir.

Kategori seçici 28 Ekim 2026'da kalan formlara da bağlandı: bütçe, kart
harcaması, taksit planı, tekrarlayan plan ve borç/alacak planında kapsam
kategoriyle birlikte menüde seçilir, hesabın ya da kartın kapsamı ön değer
olmaz; POS ekle, kartla tahsil, yatış kesintisi, gün sonu ve cari
borçlandırmada yalnız işletmenin, `Kendime aldım`da yalnız şahsi tarafın ve iki
kapsama açık kategoriler listelenir ve kapsam sorulmaz. Vergi, kasa farkı ve
ekstre eşlemede kategori düz listeden seçilir; kapsam bu formlarda başka yerden
gelir.

## Kredi kartları tek sayfada — 11 Kasım 2026

```text
Diğer -> Kredi kartlarım
  -> kart yok: ilk kullanım bloğu (kart çizimi, `Henüz kredi kartı yok`,
     `Kart ekle`); başlıkta `+` yok
  -> kart var: kartlar yan yana kayar; seçili kartın altında
       işlemler: Harcama · Taksitli harcama · Ödeme · Ekstre · Düzenle
       kullanılabilir limit
       dönem borcu -> Asgariyi öde / Ekstreyi öde (kart ödemesi formu,
         tutar önceden dolu)
       taksitler -> satıra dokun -> taksit paneli -> günü gelende Gerçekleştir
       hareketler (son 10) -> Tümü -> Kart hareketleri
         -> filtre ikonu -> Dönem + Tür -> Uygula
  -> `+` (başlıkta) -> kart ekleme formu
  -> Ekstre -> alttan panel: ay okları, kalan borç, hesap özeti, ödeme düğmeleri
```

Karta dokununca ayrı bir sayfaya inilmez; kart kaydırılınca bölümler o kartın
verisini gösterir. Fişten (taksitli alışveriş) ya da dekonttan (kart ödemesi)
gelindiğinde üstteki not `karta dokunun` der; form dokunulan kartta, önerilerle
açılır ve öneri bir kez kullanılır.

Hesaplar'ın boş hâli de ilk kullanım bloğudur (`Henüz hesap yok`, `Nakit ya da
banka hesabınızı ekleyin.`, `Hesap ekle`).

## Boş durumlar: ilk kullanım, sonuç yok, bölüm boş — 12 Kasım 2026

Kullanıcı boş bir yerle üç biçimde karşılaşır; kurallar
`documentation/design-system.md` "Boş durum" bölümlerindedir.

- **Sayfada hiç kayıt yok (ilk kullanım):** sayfanın dolu hâlinin soluk çizimi,
  başlık, tek cümle ve tek dolu düğme. Ekleme yalnız bu düğmededir; başlıktaki
  `+`, listenin üstündeki dolu düğme ve sağ alttaki düğme gizlenir. Bütçeler'de
  geçen ay doluysa düğme `Geçen ayı kopyala` olur. İşlemler'de Özet'ten
  `İşletme` ya da `Şahsi` seçilerek gelindiğinde de bu hâl çizilir. Kategori
  özeti, Ödenenler ve Yolda düğmesizdir (kayıt oradan girilmez).
- **Kayıt var, arama / filtre / dönem boş (sonuç yok):** soluk ikon, neyin boş
  olduğunu söyleyen başlık, sebebi söyleyen cümle ve çıkışı kendisi yapan tek
  çerçeveli düğme: `Aramayı temizle`, `Filtreyi temizle`, `Son 1 yıla bak`,
  `90 güne bak`, `Ay seç`, Cari hesap'ta `Tümünü göster`.
- **Dolu sayfada boş bölüm:** kartın içinde tek soluk cümle.

## Kredi kartı: taksitler, hareketler ve filtre — 12–13 Kasım 2026

Claude Design teslimleri `design/design_handoff_kart_hareketleri` ve
`design/design_handoff_kart_taksit_limit`. 11 Kasım akışının kart kısmının
yerini alır.

```text
Diğer -> Kredi kartlarım
  -> kart (yüzünde güncel borç, son ödeme / kesim günü, limit çubuğu,
     kullanılabilir limit)
  -> işlemler: Harcama · Taksitli harcama · Ödeme · Ekstre · Düzenle
  -> dönem borcu kartı -> Ödeme yap -> ödeme seçimi -> kart ödemesi formu
  -> Taksitler şeridi (plan varsa) -> karta dokun -> Taksitler sayfası
       -> plana dokun -> taksit ayrıntısı (başlık + toplam kutusu sabit,
          oradan aşağı çekince kapanır; liste kayar)
          -> günü gelmiş sıradaki taksitte `N. taksiti gerçekleştir ₺…`
  -> Hareketler (en çok 6 satır) -> satıra dokun -> ortak işlem ayrıntısı
       -> iptal edildiyse kart ve bölüm tazelenir; edilmediyse sayfa yerinde
  -> Hareketler `Tümü` -> Hareketler sayfası
       (özet kartı: dönem adı ve durumu, Harcama / Ödeme)
       -> filtre ikonu -> Hareketleri filtrele paneli
            Tür (Hepsi · Harcama · Taksitli · Ödeme) · Kapsam · Dönem · Kategori
            Tür `Ödeme` ise Kapsam ve Kategori kalkar
            Dönem: Bu ekstre · Tüm zamanlar · Tarih aralığı seç…
              -> tarih aralığı penceresi (aşağıda)
            Kategori -> hareketli menü (ikon · ad · tutar)
            `Sıfırla` (taslağı varsayılana döndürür) · `Sonuçları göster`
       -> uygulanan filtreler özetin altında kaldırılabilir çip
       -> satıra dokun -> ortak ayrıntı; iptal olduysa liste yerinde
          tazelenir (yüklenmiş satır sayısı korunur)
```

**Tarih aralığı penceresi.** Başlık ‹ seçim ›; altında `Ekstre | Özel aralık`.
Ekstre modunda başlık ekstrenin adı ve aralığıdır, oklar o ekstreyi seçer.
Bir güne dokunmak özel aralığa geçer ve o günü başlangıç yapar. Özel aralıkta
başlık seçilen aralıktır (`10 Eki – …`, sonra `10 Eki – 10 Kas`), altında
okların gösterdiği ekstre yazar; oklar yalnız sayfa çevirir, seçim korunur —
iki ekstreye yayılan aralık böyle seçilir. `Özel aralık`a dokunmak seçimi
boşaltır (`Seç` pasif). `Ekstre`ye dokunmak görünen ekstreyi seçer. Altta
yalnız `Vazgeç` ve `Seç`.

**Taksitli harcama paneli.** Kategori · Toplam tutar · Taksit sayısı ↔ İlk
taksit · mavi önizleme (aylık taksit × sayı, çubuk, ilk/son gün) · Açıklama.
Taksit sayısı menüsü 2 · 3 · 4 · 6 · 9 · 12 ve her birinin aylık tutarı,
en altta `Diğer sayı` (alan yazılabilir olur, 2–60). Tutarlar
`installment-plans/preview`'dan gelir.

**Kart ekle / Kartı düzenle.** Varsayılan kapsam alanı yeni kartta boş gelir;
menüden `Yok` seçilirse `Yok` yazar.

**Hesap sayfası.** Kategori ya da tür seçiliyken bakiye kartının altında gri
satır (simge · ad · tutar · ✕); ✕ seçimi kaldırır.

**Yeni transfer.** Masraf alanının etiketi `Masraf (bankanın aldığı ücret)`;
alanın altında yardım yazısı yok. Önizleme kutusu (`… hesabından toplam ₺…
çıkar`) formun sonunda, Açıklama'nın altındadır.

## Kredi kartı: limit, kesim günü ve seçim menüleri — 15 Kasım 2026

**Taksitli alışveriş limiti baştan tutar.** Taksitli harcama yazıldığında
tamamı kullanılabilir limitten düşer; her taksit karta yansıyıp ödendikçe
limit açılır. Kart borcu, gider ve ekstre değişmedi: taksit yansıdığı gün borç
ve gider olur. Limit yetmiyorsa taksitli harcama da taksitsiz harcama gibi
reddedilir. İşlem ayrıntısındaki `Kalan limit` aynı kuralı kullanır.

**Kesim günü hâlâ açık dönemdir.** Dönem borcu kartı kesim gününde bir önceki
ekstreyi gösterir; yeni ekstre ertesi gün çıkar. Kesimden sonra yapılan ödeme
asgariyi ve kalan borcu düşürür (`Kısmen ödendi`, `✓ Tamamı ödendi`); kesim
günü yapılan ödeme o ekstrenin borcunu baştan azaltır.

**Hareket filtresi.** Panel açıkken dönem, tür ya da kapsam değişince
kategori listesi ve tutarları yeni seçime göre yeniden okunur; kullanıcı
önce sonuçları görmek zorunda kalmaz.

**Kayıt formları tam ekran.** `Gider ekle`, `Gelir ekle` ve aynı yoldaki
diğer kayıt formlarında (`/transactions/new/…`) alt çubuk çizilmez; geri
dönünce çubuk yerindedir.

**Seçim menüleri.** Hesap, hesap türü, varsayılan kapsam, taksit sayısı ve
filtre menüleri hareketle açılır, alanın oku menüyle döner. Hesap menüsü altı
hesabı gösterir ve devamı yeni bir grupsa o grubun başlığıyla biter; diğer
yüzen menüler yaklaşık yedi satırdır. Kategori menüsü kendi kuralındadır:
içerik kadar, en çok 600 dp; panelde ve sayfada aynı boyda. Uzun liste menünün
içinde kayar ve kaydırma çubuğu görünür.

**Kart ödemesi.** Ödeme tutarı seçiminde `Güncel borcun tamamı` da vardır
(ekstre ödenmişken kesimden sonraki harcamalar için; dönem borcuyla aynı
tutarsa yazılmaz). `Başka tutar` karta yansımış borcu aşabilir: fazlası kartta
alacak olarak kalır ve taksitler yansıdıkça erir, kullanıcı gelecek taksitlerini
böyle önceden kapatır. Borcun ve bekleyen taksitlerin toplamını aşan tutar
reddedilir (`credit_cards.payment_exceeds_debt`). Ekstre penceresi kesim
gününde o günün ekstresini sunmaz; en son kesilmiş ekstreyle açılır.

**15 Kasım 2026 (akşam) ekleri.** Tutar alanları yazarken binlik ayırır.
Kategori özetinde `Bu seçimde başka hesap veya kart yok` gibi notlar seçim
(ay, kapsam, yön, hesap, kişi) değişince kalkar. Eski işlem formu kalktı:
`/transactions/new` kayıt formlarının ortak üst yoludur, kendi sayfası yoktur
ve `/transactions`'a yönlenir. Seçim menülerinin ortak hareketi ve boy
kuralları `documentation/design-system.md` "Seçim menülerinin son hâli"
bölümündedir.
## Özet’ten haftaya ve eski vadelere geçiş · 21 Kasım 2026

Yaklaşanlar’ın tarih bağlantısı aynı referans günü ve seçili kapsamla yedi
günlük Planlananlar listesini açar. Ekranın üstündeki gecikme şeridi aynı
listeyi geciken ödemeler açıkken başlatır. Gecikenler özgün vade tarihini
taşır. Özet’te geçmiş aya bakmak haftanın başlangıcını değiştirmez.

## Planlananlar: dönem, tür ve gecikenler · 22 Kasım 2026

Planlananlar bir dönem kartıyla açılır: başlıkta dönem (`8–21 Aralık`) ve
uygulamanın genel kapsamı (`Hepsi ⌄`; buradan değiştirmek bütün ekranları
değiştirir), altında yalnız kaydı olan toplamlar: `Ödenecek` (tutarı belli
olmayan ödeme `Tutarı eksik: 1 ödeme` notuyla), `Beklenen giriş`,
`Karta yansıyacak`. Toplamlar sunucudandır ve birbirinden düşülmez.

Varsayılan dönem bugünden başlayan 30 gündür; Özet'ten gelindiyse 7 gün.
Sağ üstteki `Filtre` paneli tür menüsünü (Tüm türler, Tekrarlayan, Kart
ekstresi, Kart taksidi, Borç ödemesi, Alacak tahsilatı, Vergi) ve dönemi
(`Önümüzdeki 7 / 30 / 90 gün`, `Tarih aralığı seç…` → ay sayfalı takvim, en
çok 366 gün) taslak olarak tutar; `Sonuçları göster` uygular, `Sıfırla` 30 gün
ve tüm türlere döner. `Hesap` bölümü (1 Aralık 2026) ödemenin çıkacağı hesabı
ya da kartı seçer (`sourceId`; kaynağı olmayan borç ve kişi vadeleri düşer).
Seçilen tür ve hesap dönem kartının altında kaldırılabilir tek etiketle durur;
liste ve toplamlar aynı seçimden sunucuda kurulur.

Vadesi hem seçimin başlangıcından hem bugünden önce olan açık kayıtlar dönem
kartının altında açılır bir satırdır (`1 geciken kayıt · 8 Aralık öncesi`,
bilinen ödeme tutarı); dönem toplamına girmez. Dönem içindeki gecikmiş kayıt
kendi gününde `Gecikmiş` başlığıyla bir kez sayılır. Liste gün gün kartlardır;
satırda ad, tutar, tür, kaynak ve etkisi (`Ziraat vadesiz · Hesaptan
ödenecek`) ve kısa eylem (`Ödeme kaydet ›`, `Geliri kaydet ›`, `Harcamayı
kaydet ›`, `Ekstreyi öde ›`, `Ödedim ›`, `Karta yansıt ›` / `Planı görüntüle ›`)
yazar. Satırın tamamı eylemle aynı hedefi açar; tek dokunuş mali kaydı
onaylamaz. Vergi satırı aynı vadenin `Ödedim` panelini Planlananlar'ın üstünde
açar; ekstre satırı kartın sayfasını ödeme seçimi açık olarak, günü gelmemiş
kart taksidi kartın taksit planını açar ve panel kapanınca Planlananlar'a
dönülür; tekrarlayan kalem gün soran paneli, günü gelmiş taksit onayı açar. Kişinin vadeleri ve eski yükümlülükler borç-alacak ekranları
bağlanana kadar eylemsiz bilgi satırıdır.

Boş durumlar: tür seçiliyken `Bu filtreye uyan planlanan işlem yok` ve
`Filtreyi temizle`; dönem boşsa `Bu dönemde bekleyen kayıt yok` ve `Dönem
seç`; önceki gecikenler varken dönem boşsa kartın altında kısa bilgi satırı.
Aynı seçimin yenilemesi başarısız olursa son liste kalır ve `Liste
güncellenemedi.` yazar. Uygulamanın tanımadığı türde bir kayıt gelirse liste
bozulmaz; kayıt atlanır ve sayısı yazılır.

## Tekrarlayanlar · 22 Kasım 2026

Diğer → Planlama → `Tekrarlayanlar` planların kendi sayfasını açar (aynı liste
`Planlama ve raporlar`ın sekmesinde de çizilir). Başlıkta `+` yeni planın
formunu açar; altında `Plan ara`. Plan başına tek satır: ad ve tutar; altında
yön ve sıklık (`Aylık gider`, `Haftalık gelir`); sağ altta en eski açık vade:
bugünden önceyse kırmızı `15 Kas gecikti`, bugünse `Bugün`, değilse `Vade 1
Ara`. Gecikmiş kalemin tutarı plan tarifesinden farklıysa satır o vadenin
tutarını yazar. Sıra: önce gecikenler (en eskisi önce), sonra sıradaki vade.
Duraklatılan ve biten planlar listenin altındaki `Duraklatılan ve bitenler ›`
satırından ayrı sayfada açılır; orada gelecek vade yazılmaz (`Duraklatıldı` /
`Tamamlandı`). Arama Türkçe harf büyüklüğüne duyarsızdır; sonuçsuz aramada
`“Spor salonu” adıyla plan ekle` formu adı dolu açar. Hiç plan yokken ilk
kullanım ekranı (`Kira, maaş ve aboneliklerini ekle.`) tek ekleme düğmesiyle
çizilir. Satıra dokununca şimdilik duraklat / sürdür / sil paneli açılır;
plan ayrıntı sayfası B2'dir. Diğer → Planlama'ya `Planlananlar` girişi de
eklendi.

## Plan ayrıntısı · 22 Kasım 2026

Tekrarlayanlar'da satıra dokunmak planın tam sayfa ayrıntısını açar
(`/more/recurring/:planId`; Planlananlar'daki tekrarlayan satırın gün panelinde
başlığın altındaki `Planı görüntüle ›` de buraya gider ve dönüşte panel ile
seçilen gün yerinde kalır). Üstte koyu özet: ritim (`Her ayın 15'i`, `Her
hafta Pazartesi`, `Her yıl 5 Mart`) ve plan tutarı; altında kaynak, yön ve
durum (`Duraklatıldı`, tekrar sınırı, bitiş). `Açık vadeler`: bekleyen bütün
gecikenler ve gelecekteki ilk vade; her kart gün, tutar, tür, `Gecikti` /
`Bugün`, kaynak ve kısa eylem taşır ve dokununca gün soran ödeme paneli açılır
(önceki dönem bekliyorsa onay sorulur). `Geçmiş ödemeler`: gerçekleşen son iki
dönem vade günüyle; fazlası `Tümü ›` ile ayrı sayfada. Altta `Planı duraklat`
/ `Planı sürdür` (sonucu bir cümleyle) ve yalnız hiç ödemesi olmayan planda
`Planı sil`. Planı düzenleme D1 (dönemden itibaren değişiklik) ile gelecek.

## Planı düzenleme ve sona erdirme · 22 Kasım 2026

Plan ayrıntısının sağ üstündeki `Düzenle` (biten planda yok) planın formunu
dolu açar: kaynak, kategori, tutar, `Hangi vadeden itibaren?` (planın açık
vadeleri) ve plan adı. Tür ve ritim bu formda değişmez. Tutar, kaynak ya da
kategori değişirse seçilen vadeden itibaren uygulanır, önceki vadeler ve
geçmiş ödemeler aynı kalır; yalnız ad değişirse vade sorulmaz. Yönetimdeki
`Planı sona erdir` son vadeyi açık vadelerden seçtirir ve sonucu yazar
(`15 Kasım vadesindeki ₺1.200,00 ödeme beklemeye devam edecek. 15 Aralık ve
sonrasında yeni vade oluşmayacak.`); hizmetteki aboneliği iptal etmez.

**26 Kasım 2026 · ritim düzenlemede.** Planın formunda `Sıklık` ve `Vade`,
aboneliğin formunda (deneme değilse) `Yenilenme` ve `Sıradaki ödeme`
düzenlemede de açıktır; kendi eklenen hizmetin adı da düzenlenir. Yeni ilk
vade bugünden ve son ödenen vadenin ertesi gününden önce olamaz. Ritim
değişince `Değişiklik hangi vadeden geçerli` kalkar (sunucu ikisini birlikte
kabul etmez; tek açık vade varken alan zaten çizilmez, o vade kullanılır),
yeni ilk vadeden önce kalan vadeler için not çıkar (`Ödenmemiş 5 Kasım
vadesi silinir.`; yalnız gelmemiş vade kalkıyorsa `28 Kasım vadesi
silinir.`) ve bitiş yeni ritmin vadelerinden
seçilir. Sunucu bekleyen vadeleri silip planı yeni ilk vadeden yeniden kurar.
Deneme bilgisini (bitiş, hatırlatma, niyet) düzenlemek sunucu değişikliği
ister; henüz yok.

## Borç ve alacak listesi · 23 Kasım 2026 (Faz 5)

`Diğer` → `Borç ve alacak` (`/more/debt-book`) yeni listeyi açar (ADR 0022).
Üstte iki toplam (`Alacağınız`, `Borcunuz`, varsa gecikmiş); kapsam görünen
kullanıcıda kartın gri şeridinde kapsam menüsü uygulamanın genel kapsamını
değiştirir ve liste o kapsamla yeniden okunur. `Alacaklar · Borçlar · Kişiler`
sekmeleri; seçili tarafta gecikme varsa `Yalnız gecikenler`; bölümler
`Geciken · Yaklaşan (30 gün) · Diğer`; sonda `Kapananlar`. Başlıktaki
büyüteç kişi ve kayıt arar (pasif kişi yalnız burada, `Pasif` yazar).
Aşağı çekince yenilenir; yenileme düşerse liste yerinde kalır ve üstte
`Liste güncellenemedi.` + `Tekrar dene`. Kişi satırı kişi sayfasını, kayıt
satırı kayıt sayfasını, `Kapananlar` kapanan kayıtları, `+` `Ne oldu?`
panelini açar (Faz 6–8; geçiş sayfaları kalktı).

## Borç ve alacak listesi, Kişiler ve kapananlar · 27 Kasım 2026

Yeniden tasarım (`stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6.10–§6.21).
Üstte seçici ray: `Alacağınız` / `Borcunuz` toplam ve gecikmiş tutarıyla;
dokunulan taraf seçilir. Altında arama (kişi ve kayıt) ve `Kişiler ›` hapı.
Bölümler `Gecikmesi olanlar · Vadesi gelmemiş · Vadesiz` (gün ufku yok; kayıt
en acil parçasının bölümünde). İlk bölüm başlığının sağındaki düğme seçili
kapsamı yazar ve süzgeç panelini açar: Kapsam (uygulamanın genel kapsamı) ·
Tür · Göster (`Kapananlar` kapanan kayıtlar sayfasını açar) · Sıra. Sonda
`Kapanan alacaklar` / `Kapanan borçlar`: aylara göre, aramalı. `Kişiler ›`
bakiyesi olan kişileri harf başlıklarıyla açar (süzgeç: Kapsam · Göster ·
Sıra; tutara göre seçilince tek `Hesabı açık` başlığı); en altta
`Aktif olmayan kişiler` (`Hesabı kapananlar`, `Pasif kişiler`). Yukarıdaki
Faz 5 tarifinin sekme, `Yalnız gecikenler` ve 30 gün bölümü kalktı.

## Kişi sayfası, kayıt sayfası ve paneller · 27 Kasım 2026 (akşam)

Yeniden tasarım (`05-EKRAN-TASARIMI.md` §6.25–§6.40); aşağıdaki Faz 6–8
tariflerinin koyu kartı, `⋮` menüsü ve `Tümünü göster`i kalktı.

- **Kişi sayfası:** özet kartı (kalan; gri bölümde tek yönlü kişide
  gecikmiş ve sıradaki vade, iki yönlüde iki taraf ve net), dört kutu
  (`Tahsilat`, `Ödeme`, `Satış`, `Alım`) ve `Diğer` → `Diğer işlemler`
  paneli (borç para, avans, taksitli satış/alım, alacağı/borcu silme; kişi
  hazır). `Açık kalemler` (`GET …/counterparties/{id}/page` → `openLines`;
  gecikmiş → vadeli → vadesiz; taksitli kayıt kendi satırıyla): kaleme
  dokununca İşlemler'in ortak ayrıntı paneli, taksitliye dokununca kayıt
  sayfası. `Hareketler` son beş, veresiye defteri satırıyla (kişinin hesabına
  etki ve `Kalan`; `GET …/counterparties/{id}/running-balances`); `Tümü ›`
  ayrı sayfa (arama, sağ üstte filtre, kişi aramanın altında).
- **Kişiyi düzenle** (sağ üstteki kalem): ad, kapsam, not, uygulamadan
  önceki bakiye; `Kişi yönetimi` (`Kişiyi pasife al` / `etkinleştir`,
  `Kişiyi sil`) kaydet düğmesinin üstünde.
- **Satış/alım ayrıntısı** (27 Kasım gece: kategori ve kapsam başlığın
  altında, `Kayıt`ta tarih ve karşı taraf, `İndirim yap` + `İptal et` yan
  yana): `Kayıt` · `Ödeme durumu` (vade, gecikme,
  alınan/ödenen, kalan; `GET /api/v1/counterparty-charges/{id}/status`) ·
  `Bu kayıttan sonra` (kişinin bakiyesi).
- **Kayıt sayfası:** özet kartı (türe göre gri bölüm), tarafın rengiyle
  `Tahsilat` / `Ödeme` + `İndirim`, kredide yalnız `Taksit öde`;
  `Taksitler` ilk üç ve `N taksit daha · son taksit …`; `Tahsilatlar` /
  `Ödemeler` defter satırıyla. `N taksit daha ›` bütün taksitleri açar
  (`Taksitler`: ilerleme, yıllara göre, `Bugün` çizgisi, kapananın günü ve
  hesabı). Sağ üstteki kalem `Kaydı düzenle`yi açar: ödeme şekli, ilk
  taksit (bugünden önceki gün seçilemez), taksit sayısı (2–6 ve `Başka
  sayı`; tutarlar takvim önizlemesinden); `Kaydı iptal et` kaydetin üstünde. Ad da
  buradan değişir (`PUT /api/v1/debts/{id}/name`); kaydet yalnız değişeni
  yazar, plan aynıysa yeniden kurulmaz. Kişisiz kaydın adı boş kalamaz.
- **Ödeme paneli** kayıttan açılınca başlıkta kaydın adı, altında taksit
  durumu, sağda `Kişi ›`; kısayollar `2. taksit` ve `Kalanın tamamı`.
  Planlananlar'dan açılınca tutar vadenin tutarıyla dolu.
- **Genel `+` → `Ne oldu?`:** iki sütunda bütün seçenekler, seçince kişi
  sorulur; `Kredi çektim` kendi formunu açar (aşağıda, 30 Kasım 2026). Öbür
  formlar (zorunlu `Ad` / `Not`) henüz 23 Kasım hâlindedir.

## Kişi sayfası, tahsilat ve ödeme · 23 Kasım 2026 (Faz 6)

`Borç ve alacak` listesinde kişiye dokununca yeni kişi sayfası açılır
(`CounterpartyPage`; okuma `GET /api/v1/counterparties/{id}/page`, hareketler
akıştan `counterpartyId` ile). Koyu kartta açık taraf(lar), gecikmiş ve
sıradaki vade; altında yalnız açık tarafın düğmesi: `Tahsilat` ve/veya
`Ödeme`. Panel (`DebtSettleSheet`) tutar, `Tamamı` / `Gecikmiş` kısayolları,
gün, yer (tahsilatta hesap ya da POS, ödemede hesap ya da kredi kartı) ve
açıklama sorar; kalandan fazla tutarda kayıt engellenmez, alanın altında
tek satır not çıkar; ödemede kalandan az tutarda `Kalanı indirim say`.
Kaydedince sayfa yenilenir. Hareketler en yeni üstte, `Daha eski
hareketler` ile sayfa sayfa; `Filtre` dönem (`Tümü · Bu ay · Geçen ay · Son
3 ay`), tür (`Hepsi · Satış ve alım · Tahsilat ve ödeme`) ve iki yönlü
kişide taraf sorar; seçili süzgeç listenin üstünde kaldırılabilir çiptir.
Harekete dokununca ortak işlem ayrıntısı açılır: iptal (borç para ve
vazgeçme dahil) ve satış/alımda `İndirim yap` (tutar ve gün; gelir ya da
gider kaydın gününde azalır). Satır indirimi tutarın altında yazar
(`indirim ₺200,00`). `+` yeni kayıt formunu kişi dolu açar; `⋮` aşağıda
("Eski yolların kalkması").

## Yeni borç ya da alacak ve kayıt sayfası · 23 Kasım 2026 (Faz 7)

`Borç ve alacak` ya da kişi sayfasında `+` → `Ne oldu?` (`Veresiye sattım`,
`Vadeli aldım`, `Borç verdim`, `Borç aldım`, `Avans aldım / verdim`) → tam
sayfa form. Kişi sayfasından açılınca kişi dolu ve kilitlidir; listeden
açılınca kişi seçici açılır (arama, `“…” kişisini ekle`; kapsam görünen
kullanıcıda yeni kişinin türü aynı panelde, ön değer satış/alımda
`İşletme`, borç parada `Şahsi`). Kişi yalnız taksitli kayıtta ve vadeli
alımda (fatura) isteğe bağlıdır. Form isteğe bağlı üç bloğu taşır: `Peşin /
avans alındı` (satış) · `Peşin ödendi` (alım), `Taksitli` (taksit sayısı,
borç parada bankanın taksit tutarı, ilk taksit günü; altında sunucudan
takvim önizlemesi) ve `Uygulamadan önce oluştu`. **Kaydın nereye yazıldığı
sorulmaz** (`DebtEntrySubmitter`): taksitli ya da kişisiz → ayrı kayıt;
kişili ve uygulamadan önce → kişinin açılış bakiyesi (öbür taraf korunur);
avans → tahsilat (`Aldım`) ya da ödeme (`Verdim`); satış ve alım → kişinin
hesabına borçlandırma (peşin tutarıyla tek yazma); borç para → kişinin
hesabına borç para. Kaydedince form kapanır, liste ya da kişi sayfası
yenilenir.

Taksitli ya da kişisiz kayda dokununca kayıt sayfası açılır: koyu kartta
kalan, faizlide kalan anapara, taksit ilerlemesi, sıradaki ya da geciken;
`Ödeme kaydet` / `Tahsilat kaydet` (faizlide `Taksit öde`: tutar tam taksit,
değiştirilemez) aynı paneli açar (kısayollar `Sıradaki taksit`, `Tamamı`).
Takvim sıradaki üç taksit ve `Tümünü göster`; ödemelere dokununca onaylı
geri alma. `⋮`: `Planı değiştir` (faizsizde; kalan yeni takvime bölünür),
`İndirim` (kayıtlı alım ya da satışta), `Kaydı iptal et`. Kişi adı kişi
sayfasını açar.

## Eski yolların kalkması · 23 Kasım 2026 (Faz 8)

Borç, alacak ve cari tek sayfada: `Diğer > Borç ve alacak`. Eski `Cari
hesap`, `Yükümlülükler` ve `Borç ve alacaklar` sayfaları ile `Cari hesap`
menüsünün ön ayarı kalktı.

- **Kişinin `⋮` menüsü:** `Düzenle` (ad, not; kapsam görünen kullanıcıda
  kişinin türü, tutarları değiştirmez), `Açılış bakiyesi` (uygulamadan önceki
  `Size borcu` / `Sizin borcunuz`; gelir/gider yazmaz, ödemeler önce onu
  kapatır; sıfır kaldırır), `Pasife al` (onaylı; pasif kişide `Yeniden
  etkinleştir`) ve `Kişiyi sil` (hareketi olan kişide sunucu reddeder ve
  pasife almayı söyler; silinince sayfa kapanır).
- **`Kapananlar`:** listenin sonundaki satır seçili taraftaki kapanmış
  taksitli ve kişisiz kayıtları açar (`GET /api/v1/debt-book/closed`);
  satır `Kapandı 20 Kasım 2026` yazar, dokununca kayıt sayfası açılır.
  Dönüşte liste yenilenir.
- **`İşlem ekle > Borç veya alacak`:** `Ne oldu?` → yeni kayıt formu
  (`/transactions/new/debt`); `Borç ve alacak` sayfasındaki `+` ile aynı yol.
- **Fiş "henüz ödemedim":** `Vadeli aldım` formu önerilerle (yukarıda,
  "Ödenmemiş fatura").
- **Dekont "borç verdim":** `Borç verdim` formu önerilerle: tutar, gün,
  eşleşen kişi (yoksa ad açıklamada); hesap sorulur. Dekontta ücret varsa
  kayıt yazıldıktan sonra paranın çıktığı hesaptan banka masrafı olarak
  yazılır ve sonucu bir satırla söylenir.
- **Planlananlar ve hatırlatmalar:** borç satırları kaydın ya da kişinin
  sayfasını açar. Kişinin vadeleri her ufukta okunur
  (`includeCounterpartyDues`); hatırlatmada `Ödenecek borçlar` ve `Tahsil
  edilecekler` kovaları kişinin vadelerini de kapsar.
- **İşlemler'deki tür adları:** `Veresiye satış`, `Vadeli alım`, `Borç
  verdim`, `Borç aldım`, `Tahsilat`, `Ödeme`, `Taksit ödemesi`, `Taksit
  tahsilatı` (§6.6). Tek ödemeli kaydın satırı yönüne göre `Veresiye satış`
  ya da `Vadeli alım` yazar; iptali borç ucundandır (`DELETE
  /api/v1/debts/{id}`).

### Satış iptalinde peşin tutar · 23 Kasım 2026 (Faz 8)

Satış ya da alımla birlikte peşin para alındı/ödendiyse, işlem ayrıntısından
iptalde onaydan sonra ikinci bir soru çıkar: `Peşin alınan da iptal edilsin
mi?` (alımda `ödenen`), tutarla. `Yalnız satışı` (varsayılan, pencereyi
kapatmak da budur) peşin parayı kişinin hesabında bırakır; `İkisini de iptal
et` yanlış girilmiş kaydı peşin tutarıyla birlikte kaldırır
(`?withPaidNow=true`).

**İptal edilenleri göster (kullanıcı kararı, 30 Kasım 2026):** iptal
edilmiş satır gösterebilen iki liste (İşlemler ve kişinin hareketleri) tek
ortak seçimi okur; filtre panellerinin sonunda aynı anahtar durur, birinde
değiştirmek öbürünü de değiştirir ve listeyi yeniden okutur. Seçim telefonda
hatırlanır (`CancelledVisibility`, cihaz deposu), oturum kapanınca silinir;
varsayılanı kapalıdır. Filtre sayılmaz: `Sıfırla` ve filtreyi temizlemek onu
değiştirmez, boş sonuç cümlesine girmez. Kart, hesap ve kategori sayfaları
iptal edileni hiç göstermez; anahtar orada yoktur. İptal edilen satır soluk ve
tutarı üstü çizilidir; altına `İptal edildi` yazılmaz.

İşlemler'in filtre paneli öbür panellerin düzenine taşındı (`İşlemleri
filtrele`: `Dönem` · `Tür` = `Tümü · Gelir · Gider · Para hareketi`, `Sıfırla`,
`Sonuçları göster`); eski `Gelişmiş filtre` ve `Nötr` kalktı.

**Peşin tahsilatın adı (kullanıcı kararı, 30 Kasım 2026):** İşlemler'de ve
kişinin hareketlerinde satır `Tahsilat` (alımda `Ödeme`) kalır; ayrı bir tür
adı yoktur ("Avans aldım" kaydıyla karışırdı). Ayrıntı panelinde `Karşı
taraf`ın altında bağlı kayıt yazılır: `Satış · Koltuk takımı · 30 Kas` (alımda
`Alım`). Satış `Yalnız satışı` ile iptal edildiyse bu satır çıkmaz: para kişinin
hesabında sıradan bir tahsilat olarak kalır.

## Planlananlar'dan ödeme ve yeni liste · 24 Kasım 2026

Satıra (ya da kısa eylemine) dokunmak ödemeyi **ait olduğu özelliğin kendi
panelinde** ve Planlananlar'ın üstünde açar; sayfaya gidilmez:

- tekrarlayan dönem → tekrarlayan ödeme paneli (Borç ve alacak'ın
  `Tahsilat`/`Ödeme` paneli kalıbında: bu dönemin tutarı, gün, hesap ya da
  kart; önceki dönem bekliyorsa sıra atlama onayı panelin üstünde),
- vergi → Vergi'nin `Ödedim` paneli,
- kart ekstresi → kartın ödeme seçimi ve kart ödemesi formu (kart sayfası
  açılmaz),
- kart taksidi → kartın taksit planı paneli,
- kişinin vadesi → kişinin `Tahsilat` / `Ödeme` paneli,
- taksitli ya da kişisiz kayıt → kaydın ödeme / tahsilat paneli.

Panellerin düğmesi kayıt sürerken kapalıdır; kayıt sonrası liste değişiklik
sinyaliyle yenilenir (aynı vade iki kez yazılmaz). Dönem ve tür sağ üstteki
filtre simgesinin panelinden, kapsam dönem kartının sağındaki menüden seçilir;
seçili tür kartın başlığında `Yalnız … ✕` olarak durur ve oradan kaldırılır. Plan ayrıntısı ve Planlama da aynı tekrarlayan ödeme panelini
açar.

## Tekrarlayanlar ve abonelikler · 24 Kasım 2026

Kararlar `stages/06.3-planlananlar/README.md` ve `research/DEVIR-2026-11-26.md`;
panolar `tasarim-onizleme/tekrarlayanlar-inceleme-2026-11-24/tur-3/`, cihaz
kareleri `tasarim-onizleme/tekrarlayanlar-uygulama-2026-11-24/`.

- **Liste:** üstte özet kartı (`Kasım'da ödenecek` Planlananlar'ın dönem
  özetinden, `Aboneliklere aylık` abonelik özeti ucundan; istemci toplamaz),
  aramanın yanında logolu `Abonelikler ›` düğmesi. Abonelik satırı hizmetin
  logosunu, denemedeki abonelik `Deneme` etiketini taşır. `+` önce `Ne eklemek
  istiyorsunuz?` sorar (plan ya da abonelik). Hiç plan yokken ilk kullanım
  ekranı iki düğmelidir.
- **Plan formu** tam sayfadır. Tek `Vade` satırı tek bir panel açar: ayda ayın
  günü ızgarası (29–31'de `Ayın son günü` / `O ayı atla`) ve altında `İlk vade`
  çipleri (seçilen günün sıradaki üç tarihi); haftalıkta haftanın günü,
  yıllıkta ay ve gün, günlükte yalnız ilk vade. Bitiş isteğe bağlıdır; eski
  `tekrar sınırı` alanı yoktur. Tarafı kategori belirler; kapsam formda liste
  grubunun satırıdır (`Kapsam · Şahsi ›`).
- **Abonelik:** `Abonelikler` sayfasından ya da `+`tan hizmet kataloğu açılır
  (listede yoksa ad yazılır: listenin altındaki alan ya da aramada sonuç
  yoksa `“Ad” adıyla ekle`. Abonelikler aramasında sonuç yoksa `“Ad” adıyla
  abonelik ekle` adı taşır: ad katalogdaki bir hizmetse onun formu, değilse
  o adla listede olmayan hizmet açılır; kendi eklenen hizmet her ekranda adının baş
  harfiyle görünür). Hatırlatma panelinde seçeneklerin altında hatırlatmanın
  günü yazar; günü geçmişe düşen seçenek listelenmez, deneme bitişi
  değişince geçmişe düşen hatırlatma en erken geçerli güne çekilir. Formda kategori sorulmaz (sunucu "Abonelikler"i
  rolüyle bulur ya da açar). `Ücretsiz deneme sürümündeyim` anahtarı açılınca
  deneme bitişi, hatırlatma ve `Deneme bitince` altında `Devam edeceğim` /
  `İptal edeceğim`; ücret ve kaynak yalnız devamda sorulur. İptal niyetli deneme
  ücretsiz kaydedilir, ödeme beklemez.
- **Ayrıntı:** kimlik kartı (logo, ad, ritim, tutar; deneme şeridi), açık
  vadeler zaman çizelgesi, geçmiş ödemeler, yönetim satırları. Plan: `Planı
  duraklat` / `Planı sürdür` ve `Planı sil`; bitiş `Düzenle`nin `Bitiş`
  satırından (açık vadelerden son vade). Abonelik: `Aboneliği iptal ettim`
  (bugünden sonraki vadeler silinir) ve `Aboneliği sil`; denemede `Denemeyi
  iptal ettim`. Abonelikte duraklatma yoktur. Hatırlatma gününden (bitişten
  seçilen gün kadar önce; 26 Kasım 2026) itibaren ayrıntı `Abonelik devam
  ediyor mu?` diye sorar; başlık bitişten önce `Deneme 18 Kasım'da bitiyor` /
  `yarın` / `bugün bitiyor`, sonra `Deneme 18 Kasım günü bitti`: `Ücretli devam ediyor` → `Ücretliye
  geç` formu (ücret ve kaynak; deneme kalkar), `İptal ettim`, `Henüz bakmadım`
  (soru durur).
- **Silme:** geçmişi olan plan da silinir; listelerden kalkar, ödenmiş
  kayıtları İşlemler'de kalır ve oradan sıradaki kayıt gibi iptal edilir.
- **Ödeme paneli:** logolu başlık, durum, `Plan ›` / `Abonelik ›` bağlantısı,
  tutar ve gün kısayol çipleri (gecikmiş vadede `Bugün` / `Vade günü`), tam
  genişlik düğme (`Harcamayı kaydet`).
- **Deneme bitişi:** Planlananlar'da kendi gününde tutarsız satır (`Ücretsiz
  deneme bitiyor`, `Deneme` etiketi, kısa eylem yok); dokununca aboneliğin
  ayrıntısı açılır. Hatırlatmalar açıksa abonelikte seçilen gün kadar önce
  ayrı bir bildirim kurulur (`ChatGPT denemesi yarın bitiyor`; iptal niyetinde
  `İptal edecekseniz ücret başlamadan iptal edin.`, devamda `Devam ederseniz
  ücretli dönem başlar.`). Tür kovalarına bağlı değildir.
- **Henüz yok:** deneme bilgisini sonradan düzenleme.

## Hesabı düzenle · 27 Kasım 2026

Hesap ayarlarında yalnız ad ve varsayılan kapsam düzenlenir; tür ve açılış
bakiyesi `Değiştirilemez` kartında kilitli durur. `Hesabı pasife al` onay
paneliyle hemen uygulanır (`Hesabı etkinleştir` sorusuzdur); `Hesabı sil`
kullanılmış hesapta pasife almayı sunar. `Değişiklikleri kaydet` satırların
altındadır. Yeni hesapta tür ve açılış bakiyesi alanları yerindedir.

## Onaylar alttan açılan panelde · 27 Kasım 2026

Geri alınması zor her eylemin onayı (silme, iptal, geri alma, çıkış, oturum
kapatma, taksiti karta yansıtma, sıra atlama) alttan açılan paneldir: üstte
kayıt logosu ya da simgesiyle, altında soru, sonuç satırları (ne kalkar, ne
kalır, ne geri döner; kural ve bilgi gri not) ve ne olacağını söyleyen düğme
(`Aboneliği sil`, `Yatışı geri al`), en altta `Vazgeç`. Vazgeçmek, paneli
aşağı çekmek ya da dışına dokunmak hiçbir istek göndermez.

- **Peşin alınan da iptal edilsin mi** (satışı iptal): tek panelde iki
  seçenek, `İkisini de iptal et` (kayıt yanlış girildiyse) ve `Yalnız satışı
  iptal et` (iş olmadıysa); `Vazgeç` artık "yalnız satış" demek değildir,
  hiçbir şeyi iptal etmez.
- **Kişiyi sil**: kaydı, bakiyesi ya da hareketi olan kişide panel silmeyi
  değil `Pasife al`ı sunar ve nedenini söyler; kaydı olan pasif kişinin
  menüsünde `Kişiyi sil` yoktur. Hiç kaydı olmayan kişi silinir.
- **Hesabı sil** ve **POS'u sil** aynı kuralı izler: uygulama önce sunucuya
  sorar (`GET .../{id}/usage`); kullanılmış hesap ya da tahsilatı olan POS
  için panel nedenini söyleyip `Pasife al`ı sunar ve onay kaydı pasife alır.
  Hesap zaten pasifse formda "zaten pasif" yazar. Soru cevaplanamazsa silme
  onayı açılır, sunucu yine reddeder.
- **Aboneliği iptal ettim**: vadesi gelmiş açık ödeme varsa ödenebilir kaldığı
  yazılır.

## Özetin ay şeridi ve yıldız · 26 Kasım 2026

Tekrarlayanlar'ın ve Abonelikler'in üst kartı ay şerididir: tek satırda
`Kasım · ödenecek ₺…` (Abonelikler'de `Abonelikler · ayda ₺…`, iki toplam da
sunucudan) ve altında ayın çizgisi. Ayın vadeleri günlerinde nokta (kırmızı
geciken, yeşil gelir, koyu sıradaki), geçen günler koyu çizgi, bugün mavi;
sonda ayın gerçek son günü yazar. Yıldızlı planlar logosu (abonelik) ya da
kategori simgesiyle görünür; hiç yıldız yoksa ücreti en yüksek altı plan.
Yakın günlerin işaretleri bir küme olur, küme günlerinin ortasına oturur ve
her işaret eğik sapla gününe bağlanır; kenara dayanan küme içeri kayar (27
Kasım 2026: ayın sonundaki 29 ve 30 sessizce nokta kalıyordu). Şeritte en çok
altı işaret olduğundan hiçbiri düşmez. Günlük planlar şeride
girmez. Yıldız plan ya da abonelik ayrıntısının başlığında, kalem simgesinin
(`Düzenle`) solundadır; ikisi aynı boyda simgedir (27 Kasım 2026, pano 51 D).
İki şeridin yıldızı ayrıdır: planda yıldıza dokunmak Tekrarlayanlar şeridini
değiştirir; abonelikte `Özet şeridinde göster` menüsü açılır ve
`Tekrarlayanlar` / `Abonelikler` ayrı ayrı seçilir. Yıldız, kayıt bir şeritte
bile yıldızlıysa doludur. Biten, duraklatılan ve günlük planda yıldız yoktur
(şeride vade getirmezler) ve sınırda yer tutmazlar. Bildirim şeridin adını
söyler (`Abonelikler şeridine eklendi.` / `… şeridinden kaldırıldı`); bu ay
vadesi olmayan kayıtta `Bu ay vadesi yok; vadesi olan ayda görünür.`, şeridin
ilk yıldızında `Şeritte artık yalnız yıldızlılar görünür.` eklenir. Altı
yıldız doluysa istek gitmeden yer tutan kayıtlar adlarıyla yazılır
(`Abonelikler şeridinde 6 kayıt var: Spotify, … Önce birinin yıldızını
kaldırın.`). Eski kartın `Karta yansıyacak` ve `Kasım'da gelecek`
hücreleri kalktı.

## Tekrarlayanlar ve ödeme paneli düzeltmeleri · 25 Kasım 2026

- **Ödeme paneli** (tekrarlayan ödeme, kişinin `Tahsilat` / `Ödeme`'si):
  başlıkta logo ve `Plan ›` / `Abonelik ›` hapı (Planlananlar'dan açılınca da
  logolu); büyük tutar bloğu ve altında plan tutarı satırı; gün ve kaynak tek
  liste grubunda. Gecikmiş ödemede gün `Bugün · Vade günü · Başka gün`
  kutucuklarıyla sorulur. Tahsilat/Ödeme panelinde açıklama ve `Kalanı
  indirim say` aynı grubun satırlarıdır; düğme `Tahsilatı kaydet` /
  `Ödemeyi kaydet` yazar.
- **Eski `Planlama ve raporlar` kalktı:** Diğer menüsünde yerine `Raporlar`
  (nakit akışı eğilimi ve aylık döküm). Hızlı eklemedeki `Tekrarlayan plan`
  Tekrarlayanlar'ı açar.
- **Devam niyetli deneme Planlananlar'da tek satırdır:** ilk ücretli vade
  deneme bitişiyle aynı gündeyse ayrı deneme satırı çizilmez, ödeme satırı
  `Deneme bitiyor · ilk ödeme` yazar. İptal niyetinde `Ücretsiz deneme
  bitiyor` satırı kalır.
- **Geçmiş ödeme satırı** `›` taşır ve ödemenin İşlemler'deki ayrıntısını
  açar. Plan silinince ayrıntı sayfası da kalkar; ödemeler İşlemler'den
  açılır.
- **Abonelik formunda kapsam** ödeme kaynağının altında açılır seçim
  alanıdır (İşletme / Şahsi, alt yazısız).

## Plan formunun tekrar panelleri · 25 Kasım 2026

`Sıklık` seçim menüsü satırlarıyla açılır ve dokununca kapanır. `Vade`
sıklığa göre gün, haftanın günü ya da ay sorar; üstte seçimin sonucu yazar,
`İlk ödeme` kutucukla seçilir. **Seçilen aylarda** ayları artık formun
altında değil Vade panelinde seçilir. `Bitiş` `Süresiz` ya da planın
vadelerinden biridir (`Daha ileri` ile yıllar sonrası); sıklık ya da vade
değişince seçilen bitiş sıfırlanır. Düzenlemede `Bitiş` açık vadelerden ve
ritmin devamından son vadeyi sordurur. Aboneliğin `Yenilenme` ve
`Hatırlatma` seçimleri de aynı seçim panelidir.
- **İndirim** (kayıt sayfası ve kişi sayfasındaki satış/alım ayrıntısı):
  ödeme panelinin dilinde; indirim ödeme gibi en eski açık taksitten düşer
  ve panel hangi taksit olduğunu yazar.
- **Kişi oluştur** (Kişiler başlığındaki simge): ad, kapsam (ön değer
  seçili kapsam ya da `İşletme`), uygulamadan önceki bakiye; kaydedince kişi
  açılır (`POST /api/v1/counterparties`, bakiye yazıldıysa ardından
  `PUT …/opening-balance`), liste yenilenir ve yeni kişinin sayfası açılır.
- **Boş süzgeç:** borç-alacağın beş listesinde `Bu filtreye uyan … yok`,
  seçili süzgeçler ve `Filtreyi temizle` (kapsam dahil hepsini sıfırlar).
- **Onaylar düzenle sayfasının üstünde:** `Kaydı düzenle`deki `Kaydı iptal
  et` ve `Kişiyi düzenle`deki `Kişiyi pasife al` / `Kişiyi sil` onay panelini
  düzenle sayfasının üstünde açar; sayfa yalnız onaylanınca kapanır (önceden
  önce kapanıyor, panel arkadaki sayfada açılıyordu).
- **`İşlem ekle → Kart ödemesi`** (30 Kasım 2026): `Kredi kartları` sayfası
  `CardPaymentPrefill.open()` ile açılır; tek kartta kartın ödeme paneli
  (`Ödeme tutarı`) kendiliğinden açılır, birden çok kartta önce `Hangi kartı
  ödüyorsunuz?` paneli (kart ve borcu). Bir kez çalışır; sonra sayfa olağan
  hâlidir, başka kart için alttaki `Ödeme` kullanılır. Uyarı ve kart dokunuşu
  yalnız dekont yolundadır.
- **`İşlem ekle → Tekrarlayan plan`** (30 Kasım 2026): `Tekrarlayanlar`
  `?add=1` ile açılır ve `Ne eklemek istiyorsunuz?` (Tekrarlayan plan /
  Abonelik) panelini kendisi açar; seçimsiz kapanırsa sayfa da kapanır.
- **`İşlem ekle → Borç veya alacak`** (30 Kasım 2026): `Borç ve alacak`
  sayfası `?add=1` ile açılır ve `+`'nın `Ne oldu?` panelini kendisi açar;
  panel seçimsiz kapanırsa sayfa da kapanır. Tahsilat, ödeme ve silmede
  `Kimden?` / `Kime?` paneli arama alanıyla açılır.

## Kredi ve avans · 28 Kasım 2026

- **Kredi çektim:** `Ne oldu?` → kredi formu (`CreditEntryFormView`, 30
  Kasım 2026): `Banka` → banka seçici (bankalarınız, bilinen bankalar,
  arama; yeni banka İşletme kapsamlı kişi olur) → tür (ad ve İşletme/Konut'ta
  kapsam) → çekilen tutar, paranın yattığı hesap → taksit tutarı, sayısı,
  ilk taksit → isteğe bağlı masraf + kategori → özet sunucudan
  (`schedule-preview` `principal`, `openingFee`) → `POST /api/v1/debts`
  `isCredit: true`, `openingFee`, `openingFeeCategoryId`. Taksitlerin toplamı
  çekilenden azsa istek gitmeden söylenir (sunucu
  `debt.repayment_below_principal`). Hesaba çekilen − masraf girer; masraf o
  gün gider. Ana listede `Kredi • Banka`, kayıt sayfasında `Kredi · Kapsam`,
  İşlemler'de halka + banka.
- **Yeni kişi:** kişi seçicide `“…” kişisini ekle` → panel (ad düzeltilir,
  kapsam iki kartta) → `Kişiyi ekle`; kayıtla birlikte yazılır.
- **Avans verdim / aldım:** form → `POST /api/v1/counterparties/{id}/payments`
  `isAdvance: true`. İşlemler'de `Avans aldım / verdim`, ₺'li para + saat.
