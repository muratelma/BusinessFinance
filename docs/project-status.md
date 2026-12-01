# Proje Durumu

Bu belge yalnız doğrulanmış proje gerçeğini kaydeder. Planlanan işler,
uygulanmış veya tamamlanmış gibi gösterilmez.

## Aktif konum

- **1 Aralık 2026 (öğleden sonra) · Kasa K2 commit edildi ve main'e birleşti.** Kullanıcının emülatör incelemesinden düzeltmeler: üst kartta girdi etiketin, çıktı tutarın satırında ve sağ uçları eğrinin son noktasıyla hizalı (dokunma alanı yazının boyu; 48 dp yalnız büyük yazıda), `Bugün açıldı` pano 41'deki yerinde; sayım panelinin iki başlığı panellerin ortak başlığı (22/700), banknot sayfasında gün/hesap satırı kalktı; banknot adedi klavyeyle de yazılır; madeni para çerçeveli kutuda (56 dp), açıklama satırı kalktı; İşlemler'deki Planlanan şeridinde not ve ok sağ kenara oturdu; filtre panelinin seçim alanında yukarı açılan menü de alana 8 dp yaklaşır (`AppAnimatedMenu.fieldHasLabel`). test4'e gösterim için kasa kayıtları API'den girildi. Tam testler: Flutter 1400 (+295 ekran görüntüsü atlandı), analyze ve format temiz; Domain 420, Application 439, API 416, Infrastructure 295 + 2 atlandı (SQL dahil), build ve format temiz. Sıradaki: Tailscale ile dışarıdan gösterim (iPhone `.ipa`), esnaf görüşmeleri; Kasa K3 (pano 43, KY1) sonra.
- **1 Aralık 2026 · Kasa K2 Flutter uygulandı (dal `borc-alacak-cari`).** Kasa sayfası tek okumayla (`cash-register/overview`) yeniden kuruldu: kurulum (pano 40–42), tek büyük kart (tutar, kuruşsuz girdi/çıktı, haftanın eğrisi ve gün ekseni, nakit işleri, bugünün iki adımı ve tek düğme; pano 31 N1), bankadan gelecek (banka logolu satırlar, son yatış, POS daveti), sayım paneli (pano 24; banknot sayfası), Günler ve gün ayrıntısı (pano 37); eski seçici ve `Son sayımlar` kalktı; Kasa'da Apple paleti (`AppSurfaces.apple`). Gün sonu panelinden kasa alanı kalktı (D4), kasasızken `Kasayı kur`. Hesap formunda `Kasa olarak kullan`, Hesaplar'da `Kasa`; İşlemler'e `Bugün` ve `Hesap` süzgeci, girdi/çıktı `Kasa · Bugün` açar. Sunucuya iki ek: gün sonu adımında `total` ve `zNumber`, Hesaplar okumasında `isCashRegister`. Sapmalar `stages/06.3-kasa/05-PLAN.md` §4. Tam testler (eklerle birlikte, oturum sonu): Domain 420, Application 439, API 416, Infrastructure 295 + 2 atlandı (SQL dahil); Flutter 1399 (+293 ekran görüntüsü atlandı); analyze ve iki format temiz. Aynı oturumun ekleri: nakit işleri kasa seçili açılır (KY5, KY8), Planlananlar'a hesap süzgeci (`sourceId`; backlog 28 kapandı), backlog 12 kapandı, pano 43 (KY1 yerleşimi; K2'den beri kasa olmayan nakit hesap sayılamıyor). Sıradaki: kullanıcının emülatör denemesi, commit, sonra K3. Devir `research/DEVIR-2026-12-01-kasa-k3.md`.
- **1 Aralık 2026 · Kasa K1 sunucu uygulandı (dal `borc-alacak-cari`).** Hesapta kasa işareti (`Account.IsCashRegister`, kullanıcı başına bir; süzgeçli tekil indeks ve kısıt), `PUT`/`DELETE /api/v1/accounts/{id}/cash-register`, kurulum `POST /api/v1/cash-register`; migration `AddCashRegisterAndPosBank` (veri kaybettirmez; geliştirme ve SQL test veritabanına uygulandı), yedek v18. D4: gün sonu isteğinden `cashAccountId` kalktı, nakit satış kasaya yazılır, kasasızken `day_closes.cash_register_missing`. D6: "zaten girilmiş" okumaları yalnız kasayı okur. D3: kasanın sayımı kapsam sormaz; D5 testle korundu. Okumalar `GET /api/v1/cash-register/overview` ve `/days?month=`; POS'ta `bankKey`. Ayrıca `Kime?` panelinde kişiye dokunma düzeltmesi. Tam testler: Flutter 1373 (+287 ekran görüntüsü atlandı), analyze ve format temiz; Domain 420, Application 439, API 415, Infrastructure 295 + 2 atlandı (SQL dahil; tam koşuda kırılan iki test — yedek sürüm beklentisi ve eski şemaya güncel modelle yazan yükseltme testi — düzeltilip yeniden koşuldu). Sapmalar `stages/06.3-kasa/05-PLAN.md` §3. K2'ye kadar uygulamadaki gün sonu kasa işaretlenmeden nakit yazamaz. Commit `87f57ca`. Sıradaki: K2 Flutter; devir `research/DEVIR-2026-12-01-kasa-k2.md`.
- **1 Aralık 2026 · Kasa tasarımı bitti; sıradaki K1 sunucu (dal `borc-alacak-cari`).** Borç-alacak `fb255a9` ile kapandıktan sonra Kasa ana sayfası, sayım, Günler ve boş hâller pano yöntemiyle tasarlandı (`tasarim-onizleme/kasa-2026-11-30/` 08–42). Kararlar ve uygulama planı `stages/06.3-kasa/05-PLAN.md`; devir `research/DEVIR-2026-12-01-kasa.md`. Commit'siz: `Kime?` panelinde kişiye dokunma hatasının düzeltmesi (`debt_book_page.dart`, borç-alacak testleri geçti) ve Kasa belgeleri.
- **30 Kasım 2026 (gece) · Borç-alacak kapandı (Faz 9; dal `borc-alacak-cari`).** Kabul senaryoları gerçek API'de (79 denetim), yedek gidiş-dönüş ve okuma taraması hatasız. Kullanıcı kararları: kişi hareketleri varsayılan `Tümü`/`Hepsi` ve panel `Hareketleri filtrele` (liste hapı `Filtrele`); Faz 8'in iki sapması onaylandı; satışla alınan peşin akışta `Tahsilat` kalır, ayrıntıda bağlı satış (`paidWithTitle`/`paidWithDate`) yazar, satış iptal edildiyse yazmaz. Ayrıntı `stages/06.3-borc-alacak/README.md` günlüğü. Sıradaki iş Kasa (`stages/06.3-kasa/`).
- **30 Kasım 2026 · Borç-alacak: kredi formu, banka seçici, yeni kişi, kullanıcı testi düzeltmeleri; backlog 25 kapandı (dal `borc-alacak-cari`).** 28 Kasım işiyle birlikte tek commit. Kullanıcı testi: Netflix logosu ayrıntıda, kayıt sayfasında `Kredi`, taksit toplamı çekilenden azsa kendi hatası (`debt.repayment_below_principal`), eski `GET /api/v1/debts` kişisiz kayıtta 500. Tasarım panoları `tasarim-onizleme/borc-alacak-2026-11-30/` 50–54, kararlar `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6.48: yeni kişi paneli, kişi alanı hesap alanının ölçüsünde (`AppSizes.fieldHeight`, `fieldMark`), `CreditEntryFormView` (tür kutuları, kapsam ön değeri, `Taksit tutarı (faiz dahil)`, masraf, kayıt sayfası dilinde özet; önizleme `netToAccount`/`interestAndFees`), banka seçici (bankalarınız + bilinen bankalar), `İşlem ekle → Borç veya alacak` → `Ne oldu?`, `Kimden?` aramalı, Planlananlar'da `Kredi taksidi`. Tam testler: Flutter 1359 (+287 ekran görüntüsü atlandı); Domain 418, Application 439, API 409, Infrastructure 291 + 2 atlandı (SQL dahil); analyze ve format temiz. 28 Kasım'ın kaçırdığı dört Infrastructure testi ve iki yazı boyu ihlali bu turda düzeltildi. Açık: banka logoları kararı; kullanıcının emülatör testi.
- **28 Kasım 2026 · Borç-alacak: satır kuralı, kredi ve avans işareti (dal `borc-alacak-cari`).** Önceki tur commit `d9c5692` (tam testler: Flutter 1341; Domain 417, Application 439, API 404, Infrastructure 290 + 2). Kullanıcı kararları `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6.45–§6.46 (panolar `tasarim-onizleme/borc-alacak-2026-11-28/` 45–49). Uygulandı, **commit yok** (§6.47): akış satırına kişi, taksit, abonelik, avans ve kredi alanları; açılış satırı kaydın adıyla (A1); migration `AddCreditAndAdvanceMarks` (geliştirme ve SQL test veritabanına uygulandı), kredi açılış masrafı para yollarında, yedek v17; İşlemler satırında tutar düzeni ve kapsam simgesi, `AppRecordMark`, `Ne oldu?` ve kişi sayfası aynı işaretlerle, ana listede `Tür • kişi`. İlgili testler geçti; tam koşu commit'ten önce. Kalan backlog 25. Sıradaki: kullanıcının emülatör testi. Devir `research/DEVIR-2026-11-29-borc-alacak.md`.
- **27 Kasım 2026 (gece) · Borç-alacak: kayıt panelleri, boş süzgeç, isim testi.** Kullanıcı emülatörde onayladı (ayrıntı aşağıdaki akşam satırı ve `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6.41–§6.44); commit edilmedi, tam testler commit'ten önce. İsim testi gerçek API ile: taksitli kaydın açılış satırı açıklamayı yok sayıyor (hata, A1); öneriler A1–A4 karar bekliyor. Sıradaki: isim kararları, yeni kayıt formunun tasarımı, kredi, `İşlem ekle → Borç veya alacak` (eski panel). Devir `research/DEVIR-2026-11-28-borc-alacak.md`.
- **27 Kasım 2026 (akşam) · Kişi sayfası, kayıt sayfası ve paneller uygulandı (panolar 19–37, §6.25–§6.40).** Sunucu: kişi sayfasında açık kalemler (`openLines`) ve net, `GET /api/v1/counterparties/{id}/running-balances` (her hareketten sonra kişinin bakiyesi), `GET /api/v1/counterparty-charges/{id}/status` (vade, alınan, kalan); veritabanı değişmedi. Uygulama: kişi sayfası (özet kartı, dört kutu ve `Diğer`, açık kalemler, ilk beş hareket ve `Tümü` sayfası), `Kişiyi düzenle` (kişi yönetimi kaydetin üstünde), `Diğer işlemler` ve `+ Ne oldu?` (kredi tam satır), alacak/borç silme paneli, kayıt sayfası (kalem, taraf renginde kutular, kredide `Taksit öde`, taksitler ve `N taksit daha`), `Kaydı düzenle` ve ödeme planı panelleri, ödeme panelinde kayıt adı, taksit durumu ve kişi hapı, Planlananlar'dan açılan panelde vadenin tutarı, satış/alım ayrıntısında `Ödeme durumu`. Yeni ortak ölçüler `AppSizes.sideBadge`, `sideBadgeIcon`, `infoCapsule`, `quickTile`. Aynı akşam (kullanıcının emülatör incelemesi): kaydın adı `Kaydı düzenle`de değişir (`PUT /api/v1/debts/{id}/name`, veritabanı değişmedi; kaydet yalnız değişeni yazar). Gece (panolar 38–40, §6.41): `Kaydı düzenle` panelleri Tekrarlayanlar'ın ortak parçalarıyla (`app_choice_parts.dart`), sıra Ödeme şekli → İlk taksit → Taksit sayısı; `Taksitler` sayfası; kartın son satırı; İndirim paneli ödeme panelinin dilinde; panellerin alt boşluğu sistem payı (`AppSheetInsets.actionsBottom`). Genel inceleme (pano 41, §6.42): boş süzgeçte ortak `sonuç yok` + `Filtreyi temizle` (beş liste, alt satır dipte; `AppFillList`), filtre panelinin alt/üst boşluğu, iptal ve pasife alma onayları düzenle sayfasının üstünde, tek bilgili gri bölüm tek satır, satış ayrıntısında kategori başlıkta ve düğmeler yan yana, `Kişi oluştur`. Ertelenen: kredi işareti (migration onayı; kredi ve `Ne oldu?` içerikleri birlikte ele alınacak), erken kapatma, backlog 21–22.
- **27 Kasım 2026 · Borç-alacak ana sayfası yeniden tasarlandı ve uygulandı.** Panolar `tasarim-onizleme/borc-alacak-2026-11-27/` 01–18; kararlar `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md` §6. Sunucu: `debt-book` bölümleri `overdue · dated · undated`, satırda açık kalem türleri ve son taksit günü, kişide net ve tür sayıları (veritabanı değişmedi). Uygulama: ana sayfa, Kişiler, Aktif olmayan kişiler, kapananlar; ortak süzgeç panelinden `✕` kalktı. Aynı gün kullanıcının emülatör incelemesi (§6.23–§6.24): gecikmiş tutarı sağda, komşu kişiler ayrı renkte, kapananlar ve aktif olmayan kişilerde süzgeç ve simgeli alt yazı, pasif kişiler bir arada ve soluk, hesabı kapananda `Son hareket` (sunucu `lastActivityDate`). Uygulama testleri 1338 geçti. Sıradaki: kişi sayfası bütün olarak (sağ üstte Tekrarlayanlar'daki gibi düzenle paneli), sonra `Ne oldu?`, kayıt sayfası, tahsilat/ödeme.
- **27 Kasım 2026 · Tekrarlayanlar turunun kapanışı.** Onay panelinde başlık 18 sp ve sıra atlama uyarısı üç satır; `Vazgeç`in altı `textActionBottom`. Hesabı düzenle yeniden (kilitli değiştirilemez kartı, yönetim satırları, kaydet satırların altında). Tek arama alanı `AppSearchField` (hap; altı ekran). Form bölüm başlığı `AppSectionHeader.form`, yönetim satırları `AppRowsCard` / `AppManageRow` ortak. Zaman çizgisinde günün diğer kayıtları küçük noktayla (Planlananlar ve Özet). Uygulama testleri 1335 geçti. Sıradaki: borç-alacak ekranlarının pano yöntemiyle yeniden tasarımı.
- **27 Kasım 2026 · Onay paneli.** Uygulama genelindeki onay kutusu alttan açılan panel oldu (kayıt logosu/simgesi, soru, sonuç satırları, adlı eylem; panolar 53–54); 22 çağrı taşındı, peşin sorusu iki seçenekli tek panel, kaydı olan kişiye silme yerine `Pasife al`. Ayrıca ay şeridinde ayın sonundaki işaretler artık düşmüyor ve yıldıza değişim hareketi eklendi. Uygulama testleri 1332 geçti.
- **26 Kasım 2026 (gece) · Özetin ay şeridi ve yıldız.** Tekrarlayanlar ve Abonelikler'in üst kartı ay şeridi; planlar iki şeritte ayrı yıldızlanır (şerit başına en çok 6; 27 Kasım kararı: başlıkta yıldız + kalem, abonelikte iki satırlı menü), yıldızlılar şeritte logo/simgeyle. Sunucu: `IsStarredInRecurring`/`IsStarredInSubscriptions`, `PATCH .../{id}/star` `{ strip, isStarred }`, migration `AddRecurringStars`, yedek v16. Ayrıca düzenlemede ritim ve deneme sorusunun hatırlatma gününden sorulması (önceki commitler). Kontroller commit notunda.

- **26 Kasım 2026 · Hizmet seçimi ve deneme hatırlatması (dal `borc-alacak-cari`).** Hizmet kutuları büyüdü (60 dp), listede olmayan hizmet en altta kesik çizgili alan (aramada sonuç yoksa aynı alan), kendi eklenen hizmet baş harfiyle, hatırlatma panelinde gerçek günler. Uygulama analizi temiz, testler geçti; sunucu değişmedi. Kalan kuyruk `stages/06.3-planlananlar/README.md` 26 Kasım bölümü ve `research/DEVIR-2026-11-27.md` §3 (iptal onayından başlayarak).

- **25 Kasım 2026 akşam · oturum kapandı.** Son commit `6002427`. Sıradaki oturum pano 37 (deneme/hatırlatma) ve 38 (hizmet seçimi) değerlendirmesiyle başlar; kuyruk `research/DEVIR-2026-11-27.md`.

- **25 Kasım 2026 (öğleden sonra) · Emülatör incelemesinin ilk düzeltmeleri (dal `borc-alacak-cari`).** Ödeme paneli yeni tasarım (tekrarlayan ve kişinin Tahsilat/Ödeme paneli ortak parçalarla), panel eylem satırının altı 20 dp, `Planlama ve raporlar` → `Raporlar`, devam niyetli deneme tek satır, kart taksidi oku, geçmiş ödemeden İşlemler ayrıntısı, ayrıntı kartı D1, kapsam seçim alanı, açılır alanların ortak hizası ve menü boşluğu. Uygulama ve sunucu testleri geçti. Ardından Sıklık/Bitiş/Vade panelleri yeni tasarımla uygulandı. Kalanlar `stages/06.3-planlananlar/README.md`.

- **25 Kasım 2026 · Tekrarlayanlar ve abonelik tamamlandı (dal `borc-alacak-cari`).** Devir §0 kontrolleri koşuldu ve kırılanlar düzeltildi (ölçek dışı boşluk, yedek sürüm beklentileri, rol sayısı, sahiplik denetimine yeni uçlar); göçün geri dönüşü veri varken durur (`THROW 50027`); göç, yedek v15 ve deneme bitişi için kalıcı testler eklendi. Yeni: Planlananlar'da deneme bitişi satırı (yalnız istenirse, tutarsız, hiçbir toplama girmez) ve deneme hatırlatma bildirimi. Belgeler güncel. Kalan: deneme bilgisini sonradan düzenleme; kullanıcının emülatör incelemesi. Sonra borç-alacak Faz 9.

- **24 Kasım 2026 (gece) · Tekrarlayanlar ve abonelik — yarıda, commit yok (dal `borc-alacak-cari`).** Abonelik tekrarlayan planın alanı olarak eklendi (hizmet anahtarı, ücretsiz deneme), geçmişi olan plan yumuşak silinir, "Abonelikler" kategorisi rol 5; iki göç geliştirme veritabanına uygulandı, yedek v15. Flutter: yeni liste, Abonelikler sayfası, ayrıntı, plan ve abonelik formları, vade paneli, ödeme paneli. Backend derlemesi temiz, uygulama testleri 45/45 (yeni 8); Flutter analyze temiz, planlama testleri 22/22; **tam test, format ve yeni API testi koşmadı**. Cihazda gerçek API ile ücretli abonelik, ödeme ve silme denendi. Kalan iş ve kontrol listesi: `research/DEVIR-2026-11-26.md`.

- **24 Kasım 2026 (akşam) · Özet, Planlananlar ve ödeme panelleri (dal `borc-alacak-cari`).** Planlananlar Özet'in Yaklaşanlar dilinde zaman çizelgesine geçti (aylık kartlar, gün ve nokta günün ilk satırında, 60 dp gecikenler şeridi, onay fiilleri, filtre simgesi); ödeme her özelliğin kendi panelinde Planlananlar'ın üstünde açılıyor (kişi, kayıt, ekstre, taksit planı, vergi, yeni tekrarlayan ödeme paneli); takvim ve kapsam menüsü ortak bileşen; Özet bütçe, Yaklaşanlar ve kategori kartı düzeltmeleri; kişi ve kart ödemesinden sonra Planlananlar'ın yenilenmemesi düzeltildi. `flutter analyze` temiz, `flutter test` 1318 geçti. **Sıradaki oturum:** Tekrarlayanlar ve abonelik panolarının değerlendirmesi (`tasarim-onizleme/tekrarlayanlar-inceleme-2026-11-24/`), uygulama ve abonelik (Faz C), sonra borç-alacak Faz 9. Devir: `research/DEVIR-2026-11-25.md`.

- **Sıradaki oturum (kullanıcı kararı, 23 Kasım gece):** kod tarafı bitti; kullanıcı emülatörde 1) ertelenen Özet/Planlananlar/Tekrarlayanlar testini, 2) borç-alacak Faz 9 kabul turunu ve tasarım incelemesini yapacak, ardından Faz 9 belge kapanışı. Devir: `research/DEVIR-2026-11-24.md`.

- **23 Kasım 2026 (gece) · Borç ve alacak Faz 8 bitti (dal `borc-alacak-cari`)**. Faz 7 `15b1d09`. Kişinin `⋮` menüsü, `Kapananlar`, `İşlem ekle > Borç veya alacak`, fiş "henüz ödemedim" ve dekont "borç verdim" yeni forma bağlandı; planlananlar ve hatırlatmalar kişinin vadelerini ve borç sayfalarını tanıyor. Eski `debts`, `counterparties`, `obligations` ekranları, `Cari hesap` ve `Yükümlülükler` menüleri kalktı; sunucuda `/api/v1/obligations`, eski taksit ödeme ucu, `hasCounterpartyLedger` ve kişideki açık yükümlülük alanları kalktı. Satış iptalinde peşin tutar sorusu. Bulunup düzeltilen iki hata: yeni kayıt formu ayrı kayıtta toplam geri ödemeyi göndermiyordu; net varlık borç parayı ve vazgeçmeyi saymıyordu. Backend SQL dahil tam koşu geçti. Sıradaki: ertelenen Özet/Planlananlar testi, sonra Faz 9.

- **23 Kasım 2026 akşamı · sıradaki oturum (kullanıcı kararı)**. 1) Borç-alacak Faz 8 (eski yolların kalkması; kodun son fazı), 2) ertelenen Özet/Planlananlar/Tekrarlayanlar testi, 3) borç-alacağın aynı şekilde testi (Faz 9, kabul turu ve kapanış). Faz 7 commit edilmedi. Devir: `research/DEVIR-2026-11-23.md`.

- **23 Kasım 2026 · Borç ve alacak Faz 7 (yeni kayıt ve kayıt sayfası; dal `borc-alacak-cari`)**. `+` → `Ne oldu?` → form (kişi seçici, peşin, taksitli ve sunucudan takvim önizlemesi, uygulamadan önce); kaydın nereye yazılacağını uygulama seçer. Taksitli/kişisiz kayıt sayfası: ödeme, geri alma, plan, indirim, iptal. Sunucuda `POST /api/v1/debts/schedule-preview` ve borç açılışında `installmentAmount`. Emülatörde gerçek API ile ödeme/geri alma ve satış/iptal denendi. Sıradaki Faz 8 (eski yolların kalkması).

- **23 Kasım 2026 · Borç ve alacak Faz 6 (kişi sayfası, tahsilat ve ödeme; dal `borc-alacak-cari`)**. Listedeki kişi yeni kişi sayfasını açar: özet, `Tahsilat` / `Ödeme` (hesap, POS, kredi kartı, `Kalanı indirim say`), sayfalı ve süzülen hareketler, ayrıntıdan iptal ve indirim. Borç para ve vazgeçme akış türleri istemcide tanınıyor. Emülatörde gerçek API ile tahsilat ve iptal denendi; iki kusur bulunup düzeltildi. Faz 5 ile tek commit. Sıradaki Faz 7 (yeni kayıt formları ve kayıt sayfası).

- **23 Kasım 2026 · Borç ve alacak Faz 5 (liste gerçek veride; dal `borc-alacak-cari`)**. `Diğer` → `Borç ve alacak` sunucunun listesini (`/api/v1/debt-book`) okur; kapsam anahtarını izler, yenileme düşerse eski liste kalır. Satırlar ve `+` Faz 6–7'ye kadar eski sayfaları açar. Sunucu borç cevabına `remainingPrincipal` eklendi. `flutter test` 1365, backend Domain 416 / Application 431 / Infrastructure 203 / API 392 geçti; SQL'e bağlı testler bu oturumda koşmadı. Emülatörde gerçek API ile denendi. Sıradaki Faz 6 (kişi sayfası, tahsilat ve ödeme).

- **23 Kasım 2026 · Borç ve alacak Faz 4 (ekran tasarımı)**. Beş ekranın tarifi `stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md`; görünümler `lib/features/debt_book/` (liste, kişi sayfası, tahsilat/ödeme paneli, `Ne oldu?` ve yeni kayıt formu, kayıt sayfası) henüz sunucuya ve menüye bağlı değil; kareler `tasarim-onizleme/borc-alacak-2026-11-23/`. `dart format`, `flutter analyze` temiz; `flutter test` 1343 geçti. Sıradaki Faz 5 (listenin sunucuya bağlanması).

- **22 Kasım 2026 · Özet, Planlananlar ve Tekrarlayanlar (`ozet-tamamlama`, `0040302`…`5586330`)**. Özet düzeltmeleri; Planlananlar tarih aralığı, dönem özeti, filtre ve satırdan ödeme; Tekrarlayanlar kendi sayfası, plan ayrıntısı, vadeden itibaren düzenleme ve sona erdirme. Çalışma klasörü `stages/06.3-planlananlar/` (kararlar S1–S28, kabul listesi `KABUL.md`). Devir: `research/DEVIR-2026-11-22.md`. **23 Kasım (kullanıcı kararı):** bu işin birlikte testi ertelendi (kalkmadı); önce borç-alacak Faz 4 (ekran tasarımı), test borç-alacakta biraz ilerledikten sonra.

- **21 Kasım · Özet yerleşim düzeltmesi.** İlk emülatör incelemesinden
  sonra Varlık durumu satırları sıkılaştırıldı ve bütçe kutuları hizalandı.
  Flutter analiz, 73 ilgili test ve Android derlemesi geçti. Son APK Pixel 8’e kuruldu.

- **21 Kasım 2026 · Özet (`ozet-tamamlama`)**. Bütçe kartları ve Varlık
  durumu güncellendi. Yaklaşanlar, ödeme adedini ve bilinen toplamı haftanın
  tüm açık vadelerinden okur. Hafta ve gecikme girişleri aynı referans gününü
  Planlananlar’a taşır. Karma ekstre ve kısmi ödeme gerçek SQL ile doğrulandı.
  Ayrıntı ve sonraki iş [ortak devir kaydında](../design/planlananlar/README.md).

- **Repo 21 Ağustos 2026'da kuruldu.** Kod tabanı, kişisel bütçe projesinden
  (`Kisisel-Butce-Mobil`) tek temiz commit olarak taşındı; ürün yönü şahıs
  şirketi ve esnaf finansına çevrildi. Eski repo dokunulmadan arşiv olarak
  duruyor ve geçmiş kaydı orada
- **22 Ağustos 2026: ürün yönü ve aşama zinciri kararlaştırıldı.** Belgeler
  yeniden yazıldı; kod değişmedi
- **Aşama 01 — Kapsam boyutu ve işletme kimliği: tamamlandı** (22 Ağustos'ta
  açıldı, 23 Ağustos 2026'da kullanıcı onayıyla kapandı). Dokuz çalışma
  grubunun hepsi bitti, cihaz kabul turu yürütüldü. Belge
  `docs/archive/stages/01-kapsam-boyutu-ve-isletme-kimligi.md` altına taşındı
  ve tamamlanma kaydı orada
- **Aşama 02 — Cari hesap: karşı taraf ve açık bakiye: tamamlandı**
  (23 Ağustos'ta açıldı, 24 Ağustos 2026'da kullanıcı onayıyla kapandı).
  Belgesi `docs/archive/stages/02-cari-hesap-ve-karsi-taraf.md` altına taşındı
  ve tamamlanma kaydı orada. Sekiz çalışma grubu: **Grup 1–5
  tamamlandı**: karar kapısı (ADR 0014) kabul edildi, cari hesabın domain
  katmanı yazıldı, üç tablo kalıcılığa girdi, cari bakiye tek sorgulu bir
  okuma modeli olarak gerçek SQL üzerinde ölçüldü, taksitli borç modeli
  karşı tarafa bağlandı (yükseltme yolu dolu bir veritabanında test edildi)
  ve cari hesabın yazma yolu, birleşik feed'e ve raporlara katılması
  tamamlandı. **Grup 6** fiş okumanın karşı taraf önerisini bağladı ve
  **Grup 7** cari hesabın Flutter ekranlarını yazdı (liste, ayrıntı, dört
  form, `Diğer` menüsünde kendi kapısı). **Grup 8** yedek şemasını v7'ye
  taşıdı ve cari deftere kendi CSV dışa aktarımını verdi. **Sekiz çalışma
  grubunun hepsi bitti.** Fiş önerisinin görünür kabul/red rozeti eklendi ve
  cihaz kabul turu tamamlandı
- **Aşama 03 — Yükümlülük ve vade: tamamlandı** (24 Ağustos 2026'da açıldı ve
  aynı gün kullanıcı onayıyla kapandı). Belgesi
  `docs/archive/stages/03-yukumluluk-ve-vade.md` altına taşındı ve tamamlanma
  kaydı orada. Yedi çalışma grubunun hepsi bitti: yükümlülüğün domain'i ve
  kalıcılığı, cari borçlandırmaya vade, tekrarlayan planda bitiş sınırı,
  kanonik planlanan projection'a katılım, fiş okumanın "ödemedim" yolunun
  bağlanması, Flutter liste + idempotent kapanış akışı ve yedek şemasının
  v8'e taşınması. Kapanış öncesi kod denetimi iki arayüz boşluğu buldu ve
  ikisi de kapatıldı: yükümlülüğün fotoğrafsız (elle) girişi — yön seçimiyle —
  ve tekrarlayan plan formunun bitiş tarihi alanı
- **Aşama 04 — Kasa, POS ve gezinme: tamamlandı** (24 Ağustos 2026'da açıldı,
  26 Ağustos 2026'da cihaz kabul turuyla kapandı). Belgesi
  `docs/archive/stages/04-kasa-pos-ve-gezinme.md` altına taşındı ve tamamlanma
  kaydı orada. Sekiz çalışma grubunun hepsi bitti: ADR 0015, gün sonu kasa
  sayımı, POS tahsilatı ve yoldaki para, üçüncü ana sekmenin ön ayara göre
  değişmesi, `İşlem ekle` menüsünün niyet eksenine taşınması ve yedek v9
- **Aşama 05 — Vergi ve muhasebeci: tamamlandı** (26 Ağustos 2026'da açıldı ve
  aynı gün cihaz kabul turuyla kapandı). Belgesi
  `docs/archive/stages/05-vergi-ve-muhasebeci.md` altına taşındı ve tamamlanma
  kaydı orada. Sekiz çalışma grubunun hepsi bitti: ADR 0016, KDV taşıyan
  alanlar, indirilebilirlik, vergi/SGK takvimi, ay sonu muhasebeci paketi,
  karşılık olarak hedefler, Flutter ve yedek v10
- **26 Ağustos 2026: zincire bir aşama kümesi eklendi.** Kullanıcı bulut
  geçişini ertelemek ve öncesinde ürünü tamamlamak istedi. Bulut aşaması
  **Aşama 07** oldu (`stages/07-bulut-guvenli-beta.md`) ve önüne üç aşama
  girdi: **06 — Hesap ve kalan işler**, **06.1 — Güvenlik taraması**,
  **06.2 — Arayüz düzeni**. Küme, iş biriktiği için bölündü: uygulamaya bir şey
  eklendikçe arkasında yeni iş kalıyor ve tek bir dev aşama hiç kapanmıyor;
  ihtiyaç oldukça 06.3, 06.4 açılacak, hepsi kapandıktan sonra 07'ye geçilecek.
  `stages/README.md` içindeki "alt seviye numara alınmaz" kuralı bu yüzden
  değiştirildi. E-posta doğrulama ile parola sıfırlama buluttan 06'ya alındı
  (kod tabanlı, giden e-posta servisiyle çalıştığı için buluta ihtiyaç
  duymuyor); push bildirim kararı 07'de kaldı; fiş veri sınırı kararı
  (`docs/backlog.md` madde 4) 07'nin **açılış kararı** oldu.
  **Yalnız karar belgeleri değişti, kod değişmedi**
- **Aşama 06 — Hesap ve kalan işler: tamamlandı** (27 Ağustos 2026'da açıldı,
  28 Ağustos 2026'da kullanıcı onayıyla kapandı). Belgesi
  `docs/archive/stages/06-hesap-ve-kalan-isler.md` altına taşındı ve tamamlanma
  kaydı orada. Açık kapsamlı bir aşamaydı ve "liste bitti" diye değil, kullanıcı
  kapatmak istediği için kapandı. Sekiz çalışma grubu: hesap ve güvenlik ekranı
  (ADR 0017), e-posta doğrulama ve parola sıfırlama, cihaz üstü hatırlatma,
  varsayılan kapsam, kart alacağının kırpılmaması, fiş/dekont kabul turu, bütçe
  ekranının on maddesi ve kabul turunda çıkan üç kusurun kapanması.
  `docs/backlog.md` maddeleri 1, 2, 3, 5, 6, 7 ve 8 kapandı; yalnız madde 4
  kaldı ve o Aşama 07'nin açılış kararı. **İki iş devredildi:** gerçek posta
  ile doğrulama turu (Brevo anahtarı kurulunca) ve Pixel 8 toplu kabul turu
- **Aşama 06.1 — Güvenlik taraması: tamamlandı** (28 Ağustos 2026'da açıldı,
  1 Eylül 2026'da kullanıcı onayıyla kapandı). Belge
  `docs/archive/stages/06.1-guvenlik-taramasi.md` altına taşındı; tamamlanma
  kaydı orada. Beş çalışma grubu: secret taraması, bağımlılık zafiyet
  taraması, yetkilendirme kapsamı denetimi, log ve hata cevabı sızıntısı,
  bulguların çözülmesi ve CI kapısının kurulması. **Aşama 06'nın Pixel 8 toplu
  kabul turunu da taşıyor** — kullanıcı kararı: bu aşama koda dokunacağı için
  (bağımlılık yükseltmesi, eksik negatif testler, log/hata sınırı) turu ondan
  önce koşmak aynı ekranları iki kez gezmek olurdu
- **31 Ağustos 2026: Aşama 06.1 Grup 5 tamamlandı.** Grup 1–4'ten çıkan her
  bulgu bir sonuca bağlıydı (dört düzeltme, üç yazılı gerekçeyle kabul) ve
  kapının kurulmasında bir eksik çıktı: bağımlılık taramasının pub ayağı CI'da
  yoktu, yalnız Grup 2'de elle koşulmuştu. `scripts/Invoke-PubAdvisoryScan.ps1`
  ile kalıcı oldu (pub.dev güvenlik duyurusu ve geri çekme bayrakları).
  Dört taramanın da CI'da koştuğu ve **dördünün de bir bulgu enjekte
  edildiğinde gerçekten kırıldığı** ayrı ayrı doğrulandı; enjeksiyonlar
  yalnız yerelde yapıldı ve commit edilmedi. Kilit dosyasındaki kısıt içi dört
  yükseltme alındı. Backend 1010 test geçti (55 skip: SQL bağlantısı ve Gemini
  canlı sözleşmesi yok), Flutter 875 test yeşil; format ve analyze temiz. **Aşamanın kalan tek işi Pixel 8 toplu kabul turudur**
- **31 Ağustos 2026: Aşama 06'dan devredilen toplu kabul turu Pixel 8'de
  koşuldu.** Tur iki kalıcı araç bıraktı — `scripts/New-AcceptanceFixture.ps1`
  (kabul hesabını API üzerinden dolduruyor) ve `scripts/new-sample-documents.py`
  (yedi sentetik fiş/fatura/dekont ve bir banka ekstresi CSV'si). **İki kusur
  bulundu ve ikisi de düzeltildi:** kart detay ekranı yazma sonucunu (hatayı da
  başarıyı da) hiç söylemiyordu — reddedilen bir ödeme sessizce kayboluyordu; ve
  fişten okunan KDV "henüz ödemedim" yolunda düşüyordu, oysa `Obligation`
  ADR 0016'nın KDV taşıyan beş kaydından biri. İkisi de teste bağlandı ve
  düzeltmeden sonra cihazda yeniden denendi. Flutter tarafında 878 test geçiyor.
  Kabul turunda çıkan bir yerleşim işi (`Kasa` sekmesinde iki yüzen düğmenin
  çakışması) `docs/backlog.md` madde 12 olarak Aşama 06.2'ye bırakıldı
- **1 Eylül 2026: Aşama 06.1 kapandı, sonraki aşama açılmadı.** 06.2 (Arayüz
  düzeni) `Planlandı` kalıyor; kapsamını `research/rakip-arayuz-ve-akis/`
  altındaki rakip arayüz/akış araştırması besliyor (ayrı oturumda yürüyor,
  uygulama koduna dokunmuyor). Araştırma bitince kullanıcı 06.2'yi açar.
  **Şu an hiçbir aşama Aktif değil; bu süre boyunca kod değişmez**
- **2 Eylül 2026: Aşama 06.2 dar bir yerel web deneme checkpoint'iyle açıldı.**
  Flutter'ın resmî `web/` platform kabuğu eklendi; web yerelde
  `http://localhost:5284`, Android emulator `http://10.0.2.2:5284` varsayılanını
  kullanıyor. API yalnız Development'ta yapılandırılmış
  `http://localhost:65087` origin'ine CORS izni veriyor; izinli ve izinsiz
  preflight yolları integration testiyle korunuyor. Responsive web düzeni,
  bildirim, kamera, yayın ve ayrı API bu checkpoint'in kapsamında değil
- **3–27 Eylül 2026: rakip arayüz/akış araştırması yürüdü, uygulama kodu
  değişmedi.** `research/rakip-arayuz-ve-akis/` altında Belge 1 (arayüz) ve
  Belge 2 (finansal akışlar) tamamlandı; Belge 3'ün (BusinessFinance için
  kararlar) yöntem planı taslak, yazımına başlanmadı. Araştırmanın canlı durumu
  `research/rakip-arayuz-ve-akis/DURUM.md` içindedir
- **27 Eylül 2026: 06.2'ye cloud üzerinde Flutter arayüz denemeleri
  checkpoint'i açıldı.** Belge 3'ten önce `ui-trials` dalında yapılır; tasarımın
  gerektirdiği veri için backend'e ekleme yapılabilir. Kapsamı denemeler
  ilerledikçe aşama belgesine yazılır. İlk madde Claude Design teslim
  paketinin uygulanması; ekran ekran ilerliyor:
  - **Özet**: tipografi DS token'larına eşitlendi, yeni ortak parçalar
    (`AppPageHeader`, `AppIconCapsule`, `AppRow`, `AppStatusTag`,
    `AppCardHead`, `AppTextAction`, `AppDateLeaf`, `AppDetailBlock`,
    `AppSegmentRail`, `AppAvatar`) eklendi, ekran yeniden kuruldu. Backend
    net varlığın iki tarafının toplamını, yoldaki paranın geçiş gününü ve
    planlanan görünümde vadesi gelmemiş ödemelerin toplamını
    (`upcomingOutgoingTotal`) döndürüyor. Ekran görüntüsü düzeneği
    (`test/screenshots/`) ekranı teslim paketindeki çerçeveyle aynı biçimde
    çizip karşılaştırmaya açıyor. Kontroller: Flutter analyze temiz, 879 test
    geçti; backend Release build 0 uyarı, format temiz, Domain/Application/Api
    testleri geçti. Infrastructure'daki 10 fiş görüntü testi cloud ortamında
    `libSkiaSharp` yerel kütüphanesi yüklenemediği için düşüyor; değişiklik
    öncesi kodda da aynı sonuç alındı (ortam kaynaklı)
  - **Bütçeler**: geri oklu başlık ve `+`, doluluğa göre dizilmiş kartlar,
    durum kapsülü (`Aşıldı` / `Limite yakın` / `Limit içinde`), limit
    düzenleme ve silme harcama panelinin altında. 880 Flutter testi geçti
  - **İşlemler + detay**: arama alanı (backend'de feed sorgusunun `search`
    filtresi, 100 karakter sınırı), `Borçlar` çipi, planlananlar şeridi,
    güne göre gruplu ve başlığı sabit akış, yeni ayrıntı paneli. İptal
    edilmiş tutar artık işaretsiz yazılıyor (DS). Kontroller: 881 Flutter
    testi, backend Application 325 test geçti; SQL arama testi yerelde
    koşacak (cloud'da SQL yok)
  - **İşlem ekle paneli**: üç renkli kutucuk, belgeden oku, diğer listesi;
    seçenek adları tasarıma göre kısaldı
  - **Kasa**: sekmeler kalktı, tek akış (kasa seçici rayı → bugünün sayım
    kartı → POS tahsilatları → son sayımlar). Sayım paneli `Toplamı yaz |
    Banknotla say`, Türkçe binlik ayırıcı ve tam aritmetikli canlı fark
    önizlemesi taşıyor; POS detayı yeni panelde. Backend: `today` cevabına son
    sayım ve bugünkü nakit giriş/çıkış eklendi; sayım anındaki beklenen tutar
    `ExpectedAtCount` olarak saklanıyor (`AddCashCountExpectedSnapshot`,
    nullable, backfill yok, yedek v9 taşımıyor). Kontroller: 888 Flutter testi,
    backend Domain/Application/Api geçti; Infrastructure'da yalnız ortam
    kaynaklı 10 SkiaSharp testi düşüyor
  - **Diğer**: hesap kartı (baş harf, e-posta, doğrulanmamış adres rozeti) ve
    dört grup — Para ve hesaplar, Planlama, Vergi ve muhasebe (yalnız
    işletme), Ayarlar. `Hesabım` liste satırından karta taşındı; kişisel
    profilde `Kasa` Para ve hesaplar altında. 888 Flutter testi geçti
  - **Hesabım**: geri oklu tam ekran; doğrulama uyarısı kimlik kartının
    içinde, `Tercihler` altında `İşletmem var`, oturumlarda sayaç, göreli
    zaman ve `Diğerlerini kapat` (var olan tekil uçla sırayla), ayrı
    `Çıkış yap` düğmesi, silmeden önce yedek kapısı. Büyük yazıda bölüm
    başlığının yan eylemi alta iniyor. 891 Flutter testi geçti
  - **Yerel doğrulama ve ilk cihaz düzeltmeleri (28 Eylül 2026)**: migration
    geliştirme ve `BusinessFinanceApiSqlTests` veritabanlarına uygulandı; SQL
    dahil bütün backend testleri yerelde ilk kez koştu ve SkiaSharp testleri
    geçti. Buluttan kalan tek kırık: gelişmiş raporun sorgu bütçesi 69'du,
    net varlığın sıradaki geçiş günü sabit bir `MIN` sorgusu ekliyor → 70.
    Pixel 8 karşılaştırmasından üç düzeltme: `İşlem ekle > POS tahsilatı`
    formundan vazgeçen kullanıcı geldiği ekrana dönüyor ve ayrı sayfa olarak
    açılan `Kasa` geri ok taşıyor (alt çubuksuz ekranda kalıyordu); şahsi
    tarafın adı yönünden bağımsız olarak `Şahsi net` (tasarım kararı, bulut
    oturumu eski `Şahsi çekim` kuralını korumuştu); `Yeme-içme` kategorisi
    nötr ikona düşüyordu, yemek ikonunu alıyor. Yerel sentetik veride eski
    sayımların `ExpectedAtCount` değeri kayıtlı düzeltme kaydından geri
    çıkarıldı (kod değişmedi; alan hâlâ backfill'siz). Kontroller: backend
    SQL dahil geçti (Domain 311, Application 325, Api 235, Infrastructure 203
    + 2 canlı test atlandı), format temiz; Flutter analyze temiz, 895 test
  - **Bütünsel düzenleme kararları (28 Eylül 2026, kod değişmedi)**: Kasa/POS ve
    vergi temaları araştırılıp kullanıcı kararıyla kapandı (`research/YOL-HARITASI.md`,
    `research/kasa-pos-gun-sonu/KAPANIS.md`, `research/vergi/YENI-YAKLASIM.md`).
    **Veri kaybettiren karar (kullanıcı onayı):** muhasebeci paketi, KDV alanları ve
    indirilebilirlik kaldırılacak; girilmiş KDV/indirilebilirlik verisi silinebilir —
    yerel veri sentetik. Uygulamadan önce kararlar temiz bir oturumda denetlenecek;
    ADR, PRD ve aşama belgeleri denetimden sonra yazılacak
- **29 Eylül 2026: karar denetimi yapıldı, karar belgeleri yazıldı, Aşama 06.3
  açıldı (kod değişmedi, commit atılmadı).** Denetim `research/DENETIM-2026-09-29.md`
  ve dış kaynak ekinde; sonuçları `research/kasa-pos-gun-sonu/KAPANIS.md`
  (KP1–KP22) ve `research/vergi/YENI-YAKLASIM.md` §6.6'ya işlendi. Kullanıcı
  muhasebeci paketinin **tamamen** kaldırılmasına karar verdi (ürün bütçe
  uygulamasıdır, ön muhasebe değildir). Yazılanlar: **ADR 0018** (vergi bir nakit
  planıdır) ve **ADR 0019** (gün sonu, POS tanımı, yatış, kartla tahsil) —
  ikisi de kullanıcı onayıyla **kabul edildi** (29 Eylül 2026); ADR 0005, 0015 ve 0016'ya
  yönlendirme notları; PRD, `AGENTS.md`, `CLAUDE.md`, `PROJECT-ROADMAP.md`.
  Kullanıcı kararıyla ADR'ler artık **iki katmanlı** (bağlayıcı "İlkeler" +
  değişebilir "Başlangıç tasarımı"); `AGENTS.md`'ye "Kararlardan sapma" kuralı,
  aşama belgelerine "Sapmalar" tablosu eklendi.
  **Aşama 06.3 — Bütünsel düzenleme Aktif, 06.2 Beklemede** (kullanıcı kararı).
  Dal `ui-trials`'ta kalıyor; bir bulut oturumu açıldığında `main`'e alınıp yeni
  dal açılacak
  - **06.3 Grup 1 — kesin hatalar (29 Eylül 2026, tamamlandı; emülatör
    kabulü kullanıcıyla yapıldı)**: Kasa her bakiye değişiminde yenileniyor
    (Kasa/POS controller'ları `cash` hedefini hiç dinlemiyordu; hesapları
    yükselten her olay artık `cash`'i de yükseltiyor); POS kaydı iptal
    edilebiliyor ve yanlış "hesaba geçti" geri alınabiliyor (iki yeni `DELETE`
    ucu, sahiplik denetiminde); sayımdan sonra değişen kasa "oturdu" demiyor
    (`today.changeSinceCount`); içe aktarımda çifte sayım notu, ipucu ve satır
    başına "Atla"; boş tarih alanında üst üste binen etiket, "quarterly" ve
    yanıltıcı "Sonraki" düzeldi. Kontroller: backend SQL dahil geçti (Domain
    313, Application 325, Api 237, Infrastructure 203 + 2 canlı test atlandı),
    build 0 uyarı, format temiz; Flutter analyze temiz, 907 test geçti (19 ekran
    görüntüsü testi atlandı), format temiz, debug APK derlendi. Pixel 8
    denemesinde (T1b, T2, T6, CSV, plan satırı) sayım kartının anlatımı
    kullanıcıyla yeniden kuruldu: bugünkü sayım `Son sayımlar`da da görünüyor,
    durum `Sonradan kayıt girildi`, değişim `Uygulamaya göre`nin altında kısa
    açıklama ve tek cümlelik yönlendirme. Son koşum: Flutter 909 test geçti
  - **06.3 Grup 2 — KDV, indirilebilirlik ve muhasebeci paketi kalktı
    (29 Eylül 2026, tamamlandı; emülatör kabulü kullanıcıyla yapıldı)**: ADR 0018
    İ2'nin uygulaması. Beş kayıttan KDV, gider kayıtlarından ve kategoriden
    indirilebilirlik, muhasebeci paketinin iki ucu ve ekranı kaldırıldı.
    **Veri kaybettiren migration** `RemoveVatAndTaxDeductibility` (yukarıdaki 28
    Eylül kullanıcı onayı): on beş kolon ve on beş `CK_*` kısıtı düşüyor,
    kısıtlar önce; dolu veritabanında yükseltme testi geçti. Yedek şeması v11
    (KDV'siz), v10 reddediliyor. Fiş okuma KDV'yi forma yazmıyor; tutar yalnız
    toplam denetiminde. Formlarda KDV bölümü ve indirilebilirlik anahtarı yok;
    `Diğer`deki grup `Vergi` adını aldı. Kontroller: backend SQL dahil geçti
    (Domain 292, Application 308, Api 220, Infrastructure 202 + 2 canlı test
    atlandı), build 0 uyarı, format temiz; Flutter analyze temiz, 895 test
    geçti (19 ekran görüntüsü testi atlandı), format temiz, debug APK derlendi.
    Migration yerel geliştirme veritabanına uygulandı
  - **06.3 Grup 3 — Vergi takibi (1 Ekim 2026, tamamlandı; emülatör denemesini
    kullanıcı yaptı)**: ADR 0018'in uygulaması. Tekrarlayan plan vergi türü,
    ayın günü ve "seçilen aylarda" ritmi taşıyor; vergi planında tutar ve
    kaynak boş olabiliyor; kalem "kapatıldı" durumunu ve kapatan ödemeyi
    taşıyor; kategoride vergi işareti var. `AddTaxPlans` migration'ı veri
    kaybettirmiyor, dolu veritabanında yükseltme testi geçti. Yeni uçlar:
    vergi okuması, tanım ayrıntısı, toplu tanımlama, "Ödedim" (ödeme günü +
    hesap/kart), "tutar belli oldu", geri alma, toplu vergi ödemesi (istek
    kimliğiyle idempotent) ve Ödenenler. Vergide kapsam kaynağın etiketine
    bakmıyor (ADR 0018 İ9, kullanıcı kararıyla güncellendi). Flutter'da
    `Vergi takvimi` kalktı, yerine **Vergi takibi** geldi: ilk kullanım,
    Bekleyenler / Vergilerim / Ödenenler (son beş, hepsi ay başlıklarıyla
    `Tümü`nde), "Ödedim", "Tutarı gir", "Vergi ödemesi ekle", tanım formu ve
    ayrıntısı. Emülatör turunda kullanıcının bildirdikleri düzeltildi: tutar
    alanının ortalanması, "Tutarı gir"in kaleme geri dönmesi, panellerin ekranı
    kaplaması ve kapatılamaması, geri alma onayının tasarımdaki kayıt kartına
    geçmesi, `Sil`in kırmızı kalması. Tasarımla karşılaştırma için
    `test/screenshots/taxes_screenshot_test` eklendi. Vergi menüsü kişisel
    profilde gizli kalıyor (kullanıcı kararı, 1 Ekim). Kontroller: backend SQL
    dahil geçti (Domain 307, Application 327, Api 240, Infrastructure 206 + 2
    canlı test atlandı), build 0 uyarı, format temiz; Flutter analyze temiz,
    919 test geçti (33 ekran görüntüsü testi atlandı), format temiz, debug APK
    derlendi
  - **06.3 Grup 4 — POS (1 Ekim 2026, tamamlandı; emülatör denemesini
    kullanıcı yaptı)**: ADR 0019 T4'ün uygulaması. Kullanıcı POS'unu bir kez
    ekliyor (`POS'larım`): ad, paranın geçeceği banka hesabı, satış kategorisi,
    komisyon oranı ve kategorisi, geçiş günü, iş günü seçeneği; yemek kartı da
    bir POS. Tahsilat formu POS seçiliyken yalnız tutarı ve günü soruyor;
    komisyon, hesaba geçecek net ve beklenen gün sunucunun önizlemesinden
    geliyor. İş günü seçeneğiyle beklenen gün hafta sonuna düşmüyor. Yıldızla
    seçilen **ana POS** formda seçili geliyor. Tahsilatı olan POS silinemiyor,
    pasife alınıyor. `AddPosDefinitions` (yeni tablo + tahsilata nullable bağ)
    ve `AddPosDefinitionDefault` (nullable → backfill → zorunlu) migration'ları
    veri kaybettirmiyor; yerel geliştirme veritabanına uygulandı. Yedek v11
    `posDefinitions` taşıyor; önceki v11 yedekleri reddediliyor. Emülatör
    turunda bulunan bir eski hata da kapandı: POS formları hesap ve kategori
    seçeneklerini bir kez okuyup saklıyordu, artık her açılışta okuyor.
    Kullanıcı kararları: POS işletmesi olmayan kullanıcı için ayrıca
    tasarlanmaz; arayüzde "tanım" kelimesi geçmez; yeni ekranların tasarımı
    Kasa bittikten sonra yapılır. Kontroller: backend SQL dahil geçti (Domain
    322, Application 327, Api 248, Infrastructure 208 + 2 canlı test atlandı),
    build 0 uyarı, format temiz; Flutter analyze temiz, 938 test geçti (37
    ekran görüntüsü testi atlandı), format temiz, debug APK derlendi
  - **06.3 Grup 5, teslim 1/3 — POS yatışı (2 Ekim 2026; emülatörde denendi
    ve commit'lendi)**:
    ADR 0019 T5'in uygulaması. Para hesaba artık yalnız bir **yatışla**
    geçiyor: kullanıcı yoldaki tahsilatları toplu seçip bankanın gerçekten
    yatırdığı tutarı ve günü yazıyor (`Hesaba geçenleri işaretle`). Eksik
    yatan kısım POS'un komisyon kategorisine kesinti gideri olarak yazılıyor;
    beklenenden fazla tutar reddediliyor. Yatış geri alınabiliyor (tahsilatlar
    yola dönüyor, kesinti iptal oluyor, kayıt kalıyor); yatışa bağlı tahsilat
    önce yatış geri alınmadan iptal edilemiyor. `/api/v1/pos-deposits` altında
    dört uç; `POST`/`DELETE /api/v1/pos-settlements/{id}/transfer` kalktı ve
    birleşik akışta `pos-transfer` yerini `pos-deposit`'e bıraktı (**sözleşme
    kırılması**, tek tüketici kendi istemcimiz; kullanıcı onayı bekliyor).
    `AddPosDeposits` migration'ı veri kaybettirmiyor: mevcut her "hesaba
    geçti" bir yatışa taşınıyor, geçip iptal edilmiş eski tahsilat iptal
    edilmiş bir yatışa dönüşüyor; dolu veritabanında yükseltme testi geçti,
    API SQL test veritabanına ve yerel geliştirme veritabanına uygulandı.
    Yedek v11 `posDeposits` taşıyor; Grup 4'te alınmış v11 yedekleri
    reddediliyor. **Emülatör turunda (2 Ekim) kullanıcının bildirdikleri
    aynı gün yapıldı:** İşlemler aynı günün kayıtlarını artık giriş sırasına
    göre diziyor (`AddEntryTimestamps`: yedi tabloya nullable giriş anı,
    backfill yok; sunucu yazar); komisyon ve kesinti ayrı satır olmaktan
    çıkıp satışın ve yatışın tutarının altına ve ayrıntısına girdi
    (`pos-commission` akış türü kalktı); para taşıyan satırın başlığı hesap
    adına düşmüyor; işlem ayrıntısından `Köken` kalktı ve `Bakiye` (işlem
    sonrası) geldi; yatış ayrıntısı ekranı kaplayan "yükleniyor" penceresi
    açmıyor ve diğer ayrıntıların diliyle çiziliyor; bakiyenin rengi paranın
    yönünü söylüyor (giren yeşil, çıkan kırmızı, POS satışında mavi: para
    yolda). Kontroller (son koşum): backend SQL dahil geçti (Domain 329,
    Application 329, Api 257, Infrastructure 217 + 2 canlı test atlandı),
    build 0 uyarı, format temiz; Flutter analyze temiz, 995 test geçti (44
    ekran görüntüsü testi atlandı), format temiz, debug APK derlendi. İki
    migration da yerel geliştirme veritabanına uygulandı. Kullanıcı
    emülatörde denedi ve commit'i onayladı
  - **İşlem ayrıntısında cari, kalan borç ve kalan limit (2 Ekim 2026)**:
    işlem sonrası bakiyenin yanına, hareketin değiştirdiği diğer sayılar
    geldi — cari kayıtta kişinin açık bakiyesi, borç açılışı ve taksidinde
    anlaşmanın kalanı, kart harcaması ve ödemesinde kalan limit. Var olan
    `/balances` okumasına eklendi; yeni uç ve migration yok. Kalan limit
    kartın bugünkü limitiyle hesaplanır (limitin geçmişi tutulmuyor;
    kullanıcı kabul etti). Kullanıcı kararları: nakit hesabın eksiye düşmesi
    engellenmez ve uyarı eklenmez; eski kayıtlarda bu satırlar gösterilmez.
    Kontroller: backend SQL dahil (Domain 329, Application 329, Api 258,
    Infrastructure 218 + 2 canlı test atlandı), Flutter 999 test (47 ekran
    görüntüsü testi atlandı), debug APK derlendi. Emülatörde henüz denenmedi
  - **06.3 Grup 5, teslim 2/3 — Gün sonu (4 Ekim 2026'da yazıldı ve
    emülatörde denendi; 5 Ekim 2026'da commit'lendi ve push edildi)**:
    ADR 0019 T1–T2'nin uygulaması. Kullanıcı günün nakit ve kartlı satışını
    tek panelden giriyor; nakit kasaya bir gelir, her POS'un kartlı satışı
    bir POS tahsilatı oluyor ve o gün tek tek girilmiş kayıtlar düşülüyor
    (aynı satış iki kez gelir sayılmıyor). `DayClose` tutar taşımayan bir
    kimlik (kullanıcı kararı G1); `DayCloseCountedRecords` gün sonunun
    **saydığı** kayıtların tutarsız bağı: sayılan kayıt yeniden listelenmiyor
    ve tek başına iptal edilemiyor, geri almada serbest kalıyor. Gün başına
    tek gün sonu, ikincisi açıkça "ek"; geri alma bir bütün; ekran tek gün
    sonunu değil **günü** gösteriyor. `/api/v1/day-closes` altında altı uç;
    hesap tek yerde (`DayClosePlan`), istemci tutar hesaplamıyor. İki
    migration (`AddDayCloses`, `AddDayCloseCountedRecords`) yalnız nullable
    kolon ve yeni tablo ekliyor, veri kaybettirmiyor; yerel geliştirme ve API
    SQL test veritabanlarına uygulandı. Yedek v11 `dayCloses` taşıyor.
    Kararlar ve sapmalar aşama belgesinde (G1–G4, B1–B5, Sapmalar 4 Ekim)
  - **Sayılmış POS tahsilatında iptal düğmesi (5 Ekim 2026)**: gün sonunda
    sayılmış bir POS tahsilatının Kasa'daki ayrıntısı `Kaydı iptal et`
    sunuyor, dokununca sunucu `pos_settlements.day_close_counted` ile
    reddediyordu. `GET /api/v1/pos-settlements` cevabı artık
    `countedInDayCloseId` taşıyor (ek alan, sözleşme kırılmıyor; bağ
    owner-scoped okunuyor, migration yok) ve ayrıntı düğme yerine "Gün
    sonunda sayıldı. İptal için gün sonunu geri alın." diyor. Kontroller:
    backend SQL dahil geçti (Domain 340, Application 331, Api 267,
    Infrastructure 223 + 2 canlı test atlandı), build 0 uyarı, format temiz;
    Flutter analyze ve format temiz, 1033 test geçti (55 ekran görüntüsü
    testi atlandı). Kullanıcı emülatörde denedi ve onayladı; debug APK bu koşumda
    derlenmedi
  - **06.3 Grup 5, teslim 3/3 — kartla tahsil (5 Ekim 2026, bulut oturumu;
    gerçek SQL ve emülatör denemesi kullanıcıda)**: ADR 0019 T5'in kartla
    tahsil kısmı. Müşteri veresiye borcunu ya da tek seferlik alacağı POS'tan
    kartla ödeyince cari (alacak) o gün brüt tutarla kapanır, gelir ikinci kez
    yazılmaz, komisyon tahsil günü gider olur; para yolda bekler ve hesaba
    satışlarla aynı yatışla, net olarak geçer. Kayıt `PosSettlement`'ın ikinci
    türüdür (`Kind = Collection`); cari tahsilat ve yükümlülük kapanışı ona
    bağlanır. Flutter: tahsilat formunda ve alacak kapatma panelinde
    `Nakit / hesaba · Kartla (POS)` rayı; Kasa POS listesi, yatış ayrıntısı,
    İşlemler ve gün sonu listesi tahsili kişi adıyla ve satıştan ayrı gösterir.
    Kullanıcı kararları K1–K4 ve K8–K9 öneriyle, K6 B ile; K5 yön A, tasarımı
    bekliyor (aşama belgesi). `GET /api/v1/pos-settlements` satırında tahsil
    türünde kategori boş (onaylı sözleşme değişikliği). **Migration
    `AddCardCollections`** veri kaybettirmez (tür nullable → satış olarak
    backfill → zorunlu; kategori ve kapsam nullable; iki bağ kolonu); bulut
    oturumunda yerel veritabanlarına uygulanmamıştı, aynı gün yerelde uygulandı
    (bir sonraki madde). Kontroller (bulut): backend build 0
    uyarı, format temiz; Domain 342, Application 331, Api 270 (+2 SQL testi
    atlandı), Infrastructure 167 (+59 SQL testi atlandı) — **SQL testleri
    koşmadı, başarı sayılmaz**; LINQ'in SQL'e çevrilmesi `ToQueryString` ile
    kontrol edildi. Flutter analyze ve format temiz, 1042 test geçti (55 ekran
    görüntüsü testi atlandı); debug APK derlenmedi (bulutta Android SDK yok)
  - **06.3 Grup 5, teslim 3/3 — yerel doğrulama ve kasa maddeleri (5 Ekim
    2026; emülatör denemesi kullanıcıda, teslim sonunda toplu)**: bulutta
    yazılan kartla tahsil yerelde doğrulandı — `AddCardCollections` API SQL
    test veritabanına ve yerel geliştirme veritabanına sorunsuz uygulandı
    (kategori kolonunun FK ve indeks altındayken nullable'a çevrilmesi ek adım
    istemedi), SQL dahil bütün testler geçti. Aynı oturumda teslimin kalan beş
    kararı uygulandı: **K5** Özet'in Net varlık kartındaki `Yolda` satırı
    dokunulabilir oldu (Kasa'yı açar), alt yazısı `Kartla gelecek`, beklenen
    günü geçmişse `gün · Gecikti` yazıyor (kullanıcı kararı; Yaklaşanlar'a POS
    girmedi, KP18'den sapma); **K6** önceki sayımın kaydedilmemiş farkı sayım
    kartında bilgi satırı (`previousUnrecordedDifference`,
    `differenceSameAsPrevious`; fark bölünmüyor); **K7** eksik farkta sebep
    (`Gider · Kendime aldım · Bilmiyorum`; adjustment isteğinde isteğe bağlı
    `description`); **K8** işletme profilinde `Şahsi` etiketli nakit hesap
    Kasa'da gizli; **K9** `Kendime aldım` (şahsi hesaba aktarım = transfer,
    ya da `Şahsi` gider; yeni kayıt türü, uç ve migration yok). Sözleşmeye
    yalnız ekleme yapıldı; migration yok. Kontroller: backend SQL dahil geçti
    (Domain 342, Application 331, Api 274, Infrastructure 224 + 2 canlı test
    atlandı), build 0 uyarı, format temiz; Flutter analyze ve format temiz,
    1054 test geçti (60 ekran görüntüsü testi atlandı), debug APK derlendi.
    Emülatörde henüz denenmedi
  - **06.3 Grup 5, teslim 3/3 — emülatör turu ve kapanış (5–6 Ekim 2026)**:
    kullanıcı emülatörde on adımı denedi. Bulunanlar düzeltildi: Özet'teki
    `Yolda` satırı Kasa'yı POS bölümüne kaydırılmış açıyor; POS listesinde
    yoldakiler beklenen güne göre (günü geçen üstte) diziliyor. **K10**
    uygulandı: `Bilmiyorum` kategori sormuyor, kayıt standart `Kasa farkı`
    gider kategorisine yazılıyor (adjustment isteğinde `unknownReason`; iki
    varsayılan sette de var, eski hesapta ilk kullanımda açılır). **K11
    (ara hâl, kullanıcı kararı 6 Ekim 2026):** Kasa'daki `POS tahsilatları`
    bölümü yalnız yoldakileri (en çok 5), `Son yatış` satırını ve `Tüm
    tahsilatlar` kapısını gösteriyor; hesaba geçenler ayrı sayfada. Bölüm ve
    sayfa Grup 8'in liste sistemiyle **yeniden tasarlanacak**; çizilen diğer
    varyantların kodu o karara kadar duruyor. Sözleşmeye yalnız ekleme
    yapıldı; migration yok. Kontroller (6 Ekim): backend SQL dahil geçti
    (Domain 342, Application 331, Api 274, Infrastructure 224 + 2 canlı test
    atlandı), build 0 uyarı, format temiz; Flutter analyze ve format temiz,
    1056 test geçti (102 ekran görüntüsü ve çizim testi atlandı)
  - **06.3 Grup 8 zemini — para tarafı: güvence senaryosu ve iki kesin hata
    (6 Ekim 2026)**: kapsam sorularından yola çıkılarak rapor, bütçe, bakiye,
    akış ve kapsamın yazıldığı yollar koddan okundu; bulgular ve plan aşama
    belgesinde (Grup 8 "0 · Zemin"). **Güvence senaryosu** yazıldı: her kayıt
    türünden iki kapsamda birer örnek içeren tek veri kümesinde, aynı sayıyı
    hesaplayan yolların birbirini tuttuğu doğrulanıyor (`MoneyFoundation_*`,
    üç SQL testi). Bakiye, kart borcu, cari ve yoldaki para bütün yollarda
    tuttu. **İki hata düzeltildi:** (1) Bütçeler listesi tek seferlik borcu,
    POS komisyonunu ve borç faizini, bütçe sapması faizi saymıyordu — bütçenin
    harcaması artık raporda o kategorinin o kapsamdaki gideridir (kullanıcı
    kararı); (2) nakit akışı eğilimi borç açılışını ve borç faizini kapsamla
    süzmüyordu. Sözleşme ve şema değişmedi. Kontroller: backend SQL dahil
    geçti (Domain 342, Application 331, Api 274, Infrastructure 227 + 2 canlı
    test atlandı), build 0 uyarı, format temiz. Sırada: gelir/gider
    kalemlerinin ve hesap hareketlerinin tek listeye alınması (davranış
    değiştirmeyen yeniden düzenleme)
  - **06.3 Grup 8 zemini — gelir/gider kalemleri tek listede (6 Ekim 2026)**:
    tanıyan sekiz kaynak `RecognizedItems` içinde bir kez tanımlandı
    (`UNION ALL`); aylık raporun toplamı, kapsam kırılımı ve kategori dağılımı,
    dönem karşılaştırması, nakit akışı eğilimi, Bütçeler listesi ve bütçe
    sapması onu gruplu tek sorguyla okuyor. **Davranış değişmedi**; güvence
    senaryosu ve sayıları elle sabitleyen mevcut rapor testleri aynı sonucu
    veriyor. Gelişmiş raporun sorgu sayısı 72'den 37'ye indi. Uygulamada
    çağrılmayan ve kuralı eksik anlatan bellek içi
    `MonthlyBudget.CalculateProgress` yedi testiyle birlikte kaldırıldı.
    Sözleşme ve şema değişmedi. Kontroller: backend SQL dahil geçti (Domain
    335, Application 331, Api 274, Infrastructure 227 + 2 canlı test atlandı),
    build 0 uyarı, format temiz. Sırada: hesap hareketlerinin tek listeye
    alınması
  - **06.3 Grup 8 zemini — hesap hareketleri tek listede (6 Ekim 2026)**:
    bakiyeyi değiştiren dokuz para yolu `AccountMovements` içinde bir kez
    tanımlandı (`UNION ALL`: hesap, gün, giriş anı, işaretli tutar). Hesabın
    bakiyesi, işlem sonrası bakiye, aylık ve gelişmiş rapordaki hesap
    bakiyeleri ve Kasa'nın günlük giren/çıkanı onu okuyor; dört kopya ve
    kartla tahsil süzgecinin üç tekrarı kalktı. **Davranış değişmedi.**
    Gelişmiş raporun sorgu sayısı 37'den 29'a indi; rapor deposu 1.479
    satırdan 580 satıra indi. Sözleşme ve şema değişmedi. Kontroller: backend
    SQL dahil geçti (Domain 335, Application 331, Api 274, Infrastructure 227
    + 2 canlı test atlandı), build 0 uyarı, format temiz. Kart borcu, cari
    bakiye ve yoldaki para güvence testinde bütün yollarda tutuyor; onlara
    dokunulmadı. Sırada: kapsamın yazılma ve süzülme kuralları (seçenekli
    karar)
  - **06.3 Grup 8 zemini — taraf kuralı, kasa farkı ve kişi adı (8 Ekim
    2026)**: ADR 0020 kabul edildi ve çekirdeğin ilk üç adımı uygulandı
    (sunucu kuralı, kategori seti ve kategorinin tarafı, formlar). Aynı gün
    cihaz denemesinde bulunan hatalar düzeltildi: (1) **kasa farkı yalnız
    güncel sayıma yazılır** — sayımdan sonra kasaya kayıt girildiyse istek
    `cash_counts.recount_required` döner ve kart yalnız `Yeniden say` gösterir
    (sonradan girilen 200 liralık satış 100 liralık eksiği 300 yazdırıyordu);
    (2) **kişi adının tekliği** uygulamanın hesapladığı anahtara taşındı
    (migration `AddCounterpartyNameKey`; Türkçe İ/i, I/ı farkıyla aynı kişi
    iki kez açılabiliyordu; eski kişiler birleştirilmedi); (3) belgedeki
    satıcı kişilerle hoşgörülü ama dar bir kuralla eşleşiyor; (4) fatura
    okutulduktan sonra formdan geri dönüş "ödedim mi?" sorusuna dönüyor.
    Kontroller: backend SQL dahil geçti (Domain 355, Application 389, Api
    292, Infrastructure 238 + 2 canlı test atlandı), build 0 uyarı, format
    temiz; Flutter 1.078 test, analyze ve format temiz. Yedek şeması
    değişmedi. Commit `40f0fb9`
  - **06.3 Grup 8 zemini — kasa kararının kalanı, KS2–KS4 (8 Ekim 2026)**:
    fark panelindeki `Kendime aldım` sayımın açıklaması oldu (fark kaydı
    isteğinde `tookForMyself`; sunucu aktarımı ya da şahsi gideri sayıma
    bağlayarak yazar; sayım bir aktarımla da açıklanabilir, migration
    `AddCashCountTransferAdjustment`, yedek v11'e bir alan); fark için yazılan
    kayıt iptal edilirse sayım yeniden açılmaz (`adjustmentStatus:
    cancelled`); önceki sayımın farkı geçmiş bilgisi olarak yazar. Kontroller:
    backend SQL dahil geçti (Domain 356, Application 389, Api 298,
    Infrastructure 241 + 2 canlı test atlandı), build 0 uyarı, format temiz;
    Flutter 1.084 test, analyze ve format temiz. Kasa kararları gerçek API
    üzerinde dokuz senaryoda denendi. **Sırada:** cari adımı (kişiye bağlı
    yükümlülüğün cari bakiyeden çıkması), sonra çekirdeğin cihaz kabulü
  - **06.3 Grup 8 zemini — cari adımı, C3–C6 (9 Ekim 2026)**: kişiye bağlı
    yükümlülük cari bakiyeden çıktı (kişinin bakiyesi ve gecikmiş tutarı,
    işlem sonrası açık bakiye, yükümlülük ile kapanışının ayrıntısı); aynı
    borç artık hem cari ödemeyle hem kendi kapanışıyla iki kez ödenemiyor.
    Okuma kuralıdır: şema, migration ve yedek değişmedi. Kişinin cevabı açık
    yükümlülüklerin toplamını iki ayrı alanda bilgi olarak taşır; kişinin
    sayfasında düğmesiz `Bekleyen faturalar` bloğu çizilir. Profil cevabı
    `hasCounterpartyLedger` taşır; `Cari hesap` menüsü işletmesi olana ve cari
    hareketi olana görünür (ön ayar, kilit değil). Kontroller: backend SQL
    dahil geçti (Domain 356, Application 389, Api 300, Infrastructure 241 + 2
    canlı test atlandı), build 0 uyarı, format temiz; Flutter 1.091 test,
    analyze ve format temiz. Gerçek API üzerinde sentetik hesaplarla on sekiz
    denetim geçti (`documentation/tests.md`). Kullanıcı cihazda görmedi.
    Aynı gün bir düzeltme: fatura tekrar uyarısı yükümlülükleri de arıyor
    (aynı fatura "henüz ödemedim" yolundan iki kez uyarısız yazılabiliyordu);
    yeni gerçek SQL testi geçti. Sonra iki iş daha: **yükümlülük iptal edilebilir** (kapanışı
    ve kartla tahsilde yoldaki POS kaydıyla birlikte; yatış ve gün sonu
    kilitleri; `Yükümlülükler` ekranında ve İşlemler ayrıntısında) ve **fazla
    tahsilat kişinin kartında borcumuz olarak yazılıyor**. Kasada günü
    sayımdan önce olan kaydın sayımı eskitmemesi önerisi kullanıcı tarafından
    reddedildi (kod değişmedi). Günün sonundaki kontroller: backend SQL dahil
    geçti (Domain 356, Application 389, Api 302, Infrastructure 242 + 2 canlı
    test atlandı), build 0 uyarı, format temiz; Flutter 1.099 test, analyze ve
    format temiz. Gerçek API denemeleri `documentation/tests.md` sonunda.
    Cari kartı kullanıcının geri bildirimiyle yeniden kuruldu (eski kısa
    satırlar, `Net - Borcunuz` / `Net - Alacağınız`, sunucudan iki ekran
    tutarı); sonrasında Application 398, Api 302 ve Flutter 1.100 geçti,
    Domain ve Infrastructure yinelenmedi. **Üç hata gerçek API'de doğrulandı
    ve düzeltildi:** (1) sunucu kaydın gününü UTC günüyle karşılaştırıyordu;
    gece 00:00–03:00 arası bugünün tarihiyle kasa sayımı, gün sonu, POS
    tahsilatı, yatış, yükümlülük, kapanışı ve hedef katkısı reddediliyordu.
    Yedi denetim `LocalDay` ile bir gün pay tanıyor; kasa kartı bugünü cihazın
    günüyle soruyor. (2) İşlemler'deki iptal onayı yükümlülükte ödemenin de
    iptal olacağını söylüyor. (3) Kapanışı yatışa ya da gün sonuna bağlı
    yükümlülükte akış `canCancel` yanlış dönüyor. Son kontroller
    `documentation/tests.md` sonunda
    Kasadaki açık karar kapandı: kullanıcı KS1'de **A**'yı seçti (kod
    değişmedi). Buraya kadarki işler `156c81e` olarak tek commit'te.
  - **06.3 — ad tekliği tek kural (9–10 Ekim 2026; `8628467`)**: kişi,
    hesap, kredi kartı, kategori ve POS aynı kuralı kullanır (`NameKeys`,
    kolon `NameKey`): anahtarda yalnız harfler ve rakamlar kalır; harf
    büyüklüğü, boşluk ve noktalama ad farkı değildir, Türkçe harf başka
    harftir (kullanıcı kararı: üç satırda da öneri). POS ilk kez teklik
    kazandı (`pos_definitions.duplicate_name`). Migration `AddNameKeys` yerel
    veritabanına ve API testlerinin veritabanına uygulandı; eski aynı adlı
    kayıtlar birleştirilmedi (bir kart, iki kişi ayrı anahtar aldı). Yedek
    şeması değişmedi. Karar tablosunun her satırı gerçek API'de denendi (22
    denetim). Kontroller: backend SQL dahil geçti (Domain 393, Application
    398, Api 305, Infrastructure 246 + 2 canlı test atlandı), build 0 uyarı,
    format temiz; Flutter 1.103 test, analyze ve format temiz.
    **10 Ekim 2026, cihaz turu:** kullanıcı `ziraatvadesiz` hesabını denedi;
    sunucu doğru reddetti ama hesap formu cümleyi yazmadı ve arkadaki liste
    hata ekranına döndü (kategoride 8 Ekim'de düzeltilen hatanın aynısı).
    Düzeltildi: form açık kalır ve cümleyi yazar, reddedilen kayıt ya da silme
    listeyi bozmaz; kişilerde ret artık `Son bilinen bakiye` rozetini
    çıkarmaz. Kart ve kişi formu da artık rette kapanmaz (kullanıcı: "sayfayı
    kapatıp uyarıyı üstte vermesi kötü"); beş form cümleyi simgeli ortak
    kutuyla yazar (`AppFormError`; kullanıcı cihazda denedi: "şu an daha iyi
    duruyor"; çizim `tasarim-onizleme/ad-reddi/`). Sunucu değişmedi. Ad tekliği kullanıcının
    çalışan API'sinde yeniden denendi (29 denetim). Flutter 1.108 test, analyze
    ve format temiz.
    Kullanıcı yükümlülük ve cari hesap denemelerinde sorun görmedi; iptal
    paneli ve onayların tasarımı Claude Design turuna kaldı.
    **Sırada:** `research/DEVIR-2026-10-09.md` §6'daki sıra; vadeli cari
    satışın Planlananlar'a eklenmesi ve Planlananlar süzgeçleri kategori ve
    hesap sayfalarından sonra (kullanıcı kararı, 10 Ekim 2026)
  - **06.3 — gün sonunda vadeli satış ve tahsilat (10 Ekim 2026; sunucu
    ve cevap modeli `f041286`'da, panel teslimi aşağıda)**: kullanıcı G1–G4 ve G6'yı
    onayladı (karar tablosu ve Tablo 1–8 aşama belgesinde, Grup 5'in sonu; üç
    dış göz turu `research/DIS-GOZ-2026-10-10-*.md`). Toplamdan nakit ya da
    kart hesaplanmaz; o günün veresiye satışı ve alacak faturası listededir;
    vadeli satış ve nakit tahsilat hazır cevapsız gelir; satışı da tahsilatı
    da dahil edilen grupta **ortak tutar** sorulur ve saklanır
    (`DayCloseCountedOverlap`, migration `AddDayCloseOverlaps`; iki
    veritabanına uygulandı). Yedek v11'e isteğe bağlı `overlaps` eklendi.
    Kabul testleri önce yazıldı. Kontroller: backend gerçek SQL ile Domain
    393, Application 398, Api 315, Infrastructure 248 (+2 canlı test atlanır),
    build 0 uyarı, format temiz; Flutter analyze ve format temiz (Flutter
    kodu değişmedi). **İkinci oturum (aynı gün):** kullanıcı G5 çizimlerini
    reddetti, paneli Claude Design tasarlıyor (Brif 4). Tasarıma bağlı olmayan
    kısım yazıldı: sunucu panelin toplamayacağı sayıları verir (kaydın giriş
    anı, düşülenin dökümü, ortak tutar grubunda üç cevabın sonucu ve grubun
    türü); Flutter modeli yeni sözleşmede; cevaplar `DayCloseAnswers` içinde;
    hata cümleleri; gün ekranında tür alt yazısı ve ortak tutar satırı. Model
    boş başlıklı kaydı reddediyordu, düzeltildi. Kontroller: backend gerçek
    SQL ile Domain 393, Application 398, Api 317, Infrastructure 248 (+2 canlı
    test atlanır), build 0 uyarı, format temiz; Flutter 1120 (124 atlanır),
    analyze ve format temiz. **Sırada:** Claude Design teslimi gelince panel;
    sonra tam kontroller ve commit. Sunucu ve uygulama birlikte güncellenir
  - **06.3 — gün sonu paneli teslimi (10 Ekim 2026; `f041286`'dan sonraki
    commit, `gun-sonu-panel` dalından `ui-trials` ve `main`'e birleştirildi)**: kullanıcı isteğiyle `ui-trials` son
    commit'i `f041286`'dan yeni dal açıldı. Yalnız Flutter paneli ve ilgili
    belgeler değişti; backend ve API yeniden başlatılmadı. Panel teslim
    README'sine göre yazıldı: `Nakit tutarı`, seçimsiz toplu cevap rayı,
    üç hâlli kayıtlar, kendi satırlarının altında kişi/fatura sorusu,
    sunucunun sayılarıyla dökümlü `Yazılacak`, cevapsızken açıklama ve kapalı
    kaydet, toplam farkının doğal Türkçe cümlesi. Para alanları mevcut
    Türkçe biçimleyiciyle ve kayıpsız dört ondalıkla gider. `DayCloseAnswers`
    değişmedi; liste yenilemesinde eski soru cevabının görsel seçimi de
    temizlenir, kalan kayıt cevapları korunur. Yeni paket, token veya renk
    yok. Sekiz teslim hâli gerçek panelden çizilip karşılaştırıldı;
    görüntüler `tasarim-onizleme/gun-sonu-panel/` altında Git dışıdır.
    Çizilmemiş hâller ve teslimdeki ayrımlar
    `research/DIS-GOZ-2026-10-10-gun-sonu-panel-teslim-karsilastirmasi.md`
    içinde. **Kontroller:** Flutter analyze temiz; `dart format
    --set-exit-if-changed lib test` 338 dosyada 0 değişiklik; tam Flutter
    **1135 test geçti, 129 görüntü testi atlandı**; gün sonu dosyası **54
    test**, etkin görüntü koşusu **13/13** (sekiz panel ve beş korunmuş
    ayrıntı/Kasa karesi); Android debug APK derlendi. Uzun ad ve 375 dp
    genişlikte 2.0× yazı, açık/koyu tema erişilebilirlik kapıları geçti.
    **İnceleme ve kullanıcı kararları (aynı gün):** kareler teslimle
    karşılaştırıldı; soru bloğunun altındaki açıklama cümlesi yerine
    `Kayıtlı sayılan` sütun başlığı, işaretli satır yokken çizgi yok, tutar
    satırın ortasında, kısmi alan binlik ayırıcılı. Kullanıcı kararıyla soru
    bloğunda kişinin adı ve satırda saat yazılmaz (`createdAtUtc`
    sözleşmeden ve modelden kalktı); panel 16 dp yan boşlukla açılır
    (`AppFormSheet.horizontalPadding`; öbür formlar 24 dp, deneme
    niteliğinde) ve kural ile soru cümleleri harf aralıksızdır, böylece
    teslimdeki gibi tek satıra sığar. Gün ekranı panelle aynı kelimeleri
    kullanır (`Tahsilat`, `Kartla`). Son kontroller: backend gerçek SQL ile
    Domain 393, Application 398, Api 317, Infrastructure 248 (+2 atlanır),
    build 0 uyarı, format temiz; Flutter 1135 (129 atlanır), analyze ve
    format temiz; debug APK derlendi. Cihaz kabulü yapılmadı: sentetik
    deneme verisi ve adımlar `research/DEVIR-2026-10-11.md` §3'te. Push
    kullanıcıda.
  - **06.3 — kayıt ileri güne yazılmaz; sunucunun günü Türkiye günü (12 Ekim
    2026; `ui-trials`)**: kategori özeti
    araştırmasında çıkan bulgu gerçek API'de doğrulandı (ileri tarihli gider
    bugünkü bakiyeyi düşürüyordu). Kararlar `stages/06.3-butunsel-duzenleme.md`
    İT1–İT9; üç dış göz turu `research/DIS-GOZ-2026-10-12-gelecek-tarihli-*.md`.
    **Sunucu:** gün `LocalDay.Today` ile Türkiye saatinden okunur (9 Ekim'deki
    bir günlük pay kalktı; "bugün"ü UTC'den okuyan on dokuz yer tek kurala
    bağlandı); kayıt üreten on yol ve banka ekstresinin üç adımı ileri günü
    reddeder; tekrarlayanın kalem kimliğiyle gelen ucundaki açık kapandı;
    günü gelmemiş kart taksidi gerçekleşmez; vadesi gelmemiş kalemde sıra
    atlama sunucunun istediği açık onayla yazılır (İT10). Şema, migration ve yedek
    değişmedi; eski ileri tarihli kayıtlar ve geri yükleme etkilenmez.
    **Uygulama:** olmuş kayıt formlarında takvim bugünde biter; `Gerçekleştir`
    vadesi gelmemiş tekrarlayan satırda da çıkar ve günü soran paneli açar
    (`realize_day_sheet.dart`; iki listede aynı panel); sıra atlanırsa
    `Önceki kalem bekliyor` onayı; günü gelmemiş kart taksidinde düğme yok;
    sekiz yeni hata cümlesi. Bu oturumun ilk işi olan
    işlem adı düzeltmesi (`Borç taksidi ödemesi`, `Alacak taksidi tahsilatı`)
    aynı çalışma ağacındadır. **Kontroller:** backend gerçek SQL ile Domain
    395, Application 399, Api 325, Infrastructure 248 (+2 canlı test atlanır),
    build 0 uyarı, format temiz; Flutter 1142 (129 görüntü testi atlanır),
    analyze ve format temiz; debug APK derlendi. Yeni
    kural geçici bir yerel Release API'de gerçek SQL ve sentetik kullanıcıyla
    26 istekle, sıra onayı ayrıca 9 adımla denendi; hepsi beklendiği gibi. Cihaz kabulü yapılmadı; kullanıcının çalışan Debug
    API'si eski kodu taşır ve yeniden başlatılana kadar yeni kuralı uygulamaz.
    Kategori özeti ve hesap sayfası kararları (KÖ1–KÖ14, KH1–KH9) ve iki brif
    (`design/brifler/05`, `06`) da bu oturumda yazıldı; kodları yazılmadı
  - **06.3 — biten planın son kalemi (13 Ekim 2026; `ui-trials`)**: yukarıdaki iş gerçek API'de yeniden denendi
    (geçici Release örneği, 68 denetim; ileri gün reddi, erken ödeme, sıra
    onayı, kart taksidi ve sunucunun günü beklendiği gibi). Kontrolde **eski
    bir hata** çıktı: tekrar sınırına ya da bitiş tarihine ulaşan planın son
    kalemi üretildiği an plan pasif sayılıyor, kalem listelerden düşüyor ve
    `recurring.schedule_inactive` ile reddediliyordu; İT9'un "tek seferlik
    ileri ödeme sınırı 1 olan planla yazılır" yolu hiç çalışmıyordu.
    **Düzeltme:** "pasif plan para üretmez" yalnız kullanıcının duraklattığı
    plana uygulanır (`RecurringTransaction.IsPaused`; gerçekleştirme denetimi,
    kalem listesi, planlanan görünüm ve kalem üretimi). Bir okuma kuralıdır:
    şema, yedek ve yazılmış kayıt değişmedi, eski takılmış kalemler
    kendiliğinden geri gelir. Ödeme günü denetimi sıra onayının önüne alındı.
    **Uygulama:** Tekrarlayanlar'da son kalemi bekleyen plan çalışan planların
    arasında durur; biten plan `Duraklatıldı` rozeti ve `Sürdür` taşımaz.
    **Kontroller:** backend gerçek SQL ile Domain 396, Application 400, Api
    326, Infrastructure 248 (+2 canlı test atlanır), build 0 uyarı, format
    temiz; düzeltme gerçek API'de beş durumla yeniden denendi. **Aynı gün
    kapanan küçük işler:** onay kutusu hangi kalemin beklediğini yazar (`409`
    cevabı `pendingScheduledDate` ve `pendingCount` taşır;
    `ApplicationError.Details`); yükümlülük, POS tahsilatı ve kasa sayımı
    ileri günü kendi koduyla reddeder (`*.date_in_future`); katlanmış bölüm
    `Duraklatılan ve biten planlar`. Son sayılar ve açık kalanlar
    `research/DEVIR-2026-10-12.md` §9'da
- **06.3 — kategori ve hesap sayfalarının sunucusu (13 Ekim 2026; `kategori-hesap-sayfalari`)**: görevdeki Paket 1–4 yazıldı. Dört kategori rolü, iki kanonik listenin meta verisi, masraflı transfer/önizlemesi, kategori özeti/sayfası/ayları, hesap sayfası/ayları/yolda/toplamları ve ortak parça ayrıntısı. Migration `AddCategoryRolesAndTransferFees` veri kaybettirmez; yalnız SQL test hedefi yükseltildi. Yedek v12 yazar ve v11'i okur. Özet'in mevcut kategori dilimlerine sunucu payı ve çubuk oranı eklendi. Son katman koşuları Domain 402, Application 400, API 327, Infrastructure 254 (+2 canlı test atlanır); ardından ilgili rapor/sayfa koşusu 36 test geçti. Release build 0 uyarı, format temiz. Güncel kod ayrı Release örneğinde 5291 loopback portunda brif 5/6 ile 64 denetimi geçti. 5284'e dokunulmadı. **Flutter bu checkpoint'te henüz yazılmadı**; sıradaki görev Paket 5–7'dir. Ayrıntı teslim raporundadır.
- Zincir: 01 kapsam boyutu → 02 cari → 03 yükümlülük/vade → 04 kasa/POS →
  05 vergi/muhasebeci → 06 hesap/kalan işler → 06.1 güvenlik taraması (kapandı) →
  06.2 arayüz düzeni (beklemede) → **06.3 bütünsel düzenleme (aktif)** →
  (gerekirse 06.x) → 07 bulut (`PROJECT-ROADMAP.md`)

- **06.3 — kategori ve hesap sayfaları Flutter teslimi ve sunucu hatası (13 Ekim 2026; `kategori-hesap-sayfalari`)**: Paket 5–7 tamamlandı; typed repo/controller, kategori özeti/kategori/hesap/Yolda, Hesaplar, ayrı transfer sayfası, Diğer menüsü ve ortak satır/menü/ay seçici/ayrıntı bağlandı. Transfer masrafı dekonttan forma gelir; eski transfer kopyaları kaldırıldı. Parça kendi gerçek kapsamını taşır. Kullanıcının 5284 API'sinde geliştirme hedefinin bekleyen `AddCategoryRolesAndTransferFees` migration'ı gerçek 500 ile doğrulandı; incelenmiş veri kaybettirmeyen yükseltmeden sonra aynı istek ve diğer sayfa uçları 200 döndü. API durdurulmadı, veri sıfırlanmadı. Son kontroller: backend gerçek SQL ile **1384 geçti** (Domain 402, Application 400, API 327, Infrastructure 255), 2 canlı test atlandı, build 0 uyarı/hata ve format temiz; Flutter analyze ve format temiz (354 dosya, 0 değişiklik), **1164 geçti / 180 görüntü-çizim testi atlandı**, yeni teslimin etkin görüntü koşusu **51/51**, debug APK başarılı; ayrı Release API'de **78 denetim** geçti. Görev yedi paket olarak teslim edildi; yol günlüğü ve ek düzeltmeler `research/TESLIM-2026-10-13-kategori-hesap-sayfalari.md`. Kullanıcı dosyaları korundu, push/merge yapılmadı. **Sırada cihaz kabulü**: bu oturumda ADB cihaz göstermedi; emülatör/gerçek cihaz/canlı ekran okuyucu turu yapılmadı. Aşama 06.3 Aktif kalır.

- **06.3 — kategori ve hesap sayfalarının tasarım düzeltmesi ve para tarafı incelemesi (13–14 Ekim 2026; `kategori-hesap-sayfalari`)**: Yeni sayfalar teslimin kaynak ölçülerine çekildi (yan boşluk 16 dp, harf aralıksız; 51 kare yan yana karşılaştırıldı); Hesaplar kullanıcının HS1e tasarımıyla yeniden kuruldu ve `GET /api/v1/accounts/overview` cevabına `cashShare`, `bankShare`, `inactiveShare` eklendi (ekleme, migration yok). Kullanıcı kararları (14 Ekim): kartlı satışın parası kategori sayfasında günüyle ayrı durum satırında; hesap ay seçicisinde ilk kayıttan önceki aylar seçilebilir ama çubuksuz (₺100.000 açılışlı kasanın bütün ayları dolu görünüyordu); hesap `Tür` menüsü sabit sırada, grubun içinde ada göre; eksi işareti `-` kalır; yeni tasarlanan her ekran 16 dp ve harf aralıksız kurulur. Codex'in para tarafı satır satır okundu (migration sırası, yedek v12/v11, iki kanonik liste, masrafın iptal kilidi, sahiplik): ürün hatası yok; elle değiştirilmiş yedekte masrafı transferinden ayrışan kaydı kabul eden geri yükleme boşluğu kapatıldı (`restore.invalid_backup`). Rapor `research/DIS-GOZ-2026-10-14-para-tarafi-kod-incelemesi.md`. Kasa sayımı uç testleri gece 00:00–03:00 arasında UTC gününü okuyordu; `LocalDay.Today`'e çevrildi. İki commit'in tarihi 12 Ekim'e çekildi (kullanıcı isteği; push edilmemişti, içerik aynı): `3ac8157`, `2012c91`; üstündeki üç commit yeniden kuruldu (`2d8083e`, `3bbc863`, `97bce47`) ve belgelerdeki kimlikler güncellendi. Kontroller: backend gerçek SQL ile **1388 geçti** (Domain 402, Application 400, API 327, Infrastructure 259), 2 canlı test atlandı, build 0 uyarı/hata, format temiz; Flutter analyze temiz, format 358 dosya 0 değişiklik, **1170 geçti / 180 görüntü testi atlandı**, debug APK derlendi ve emülatöre kuruldu. Denenmeyenler: koyu tema ve büyük yazıda kareler gözle karşılaştırılmadı; emülatörde transfer kaydedilmedi; TalkBack denenmedi. İşlem ayrıntısı paneli kareye çekilmedi (kullanıcı kararı); yalnız etiketler (`Yatması beklenen`, `Kesinti kategorisi`, `Beklenen gün`), işaretli masraf ve geniş zamanlı alt notlar değişti, büyük yazıda satırın değeri etiketin altına iner. Aşama 06.3 Aktif kalır.

- **06.3 — fatura tekrar uyarısı cari kayıtları da arar ve cari yapı çalışması (14 Ekim 2026; `kategori-hesap-sayfalari`; commit 15 Ekim tarihli, kullanıcı isteği)**: Kategori/hesap işi üç commit'le kapandı (`497ab6f`, `dca56d4`, `e38d12d`). Cari, borç/alacak ve yükümlülük sayfalarının yapısı için iki karar taslağı yazıldı (`research/cari-borc-alacak/YAPI-ONERISI-2026-10-14.md`, ikinci sürümü dış göz raporuna göre `YAPI-ONERISI-2-2026-10-14.md`; rapor `research/DIS-GOZ-2026-10-14-cari-borc-alacak-yapisi.md`). **Karar verilmedi**; kullanıcı ikinci sürümü inceliyor. Kullanıcı kararı: `Yükümlülükler` bölümü kalkacak (yalnız bölüm mü, model birleşmesi de mi, sorulacak). Dış gözün B1 bulgusu yapı kararlarından önce düzeltildi: kamerayla okunan fatura cariye zaten yazılmış vadeli alımı görmüyordu ve "henüz ödemedim" ile aynı alım ikinci borç ve ikinci gider olabiliyordu. `EfReceiptDuplicateLookup` gelir/gider niyetinde cari borçlandırmaları da arar (gün ve tutar birebir, yön niyeti izler, iptal edilmiş sayılmaz, ad `CounterpartyNameMatcher` ile hoşgörülü); uyarıda `cari hesap kaydı` yazar (`ReceiptDuplicateKind.CounterpartyCharge`), engel değildir. Sözleşmeye ekleme; migration yok; Flutter değişmedi. Yeni gerçek SQL testi düzeltmesiz kırıldı, düzeltmeyle geçti. Kontroller: backend gerçek SQL ile **1389 geçti** (Domain 402, Application 400, API 327, Infrastructure 260), 2 canlı test atlandı, build 0 uyarı/hata, format temiz. Denenmeyen: fotoğraftan uyarıya uçtan uca (canlı belge okuma sağlayıcısı ister). Aşama 06.3 Aktif kalır.

- **06.3 — cari/borç/alacak kararları ve dalga 0 (16 Ekim 2026; `kategori-hesap-sayfalari`)**: Cari, yükümlülük ve borç/alacak yapısının kararları kullanıcıyla panolar üzerinden kapandı (tur-4 01–29; iki dış göz: Codex ve Claude). Kararlar aşama belgesinde Grup 8 "Cari, borç ve alacak — kararlar" (CB1–CB26); karar kapısı **ADR 0021** (kabul edildi; yükümlülük ve borç planı tek borçtur, borç kendi ödemeleriyle kapanır). Sıradaki iş dalga 1: model birleşmesi, ekran değişmeden. **Dalga 0 uygulandı:** (1) `POST /api/v1/counterparties/{id}/payments` isteğe bağlı `clientRequestId` alır; tahsilat kimliği ondan ve kullanıcıdan türetilir (`RequestScopedId`), aynı kimlik ilk kaydı döner, eşzamanlı ikinci istek birincil anahtara çarpıp ilkini okur, başka kişiye kullanılan kimlik 400. Flutter'da tahsilat/ödeme formu kaydı içinden yazar, hata durumunda açık kalır ve yeniden gönderim aynı kimliği taşır. (2) İade fişinde kısmi iade: eski harcama formun açılışında değil kaydında iptal edilir (backlog 16a); form bırakılınca hiçbir şey değişmez, iptal reddedilirse gider yazılmaz, gider yazılamazsa form açık kalır. İadenin parasının günü ve hesabı (16b) dalga 3'te. Sözleşmeye ekleme; migration yok. Kontroller: backend gerçek SQL ile **1391 geçti** (Domain 402, Application 400, API 328, Infrastructure 261), 2 canlı test atlandı, build 0 uyarı/hata, format temiz; Flutter analyze temiz, format temiz, **1174 geçti / 180 görüntü testi atlandı**. Denenmeyen: emülatörde ağ kesintisiyle tahsilat yeniden gönderimi ve iade fişi akışı. Aşama 06.3 Aktif kalır.
- **06.3 — dalga 1: yükümlülük ve borç planı tek borç modelinde (16 Ekim 2026; `kategori-hesap-sayfalari`)**: `Obligation` + `ObligationSettlement` ve `DebtAgreement` + `DebtInstallment` tek modelde birleşti: `Debt` (plan `Single`/`Installments`), `DebtScheduleItem`, `DebtPayment`, `DebtPaymentAllocation`; dört tablo `Debts`, `DebtScheduleItems`, `DebtPayments`, `DebtPaymentAllocations`. Ekran, uçlar, istek/cevap sözleşmeleri, akış türleri ve yedek biçimi (v12) değişmedi; kimlikler korunur (yükümlülük → borç ve tek kalemi, kapanış → ödeme, taksit → kalem ve ödemesi). Okumalar dalga 1'de uyum görünümlerinden (`DebtViews`) okur; dalga 2'de kalkar. Migration `MergeObligationsAndDebtAgreements`: yeni tablolar, kimlikli kopya, eskiler en son düşer; `Down` ters kopya. Kod incelemesinde ve testlerde bulunup düzeltilenler: yeni ödemenin tutar parçası (`Money`) kayda girmiyordu; `InstallmentCount` eşlenmemişti; taksit görünümü boş tahsisi okuyordu; kart tahsilatı kaydı izlenen her ödemeyi yeni sayıyordu; kullanıcı silme eski görünümlerden siliyordu; iki birleşik akış satırında metin para birimi sayıya çevriliyordu. Kanıt: golden karşılaştırma (~50 okuma birleşmeden önceki referansla birebir), eski kodla alınmış v12 yedeğin geri yüklenmesi (20 okuma aynı), kalıcı migration testi; migration SQL test hedefi `BusinessFinanceApiSqlTests`'e uygulandı ve içindeki 103 yükümlülük / 50 kapanış / 97 plan / 407 taksidin sağlama toplamları önce ve sonra aynı çıktı. Kontroller: backend gerçek SQL ile **1394 geçti** (Domain 402, Application 400, API 330, Infrastructure 262), 2 canlı test atlandı, build 0 uyarı/hata, format temiz; Flutter analyze temiz, **1174 geçti / 180 görüntü testi atlandı**. Geliştirme veritabanı `BusinessFinance` kullanıcı onayıyla yükseltildi; 40 yükümlülük / 22 kapanış / 13 plan / 37 taksidin sağlama toplamları önce ve sonra aynı. Yeni kodla 5284 API'si ve cihazda deneme henüz yapılmadı. Aşama 06.3 Aktif kalır.
- **06.3 — dalga 2a: borcun kapanış modeli (16 Ekim 2026; `kategori-hesap-sayfalari`)**: Dalga 2 başladı; ekran tasarımı için brif yazıldı (`design/brifler/07-borc-ve-alacaklar.md`), sunucu kolu ilerliyor. Bu adım domain ve şemadır, uç ve ekran değişmedi: plan `Plan yok`; kısmi ödeme en eski açık kalemden başlar ve kalanı aşamaz; faizli borç tam taksitle ödenir; borç kredi kartıyla ödenebilir; indirim (para hareketi yok); ödemeyi geri alma; plan değişikliği (eski plana yapılmış ödeme geri alınınca yeni planın ilk açık taksidine eklenir); uygulamadan önceki borç işareti; eşzamanlı yazmayı durduran `Revision`. Migration `AddDebtPartialPaymentsAndPlans` kolonları kalıcı DEFAULT bırakmadan ekler; `Down` eski şemaya sığmayan kayıt varsa durur. SQL test hedefine uygulandı (250 eski ödeme `Kind = 1`). Sapmalar tablosunda dört satır; **faizli borcun planı değişmez** (kullanıcı kararı A, 16 Ekim 2026). Kontroller: backend gerçek SQL ile **1405 geçti** (Domain 413, Application 400, API 330, Infrastructure 262), 2 canlı test atlandı, build 0 uyarı/hata, format temiz; golden ve eski yedek testleri geçiyor. Geliştirme veritabanı bu adımla henüz yükseltilmedi. Sırada 2b (okumalar yeni modele) ve 2c (uçlar, yedek v13).
- **06.3 — dalga 2b: okumalar borcun kapanışlarından (16 Ekim 2026; `kategori-hesap-sayfalari`)**: Okumalar artık "taksit başına tek ödeme" varsaymıyor. İki görünüm: ödeme satırları (her kapanış tek satır, hesabı ya da kartı ve faiz payıyla) ve açık kalemler (geçerli plandaki kalemin açık tutarı ve anaparası). Hesap hareketleri, faiz geliri/gideri, İşlemler'deki taksit ödemesi satırı ve işlem sonrası bakiye, planlananlar, net varlık, kişinin bekleyen faturaları ve yükümlülük listesi bunlardan okuyor; fatura açık mı sorusu artık "kalan sıfırdan büyük mü". İndirim gideri fatura gününde azaltır; kartla ödeme hesabı oynatmaz, kart borcunu artırır. Ekran ve sözleşme değişmedi; kart ekstresi ve net varlıktaki kart borcu 2c'de. Kontroller: backend gerçek SQL ile **1406 geçti** (Domain 413, Application 400, API 330, Infrastructure 263), 2 canlı test atlandı, build 0 uyarı/hata, format temiz; golden ve eski yedek testleri birebir; gelişmiş raporun sorgu bütçesi korunuyor.
- **06.3 — dalga 2c: borç uçları, borç ve alacak listesi, cari indirim ve devir, yedek v13 (16 Ekim 2026; `kategori-hesap-sayfalari`)**: Sunucu kolu bitti; 2b ile tek commit. Borç kendi uçlarıyla kapanır: ayrıntı, ödeme (hesap, kredi kartı ya da POS), indirim, geri alma, plan değişikliği ve iptal; `POST /api/v1/debts` geriye uyumlu genişledi (her plan, kişi isteğe bağlı, devir, peşin ödeme, istek kimliği). Yeni liste `GET /api/v1/debt-book` (gecikmiş · yaklaşan · vadesiz; borçlar ve kişilerin carileri ayrı satır; toplamlar sunucudan) ve `…/closed`. Cari gecikmesi artık ödemeyi en eski alıma yazar (ADR 0021 T8); cari alıma indirim ve kişinin devreden bakiyesi eklendi (migration `AddCounterpartyDiscountsAndOpeningBalances`, DEFAULT bırakmaz, `Down` veri varsa durur). Kartla ödenen borç ekstrede, net varlıktaki kart borcunda ve akışta (yeni tür olmadan, kart kaynağıyla) görünür. Yedek **v13** borcu durumuyla taşır, v11–v12 okunur; cari CSV devri ve indirimi yazar. Yol üstünde bulunup düzeltilenler: kişisiz borç akıştan ve planlananlardan inner join yüzünden düşüyordu; devredilmiş fatura borcu yükümlülük görünümünde SQL'de patlardı (kategori zorunlu okunuyordu); devredilmiş borcun açılışı akışta gider gibi görünecekti; eski yedek dışa aktarması kartla ödemede ve plansız borçta çökerdi. Sözleşme `documentation/debt-api-contract.md`; Sapmalar tablosuna beş satır; biri kullanıcı onaylı: akıştaki fatura, kayıtlı alım/satış ve cari alım satırı indirim düşülmüş bedeli yazar, indirim `discountAmount` alanıyla gelir ve istemci onu tutarın altında yazacak. İnceleme turunda (17 Ekim) v13 testine POS'la tahsil edilmiş (duran ve geri alınmış) borç eklendi; InMemory ve gerçek SQL geçti. Kontroller: backend gerçek SQL ile **1421 geçti** (Domain 414, Application 400, API 343, Infrastructure 264), 2 canlı test atlandı, build 0 uyarı/hata, format temiz; `discountAmount` eklendikten sonra API 343/343 ve Infrastructure 264/264 yeniden geçti; golden ve eski v12 yedek testleri birebir; Flutter analyze temiz, **1174 geçti / 180 görüntü testi atlandı**. Sırada Flutter adımı (Claude Design teslimiyle); eski uçlar o commit'te kalkar.
- **06.3 — borç ve alacak ekranlarının tasarım kararları (17–23 Ekim 2026; `kategori-hesap-sayfalari`; kod değişmedi)**: 17 Ekim'de kapsam sadeleştirildi (dış göz raporu; 28 Ekim'den beri `design/borc-ve-alacaklar/arsiv/CODEX-GECMIS.md` içinde; panolar tur-5 01–13): `Borçtan düş` en çok iki seçenek (`İndirim veya iade` · `Alacağı sil` / `Borç silindi`), faizli borçta `Erken kapat`, sıradan giderin iadesi, takip sorusu yalnız cari hareketi olan kişide, Kişiler görünümü herkesi gösterir; mahsup, iade alacağı ve fazla ödeme düğmeleri çıktı. Brif 07 Claude Design'a verildi; ilk teslim 23 Ekim'de incelendi ve kullanıcı kararlarıyla brife 🔁 olarak işlendi (panolar tur-6 14–17): listede türün ikonu ve yönün rengi, tutar işaretsiz; Kişiler'e `Hepsi · İşletme · Şahsi` (borcun tarafını süzer); her işlem satırı ortak ayrıntı panelini açar (kişinin ve borcun sayfası dahil), ok yalnız sayfa açan satırda; panelde `Kişi` ve `Borç ›` satırı, borcun kalanı önce → sonra, tek düğme sonucunu söyler, açılış panelinde düğme yok; 17 Ekim olaylarının İşlemler'deki satırları (sunucuda iki yeni tür: iade, alacak/borç silindi; erken kapatma borç ödemesi + işaret); arayüzde `Karşı taraf` yerine `Kişi`. Dalga 3 sunucu kodu ve Flutter adımı tasarım bitince başlar (kullanıcı kararı, 23 Ekim); ayrıntı `research/DEVIR-2026-10-23.md`. Aşama 06.3 Aktif kalır.
- **06.3 — kategori özetinde geçen ay ve son altı ay (27 Ekim 2026; `kategori-hesap-sayfalari`; commit 26 Ekim tarihli, kullanıcı isteği)**: Claude Design S5 uygulandı. Özet kartı geçen aya göre sunucunun yüzdesini yazar (`↑ Geçen aydan %60 fazla` / `↓ … az`, renksiz; `Geçen ay kayıt yok`, `Geçen ayla aynı`, %1'in altında `Geçen ayla neredeyse aynı`) ve sağda son altı ayın çubuklarını çizer. Kategori satırı tam genişlik pay çizgisi ve ucunda yüzdeyle; `Pay` kelimesi kalktı. Kategori sayfasının kartı da aynı; `Hesap / kart`, `Kişi` ya da kapsam kategoriyi daraltıyorsa tek alt satır `Kategorinin tamamı ₺…`. Sunucu: `CategorySummary`'ye `previousChange` ve `recentMonths` (yalnız ekleme; sözleşme `documentation/category-account-pages-api-contract.md`). Kontroller: backend gerçek SQL ile **1421 geçti**, Flutter analyze + format temiz.
- **06.3 — ortak hesap seçici, beyaz form alanları ve formdan hesap ekleme (27–28 Ekim 2026; `kategori-hesap-sayfalari`; commit 27 Ekim tarihli, kullanıcı isteği)**: Claude Design hesap seçici teslimi (`design/hesap-secici-handoff/`, brif 08) uygulandı. Ortak `AppAccountField` ve satır bilgisini tek yerden veren `AccountDirectory`; Gelir/Gider ekle, transfer, kart ödemesi, taksit, plan, vergi, fatura kapatma, cari, hedef, borç, POS, gün sonu, `Kendime aldım`, ekstre eşleme ve eski İşlemler bağlandı. POS alanı aynı bileşende (`Elle gir · POS seçmeden`). Özet · Hesap bakiyeleri Nakit/Banka gruplarıyla tek kart; sunucu `accountBalances` satırına `isActive` ve `defaultScope` ekledi (yalnız ekleme). Bütün form alanları teslimin renginde (beyaz zemin, `borderStrong` kenar). Formdaki `Hesap ekle` ekleme formunu doğrudan açar (`/more/accounts/new`), kaydedince forma dönülür ve yeni hesap seçili gelir. Yol üstünde bulunan hata: GoRouter üstüne sayfa açılıp kapanınca alttaki sayfa yeniden kuruluyor, Gelir/Gider ekle ve Yükümlülükler yeni ve yüklenmemiş bir denetleyiciye geçiyordu; ikisi de ilk denetleyiciyi tutar. POS tahsilatı paneli teslimin ölçülerinde; tarih alanı `28 Ekim 2026` yazar. Sapmalar tablosunda 27–28 Ekim satırları. Kontroller: Flutter analyze + format temiz, **1182 geçti / 187 görüntü testi atlandı**; backend gerçek SQL ile **1421 geçti** (Domain 414, Application 400, API 343, Infrastructure 264), 2 canlı test atlandı. Kullanıcı emülatörde denedi. Sırada kategori seçici (`design/kategori-pos-handoff/INCELEME.md`), sonra borç/alacak.
- **06.3 — kategori seçici, birinci parça (28 Ekim 2026; `kategori-hesap-sayfalari`)**: Claude Design kategori seçici + POS tahsilatı teslimi (`design/kategori-pos-handoff/`, karar listesi `INCELEME.md` D1–D7) Gelir/Gider ekle ve POS tahsilatında uygulandı. Ortak `AppCategoryField`: değer kategori + kapsam çifti; menü formun içinde açılır, alan başa kayar; 8'den fazla kategoride arama ve sunucudan `Son kullanılanlar`; gruplar İşletme · Şahsi · İşletme veya şahsi; iki kapsama açık kategoride kapsam menüde seçilir, formdaki kapsam çipi kalktı ve hesabın kapsamı ön değer değil (D5); `+ "…" ekle` kategori formunu ad ve türle dolu açar, forma döner (D4); kapsamı sabit ekranlar ve kapsamı görmeyen kullanıcı için düz liste; dışarı dokunmak kapatır. Alttan açılan panelde gövde alan + menü kadar boylanır (kullanıcı kararı; boy ayarı emülatör turunda). Kategori simgeleri addan (`categoryIcon`). Sunucu: `GET /api/v1/categories/recent?type=` (`RecognizedItems` üstünden, kaydın parçaları sayılmaz; yalnız ekleme). POS paneli: tek satır açıklama, `Satış kategorisi` tutarın üstünde, komisyon `AppChoiceSegments` (40 dp, kullanıcı kararı), 16 dp ve harf aralıksız. Bütün formlarda alan adı 16, kenara kayan ad 12 ve soluk; tarih değeri 16; değer–ok arası 6. Sapmalar tablosunda 28 Ekim satırları. Kontroller: Flutter analyze + format temiz, **1194 geçti / 201 görüntü testi atlandı**; backend gerçek SQL ile **1428 geçti** (Domain 414, Application 400, API 349, Infrastructure 265), 2 canlı test atlandı. Kullanıcı emülatörde denedi. Sırada ikinci parça: kalan 15 kategori alanı (`INCELEME.md` §6).
- **06.3 — kategori seçici, ikinci parça (28 Ekim 2026; `kategori-hesap-sayfalari`)**: Kalan kategori alanları ortak seçiciye geçti. Kapsam menüde: bütçe, kart harcaması, taksit planı, tekrarlayan plan, borç/alacak planının kategorili kaynağı (kapsam çipleri kalktı; kartın/hesabın kapsamı ön değer değil, kart formlarındaki ön değer parametreleri silindi). Kapsamı sabit (`FixedScopeCategoryField`): POS tahsilatı, POS ekle, kartla tahsil (komisyon da `AppChoiceSegments`), yatış kesintisi, gün sonu, cari borçlandırma; `Kendime aldım` şahsi. Düz liste: vergi planı/ödemesi, kasa farkı, ekstre eşleme. Değişen paneller 16 dp ve harf aralıksız. Vergi ödemesi görüntü testi (27 Ekim'den beri bozuk) düzeltildi. Kontroller: Flutter analyze + format temiz, **1194 geçti / 201 görüntü testi atlandı**; görüntü testlerinin tamamı ayrıca koşuldu (201 geçti). Sunucu değişmedi. Emülatör kabulü ve panel boyu ayarı kullanıcıda. Sırada borç/alacak teslimi.
- **Aşama dışı — iPhone ile cihaz testi yolu (6 Kasım 2026; `kategori-hesap-sayfalari`; kullanıcı kararı)**: Android cihaz olmadığı için gerçek cihaz testi iPhone'la yapılacak. Flutter'a iOS platformu eklendi (`com.nef.businessFinanceMobile`; kamera, galeri ve yerel ağ izin metinleri). `.github/workflows/ios.yml` macOS sunucusunda imzasız .ipa üretir (mobil kod değişen push'ta ve elle; API adresi girdiden ya da `IOS_API_BASE_URL`'den); kurulum Windows'ta Sideloadly ile. API'ye ev ağını dinleyen `lan` profili ve güvenlik duvarı betiği (`scripts/Set-LanApiFirewall.ps1`, yalnız özel ağ ve yerel alt ağ) eklendi; `AGENTS.md` loopback kuralına ev ağı istisnası yazıldı, SQL loopback'te, tünel yok. Yol üstünde bulunan iOS hatası: veri araçlarındaki dosya seçici (yedek, CSV, ekstre) yalnız uzantı veriyordu, iOS eklentisi Apple tür kimliği istediği için açılmadan hata fırlatırdı; kimlikler eklendi. Bilinen boşluk: `Cihaz kaydet` Android kanalını kullanır, iOS'ta "kaydedilemedi" der (`Paylaş` çalışır). Aynı gün `System.Security.Cryptography.Pkcs` 10.0.13'e sabitlendi (SqlClient'ın getirdiği 9.0.4'te CVE-2026-84008/70162; CI'daki zafiyet adımı düşüyordu). Kontroller: Flutter analyze + format temiz, **1196 geçti / 201 görüntü testi atlandı**; backend build 0 uyarı/hata, format temiz, testler geçti (SQL testleri atlandı). İlk iOS derlemesi GitHub'da geçti (ev ağı adresiyle); kullanıcı .ipa'yı Sideloadly ile iPhone'a kurdu, uygulama ev ağından API'ye bağlanıp giriş ekranını açtı. Laptopa modemde adres ayrıldı (`192.168.1.104`).
- **Aşama dışı — iPhone'da görülen iki dokunma sorunu (7 Kasım 2026; `kategori-hesap-sayfalari`)**: Kullanıcı iPhone'da iki şey gördü. (1) Metin alanının dışına dokunmak klavyeyi kapatmıyordu: Flutter telefonda dokunmada odağı bilerek bırakmaz, Android'de geri tuşu bunu örtüyordu. Uygulama genelinde `EditableTextTapOutsideIntent`/`TapUpOutsideIntent` ezildi (`TapOutsideDismissesKeyboard`, `MaterialApp.builder`): dokunup kaydırmadan bırakmak kapatır, kaydırmak kapatmaz, başka alana dokunmak odağı taşır. (2) Giriş ekranında `Parolamı unuttum` ve `Hesap oluştur` sütunun tam genişliğine yayılmıştı; yazının yanındaki boşluk da düğmeydi. Kayıt ve parola sıfırlama ekranlarındaki aynı üç bağlantıyla birlikte ortalandı; görünüm değişmedi. Testler: dışarı dokunma beş durumda üç mobil platformda (sarmalayıcısız hâlin klavyeyi açık tuttuğu dahil); bağlantının yanı telefon genişliğinde (test eski kodda düştü, yenide geçti). Kontroller: Flutter analyze + format temiz, **1212 geçti / 201 görüntü testi atlandı**. Cihazda ve emülatörde denenmedi (kullanıcı yarın).
- **Aşama 06.4 — Giriş ve kimlik açıldı (7 Kasım 2026; dal `giris-ve-kimlik`, `kategori-hesap-sayfalari`'ndan; kullanıcı kararı)**: 06.3 kapanmadan **Beklemede**'ye alındı. Kapsam: ad ve logo, açılış animasyonu, yeni giriş ve kayıt ekranları (kullanıcı adı, parola tekrarı), Google ile giriş; Apple ile giriş ücretli Apple geliştirici hesabından sonra (iOS'ta ücretsiz Apple ID ile bu yetenek açılmaz; App Store Google'la birlikte Apple'ı ister). Facebook ile giriş olmayacak. Aşama belgesi kullanıcı kararıyla baştan yazılmadı; işler bittikçe işlenecek. Aynı gün: telefondaki "zaman aşımı" API'nin `http` profiliyle (yalnız loopback) açılmasındandı, `lan` profiliyle çözüldü; iki örnek video kare kare incelendi, akış prototipi (`tasarim-onizleme/giris-akisi/`) ve ad/logo brifi (`design/brifler/09-ad-ve-logo.md`) hazırlandı. Kod değişmedi.
- **06.4 · Nomiva adı, ikonu ve yeni giriş akışı (7 Kasım 2026; dal `giris-ve-kimlik`, commit edilmedi)**: Uygulamanın adı **Nomiva**, sloganı "İşin ve cebin tek yerde." (Claude Design teslimi `design/nomiva-handoff/`, kullanıcı onayladı). **Parola tekrarı kalktı** (kullanıcı kararı). Yapılanlar: Android `android:label` ve iOS `CFBundleDisplayName` Nomiva; uygulama ikonu `flutter_launcher_icons` ile üretildi (aracın iOS proje dosyasına yazdığı yanlış ayar geri alındı, Android ön planına eklediği ikinci iç boşluk kaldırıldı); telefonun açılış ekranı ve oturum kontrolü ekranı koyu `#050608`. Giriş, hesap oluşturma, parola sıfırlama ve "Bir adım kaldı" tek ekran oldu (`AuthFlow`): açılış animasyonu yalnız giriş ekranı açılırken oynar (dokununca biter, hareketi azaltmada hiç oynamaz), paneller yatay kayar, düğme beklerken daralır, başarılı girişte Özet'in zemin rengi düğmeden yayılır (indigo değil; kullanıcı kararı). Oturum geçiş bittikten sonra açılır (`AuthController.login` `onVerified`'i bekler). **Kayıt iki adım**: hesap `Devam et`'te açılır ve oturum hemen başlar (önceden giriş ekranına dönülüp parola yeniden yazılıyordu). Figtree yalnız giriş akışında, uygulamanın içinde (SIL OFL; lisans listesine eklendi); Figtree'de ₺ yok. Yeni paketler `flutter_svg` (logo) ve geliştirme için `flutter_launcher_icons`. Tasarımdan iki bilinçli fark: alan 46 değil en az 48 pt (dokunma hedefi kuralı); kullanıcı adı alanı ve Google/Apple düğmeleri sunucu tarafı gelene kadar yok (çalışmayan düğme gösterilmez). Kontroller: `flutter analyze` temiz, `dart format` temiz, tam `flutter test` 1218 geçti / 208 atlandı (ekran görüntüleri) ve tasarım kuralı testinin yakaladığı iki ihlal düzeltildikten sonra o dosya da geçti, `flutter build apk --debug` geçti; ekran görüntüleri iPhone 11 Pro Max çerçevesinde prototiple karşılaştırıldı. Cihazda denenmedi; `integration_test/stage8_smoke_test.dart` yeni akışa göre güncellendi ama koşulmadı. **Aynı akşam kullanıcı emülatörde (Pixel 8) baktı ve sonucu reddetti** ("çok kötü olmuş"): Claude Design karelerine (`design/nomiva-handoff/ekranlar/`) göre konum ve boyut yanlış; iki telefonda da aynı görünmeli. Sebep: tasarım 320 pt genişlikte çizildi ve notlar "yatayda oranla ölçekle" diyor, uygulama ölçüleri pt olarak birebir aldı; 412 dp'lik ekranda her şey ~%22 küçük kaldı. Düzeltme (oranlı ölçek) ve sonraki işler `research/DEVIR-2026-11-07.md`'de. Kullanıcı kararıyla commit atılmadı.
- **06.4 · Giriş ekranları tasarıma oturdu (8 Kasım 2026; dal `giris-ve-kimlik`)**: Ölçüler artık ekrana oranla büyür (`NomivaScale`: genişlik/320 ile yükseklik/700'ün küçüğü, 0,85–1,35; tablet ve yatayda form en büyük telefon genişliğinde ortada). Karşılaştırmada üç Flutter tuzağı bulundu ve düzeldi: yazılar Material 3'ün satır yüksekliğini (1,43) ve harf aralığını (0,25–0,4) miras alıyordu (tasarım 1,2 ve 0); alanın `constraints.minHeight`'ı kutuyu büyütüp dolguyu büyütmüyordu. Kullanıcı kararıyla tasarımdaki her şey ekrana geldi, sunucu tarafı sonra: girişte "E-posta ya da kullanıcı adı", kayıtta kullanıcı adı (yerel doğrulama, sunucuya gitmez), "ya da" ayırıcısı, Google (her yerde) ve Apple (yalnız iPhone) düğmeleri ("henüz hazır değil" der). Ad soyad sorulmaz. Hata cümleleri "siz"li eski hâllerinde; parola kuralı tek satır ("12+ karakter; büyük/küçük harf, rakam, sembol."). Hata zamanlaması yaygın kurala göre: alandan çıkınca ya da gönderince denetlenir, düzelince hemen kalkar, gönderim reddedilince ilk hatalı alana gidilir, panelden ayrılınca hatalar temizlenir (yazılanlar kalır). Açılış: Android 12+ açılış ekranındaki kendiliğinden konan ikon saydam yapıldı (dokununca yalnız siyah büyür); animasyon Slate örneğine göre yeniden zamanlandı (~4,2 sn) ve logo hazır olup ilk kareler çizildikten sonra başlar (ilk kareler pahalıydı, animasyon kare atlıyordu). Teslim klasörleri `design/nomiva-handoff/` altına taşındı. Kontroller: `flutter analyze` ve `dart format` temiz, tam `flutter test` geçti; ekranlar iPhone 15 ve Pixel 8 çerçevesinde teslim kareleriyle yan yana karşılaştırıldı; release derlemesi Pixel 8 emülatöründe kare kare ölçüldü. iPhone denemesi kullanıcı kararıyla giriş işinin tamamı (sunucu dahil) bitince.
- **06.4 · Kenardan çekerek geri dönme (8 Kasım 2026; dal `giris-ve-kimlik`)**: Kullanıcının iPhone bulgusu: sayfadan soldan sağa çekerek çıkılamıyordu, çünkü bütün oturum sayfaları geçişsizdi (`NoTransitionPage`) ve bu hareket yalnız kayarak açılan sayfada var. Artık alt sekmelerin kökleri (Özet, İşlemler, Bütçeler, Diğer) geçişsiz kalır; üstüne açılan her sayfa `MaterialPage`: iPhone'da sağdan kayarak gelir ve soldan çekince kapanır, Android'de kendi geçişi. Testler: iPhone'da kayarak gelme ve soldan çekince kapanma (eski hâlde ikisi de düştü). Kontroller: `flutter analyze` ve `dart format` temiz, tam `flutter test` 1234 geçti / 225 atlandı (ekran görüntüleri). Cihazda denenmedi (iPhone turu giriş işinin sonunda).
- **06.4 · Kullanıcı adı, sunucu ve uygulama (8 Kasım 2026; dal `giris-ve-kimlik`)**: Kayıtta kullanıcı adı alınır, girişte e-posta ya da kullanıcı adı kabul edilir. Kural (kullanıcı kararı): 3–30 karakter; İngilizce harf, rakam, nokta, alt çizgi, tire; büyük-küçük harf farksız, küçük harfle saklanır; Türkçe harf yok (`Usernames`, istemcide `AuthValidation.username`). **Şema değişmedi**: Identity'nin `UserName` kolonu ve benzersiz dizini zaten vardı (bugüne kadar e-postanın kopyasıydı). Veri migration'ı `BackfillUsernamesFromEmail` kullanıcı adı olmayan hesaplara e-postanın `@` öncesinden ad yazar (kullanıcı kararı: bütün hesaplar test hesabı, ad boş kalmasın); kural dışı karakterler atılır, kısa kalana `kullanici`, çakışana sayı eklenir. İlk sürümü SQL'in karakter sınıfında tireyi atıyordu; geliştirme veritabanında görüldü, düzeltildi (her karakter izin listesinde aranır), test tireli ve boşluklu e-postayla genişletildi, migration iki veritabanında geri alınıp yeniden uygulandı (kullanıcı adıyla açılmış hesap yoktu, kayıp yok). API: kayıt isteğine isteğe bağlı `username` (sözleşme kırılmaz); girişin `email` alanı kullanıcı adını da taşır (`@` yoksa adla aranır; bilinmeyen ad, bilinmeyen e-posta, yanlış parola aynı `authentication.invalid_credentials`); yeni anonim uç `GET /api/v1/auth/username-availability` (IP başına dakikada 30, girişin 10'luk hakkını tüketmez); yeni hatalar `authentication.username_taken` (409) ve `authentication.invalid_username` (400). Uygulama: kayıt adı alandan çıkınca ve `Hesap oluştur`'a basınca sorar, alınmışsa "Bu kullanıcı adı alınmış." alanın altında çıkar ve ikinci adıma geçilmez; girişte kullanıcı adı gider. Kontroller: backend build 0 uyarı/hata, `dotnet format` temiz, testler Domain 414, Application 409, API 354, Infrastructure 274 (gerçek SQL dahil, 2 canlı test atlandı); Flutter analyze + format temiz, 1239+ test geçti. Canlı deneme yeni derlemeyle ayrı portta (5290): uygunluk, kural dışı ad, kayıt, aynı adla ikinci kayıt, büyük harfle adla giriş, yanlış parola, olmayan ad — hepsi beklendiği gibi; API kapatıldı. 5284'teki çalışan API eski kodla açık (bu oturumda açılmadı, dokunulmadı): kullanıcı adıyla kayıt ve giriş için yeniden başlatılması gerekir.
- **06.4 · Kısa test ve girişten sonra açılan sayfa (9 Kasım 2026; dal `giris-ve-kimlik`)**: 8 Kasım işi kullanıcı tarafından Pixel 8 emülatöründe güncel release derlemesiyle denendi (API yeniden başlatıldı): açılış, kullanıcı adıyla giriş (büyük harfle de), alınmış ad uyarısı, hata zamanlaması ve kenardan çekerek geri dönme beklendiği gibi. Bulunan hata: çıkış yapılan sayfa (`Diğer`) girişten sonra yeniden açılıyordu; yönlendirici çıkışta `from` ile sayfayı hatırlıyordu. Artık giriş her zaman Özet'te açılır (aynı telefonda başka hesapla girene öncekinin sayfası açılmasın diye). Açık, düşük öncelikli: açılış animasyonunda parçaların hızı birbirine tam uymuyor (kullanıcı; geri bildirime göre). Kontroller: `flutter analyze` ve `dart format` temiz, tam `flutter test` geçti (1239 geçti, 225 atlandı).
- **06.4 · Uygulama kimliği sadeleşti (9 Kasım 2026; dal `giris-ve-kimlik`; kullanıcı kararı)**: Android `applicationId` ve iOS bundle kimliği ikisi de `com.nef.businessfinance` (önce `com.nef.business_finance_mobile` / `com.nef.businessFinanceMobile`). Google giriş istemcileri açılmadan önce yapıldı; mağazaya çıktıktan sonra kimlik değişmez. Ad içermez, uygulamanın adı (Nomiva kesin değil) değişse de kalır. Android `namespace`, Kotlin paketi ve MethodChannel adı iç adlardır, değişmedi; bu yüzden etkinlik tam adıyla başlatılır (`documentation/local-setup-and-acceptance.md`). Telefonda yeni bir uygulama olarak kurulur, oturum bir kez yeniden açılır; sunucu verisi değişmez. Kontrol: release derlemesi Pixel 8 emülatörüne kuruldu ve açıldı, eski paket kaldırıldı. iOS derlemesi sonraki iPhone turunda.
- **06.4 · Google ile giriş (9 Kasım 2026; dal `giris-ve-kimlik`)**: Kararlar (devir notu §12): hesap `Devam et`'te açılır (ilk istek hiçbir şey yazmaz); aynı e-postalı hesap Google'a bağlanır, hesabın e-postası doğrulanmamışsa parolası kaldırılır ve oturumları kapanır (G2, Firebase'in varsayılanı); "Bir adım kaldı"da kullanıcı adı e-postanın `@` öncesinden, boş bir adla dolu gelir (G3). Google Cloud projesi ve üç istemci (Web, Android, iOS) kullanıcı tarafından açıldı; uygulama Testing durumunda, test kullanıcısı ekli. Sunucu: `POST /api/v1/auth/google`, `GoogleSignInUseCase`, Google belirteci JWT bearer'ın getirdiği OpenID Connect kütüphanesiyle doğrulanır (yeni NuGet paketi yok), bağ Identity'nin `AspNetUserLogins` tablosunda (**şema değişmedi, migration yok**); yeni hatalar `authentication.google_invalid_token` (401), `authentication.google_email_unverified` (409); yapılandırma `GoogleSignIn:ClientIds`. Uygulama: `google_sign_in` 7.2 (Android'de Credential Manager), Google düğmesi giriş ve hesap oluşturma panellerinde bağlandı, "Bir adım kaldı"nın Google hâli (kullanıcı adı, `Vazgeç`), pencere kapatılırsa sessiz, çıkışta Google oturumu da kapanır, iOS URL şeması eklendi. `Vazgeç` teslimdeki yerinden `Devam et`'in hemen altına alındı ve biraz büyüdü (14; dört hâl iki telefon ve iki temada çizilip karşılaştırıldı). Apple düğmesi yine "henüz hazır değil" der ("siz"li cümleyle). Kontroller: backend build 0 uyarı/hata, `dotnet format` temiz, testler Application 416, Domain 414, Infrastructure 194 (82 atlandı), API 352 (9 atlandı); Flutter analyze ve format temiz, tam `flutter test` geçti. Cihazda (Pixel 8 emülatörü, kullanıcı): yeni hesap "Bir adım kaldı" ile açıldı, Hesabım'da e-posta doğrulanmış görünüyor, sonraki giriş doğrudan Özet, pencere dışına dokunmak pencereyi kapatıyor. Emülatördeki siyah ekran Intel kartından geliyordu; emülatör NVIDIA'ya alındı (`documentation/local-setup-and-acceptance.md`). iPhone denemesi sonra.
- **06.4 · Parolasız hesapta Hesabım (9 Kasım 2026; dal `giris-ve-kimlik`; kullanıcı kararı: "büyük uygulamalar nasıl yapıyorsa")**: Bulgu: Google ile açılan hesabın parolası yok; Hesabım'daki silme ve parola değiştirme mevcut parolayı soruyordu, ikisi de çalışmıyordu. Şimdi hesap bilgisi `hasPassword` taşır; parolasız hesapta `Parola belirle` e-postaya giden sıfırlama koduyla parola koyar (`POST /api/v1/account/password` `resetCode` alır; bu cihaz açık kalır, öbür oturumlar kapanır), silmenin ikinci kapısı Google'a yeniden giriştir (`DELETE /api/v1/account` `googleIdToken` alır; belirteç bu hesaba bağlı Google hesabının olmalı, yeni hata `account.reauthentication_failed`). Sözleşme değişiklikleri eklemedir, var olan istemciyi kırmaz. Uygulamaya Google hata kodlarının Türkçe cümleleri eklendi. "Bir adım kaldı"nın alt yazısı "Google hesabınızla kayıt oluyorsunuz." oldu (kullanıcı: eski cümlede anlatım bozukluğu). Emülatörde ses kapatıldı (ANC kulaklıkta cızırtı). Kontroller: backend build 0 uyarı/hata, format temiz, testler Application 416, Domain 414, Infrastructure 194 (82 atlandı), API 355 (9 atlandı); Flutter analyze ve format temiz, 1249 test geçti.
- **06.4 · Parola kodunun gidip gitmediği (9 Kasım 2026)**: Kullanıcı `Parola belirle`de kod alamadı. Sebep: yerel API'de e-posta servisi (Brevo) yapılandırılmamış, hiçbir kod postası gitmiyor; ekran yine de "gönderdik" diyordu (anonim sıfırlama ucu her adrese aynı cevabı verdiği için). Yeni oturumlu uç `POST /api/v1/account/password/code` kullanıcının kendi adresine kod gönderir ve postanın gidip gitmediğini söyler; gitmediyse ekran "e-posta servisi yapılandırılmamış" der. Kontroller: backend build/format temiz, testler Application 416, Domain 414, Infrastructure 194 (82 atlandı), API 355 (9 atlandı); Flutter analyze temiz, 1250 test geçti.
- **06.4 · Parola belirleme postası ve hesapta kullanıcı adı (9–10 Kasım 2026; dal `giris-ve-kimlik`)**: Yerel API'ye Brevo kuruldu (anahtar ve gönderen user-secrets'ta; gerçek posta gidiyor; kendi alan adıyla gönderen Aşama 07'de). Parolası olmayan hesabın `Parola belirle` kodu artık kendi postasıyla gider (`SendPasswordSetupCodeAsync`): kod ve tüketimi sıfırlamanınkiyle aynıdır, yalnız dil farklıdır (hiç parolası olmayana "parolanızı sıfırlayın" denmez). `GET /api/v1/account` cevabı `username` taşır (eklemedir, kullanıcı adı seçilmemiş hesapta `null`). Kontroller: backend build 0 hata, `dotnet format` temiz, testler Domain 414, Application 416, Infrastructure 197 (82 atlandı), API 356 (9 atlandı).
- **06.4 · Hesabım birinci tur ve ortak ölçü kuralları (10 Kasım 2026; dal `giris-ve-kimlik`; kullanıcı kararı)**: Hesabım yeniden kuruldu (kimlik kartı, kullanıcı adı, tercihler, güvenlik, açık oturumlar); ikinci tur Claude Design teslimini bekliyor. Aynı dalda, kullanıcının açık isteğiyle (aşama zincirinde 06.2 "Arayüz düzeni"nin konusu) **bütün ekranların ölçüleri tek merkeze toplandı**: tek başlık (`AppPageHeader` / `AppPageBar`, 64 dp satır, ana sekme 26/700, geri oklu sayfa 22/600; uygulamada `AppBar` kalmadı), sayfa gövdesi boşlukları (`AppPageInsets`), dikey aralıklar (`AppGaps`; bölüm arası 24, bölüm başlığı altındaki 8 dp'yi kendisi taşır), süzgeç şeridi (`AppFilterStrip`), harf aralığı temada (sarmalayıcı `AppUntrackedText` kalktı), yazı boyları (`AppTextSizes`; sayfanın ana sayısı 36'dan 32'ye indi), merdivene 12 dp (`AppSpacing.compact`) ve geçici ara adımlar, bilgi notu ve işlem satırı tek boy, panel boşlukları (`AppSheetInsets`; panel kenarı 16, başlık tutamacın hemen altında), köşe yarıçapı ve düğme boyu (`AppRadius`, `AppSizes`). Kullanıcının gördüğü değişiklikler `documentation/design-system.md` içinde tek tek yazılı; karar panoları `tasarim-onizleme/baslik-olculeri-2026-11-10/` ve `tasarim-onizleme/olcu-fazlari-2026-11-10/`. Kural kalıcıdır: yeni tasarım teslimi görsel dili getirir, ölçü ve bileşen ortak kuraldan gelir (`AGENTS.md` "Flutter kuralları"). `design_tokens_test.dart` dört yeni yapısal testle korur (sayfa gövdesi boşluğu, yazı boyu, köşe yarıçapı ve var olan boşluk testi). Açık: boş durum sayfalarının yeniden tasarımı, ara adımların birleşmesi (bilerek yapılmadı), tabletteki tutamaçsız panelin karesi alınmadı. Kontroller: `flutter analyze` ve `dart format` temiz, tam `flutter test` 1255 geçti / 233 atlandı (ekran görüntüleri); her fazdan sonra release derlemesi Pixel 8 emülatöründe kullanıcı tarafından görüldü.
- **06.4 · Yüzen alt çubuk (10 Kasım 2026; dal `giris-ve-kimlik`; teslim `design/design_handoff_altcubuk`, N7)**: Çentikli alt çubuk ve ortadaki kayan düğme kalktı; yerine yüzen kapsül geldi (64 dp, iki yanda 16 dp, ortada yazısız `+`, yeni ikonlar; seçili sekme hap ve kalın yazıyla). Çubuk içeriğin üstünde yüzer; çubukla görünen sayfalar son satırı `AppPageInsets.aboveBar` ile çubuğun üstünde bitirir, klavye açıkken çubuk gizlenir. Teslimden iki sapma, ikisi de kullanıcı kararı (ilk hâli emülatörde beğenmedi; pano `tasarim-onizleme/olcu-fazlari-2026-11-10/ALT-CUBUK-secenekler.png`): çubuğun arkasına sayfa renginde perde geldi (içerik çubuğun altından ve yanından görünmez) ve konum hareket çizgili telefonda sabit 22 dp oldu (teslimin "sistem boşluğu + 8"i iPhone'da çizgiyle arayı 30 dp'ye çıkarıyordu). Ayrıca bulunan eski kusur: üç düğmeli Android gezinmesinde sayfanın son 48 dp'si opak sistem çubuğunun altında kalıyordu; uygulama kökünde `AppSystemButtonsInset` içeriği düğmelerin üstünde bitirir. Açık: yükseklik (64 / 72) kullanıcının telefonundaki bakışa kaldı; karanlık tema ve 360 dp genişlik cihazda denenmedi; tablet rayı değişmedi. Kontroller: `flutter analyze` ve `dart format` temiz, tam `flutter test` 1258 geçti / 233 atlandı; Pixel 8 emülatöründe hareket çizgisi ve üç düğmeli gezinmede bakıldı, teslim kareleriyle yan yana karşılaştırıldı.
- **06.4 · Hesabım teslimi, e-posta doğrulama ve açılış (10 Kasım 2026; dal `giris-ve-kimlik`; teslim `design/design_handoff_hesabim`)**: Hesabım ikinci tur: kimlik kartı (avatar, kullanıcı adı, e-posta; doğrulanmışsa avatarda yeşil tik, değilse `E-postanızı doğrulayın ›` satırı), açık oturumlar (tek oturumda bölüm yok, 1–2 başka cihaz satır satır `×` ile, 3+ `Diğer cihazlar · n` ve kendi sayfası), Güvenlik kartında `Hesabımı sil`; Diğer kartı ve Özet avatarı doğrulama işaretini taşır (`AppAvatar.status`). **Hesabımı sil sayfa oldu ve ayrı son onay penceresi kalktı** (kullanıcı kararı; Discord ve Instagram'ın web silme sayfası gibi): parola + kırmızı düğme onaydır, yanlış parola hemen alanın altında yazar; Google hesabında düğme Google'ın hesap penceresini açar. **E-posta doğrulama paneli yeniden kuruldu** (kullanıcı: "özenilmeden hazırlanmış"): başlık `E-postanızı doğrulayın` + adres, altı kutulu kod alanı (`AppCodeInput`; yapıştırma, son rakamda kendiliğinden doğrulama), kutuların altında tek durum satırı (gönderiliyor / `Yeni kodu 0:45 sonra isteyebilirsiniz.` / `Kodu yeniden gönder`), sunucunun "az önce gönderildi" cevabı artık hata değil, altta yalnız `Doğrula` (`AppFormSheet.showCancel`). Teslimdeki bağlantıyla doğrulama yerine kod kaldı. **Açılış oturuma göre ayrıldı** (kullanıcı kararı): telefonun açılış ekranı artık koyu zeminde 108 dp Nomiva işaretini gösterir (Android 12+ `splash_icon`, eski Android `splash_mark`, iOS `LaunchImage`; 8 Kasım'daki logosuz ekranın yerini aldı) ve `MainActivity` onu solmadan kaldırır. Uygulamanın ilk karesi `LaunchCurtain` işareti aynı yerde çizer (en az 1 sn sabit). Oturum açıksa Özet'in verisi gelene kadar (en çok 6 sn) durur, sonra 700 ms'de işaret büyüyerek silinir ve Özet yaklaşarak verisiyle belirir; oturum kapalıysa giriş ekranı işareti yerinden devralır ve uzun açılışı oynatır. **Giriş geçişi:** sunucu girişi kabul edince düğme dönerken "işletmem var" bilgisi, avatar işareti ve Özet'in verisi yüklenir (`HomePrefetch`, `AuthController.prepareHome`; yönlendirici hazır modeli alır), Google düğmesi bekleme halkası gösterir ve daire basılan düğmeden yayılır; Özet yükleme ekranı olmadan ve sonradan değişen sekme olmadan, 480 ms'de belirir. Google'ın kendi gri penceresi sistemindir, değişmedi. Kontroller: `flutter analyze` ve `dart format` temiz, tam `flutter test` 1269 geçti / 231 atlandı; açılış ve Google ile giriş release derlemesiyle Pixel 8 emülatöründe ekran kaydıyla kare kare doğrulandı ve kullanıcı onayladı. Emülatör `-gpu host` olmadan açıldığında bütün Flutter uygulamaları siyah kalıyor (bilinen durum, kodla ilgisi yok). Denenmeyenler: `Hesabınız silindi` ekranı ve Google ile silme cihazda, iPhone açılış ekranı, karanlık tema ve 360 dp.
- **06.4 · Kimlik doğrulama: parola ya da Google (10 Kasım 2026; dal `giris-ve-kimlik`; kullanıcı kararı, seçenek B)**: Bulgu: Google ile açılıp sonradan parola konmuş hesap parolasını unutursa silemiyor ve parolasını değiştiremiyordu (sunucu parolalı hesapta yalnız parolayı kabul ediyordu; devir notundaki "ikisini de kabul ediyor" bilgisi yanlıştı). Sunucu (hepsi ekleme, eski istemciyi bozmaz): `GET /api/v1/account` `hasGoogle` taşır (Identity'nin giriş bağlarından; **şema değişmedi**); `DELETE /api/v1/account` Google belirteci gelirse onu denetler (bu hesaba bağlı Google hesabının olmalı), parolası olan hesapta da; parola değiştirme mevcut parola yazılmamışsa e-posta kodunu kabul eder (`Parolamı unuttum`); kodun doğru girilmesi e-postayı doğrulanmış sayar (oturumlu kod ve anonim sıfırlama); parolası olan hesaba "parola belirleyin" yerine sıfırlama postası gider. Uygulama: **kimlik doğrulama silmeden ayrıldı** (Google'ın "Kimliğinizi doğrulayın" ve GitHub'ın "erişimi onaylayın" adımları gibi): `Hesabımı sil`de `Kimliğinizi doğrulayın` bölümü — yalnız parola / yalnız `Google ile doğrula` / parola + `ya da` + Google; Google penceresi silmez, `Google ile doğrulandı` satırı (adres + `Vazgeç`) çıkar ve kırmızı düğme ancak o zaman açılır; başka Google hesabı seçildiyse sunucunun cümlesi yazar ve doğrulama düşer. `Parolamı değiştir`de altı çizili `Parolamı unuttum` paneli kod hâline çevirir. Kod girişi üç panelde tek parça (`_EmailCodeEntry`; doğrulama, `Parola belirle`, `Parolamı unuttum`). `AppTextAction.underlined` (formun içindeki bağlantılar). `Açık oturumlar` tek oturumda da görünür ve yalnız `Bu cihaz · Şu an açık` yazar (kullanıcı kararı). Kural: proje için üretilen görseller `tasarim-onizleme/<konu>-<tarih>/` altında durur (`AGENTS.md`, `CLAUDE.md`); bu turun kareleri `tasarim-onizleme/hesabim-kimlik-2026-11-10/`. Kontroller: backend build 0 uyarı/hata, `dotnet format` temiz, testler Domain 414, Application 416, Infrastructure 197 (82 atlandı), API 360 (9 atlandı; 4 yeni uç testi); Flutter analyze ve format temiz, tam `flutter test` 1273 geçti / 236 atlandı, sonraki küçük değişiklikten sonra Hesabım testleri yeniden geçti. Kullanıcı emülatörde denedi (silme sayfası, parola panelleri). Denenmeyenler: postanın gerçekten gitmesi ve hesabın gerçekten silinmesi (sentetik hesapla yapılacak).
- **06.4 · Boş durumların üç türü bütün sayfalarda (11–12 Kasım 2026; dal `giris-ve-kimlik`; kullanıcı kararları)**: Boş durum üç ortak bileşene bağlandı. **İlk kullanım** (`AppFirstUseView`) Hesaplar ve Kredi kartları'ndan sonra Bütçeler, Kategori yönetimi, Kategori özeti, Cari hesap, Borç ve alacaklar, Tasarruf hedefleri, Tekrarlayanlar, POS'larım, İşlemler, Ödenenler ve Yolda'ya bağlandı; kayıt yokken ekleme yalnız ortadaki düğmededir (başlıktaki `+`, listenin üstündeki düğme ve sağ alttaki düğme gizlenir). Bütçeler'de geçen ay doluysa düğme `Geçen ayı kopyala` olur (`BudgetsController.canCopyPreviousMonth`, boş ayda bir okuma daha). İşlemler'de kapsam seçiliyken de ilk kullanım çizilir (kullanıcı kararı). Üstünde içerik olan sayfada blok sabit boşlukla başlar (`embedded`); kısa telefonda üst boşluk küçülür, daha kısasında çizimin üçüncü parçası çizilmez. **Sonuç yok** (`AppNoResultsView`, yeni): kullanıcı üç seçenekten A'yı seçti (ortada soluk ikon, başlık, cümle, çerçeveli düğme); dış göz incelemesi `research/DIS-GOZ-2026-11-11-bos-durum-sonuc-yok.md`. İkonu sebep seçer (arama / filtre / dönem), cümle seçili filtreleri yazar (en çok iki ad, fazlası `+2`), düğme çıkışı kendisi yapar (`Aramayı temizle`, `Filtreyi temizle`, `Son 1 yıla bak`, `90 güne bak`, `Ay seç`). Bağlandığı yerler: İşlemler, Kart hareketleri, Cari hesap, Yaklaşanlar, Planlanan işlemler, POS tahsilatları, kategori ve hesap sayfaları. **Bölüm boş** (`AppSectionEmpty`, yeni): kartın içinde tek soluk cümle; Kredi kartları hareketleri, kişinin sayfası, Kasa ve Veri araçları. Özet'te rapor yoksa artık boş durum değil hata ekranı çizilir. `Kategori yönetimi` sayfasının başlığı menüdeki adıyla aynı oldu. Kurallar `documentation/design-system.md`, akış `documentation/flows.md` sonu. Kontroller: `flutter analyze` ve `dart format` temiz, `flutter test` 1281 geçti / 254 atlandı; backend'e dokunulmadı. Cihaz: kullanıcı ilk kullanım ve sonuç yok hâllerini emülatörde denedi (sorun görmedi); son adımdaki yerler (POS tahsilatları, Ödenenler, Yolda, Kasa, Veri araçları, kişinin sayfası) cihazda denenmedi. Bilerek eski hâlde kalanlar: Kategori yönetimi'nde tek sekmenin boş hâli ve Yükümlülükler.
- **06.4 · Kredi kartları tek sayfada, ilk kullanım boş durumu ve taşma düzeltmeleri (11 Kasım 2026; dal `giris-ve-kimlik`; kullanıcı kararları)**: **Denenmeyenler kapandı:** `Parolamı unuttum` postası gerçekten gidiyor (Brevo kaydında `delivered`), hesap parola ile gerçekten siliniyor (yanlış parola 401, onaysız 400, doğru 204; eski access token, refresh ve giriş 401; kullanıcı adı boşalıyor) — geçici sentetik hesapla gerçek API'de; Google ile silme ve `Hesabınız silindi` ekranı kullanıcı tarafından emülatörde denendi. **Kredi kartları:** liste ve ayrı kart detayı tek sayfada birleşti: üstte yan yana kayan kartlar (`CreditCardTile`: ad, güncel borç, hesap kesimi ve son ödeme günü), altında seçili kartın beş işlem kutusu, kullanılabilir limit, dönem borcu, taksitler ve son 10 hareket. Harcama ve ödeme tek listede; tamamı `Kart hareketleri` sayfasında, başlıktaki filtreyle (dönem + tür, taslak / `Uygula` / `Temizle`). Ekstre dar pencere yerine alttan açılan panel; taksitler satıra dokununca açılan panelde. Fişten ya da dekonttan gelince form dokunulan kartta açılır. `Kart ekle` başlıktaki `+`; kart yokken boş durumun düğmesi. **Boş durum:** üç tür kararlaştırıldı (ilk kullanım / sonuç yok / bölüm boş); ilk kullanım türü ortak `AppFirstUseView` bileşeni oldu (sayfanın dolu hâlinin soluk çizimi: satır, kart, halka) ve Hesaplar ile Kredi kartları'na bağlandı. **Küçük düzeltmeler:** Özet'teki gecikmiş ödeme bandı dar ekranda yalnız tarihi yazar; işlem satırının alt satırı sığmazsa ayraçtan bölünür ve başlıkla arasına 2 dp geri geldi; silme sayfasındaki kart `Verilerinizi yedekleyin`; kart ödemesi cümlesi `Kart ödemesi kaydedildi.`; adsız taksit `Taksitli harcama`. **Kontroller:** `flutter analyze` ve `dart format` temiz, tam `flutter test` geçti. **Denenmeyen / açık:** yeni kart sayfası cihazda yalnız kullanıcının kısa bakışıyla görüldü (kullanıcı: "gelişme var ama kafamdaki kadar iyi olmadı"); fişten/dekonttan karta dokunma yolu cihazda denenmedi; 640 dp boy ve karanlık tema kararı (kartın yüzü açık renk çıkıyor); limit çubuğunun oranı istemcide çiziliyor (sunucudan gelmesi kararı); kalan ilk kullanım sayfaları ve diğer iki boş durum türü. Kararlar ve inceleme `research/DIS-GOZ-2026-11-11-bos-durum-ilk-kullanim.md`, sıradaki işler `research/DEVIR-2026-11-07.md` §17
- **06.4 · Kredi kartı sayfası, kart kuralları ve ortak seçim menüleri (12–15 Kasım 2026; dal `codex-calisma`; kullanıcı kararları, altı emülatör turu)**: **Sunucu:** kart sayfası (`GET /api/v1/credit-cards/{id}/page`) ve taksit önizlemesi (`GET /api/v1/installment-plans/preview`). **Kart kuralları (15 Kasım):** karta henüz yansımamış taksitler kullanılabilir limitten düşer, yeni taksit planı ve harcama bu limite göre denetlenir (`CardDebt.PendingInstallmentsAsync`); ekstre kesim gününün **sonunda** kesilir (kesim günü ödenen ekstre artık "borç oluşmadı" görünmez); kart ödemesi borcu aşabilir, bekleyen taksitleri aşamaz. **Flutter:** kart yüzü, dönem borcunun durumları, taksitler, Hareketler sayfası ve filtre, tarih aralığı penceresi, taksitli harcama paneli; ödeme seçiminde `Güncel borcun tamamı`; alacaklı kart `Karttaki fazla ödeme`. **Ortak:** seçim menüleri tek harekete ve yazılı boy kurallarına bağlandı (`AppAnimatedMenu`, `AppMenuMotion`, `AppMenuReveal`; hesap 439 dp, filtre 442 dp, kategori 600 dp), panelde menü panele yer açtırır, panel başlığının yanındaki düğme başlığı itmez (`AppSheetHeaderSlot`), başlık eylemleri 8 dp içeride, kayıt formlarında alt çubuk yok, bütün tutar alanları yazarken binlik ayırır (`MoneyText.normalizeInput` tek okuma yeri), kategori özetindeki eski uyarı seçim değişince kalkar. **Kaldırılan:** eski işlem formu (`TransactionsPage`, denetleyicisi ve testleri), kullanılmayan kart parçaları. **Doğrulama (15 Kasım):** `dotnet build` 0 hata, tam `dotnet test` 1399 geçti, 0 hata (91 atlandı: SQL bağlantısı ve canlı sözleşme yok), `dotnet format --verify-no-changes` temiz, `flutter analyze` temiz, `flutter test` 1310 geçti, `dart format --set-exit-if-changed lib test` temiz; emülatörde `1250,75` yazılan gider veritabanına `1250.7500` yazıldı. Emülatörde bakılmayanlar ve açık kalanlar `research/DEVIR-2026-11-15.md`.
- **Aşama 06.4 kapandı, Aşama 06.3 yeniden Aktif (15 Kasım 2026; kullanıcı kararı)**: Belgesi kapanışta kuruldu ve `docs/archive/stages/06.4-giris-ve-kimlik.md` altına yazıldı. iPhone turu ve Apple ile giriş aşamayı tutmaz; kural brifi ayrı belge olarak yazılmadı (kurallar `documentation/design-system.md` ve `AGENTS.md` içinde, her yeni tasarım o kurallara bağlanır). Sıradaki iş 06.3 Grup 8: cari, borç ve alacak (`design/borc-ve-alacaklar/son-hal/` panolarının gözden geçirilmesi).
- **Kapanış sonrası doğrulama (16 Kasım 2026)**: CI'da kırılan iki test tarihe bağlıydı (Ağustos tarihli kayıt varsayılan üç aylık pencereden çıktı) ve `?all=true` düzeltmesi sonraki commit'teydi; yeni kod gerekmedi. Gerçek SQL'le tam `dotnet test` 1488 geçti (2 atlandı: canlı Gemini ve Brevo). Eklenen testler: yeni taksit planının limit denetimi API seviyesinde; dönem borcunun altı durumu 412/360 dp, açık ve karanlık temada. `flutter test` 1334 geçti, `flutter analyze` ve `dotnet format` temiz.
- **06.3 · Borç, alacak ve cari — Faz 2 ve Faz 3, sunucu (16–17 Kasım 2026; dal `borc-alacak-cari`; ADR 0022; kullanıcı kararları)**: Karar belgeleri `7ffc915`. **Faz 2 (kişinin hesabı genişler):** borç para (`CounterpartyLoan`; taşır, gelir/gider yok), kişinin türü (`Counterparty.Scope`, nullable, uydurulmaz), borçlandırmada genel kapsam zinciri ve istek kimliği, satışla birlikte peşin/avans tutarı (`paidNow`, satışa bağlı; satış iptali onu varsayılan olarak bırakır), kişiye kredi kartıyla ödeme (kart borcu, gider yok, limit kuralı), vazgeçme (`CounterpartyWriteOff`; tanır, `RecognizedItems`e girer), `Kalanı indirim say` (ödemeye bağlı indirim, ödemelerin sırasıyla; borç para ya da devreden bakiyeye düşen kalan reddedilir). **Avans ayrı kayıt değildir**: tahsilat ya da ödemedir (kullanıcı onayı, `02-TASARIM.md` §7a). Yedek **v14** (v11–v13 okunur). Dört migration (`AddCounterpartyScopeAndLoans`, `AddCounterpartyPaidNow`, `AddCounterpartyCardPayments`, `AddCounterpartyWriteOffsAndRemainderDiscounts`); hepsi dolu SQL test veritabanında ileri-geri-ileri denendi, `Down` adımları veri varsa durur (`THROW 50023`–`50026`). **Faz 3 (okumalar):** liste (`GET /api/v1/debt-book?scope=`: kapsam, `Yaklaşan` 30 gün + `other`, sabit sıra, gecikmiş toplamlar, avans payı, taksit sayıları, bütün kişiler; sabit sayıda sorgu), kişi sayfası (`GET /api/v1/counterparties/{id}/page`), akışta `direction` süzgeci, kişinin vadeleri planlananlarda (`includeCounterpartyDues=true`, varsayılan kapalı). Commit'ler `021845d`, `670d1ed`, `0cf08d1`, `d359ab7`. Kontroller: build ve `dotnet format` temiz; gerçek SQL ile tam koşu **Domain 416, Application 418, API 398, Infrastructure 284 geçti**, 2 canlı test atlandı. Ekran değişmedi; Flutter dokunulmadı. **Açık:** bugünkü istemci `counterparty-loan` ve `counterparty-write-off` akış türlerini tanımıyor (bu kayıtlar yalnız API'den yazılır); geliştirme veritabanı `BusinessFinance` oturum sonunda dört migration'la yükseltildi. Devir: `research/DEVIR-2026-11-17.md`; sıradaki iş Faz 4 (ekran tasarımı).
- **06.3 · Özet düzeltmeleri (21–22 Kasım 2026; dal `ozet-tamamlama`; kullanıcı kararları, emülatör turları)**: Codex'in Özet teslimi (`b2e29c7`, `1fe85c0`, `f9f7e05`) kullanıcının emülatör geri bildirimiyle düzeltildi. **Bütçeler:** halka 60 dp, çizgi 6 dp (`AppSizes.ring`, `ringStroke`), yüzde 15/700, başlık ile halka arası 12 dp. **Yaklaşanlar:** içerik sola alındı, alt satırda gün yalnız `Bugün` / `Yarın`, dolu nokta bugünün kaydı, ödeme adedi yalnız listede görünmeyen ödeme varsa; tahsilat ve karta yansıyan kalem altta toplanmaz. **Kategori giderleri:** `En büyük pay` yerine aynı yerde önceki aya göre fark; sunucu aylık rapora `expenseComparison` ekledi (içinde bulunulan ay önceki ayın aynı gününe kadar, geçmiş ay iki tam ay; `RecognizedItems`, kapsamla). **Varlık durumu:** POS tutarı mavi, satırlar büyüdü, çizgiler piksel ızgarasına oturtuldu, borç boydan boya çizgiyle ayrılır. **Hesap bakiyeleri:** en çok beş hesap, başlıkta hesap sayısı; eksi bakiye renklenmez (2 Ekim kararı). Kasa'daki POS `Yolda` toplamı mavi. Kontroller: `dotnet build` 0 hata, `dotnet format` temiz, `dotnet test` Domain 416, Application 426, Infrastructure 203 (83 atlandı), API 390 (10 atlandı) geçti — SQL bağlantısı tanımlı olmadığından yeni gider sorgusu gerçek SQL'de koşulmadı; `flutter analyze` temiz, `flutter test` 1345 geçti, `dart format` temiz; APK emülatöre kuruldu.
- **06.3 · Planlananlar A1–A2 (22 Kasım 2026; dal `ozet-tamamlama`; Codex panoları 04/06/18; çalışma klasörü `stages/06.3-planlananlar/`)**: **Sunucu:** planlanan uca özel aralık (`from`/`to`, iki gün dahil, en çok 366 gün) ve tür (`type`); cevapta `period`: ödenecek / beklenen giriş / karta yansıyacak ayrı toplamları, tutarı belirsiz ödeme sayısı, seçimden önce gecikenler (dönem toplamına girmez). **Flutter:** Planlananlar yeniden kuruldu: dönem kartı (tarih, genel kapsam menüsü, toplamlar), açılır gecikenler satırı, gün gün kartlar ve satırda tür, kaynak, etki ve kısa eylem; filtre paneli (tür menüsü, Önümüzdeki 7/30/90 gün, tarih aralığı takvimi); boş durumlar; `Liste güncellenemedi.`; tanınmayan tür atlanıp sayılır. Ortak bileşenler: `AppRangeCalendarGrid`, `AppDateRangeDialog`, `AppFilterRadioRow`, `AppFilterRangeRow` (Kart Hareketleri de kullanır). Kontroller: `dotnet build` 0 hata, `dotnet format` temiz, planlanan Application testleri 24 ve API sözleşme testi geçti; `flutter analyze` temiz, `flutter test` 1340 geçti, `dart format` temiz; APK kuruldu. Emülatör kabulü bekliyor (5284'teki API yeniden başlatılınca yeni okuma görünür).

## Taşımada yapılan ve doğrulanan işler

21 Ağustos 2026, tek oturum:

- **Yeniden adlandırma.** `PersonalBudget.*` → `BusinessFinance.*` (404 C#
  dosyası), Flutter paketi `business_finance_mobile`, Android
  `com.nef.business_finance_mobile`, veritabanı `BusinessFinance`,
  `UserSecretsId` `business-finance-api`. MethodChannel adı Dart ve Kotlin
  yakalarında birlikte değişti
- **Belge budaması.** 80 Markdown → 35. Arşiv aşama belgeleri, öğrenme
  notları, oturum notları ve taslak 13–18 aşamaları taşınmadı; eski repoda
  duruyorlar
- **Migration çökertmesi.** 43 dosya / 36.766 satır → 3 dosya / 5.924 satır,
  tek `InitialCreate`. Şema denkliği, gerçek veriyi taşıyan veritabanı ile
  sıfırdan kurulan veritabanının **543 satırlık tam dökümü** karşılaştırılarak
  kanıtlandı (kolon, indeks, CHECK, FK, PK/UQ — hepsi birebir). Backfill
  migration'larından kalan 5 artık DEFAULT kısıtı düşürüldü; şema artık modelle
  tam örtüşüyor
- **Veri korundu.** Eski veritabanı `COPY_ONLY` yedekle kopyalandı; 28 tablonun
  satır sayıları birebir aynı. `__EFMigrationsHistory` 21 satırdan 1 satıra
  indi, `database update` no-op
- **Ayrı Docker container.** `business-finance` compose projesi, kendi volume'u
  ve `127.0.0.1:14334` portu. Eski container ve volume ile hiçbir ortak nokta
  yok; yeni SA parolası ve yeni JWT imzalama anahtarı üretildi
- **CI kuruldu.** Önceki repoda `.github/workflows` boştu

### Taşımada kaybedilen test kapsamı — bilinçli

Migration zinciri taşınmadığı için ona bağlı iki test geçersiz kaldı:

- `Stage125Migration_BackfillsExistingRecurringRowsAsAccountSource` **silindi**.
  Yükseltme yolunu (v2 satırların `SourceType=Account` olarak dönüşmesi) gerçek
  SQL üzerinde doğruluyordu. O dönüşüm kopyalanan veritabanında zaten uygulanmış
  durumda ve yükseltilecek başka veritabanı yok
- `MigrationHistoryTests` **yeniden yazıldı**. Eskisi 21 migration'lık zincirin
  adlarını, sırasını ve yükseltme güvenliği kurallarını doğruluyordu; yenisi
  tekliği, modelle örtüşmeyi (`HasPendingModelChanges`) ve yapısal sayımları
  doğruluyor
- Zincirin taşıdığı **yükseltme güvenliği bilgisi kaybolmadı**: kurallar
  `AGENTS.md` içindeki "Migration kuralları" bölümüne yazıldı ve bundan sonraki
  her migration için bağlayıcı

`SourceType` invariant'ının kendisi Domain, Application ve API seviyesinde
testli kalmaya devam ediyor; kaybolan yalnız bir kereye mahsus geçmiş
dönüşümün testiydi.

## Son doğrulamalar

21 Ağustos 2026 itibarıyla, taşınmış kod tabanı üzerinde:

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dahil) | **733 geçti**, 1 atlandı |
| Flutter analyze | No issues found |
| Flutter format | Temiz |
| Flutter test | **637 geçti** |
| Şema denkliği | 543/543 satır birebir |
| Veri bütünlüğü | 28 tablo, satır sayıları birebir |

Atlanan tek test `GeminiLiveContractTests` — canlı API anahtarı ortam değişkeni
istiyor, yokken kendiliğinden skip oluyor.

## Doğrulanan ortam

- .NET SDK: net10.0, çalışıyor
- Docker/Compose: `business-finance-sqlserver-1` healthy, `127.0.0.1:14334`
- SQL Server: `BusinessFinance` (veri) ve `BusinessFinanceApiSqlTests`
  (API SQL testlerinin hedefi; şema uygulandı). Infrastructure SQL testleri
  bağlantıdan yalnız sunucuyu alıp kendi geçici veritabanını kurar
- Flutter/Dart: çalışıyor, 637 test geçiyor
- Android emulator: bu oturumda çalıştırılmadı

## Güvenlik ve veri durumu

- Gerçek finansal veri kullanılmıyor; veritabanındaki her kayıt sentetiktir
- `.env` ve user-secrets Git dışında; `.gitignore` `.env`'i kapsıyor
- Eski reponun Git geçmişi denetlendi: parola, connection string veya API
  anahtarı sızıntısı **yok**
- İnternete açık servis yok; SQL yalnız loopback'e bind'lı

## 22 Ağustos 2026 — planlama turu

Kod değişmedi; ürün yönü ve zincir kararlaştırıldı ve belgelere yazıldı:

- **ADR 0013 yazıldı** — işletme ve şahsi tek havuzda bir boyuttur. Giriş modu
  seçimi ve iki ayrı veri alanı gerekçeleriyle reddedildi. Karar, uygulamanın
  bugünkü yüzeyi (endpoint'ler, Flutter ekranları, domain modeli) okunarak ve
  şahıs şirketinin tüzel kişiliği olmaması gerçeğinden türetildi
- **Altı aşamalık zincir kuruldu**, sırası bağımlılığa göre belirlendi (kapsam
  boyutu en altta, cari onun üstünde, fatura cari'nin üstünde) ve **altısının
  da ayrıntılı belgesi yazıldı**. Üçü bir ADR ile açılıyor: 02, 04 ve 05
- **Yeni bir çakışma bulundu ve 02–03'e bağlandı:** kod tabanı ekonomik olayı
  iki farklı zamanda tanıyor. Kart harcaması ve borç açılışı gideri **anında**
  tanırken, fiş okumanın "faturayı ödemedim" yolu hiçbir şey tanımıyor. Aynı
  fatura, hangi ekrandan girildiğine göre farklı davranıyor. Kural (ekonomik
  olay tanır, ödeme taşır) 02'de ADR olarak yazılacak, tutarsızlık 03'te
  kapatılacak
- **`PRD-BusinessFinance.md` yeniden yazıldı.** Açık bankacılık kapsam dışına
  alındı; MVP-1/1.5/2 bölümleri kaldırıldı (devralınan tabanda zaten
  uygulanmışlardı ve PRD onları "yapılacak" diye gösteriyordu)
- **Kod okumasından çıkan dört çakışma kayda geçti:** ödenmemiş faturanın
  tekrarlayan plan olmaya zorlanması, "kredi kartı"nın POS ile ters anlam
  taşıması, cari ile taksitli borç modelinin çakışma riski, varsayılan
  kategori setinin tamamen ev bütçesi olması
- **İki kural çelişkisi düzeltildi:** `main` üzerinde çalışma yasağı ile branch
  açma yasağı aynı anda uygulanamıyordu; planlama belgeleri için tek başına
  commit istisnası tanımlandı

## 22 Ağustos 2026 — Aşama 01, Grup 1: veri sıfırlama ve temiz zemin

Kullanıcı onayıyla uygulandı; geri alınamaz adımdı.

- **Yerel `BusinessFinance` veritabanı düşürüldü ve `InitialCreate` ile sıfırdan
  kuruldu.** Sonuç doğrulandı: 28 tablo ayakta, iş verisi taşıyan satır yok
  (tek satır `__EFMigrationsHistory` kaydı). Silinen her kayıt kişisel bütçe
  uygulamasından kopyalanmış sentetik veriydi
- Bu, Grup 4'ün ön koşuludur: tablolar boş olduğu için `AddTransactionScope`
  migration'ı kapsam kolonlarını backfill'siz `NOT NULL` ekleyebilir. Aynı sıra
  dolu bir tabloda kullanılamaz (`AGENTS.md`, "Migration kuralları")
- **`manual-test-data/` gözden geçirildi; değişiklik gerekmedi.** İçerik ürün
  yönünden bağımsız: iki CSV yalnız `date,amount` kolonlarıyla içe aktarma
  ayrıştırıcısını ve yinelenen satır tespitini zorluyor, üç PDF ek dosya imza
  doğrulamasının fixture'ı, `New-CorruptedBackup.ps1` geri yükleme reddini
  test ediyor. Hiçbiri ev bütçesi kategorisi veya kişisel bütçe kimliği
  taşımıyor
- **`BUSINESS_FINANCE_SQL_TEST_CONNECTION`'ın iki tüketicisinin farklı beklentisi
  olduğu bu turda ortaya çıktı** ve `documentation/variables.md` içine yazıldı:
  Infrastructure testleri bağlantıdan yalnız sunucuyu alıp kendi geçici
  veritabanını kurup migrate ediyor, API SQL testi ise bağlantıyı olduğu gibi
  kullanıyor ve şeması önceden uygulanmış bir veritabanı istiyor
  (`BusinessFinanceApiSqlTests`)

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dahil) | **733 geçti**, 1 atlandı (`GeminiLiveContractTests`, canlı anahtar yok) |
| Temiz veritabanı | 28 tablo, 0 iş verisi satırı |

## 22 Ağustos 2026 — Aşama 01, Grup 2 ve 4: kapsam boyutu

`TransactionScope` (`Business = 1`, `Personal = 2`) domainden veritabanına
kadar eklendi. Üçüncü bir "bilinmiyor" değeri yok: boyut boş bir veritabanına
girdiği için yorumlanacak geçmiş de yok.

- **Kapsamı zorunlu taşıyanlar:** `BudgetTransaction`, `CreditCardCharge`,
  `MonthlyBudget`, `InstallmentPlan`, `RecurringTransaction` ve occurrence'ı,
  `DebtAgreement`. **Taşımayanlar:** `Transfer` ve `CreditCardPayment` — bir
  test alanın sonradan eklenmediğini koruyor
- **`Account`, `Category`, `CreditCard` nullable `DefaultScope` taşır** ve bu
  alan API yüzeyine de çıktı. Boş olması meşrudur; "kapsamı bilmiyorum" değil,
  "bu kaynak kapsamı belirlemiyor" demektir
- **Bütçe ilerlemesi kapsama duyarlı hâle geldi** ve kural iki yerde birden
  yazılı: `MonthlyBudget.CalculateProgress` ve `EfBudgetRepository`. İkisi de
  harcamayı kategori + kapsam çiftiyle topluyor
- **Occurrence kapsamı plandan kopyalanır**, gerçekleşmede yeniden türetilmez.
  Kopya olması planlanan projection'ın kapsamı join'siz filtrelemesini de
  sağlayacak
- **Grup 4 bu checkpoint'e alındı.** `MigrationHistoryTests` modelle şemanın
  örtüşmesini doğruluyor; kapsam modele girip migration üretilmezse grup
  kırmızı kalırdı. Aynı zorunlulukla Grup 9'un **yalnız sürüm kapısı** da
  buraya girdi — geri yükleme kodu kapsam alanı olmadan derlenmiyordu
- **`20260822120440_AddTransactionScope`**, `InitialCreate`'ten sonra zincirin
  ilk gerçek yükseltme adımı. EF'in ürettiği `defaultValue: 0` kaldırıldı:
  kalıcı bir veritabanı varsayılanı bırakıyordu ve bıraktığı değer tablonun
  kendi `[Scope] IN (1, 2)` kısıtını ihlal ediyordu. Zorunlu kolonlar ham SQL
  ile varsayılansız ekleniyor ve bu, boş tablo ön koşulunu **denetliyor**
- **Yedek şeması v6**; v2–v5 `restore.unsupported_version` ile reddediliyor ve
  yükseltilmiyor. Eksik kapsam alanını doldurmak, kullanıcının işletme ile cebi
  arasındaki ayrımını uydurmak olurdu (ADR 0013)
- **Bilinen ve kabul edilen boşluk:** kapsam sunucuda **türetilmiyor**; istek
  onu açıkça göndermek zorunda. Bu yüzden Flutter istemcisi bu commit'te API'ye
  karşı çalışmıyor — create istekleri `*.invalid_scope` ile 400 alır. Boşluğu
  Grup 3 (türetme zinciri) kapatıyor; Flutter'ın kendi kontrolleri
  (`analyze`, 637 test, `format`) bu commit'te de temiz
- **Yerel SQL test hedefleri yeniden kuruldu.** `BusinessFinanceApiSqlTests`
  önceki koşumlardan kalan satırlar taşıyordu ve boş tablo ön koşulunu
  karşılamıyordu; düşürülüp migration zinciriyle yeniden kuruldu. Kullanılmayan
  `BusinessFinanceSqlTests` silindi

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dahil) | **753 geçti**, 1 atlandı |
| Flutter analyze / format / test | Temiz, temiz, **637 geçti** |
| Migration | `AddTransactionScope` iki veritabanına uygulandı; `HasPendingModelChanges` yok |
| Şema | 7 tabloda `Scope NOT NULL`, 3 tabloda `DefaultScope` nullable, hiçbirinde DEFAULT kısıtı yok |

## 22 Ağustos 2026 — Aşama 01, Grup 3: kapsam türetme zinciri

Kapsam artık sunucuda çözülüyor; istemcinin göndermesi zorunlu değil.

- **Sıra tek bir yerde yazılı** (`TransactionScopeResolution`): kullanıcının
  açık seçimi → hesabın/kartın etiketi → kategorinin varsayılanı. Altı oluşturma
  yolu (hareket, kart harcaması, bütçe, taksit planı, tekrarlayan plan, borç) ve
  CSV içe aktarma aynı fonksiyonu çağırıyor; farklı cevap vermeleri, aynı
  harcamanın hangi ekrandan girildiğine göre farklı etiketlenmesi demekti
- **Üçü de boşsa istek reddediliyor** ve hiçbir kayıt yazılmıyor:
  `transactions.scope_unresolved` ve özellik başına karşılıkları. Sunucu kapsam
  uydurmuyor — yanlış etiketlenmiş bir kayıt işletme netini sessizce bozar
- **API sözleşmesinde `scope` isteğe bağlı oldu.** Tanınmayan bir metin hâlâ
  `*.invalid_scope` ile reddediliyor; boş olmakla yanlış olmak ayrı şeyler
- **`defaultScope` güncellemede yetkilidir**: boş göndermek etiketi kaldırır,
  "dokunma" demek değildir. Kaynağın tam güncel hâlini gönderen mevcut
  güncelleme sözleşmesiyle tutarlı
- **Bilinen ve kabul edilen boşluk:** hiçbir varsayılan kategori kapsam
  taşımadığı için zincir pratikte yalnız hesabına ya da kartına elle etiket
  koyan kullanıcı için çözülüyor. Bunu Grup 5'in kategori setleri kapatıyor;
  Flutter istemcisi de o noktada API'ye karşı yeniden çalışır hâle gelecek

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dahil) | **767 geçti**, 1 atlandı |

## 22 Ağustos 2026 — Aşama 01, Grup 5: kategori setleri ve işletme kimliği

Onboarding'in tek sorusu eklendi ve türetme zincirinin son halkası doldu.

- **`UserProfile` tablosu**, kullanıcı başına tek satır, tek alan:
  `HasBusiness`. Cihazda değil sunucuda duruyor — uygulamayı silip yeniden kuran
  ya da ikinci cihazdan giren kullanıcı işletme sahibi olmayı kaybetmemeli.
  Profili olmayan kullanıcı "işletmesi yok" sayılıyor; bu bir varsayım değil,
  sorunun sorulmadığı hâlin doğru cevabı
- **Cevap kayıt akışında yazılıyor** (`POST /api/v1/auth/register` gövdesinde
  `hasBusiness`). Sonraya bırakılamazdı: varsayılan set ilk kategori okumasında
  kuruluyor ve yalnız hiç kategorisi olmayan kullanıcıya bir kez uygulanıyor
- **İki set:** kişisel setin tamamı `Şahsi` (devralınan liste olduğu gibi kaldı);
  işletme seti 22 işletme kalemi (`İşletme`) **ve** patronun gündelik hayatı için
  12 şahsi kalem taşıyor. İkisi birden gerekiyor, çünkü esnafın market alışverişi
  de aynı uygulamaya giriyor
- **Türetme zinciri artık pratikte çözülüyor:** her kategori kapsam taşıdığı için
  istemci kapsam göndermeden kayıt oluşturabiliyor. Bir API testi bunu iki set
  için de kanıtlıyor. Reddi görebilmek için artık kullanıcının kendi açtığı,
  kapsamsız bir kategori kurmak gerekiyor
- **`GET`/`PUT /api/v1/profile`** cevabı okuyup değiştiriyor. Değiştirmek yalnız
  arayüzü etkiliyor; kategoriler olduğu gibi kalıyor — o noktada liste artık
  kullanıcınındır ve sildiği bir kategoriyi geri getirmek silme eylemini
  anlamsız kılardı
- **Üçüncü migration: `AddUserProfile`.** Yeni tablo olduğu için backfill sorusu
  yok

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dahil) | **800 geçti**, 1 atlandı |
| Flutter analyze / test | No issues found, **637 geçti** |

## 22 Ağustos 2026 — Aşama 01, Grup 6: kapsama duyarlı okuma modelleri

Kapsam artık raporları ve listeleri bölüyor; parayı bölmüyor.

- **Filtre alan okumalar:** aylık rapor (gelir, gider, kategori dağılımı),
  gelişmiş rapor (dönem karşılaştırması, nakit akışı eğilimi, bütçe sapması),
  birleşik feed ve planlanan görünüm. Hepsinde isteğe bağlı `scope` query
  parametresi; tanınmayan değer `*.invalid_scope` ile reddediliyor
- **Filtre almayan okumalar ve gerekçesi:** hesap bakiyeleri, net varlık, kart
  dağılımı ve yaklaşan ödemeler. Kasadaki para ve karta olan borç tek havuzdur;
  anahtarın konumuna göre değişseydi "ne kadar param var" sorusunun aynı anda
  iki farklı doğru cevabı olurdu
- **Filtre her yerde SQL'e iniyor.** Feed'de tek `UNION ALL` sorgusunun içinde,
  planlanan görünümde her kaynağın kendi sorgusunda; bellekte eleme yok
- **Kapsam filtresi kapsamsız satırları da eliyor.** Transfer, kart ödemesi ve
  kart ekstresi kapsam taşımaz (ADR 0002, ADR 0003); ikisini birden iki tarafta
  göstermek, kullanıcı tarafları karşılaştırdığında aynı para hareketini iki kez
  saydırırdı. Bu yüzden iki tarafın toplamı filtresiz toplamdan küçük ve olması
  gereken bu
- **Bütçe sapması da kategori + kapsam çiftiyle toplanıyor.** Kural artık üç
  yerde birden yazılı: domain hesabı, bütçe listesi ve gelişmiş rapor
- **Bölünmezlik testle korunuyor.** Gerçek SQL üzerinde çalışan yeni test aynı
  ayı üç kapsamda okuyor: gelir/gider bölünüyor ve iki taraf toplamı veriyor,
  hesap bakiyesi ile net varlık üç okumada da aynı kalıyor

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dahil) | **801 geçti**, 1 atlandı |

## 23 Ağustos 2026 — Aşama 01, Grup 7: Flutter kapsam anahtarı ve formlar

Kapsam boyutu artık kullanıcının gördüğü yerde. Backend Grup 6'da hazırdı;
istemci bu turda hem gönderiyor hem gösteriyor.

- **Tek denetim, tek anahtar** (`ScopeController`): anahtarın konumu ve
  onboarding cevabı. Sekme başına ayrı filtre yok (ADR 0013). Anahtar Özet
  ekranında, kaydırılan gövdenin **dışında** duruyor — yükleme, hata ve boş
  durumda da yerinde; bölünen diğer ekranlar (feed, planlanan) onu uygulayıp
  başlıklarında yazıyor, denetimi kopyalamıyor
- **Seçim oturumlar arası hatırlanıyor**, cihaz deposunda (`ScopePreferences`,
  `flutter_secure_storage` — `ReceiptPreferences` ile aynı gerekçe: iki değer
  için ikinci bir depolama paketi eklemek bakımı olan yeni bir bağımlılıktı).
  Onboarding cevabının **kaynağı sunucu**; cihazdaki kopya yalnız profil
  okunamadığında boyutun sessizce kaybolmasını engelliyor. "Hayır" varsaymak,
  işletme sahibinin boyutunu bir ağ hatasına kurban ederdi
- **Çıkışta seçim ve cevap unutuluyor**; aynı cihazdan giren ikinci kullanıcı
  birincisinin anahtar konumunu devralmıyor. Bağlama işi kompozisyon kökünde,
  çünkü kimliği ve kapsamı birlikte tanıması gereken tek yer orası
- **Bölünmeyen bölümler bölünmediklerini yazıyor.** Net varlık ve hesap
  bakiyelerinin altında toplam gösterdiklerini söyleyen bir satır duruyor;
  sessizce aynı kalan bir sayı filtrelenmiş sanılır ve kullanıcı iki tarafı
  toplamaya çalışırdı
- **Formdaki çip zincirin önizlemesi.** Kararın sahibi sunucu
  (`TransactionScopeResolution`); form aynı sırayı yalnız **gösterebilmek** için
  uyguluyor ve gösterdiği değeri açıkça gönderiyor — ekranda okunan ile yazılan
  aynı olmalı. Alanın altında değerin nereden geldiği yazılı. Zincir
  çözülemezse istek sunucuya gitmeden duruyor; sunucu da reddederdi
  (`*.scope_unresolved`), ama hata kullanıcının düzeltebileceği yerde görünmeli
- **`FinancialDataChanges`'e bağlanmadı** ve gerekçesi belgeye yazıldı: o sinyal
  "veri değişti" der, anahtar veriyi değiştirmez. Oraya bağlansaydı her kapsam
  dokunuşu kapsamdan etkilenmeyen ekranları (hesaplar, kartlar) da boşuna
  yükletirdi
- **Grup 5'in Flutter yüzü de bu checkpoint'e girdi:** kayıt formundaki tek soru
  (`hasBusiness` artık istekle gidiyor, varsayılan kapalı) ve `Diğer`
  menüsündeki `İşletmem var` anahtarı (`PUT /api/v1/profile`). İkisi olmadan
  hiçbir Flutter kullanıcısı işletme sahibi olamıyor ve kapsam boyutunu hiç
  göremiyordu
- **Bilinen boşluk:** `ScopePreferences`'ın kendisinin doğrudan testi yok
  (`ReceiptPreferences` ile aynı gerekçe — platform kanalı ister); sözleşmesi
  (`ScopeStore`) sahte uygulamayla testli

| Kontrol | Sonuç |
|---|---|
| Flutter analyze | No issues found |
| Flutter format (`--set-exit-if-changed lib test`) | Temiz |
| Flutter test | **692 geçti** (637 → +55) |
| Flutter debug APK | Derlendi (`app-debug.apk`) |
| Backend | Bu turda değişmedi |

## 23 Ağustos 2026 — Aşama 01, Grup 8: özet ekranının hero metriği

Kapsam varken tek bir "net" hangi neti sorduğunu söylemiyordu; artık ay iki
tarafıyla birlikte okunuyor.

- **Aylık rapor filtresiz okunduğunda kırılım da döndürüyor**
  (`scopeBreakdown`): işletme ve şahsi tarafın gelir/gider/net tabloları ayrı
  ayrı. İki tarafın toplamı raporun kendi toplamına eşit — gelir/gider üreten
  her kayıt tam olarak bir kapsam taşıyor ve üçüncü bir kova yok
- **Kırılım sunucudan hazır geliyor** çünkü istemci finansal toplamı ikinci kez
  hesaplamaz. "İşletme neti" ile "şahsi çekim" bir çıkarma değil, ayrı ayrı
  toplanmış iki tablo; istemci çıkarsaydı ekrandaki sayı sunucununkiyle
  tutmayabilirdi
- **Sorgu sayısı değişmedi.** Toplamlar `SUM` yerine kapsama göre `GROUP BY`
  ile okunuyor; en fazla iki satır dönüyor ve toplam onların toplamı. Kırılımı
  ikinci bir tur sorguyla almak özet ekranının ilk isteğini iki katına
  çıkarırdı. Bounded query-count ölçüsü olduğu gibi geçiyor
- **Filtreli okuma kırılım taşımıyor:** rapor zaten tek tarafı anlatıyor,
  kırılım göndermek dışlanan tarafı sıfır gösterip "o tarafta hiç hareket yok"
  dedirtirdi
- **Ekranda üç sayı:** `İşletme neti` (hero), `Şahsi çekim` ve `Bu ayın neti`.
  Kapsam boyutu görünmeyen kullanıcıda ekran bugünkü hâlini koruyor; bir taraf
  seçiliyken hero o tarafın netini adıyla gösteriyor
- **Aşama belgesinden bilerek sapıldı:** üçüncü sayı `kasa değişimi` diye
  planlanmıştı, `Bu ayın neti` oldu. Rapor gideri harcandığı gün tanıyor — kart
  harcaması aynı ay gider yazılır, borcu bir sonraki ay ödenir — dolayısıyla ilk
  iki sayının toplamı kasadaki değişim değil. "Kasa değişimi" demek, ekrandaki
  üç sayıyı toplayan kullanıcıya kasada olmayan bir para söylemek olurdu.
  Kasanın gerçek hâli aynı ekranda `Hesap bakiyeleri` ve `Varlık durumu`
  bölümlerinde zaten duruyor
- **Şahsi tarafın adı sayının yönüne göre değişiyor** (`Şahsi çekim` /
  `Şahsi net`): çoğu ayda şahsi taraf yalnız harcamadır, ama şahsi bir gelir
  girilen ayda "çekim" demek artı bir sayıyı eksi gibi okuturdu
- **"Kâr" kelimesi ekranda hiç geçmiyor** ve bunu bir test koruyor

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dahil) | **803 geçti**, 1 atlandı (`GeminiLiveContractTests`) |
| Flutter analyze / format | No issues found, temiz |
| Flutter test | **700 geçti** (692 → +8) |
| Flutter debug APK | Derlendi |

## 23 Ağustos 2026 — Aşama 01, Grup 9: CSV kapsam kolonu ve yedek tatbikatı

Aşamanın son grubu. Kapsam artık kullanıcının dosyalarında da yazılı.

- **İşlem CSV'si `scope` kolonu taşıyor**, `type`'ın hemen yanında: ikisi de
  kaydın ne olduğunu söyleyen boyutlar ve satırı okuyan kişi "expense,
  personal" diye yan yana okuyor. Kapsamsız bir dosya, kullanıcının kendi
  arşivinde aynı hesaptan aynı kategoriye yazılmış iki kaydı bir daha ayıramaz
  hâle getirirdi
- **İçe aktarma kolonu okumuyor** ve okumayacak: o ayrıştırıcı banka ekstresi
  içindir, kapsamı zincirden çözer. Dışa aktarma okumak ve arşivlemek için;
  veri taşımanın tek yolu yedek/geri yükleme
- **Yolda sessiz bir kırılma bulundu ve kapatıldı.** İstemci, kendi dışa
  aktarımını içe aktarma ekranında **tam başlık dizesiyle** tanıyordu. Kapsam
  kolonu o dizeyi değiştirdiği anda koruma sessizce kalkacak, kullanıcı kendi
  dosyasını banka importer'ına verip her hareketi ikinci kez yazdırabilecekti.
  Tanıma artık yalnız bu dosyada bulunan kolonlara bakıyor
  (`transactionDate` + `isCancelled`; hiçbir banka ekstresinde `isCancelled`
  yoktur) ve bir test hem eski hem de gelecekte bir kolon daha eklenmiş
  başlığın tanındığını koruyor
- **Runbook** v6'ya göre zaten yazılmıştı (Grup 2); bu turda tatbikata kapsam
  doğrulama adımı eklendi, hata tablosundaki eskimiş `v1` satırı v2–v5
  reddine güncellendi, CSV ile yedeğin aynı şey olmadığı açıkça yazıldı.
  Geri yüklemede kapsamın korunduğunu gerçek SQL üzerinde çalışan
  `Backup_ValidatesAndRestoresCompleteSyntheticGraphToEmptyOwner` kanıtlıyor
- Eskimiş bir kod yorumu da düzeltildi: doğrulama özeti "v2 hâlâ kabul
  ediliyor" diyordu; yalnız v6 okunuyor

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dahil) | **804 geçti**, 1 atlandı (`GeminiLiveContractTests`) |
| Flutter analyze / format | No issues found, temiz |
| Flutter test | **701 geçti** |
| Flutter debug APK | Derlendi |

## 23 Ağustos 2026 — Aşama 01 kabul turu (Pixel 8 + gerçek API + gerçek SQL)

Aşamanın son çıkış koşulu karşılandı. Kurulum: SQL container healthy, API
güncel derlemeyle `http://localhost:5284` (live/ready 200), Pixel 8 emulator,
debug APK `API_BASE_URL=http://10.0.2.2:5284`.

**Otomatik senaryolar** — `integration_test/stage01_scope_acceptance_test.dart`,
cihazda çalıştı, üçü de geçti. Her kayıt kapsam **göndermeden** oluşturuldu;
kapsamı sunucu türetti:

- **Kasap:** dükkân kasası, 600 satış + 200 mal alımı → işletme neti 400.
  Ardından aynı kasadan 300 market alışverişi → **işletme neti kıpırdamadı**,
  şahsi taraf −300, ayın neti 100. Bakiye üç kapsam okumasında da 1.100.
  Filtreli okuma kırılım taşımadı; feed işletme tarafında iki, şahsi tarafta
  bir satır gösterdi
- **Manav + terzi:** işletme kategorisine yazılan bir gider çipten şahsi
  seçilerek istisna edildi (işletme neti 1.000, şahsi −150). İkinci esnaf
  kaydolduğunda kendi tablosu boş geldi ve birincinin kaydını **hiçbir
  kapsamda** görmedi
- **Ev hâli:** "işletmem yok" diyen kullanıcıda kayıt sessizce şahsi tarafa
  yazıldı; işletme tarafı 0 kaldı

**Elle gezilen ekran** — aynı verinin uygulamadaki hâli:

- Özet başlığının altında `Hepsi · İşletme · Şahsi` anahtarı; hero
  `İşletme neti ₺4.250,00`, altında `Şahsi çekim −₺1.275,50` ve
  `Bu ayın neti ₺2.974,50`. Üç sayı birbirini tutuyor
- Anahtar `İşletme`ye alınınca gider 3.425,50 → 2.150,00 düştü, kategori
  listesi 2 kategoriden 1'e indi, hero `Yalnız işletme tarafı` yazdı
- `Varlık durumu` ve `Hesap bakiyeleri` filtre açıkken **toplam gösterdiklerini
  yazdı** ve değişmedi (₺3.974,50)
- `İşlemler` başlığı `İşlemler · İşletme` oldu ve market satırı listeden düştü
- Gider formunda kategori seçilince kapsam çipi `İşletme` olarak doldu ve
  altında "Kategorinin varsayılanından geldi" yazdı; `Şahsi`ye dokununca
  "Bu kayıt için siz seçtiniz." oldu

**Kabul turunun iki bulgusu:**

- **Hesap, kart ve kategorinin varsayılan kapsamı uygulamadan ayarlanamıyor.**
  Alan API'de var, Flutter istemcisi ne gönderiyor ne gösteriyor. Zincirin orta
  halkası bu yüzden yalnız API'den kurulabiliyor; uygulamada kapsam kategoriden
  çözülüyor ve istisna çiple düzeltiliyor. Aşamanın vaadi bu hâliyle
  karşılanıyor — ama tek hesabına "dükkân kasası" deyip her kaydı oradan
  işletme saymak isteyen esnaf bunu yapamıyor. `docs/backlog.md` 5. madde
- **Pixel 8 AVD'de uygulama Impeller ile ilk kareyi çizmiyor**; süreç yaşıyor,
  Dart VM açılıyor, ekran Flutter logosunda kalıyor.
  `--ez enable-impeller false` ile açılıyor. Uygulama hatası değil, emulator
  grafik yığını; `documentation/local-setup-and-acceptance.md` sorun giderme
  bölümüne yazıldı

Turda 08:35'ten beri çalışan **eski derlemeli** bir API örneği bulundu ve
durduruldu; kabul güncel derlemeye karşı yürütüldü ve API o hâliyle çalışır
bırakıldı.

## 23 Ağustos 2026 — Aşama 01 kapandı, Aşama 02 açıldı

- **Aşama 01 kullanıcı onayıyla kapandı.** Sekiz çıkış koşulunun sekizi
  karşılandı; belge `docs/archive/stages/` altına taşındı ve tamamlanma kaydı
  (commit zinciri, son kontroller, sapmalar, çıkan açık işler) oraya yazıldı.
  `stages/README.md` ve `PROJECT-ROADMAP.md` durumu `Tamamlandı`
- **Aşama 02 açıldı** ve zincir belgelerinde **Aktif** olarak işaretlendi
- **ADR 0014 yazıldı: "ekonomik olay tanır, ödeme taşır."** Aşamanın karar
  kapısı ve Grup 1'i. Kural yeni değil — kart harcaması, kart ödemesi, transfer
  ve borç açılışı bugün zaten böyle davranıyor; ADR bunu ilk kez yazıya geçirdi
  ve cari hesaba nasıl uygulanacağını sabitledi (borçlandırma tanır, tahsilat
  taşır; cari bakiye projection'dır; tahsilat kategori ve kapsam taşımaz).
  Dört alternatif gerekçesiyle reddedildi. Fiş okumanın "faturayı ödemedim"
  yolundaki tutarsızlık kayda geçti ve Aşama 03'e devredildi
- **ADR'nin durumu `Öneri`**: kabul edilmeden Aşama 02'nin koduna
  başlanmıyor (`AGENTS.md`, "Kalite ve aşama geçişi"). Kod tarafında bu turda
  hiçbir değişiklik yapılmadı

## 23 Ağustos 2026 — Aşama 02, Grup 1 ve 2: karar kapısı ve cari domaini

- **ADR 0014 kullanıcı onayıyla kabul edildi.** Bir kayıt ya ekonomik olayı
  tanır ya ödemeyi taşır; ikisini birden yapması ancak olay ile ödemenin aynı
  ana düşmesidir. Kural yeni değil — kart, transfer ve borç modelleri bugün
  zaten böyle davranıyor — ama ilk kez yazıya geçti ve cari hesaba nasıl
  uygulanacağını sabitledi
- **Domain katmanı yazıldı:** `Counterparty`, `CounterpartyCharge`,
  `CounterpartyPayment`, `CounterpartyBalance`. 17 yeni domain testi
- **Grup yalnız domaine dokundu.** Tipler EF modeline girmediği için migration
  üretilmedi ve `HasPendingModelChanges` temiz kaldı; kalıcılık Grup 3'ün işi.
  Aşama 01'de migration'ın domain checkpoint'ine girme sebebi (model/şema
  örtüşme testi) burada oluşmadı
- **Yön için ikinci bir enum açılmadı:** `DebtDirection` yeniden kullanılıyor,
  çünkü sorduğu soru aynı — yükümlülük kimin üzerinde
- **Yön kategorinin türünü belirliyor**: alacak doğuran borçlandırma gelir
  kategorisi, borç doğuran gider kategorisi ister; tutmayan istek reddediliyor
- **Tahsilat ne kategori ne kapsam taşıyor** ve bunu bir test koruyor: kategori
  "ne satıldı" sorusunu cevaplar ve o soru borçlandırmada sorulmuştur; kapsam
  gelir/gider raporunu böler, tahsilat o rapora hiç girmez
- **Aşama belgesinin yazmadığı iki karar verildi ve gerekçesiyle yazıldı:**
  pasif karşı tarafa yeni borçlandırma yazılamaz ama **tahsilat yazılabilir**
  (aksi hâlde açık bakiye kapatılamaz hâle gelirdi); **fazla tahsilat
  kırpılmaz**, taraf eksiye düşer (kırpmak kullanıcının parasını ekranda yok
  ederdi — aynı hatanın kart tarafındaki hâli backlog 1. maddede)

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dâhil) | **821 geçti**, 1 atlandı (`GeminiLiveContractTests`) |
| Migration | Üretilmedi ve gerekmedi; `HasPendingModelChanges` temiz |
| Flutter | Bu turda değişmedi |

## 24 Ağustos 2026 — Aşama 02, Grup 8: yedek v7 ve cari defterin dışa aktarımı

- **Yedek şeması v7.** Karşı tarafın kendisi (ad, not, aktiflik) ve cari
  defterin iki hareket türü yedeğe girdi. Geri yükleme gerçek SQL üzerinde
  kayıpsız doğrulandı: üç karşı taraf, iki borçlandırma, iki tahsilat
- **Sözleşme karşı tarafı artık adla değil kimlikle gösteriyor.** v6 adı
  taşıyor ve geri yüklerken addan yeniden kuruyordu; karşı taraf kendi
  kaydıyla dosyaya girdiğine göre ad yedeğin içinde tek yerde durmalı
- **v6 yükseltilmiyor, `restore.unsupported_version` ile reddediliyor.** O
  dosyada cari defter hiç yok; karşı tarafı bakiyesiz kurmak kullanıcının
  alacağını sessizce sıfırlamak olurdu. v2–v5 için kapsam boyutunda verilen
  kararın aynısı (ADR 0013)
- **Pasifleştirme geri yüklemede hareketlerden sonra uygulanıyor** (hesap ve
  kategorilerdeki sıranın aynısı). Ters sıra, pasif bir müşterinin geçmişini
  geri yüklenemez yapardı — borçlandırma yalnız aktif karşı tarafa yazılabilir
- **Kullanıcı kararı: işlem CSV'sine karşı taraf kolonu eklenmedi; cari defter
  kendi dosyasını aldı** (`GET /api/v1/exports/counterparty-ledger.csv`).
  İşlem CSV'si `BudgetTransaction` tablosunun dökümüdür ve cari hareket orada
  hiç bulunmaz — kolon her satırda boş kalırdı. İki kayıt türünün alan listesi
  dosyada da bilerek farklı: borçlandırma kategori ve kapsam taşır, hesap
  kolonu boştur; tahsilat hesap taşır, kategori ve kapsam kolonları boştur
  (ADR 0014). Cari CSV'si de işlem CSV'si gibi **geri yüklenemez**
- Cari dosyası Veri araçları > Yedek sekmesine kendi kartıyla girdi ve kendi
  özet cümlesini kuruyor (`n cari hareket satırı`)

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (SQL dâhil) | **838 geçti**, 1 atlandı (`GeminiLiveContractTests`) |
| Flutter analyze | No issues found |
| Flutter format | Temiz |
| Flutter test | **715 geçti** |
| Flutter debug APK | Derlendi |
| Migration | Üretilmedi ve gerekmedi; şema değişmedi (yedek dosya biçimi değişti) |

## 24 Ağustos 2026 — Aşama 02 kabul turu (Pixel 8 + gerçek API + gerçek SQL)

Tur **Aşama 01'in kabul hesabıyla** yürütüldü (`stage01.kabul@example.test`):
dükkânın zaten bir geçmişi var ve aşamanın vaadi o geçmişin üstüne geldi. Her
ölçü fark olarak alındı.

**Otomatik senaryolar** — `integration_test/stage02_counterparty_acceptance_test.dart`,
cihazda çalıştı, ikisi de geçti:

- **Veresiye defteri:** üç veresiye satış (400+350+250) → gelir **1.000 arttı**,
  kasa kıpırdamadı, net varlık 1.000 arttı ve alacak bir kez sayıldı. İki kısmi
  tahsilat (400+200) → kasa 600 oldu, **gelir ikinci kez sayılmadı**, net varlık
  değişmedi (alacak kasaya taşındı). Cari bakiye 400. Feed beş boyutu doldurdu:
  üç `income`/`counterparty`, iki `neutral`; hepsi `canCancel`. 200'lük tahsilat
  iptal edilince kasa 400'e döndü ve açık bakiye 600 olarak yeniden doğdu
- **Yedek v7 ve cari dosyası:** yedek `schemaVersion 7` ve üç yeni koleksiyonu
  dolu taşıdı; her sözleşme karşı tarafını **kimlikle** gösterdi (`counterpartyName`
  alanı dosyada yok). Cari CSV'sinde borçlandırma satırı kategori ve kapsam
  taşıdı, hesap kolonu boştu; tahsilat satırı hesap taşıdı, kategori ve kapsam
  kolonları boştu

**Elle gezilen ekran:**

- `Diğer > Cari hesap` kapısı `Borç ve alacaklar`ın hemen üstünde; liste iki
  karşı tarafı net işaretiyle gösterdi (`₺600,00`, `₺400,00`, ikisi de
  "Sizden alacağı yok, size borçlu")
- Ayrıntı: `Size borcu ₺600,00 / Sizin borcunuz ₺0,00 / Net ₺600,00`, dört
  eylem (veresiye satış, vadeli alım, tahsilat, ödeme), hareket geçmişinde üç
  satış, iptal edilmiş tahsilat `İptal edildi` rozetiyle soluk, geçerli
  tahsilat nötr mavi tonda (ADR 0008)
- `Veri araçları > Yedek`: yeni `Cari hareket CSV dosyası` kartı; önizleme
  `10 cari hareket satırı` dedi ve başlık satırı `counterpartyName` taşıdı.
  Uygulama yedeğinin özeti `Yedek sürümü: 7 — 53 kayıt`

**Kabul turunun bulgusu — düzeltildi:**

- **Karşı taraf ayrıntısı gerçek API'de hiç açılmıyordu.** Ekran sözleşmeleri
  `GET /api/v1/debts` ile okuyor ama **zorunlu** `asOfDate` parametresini
  göndermiyordu; sunucu `request.invalid_format` döndürüyor, ayrıntı ekranı
  hataya düşüyordu. Widget testleri sahte repository kullandığı için bunu
  göremezdi. Repository artık borç ekranıyla aynı parametreyi gönderiyor ve
  bir test tarihin gittiğini sabitliyor. Kalan tutar kalıcı bir kolon değil,
  bir tarihe göre hesaplanan projection'dır; tarihsiz sorulamaz

**Kabul turunun verisi sentetiktir** ve kabul hesabının defterinde kalmıştır:
iki `Kabul Manavı …` karşı tarafı, altı borçlandırma ve dört tahsilat. Aynı
tur yeniden çalıştırılabilir; her tur kendi kasasını ve kendi karşı tarafını
açar.

## Açık kararlar ve riskler

- ~~Eski repoda 16 commit push edilmemiş~~ — kapandı: commit'ler
  `origin/feat/mobile-data-tools-ux`'e gönderildi ve `main`'e merge edildi
  (`1af11f9`). Eski repo artık eksiksiz ve arşiv olarak tam
- Devralınan açık işler `docs/backlog.md` içinde (fazla ödenmiş kart bakiyesi,
  bütçe ekranı, fiş akışının cihaz kabul turu, fiş veri sınırı kararı)
- Repo sahipliği (kişisel hesap mı organizasyon mu) ve lisans kararı
  verilmedi; ürün ticari olarak sunulacaksa ikisi de netleşmeli

## Sıradaki tek küçük görev

- **Aşama 03, Grup 3: tekrarlayan planda bitiş sınırı.** Plan isteğe bağlı
  bitiş tarihi ve/veya tekrar sayısı alacak; önce dolan sınırdan sonra yeni
  occurrence üretmeyecek ve geçmişi silmeden pasifleşecek.

## 24 Ağustos 2026 — Aşama 02 kapandı, Aşama 03 açıldı

- **Aşama 02 kullanıcı onayıyla kapandı.** Dokuz çıkış koşulunun dokuzu
  karşılandı; belge `docs/archive/stages/` altına taşındı ve tamamlanma kaydı
  (commit zinciri, son kontroller, belgede yazmayan kararlar, kabul turunun
  bulgusu) oraya yazıldı. `stages/README.md` ve `PROJECT-ROADMAP.md` durumu
  `Tamamlandı`
- **Aşama 03 — Yükümlülük ve vade açıldı** ve zincir belgelerinde **Aktif**
  olarak işaretlendi. ADR kapısı yok; kod Grup 1'den başlayabilir
- Bu turda kod değişmedi; yalnız karar belgeleri güncellendi

## 24 Ağustos 2026 — Aşama 03, Grup 1: yükümlülük domaini

- **`Obligation` ekonomik olayı tanıyor:** ödenecek yön gider, tahsil edilecek
  yön gelir; kategori ve kapsam zorunlu, karşı taraf isteğe bağlı. Hesap alanı
  taşımadığı için kayıt anında kasa değişmiyor
- **`ObligationSettlement` nakdi taşıyor:** kategori ve kapsam taşımıyor;
  tahsilat hesabı artırıyor, ödeme azaltıyor ve aynı gelir/gideri ikinci kez
  yazmıyor
- **Kapanış idempotent:** ikinci `Settle` çağrısı ilk settlement'ı döndürüyor.
  Veritabanı tekilliği ve eşzamanlı istek kanıtı kalıcılığın ekleneceği Grup
  2'de tamamlanacak
- **Gecikme saklanmıyor:** durum `Open`, `Settled`, `Cancelled`; gecikme
  `IsOverdueOn(asOfDate)` ile vade ve sorgu tarihinden türetiliyor
- Belge tarihi sistemin UTC kayıt tarihinden ileri olamıyor. Vade geçmişte veya
  gelecekte olabiliyor fakat belge tarihinden önce olamıyor
- İptal, yükümlülükle varsa settlement'ı birlikte UTC damgasıyla iptal ediyor;
  fiziksel silme yok
- Grup yalnız Domain'e dokundu; EF modeline tip eklenmedi, migration/API/Flutter
  değişikliği oluşmadı

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend test (gerçek SQL dâhil) | **851 geçti**, 1 atlandı (`GeminiLiveContractTests`) |
| Domain testleri | **235 geçti**; `ObligationTests` 13 yeni vaka |
| Migration | Üretilmedi ve gerekmedi; EF modeli değişmedi |
| Flutter | Bu turda değişmedi |

## 24 Ağustos 2026 — Aşama 04, Grup 2: gün sonu kasa sayımı (Domain)

- `CashCount` bir para hareketi değil **gözlemdir**: hesap bakiyesine dokunmaz,
  gelir/gider yazmaz, tek başına hiçbir rapora girmez
- **Beklenen tutar saklanmıyor.** Fark `DifferenceFrom(expectedBalance)` ile
  okunduğu anda türetiliyor; aynı sayım, bir hareket sonradan iptal edilince
  farklı bir fark veriyor ve testi bunu kanıtlıyor. Saklansaydı kayıt doğduğu
  andan itibaren eskiyen ikinci bir gerçek olurdu
- **Onaysız hiçbir finansal kayıt üretilmiyor** (grubun çıkış ölçütü). Düzeltme
  ikinci ve ayrı bir eylem: `RecordAdjustment` tek `BudgetTransaction` kimliği
  bağlıyor, idempotent ve bir sayımın ikinci düzeltmesi reddediliyor
- Aynı gün + aynı hesabın ikinci sayımı öncekini **iptal ediyor, üzerine
  yazmıyor**; eski gözlem tutarıyla birlikte kalıyor
- Sayılan tutar `Money` değil: sıfır meşru (boş kasa da sayılır), negatif değil.
  Yalnız kullanıcının kendi, aktif ve **nakit** hesabı sayılabiliyor
- Bu grup yalnız Domain'e dokundu; `CashCount` ve Grup 3'ün `PosSettlement`
  tipi için EF modeli, migration ve yazma yolu Grup 4'e alındı — ikisini SQL'den
  okuması gereken ilk grup odur ve kalıcılığı bölmek migration zincirini
  gereksiz uzatırdı. Bu kapsam netleştirmesi aşama belgesine yazıldı

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (gerçek SQL dâhil) | **887 geçti**, 1 atlandı (`GeminiLiveContractTests`) |
| Domain testleri | **255 geçti** (17'si yeni `CashCountTests`) |

Flutter tarafına dokunulmadı; bu grup yalnız Domain katmanıdır.

## 24 Ağustos 2026 — Aşama 04, Grup 3: POS tahsilatı (Domain)

- `PosSettlement` ADR 0014'ün ayrımını tek kaydın **iki anına** koyuyor:
  tahsilat günü gelir **brüt** tutar kadar tanınıyor ve komisyon ayrı gider
  yazılıyor, hesap bakiyesi kıpırdamıyor; geçiş günü hesap **net** tutar kadar
  artıyor ve hiçbir gelir/gider yeniden yazılmıyor. Grubun çıkış ölçütü tek
  testte duruyor: gelir bir kez, komisyon bir kez
- **Komisyon brüte eklenmiyor ve ondan düşülerek gizlenmiyor.** Net tutarı gelir
  yazmak, kesilen faturayı küçültür ve komisyonu görünmez bir gidere çevirirdi.
  Komisyon `Money` değil: sıfır meşru, her kartta komisyon kesilmez
- **Oran saklanmıyor, paradan çözülüyor** (ADR 0009'un aynı kararı). Oran ve
  tutar ayrı ayrı saklansaydı ikisi ayrı ayrı düzenlenip sessizce çelişirdi
- `PosTransitBalance` yoldaki parayı veriyor: bekleyenlerin **net** toplamı,
  kalıcı kolon değil ve hesap türü değil (ADR 0015). İptal edilmiş ve geçmiş
  tahsilatlar sayılmıyor — aynı parayı iki yerde göstermek olurdu
- Para banka hesabına geçiyor; kasa kart ödemesi alamıyor. `MarkTransferred`
  idempotent ve ikinci bir günle işaretleme reddediliyor

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (gerçek SQL dâhil) | **904 geçti**, 1 atlandı (`GeminiLiveContractTests`) |
| Domain testleri | **272 geçti** (17'si yeni `PosSettlementTests`) |

Flutter tarafına dokunulmadı; bu grup da yalnız Domain katmanıdır.

## 24 Ağustos 2026 — Aşama 04, Grup 4 (1/2): kalıcılık, bakiye ve net varlık

- `AddCashCountsAndPosSettlements` iki tabloyu kurdu. İkisi de **boş doğuyor**;
  zorunlu kolonlar backfill istemiyor, kalıcı DEFAULT bırakılmıyor ve mevcut
  hiçbir tabloya kolon eklenmiyor. Yükseltme `BusinessFinance` ve
  `BusinessFinanceApiSqlTests` veritabanlarına uygulandı
- **Türetilen hiçbir şey kolon değil**: net tutar, komisyon oranı, "yolda mı",
  beklenen bakiye ve fark şemada yok. Migration testi bu yokluğu açıkça sınıyor
- `CashCounts` üzerindeki filtreli tekil indeks (`IsCancelled = 0`) bir gün ve
  bir kasa için tek açık sayım bırakıyor; gerçek SQL testinde ikinci açık sayım
  reddediliyor, iptal edip yenisini yazma yolu çalışıyor
- Geçmiş POS tahsilatı hesap bakiyesine **net** giriyor, yoldaki hiç girmiyor.
  Net varlık `moneyInTransit` taşıyor ve **iki sayının farkı tam olarak yoldaki
  tutar** — grubun ölçütü gerçek SQL testinde kapıya bağlandı
- Özet ekranına `Yolda` satırı eklendi (alt başlık `POS tahsilatı`), yolda para
  yokken çizilmiyor. Arayüz ADR 0015'in kelimesini kullanıyor, `bloke` demiyor
- Gelişmiş raporun sabit SQL komut kapısı 61'den **63**'e çıktı: biri geçmiş
  tahsilatı hesap bakiyesine koyan, biri yoldakini toplayan iki gruplanmış
  sorgu. İkisi de tahsilat adediyle büyümüyor
- **Kalan:** POS'un gelir/gider raporunda tanınması (brüt gelir + komisyon
  gideri) ve yazma uçları. Bugün tablo boş olduğu için gözlenebilir bir
  tutarsızlık yok, ama yazma açılmadan önce kapatılacak

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (gerçek SQL dâhil) | **907 geçti**, 1 atlandı (`GeminiLiveContractTests`) |
| Flutter analyze | No issues found |
| Flutter format | 227 dosya, değişiklik gerektirmedi |
| Flutter test | **735 geçti** |
| Android debug build | `app-debug.apk` üretildi |

Not: migration'ı üretebilmek için yerelde çalışan `BusinessFinance.Api` süreci
kullanıcı onayıyla durduruldu; yeniden başlatılmadı.

## 24 Ağustos 2026 — Aşama 04, Grup 4 (2/2): POS satışının raporda tanınması

- POS satışı **tahsil edildiği gün** rapora giriyor, geçtiği gün değil: brüt
  tutar gelire, komisyon ayrı gider olarak dönem toplamlarına, kategori
  dağılımına ve nakit akışı eğilimine katılıyor. Geçiş günü rapora hiçbir şey
  eklemiyor — eklerse aynı satış iki kez sayılırdı
- **Komisyon bütçeyi tüketiyor**: kendi kategorisi olan, o gün tanınmış gerçek
  bir gider. Brüt tutar tüketmiyor çünkü o bir gelir ve bütçe gider bütçesi
- Gerçek SQL testi tanımayı kapıya bağladı: iki açık tahsilatın brütü (1500)
  gelire, komisyonları (30) gidere giriyor; geçmiş olanın geçiş günü hiçbir şey
  eklemiyor ve iptal edilen hiç görünmüyor
- Sabit SQL komut kapısı 63'ten **69**'a çıktı: iki dönemin gelir ve komisyon
  toplamları, trend ve bütçe sapması. Altı gruplanmış okuma, hiçbiri tahsilat
  adediyle büyümüyor
- Yazma uçları bu grupta açılmadı; tükettikleri ekranlarla birlikte **Grup 7**'ye
  alındı (Aşama 03'te yükümlülük uçlarında verilen kararın aynısı)

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (gerçek SQL dâhil) | **907 geçti**, 1 atlandı (`GeminiLiveContractTests`) |

Flutter tarafına dokunulmadı; bu adım yalnız sunucu raporlarıdır.

## 24 Ağustos 2026 — Aşama 04, Grup 7 (1/2): kasa ve POS yazma uçları

- **Sıra kararı**: Grup 7, Grup 5'ten önce yapılıyor. Grup 5'in üçüncü sekmesi
  `Kasa` ekranına işaret ediyor; o ekran ve onu besleyen uç burada doğmadan
  sekme boş bir yere açılır ve grubun kendi ölçütü ilk günden ihlal olurdu
- Yedi uç açıldı: sayımın günü/geçmişi/oluşturulması/farkın onaylanması ve
  tahsilatın listesi/oluşturulması/geçişin işaretlenmesi
- **Sayım bir gözlemdir**: yazıldığında ne bakiye ne rapor kıpırdıyor. Fark
  ancak açık onayla **tek** gelir/gider kaydına dönüşüyor ve o kayıt kapsamını
  sayımdan alıyor — kategoriden yeniden türetilseydi aynı sayım farklı günlerde
  farklı kapsam üretebilirdi
- Beklenen bakiye ve fark **yalnız günün açık sayımında** dönüyor: geçmiş bir
  günün farkını bugünkü bakiyeye karşı hesaplamak, aradaki bütün hareketleri o
  günün farkına yazmak olurdu
- Aynı gün ikinci sayım öncekini iptal ediyor ve ikisi tek `SaveChanges`
  sınırında yazılıyor; SQL'deki filtreli tekil indeks aynı kuralı zaten tutuyor
- POS tarafında tahsilat günü tanıyor, geçiş günü taşıyor: geçişten sonra hesap
  net kadar artıyor, yoldaki toplam sıfırlanıyor ve rapora hiçbir şey eklenmiyor
- Komisyon **ya tutar ya oran** olarak alınıyor; ikisi birden gönderilirse
  istek reddediliyor. Oran tutara çevriliyor, saklanan tek şey tutar
- `moneyInTransit` liste penceresinden bağımsız okunuyor: yolda olan para,
  kullanıcının hangi aya baktığından etkilenmemeli

| Kontrol | Sonuç |
|---|---|
| Backend build (Release) | 0 uyarı, 0 hata |
| Backend format (`--verify-no-changes`) | Temiz |
| Backend test (gerçek SQL dâhil) | **914 geçti**, 1 atlandı (`GeminiLiveContractTests`) |

Grubun ikinci yarısı Flutter ekranlarıdır (`features/cash/`, POS tahsilatı) ve
sıradaki iştir.

## 24 Ağustos 2026 — Aşama 04, Grup 7 (2/2) ve Grup 5

- Kasa/POS uçları açık Dart modelleri, repository ve controller katmanlarıyla
  Flutter'a bağlandı. `Kasa` sayfasında `Gün sonu` ve `POS tahsilatları` alt
  sekmeleri var; sayım farkı istemcide hesaplanmıyor, POS brüt/komisyon/neti
  ayrı okunuyor
- `FinancialDataChanges` iş anlamına göre ayrıldı: sayım yalnız Kasa'yı,
  farkın açık onayı finansal yüzeyleri, POS tanıma ile geçiş farklı hedefleri
  yeniliyor. Feed, yeni kaynakları Grup 8'de öğrenene kadar yükseltilmiyor
- Controller'lar shell profil/kapsam değişimlerinde yeniden çizilen sayfadan
  daha uzun yaşıyor ve tek yerde dispose ediliyor; yeniden çizim ağ isteği ve
  listener sızıntısı üretmiyor
- Ana shell dört hedefi koruyor. Üçüncü hedef işletme profilinde `Kasa`, kişisel
  profilde `Bütçeler`; yerinden inen hedef `Diğer` altında. Profil cevabı
  sonradan değişince ikisi birlikte yer değiştiriyor, özellik kapanmıyor
- `Kredi kartları` arayüz adı ADR 0015 uyarınca `Kredi kartlarım` oldu;
  tahsilat tarafı yalnız `POS tahsilatları` adını kullanıyor
- Yeni Flutter testleri para string hassasiyetini, kasa/POS mutation hedeflerini,
  iki profilde gezinmeyi ve Kasa'nın iki alt ekranını 2.0× metin ölçeğinde
  erişilebilirlik kapısıyla doğruluyor

| Kontrol | Sonuç |
|---|---|
| Flutter analyze | No issues found |
| Flutter format | Temiz |
| Flutter test | **742 geçti** |
| Flutter debug APK | Oluşturuldu (`API_BASE_URL=http://10.0.2.2:5284`) |

Sıradaki görev Aşama 04 Grup 6'dır: `İşlem ekle` menüsünü dört niyet başlığına
taşımak.

## 27 Ağustos 2026 — Aşama 06 Grup 3: cihaz üstü hatırlatma

- Vadesi gelen kayıtlar için hatırlatma **telefonun kendi zamanlayıcısına**
  kuruluyor: internet gerektirmiyor, geliştirme makinesi kapalıyken de çalışıyor.
  Sunucuda tek satır kod ve tek kolon şema değişmedi
- Kapı `Diğer → Hatırlatmalar`. `Hesabım` içinde değil: bu bir cihaz ayarıdır ve
  aynı hesaba başka bir telefondan girildiğinde o telefon kendi kararını taşır
- Ekran **kademeli**: kapalıyken yalnız tek anahtar duruyor. İzin ancak kullanıcı
  anahtarı açtığında isteniyor; reddedilirse anahtar kapalı kalıyor, ekran bunu
  söylüyor ve uygulama sessizce çalışmaya devam ediyor
- Kaynak kanonik planlanan projection (30 günlük ufuk); istemci **ikinci bir vade
  mantığı kurmuyor**. Yeniden kurma tek tek iptalin yerine geçiyor: her
  senkronizasyon `cancelAll` ile başlıyor, ödenen kalemin bildirimi listede
  olmadığı için kendiliğinden düşüyor
- Tetikleyici iki tane: oturum açılışı ve `FinancialDataChanges.planningRevision`.
  Yalnız planlanan hedefe bağlı — gün sonu sayımı gibi hatırlatmayı
  ilgilendirmeyen bir mutation telefonun bildirimlerini yeniden yazdırmıyor
- **Bildirim gün başına tek**: aynı güne düşen kalemler tek satırda toplanıyor
  (`2 ödenecek yükümlülük, 1 kart ekstresi`). Gövdede **tutar ve karşı taraf adı
  yok** — kilit ekranında görünen metin finansal bilgi taşımamalı
- Beş kova var; vergi takvimi kaleminin ayrısı **yok**, çünkü kalem tekrarlayan
  bir plandır ve öyle hatırlatılıyor
- Liste okunamazsa kurulu bildirimler **düşürülmüyor** ve bu ekranda yazıyor:
  dünkü hatırlatmayı silmek kullanıcıyı faturasından habersiz bırakırdı
- Oturum kapanınca ayar siliniyor ve bütün bildirimler iptal ediliyor
- Kesin alarm istenmiyor (`inexactAllowWhileIdle`); zaman dilimi cihazın o anki
  UTC farkından kuruluyor, üçüncü bir native bağımlılık eklenmedi
- Eklenen paketler: `flutter_local_notifications`, `timezone`. Android tarafında
  `RECEIVE_BOOT_COMPLETED` izni, eklentinin iki alıcısı ve core library
  desugaring
- Geçen kontroller: flutter analyze temiz, `dart format` temiz, **814 test
  geçti**, Android debug build üretildi

## 27 Ağustos 2026 — Aşama 06 Grup 4: varsayılan kapsam

- Hesap, kredi kartı ve kategori formuna **varsayılan kapsam** alanı eklendi.
  Kapsam türetme zincirinin orta halkası (kaynağın etiketi) artık uygulamadan
  kuruluyor; tek hesabına "dükkân kasası" diyen esnaf her kaydı tek tek
  işaretlemek zorunda değil
- Alanın **üç** konumu var: `Belirtilmedi · İşletme · Şahsi`. `Belirtilmedi`
  eksik veri değil, meşru bir cevap. Filtrenin `Hepsi`siyle aynı bileşende
  toplanmadı — orada boşluk "iki tarafı birden oku", burada "ben söylemiyorum"
- Alan yalnız kapsam boyutunu **gören** kullanıcıda çiziliyor; işletmesi
  olmayan kullanıcı üç formda da onu hiç görmüyor
- **Sessiz bir veri kaybı düzeltildi**: sunucudaki `PUT` yetkili ve
  gönderilmeyen `defaultScope` "kaldır" demek. Flutter üç güncellemede de alanı
  hiç göndermiyordu; API'den kurulmuş bir etiket, kullanıcı adı değiştirdiği an
  siliniyordu. Kategoride aynı kapı `defaultIsTaxDeductible`'ı da siliyordu — o
  alan bu ekranda düzenlenmiyor ama artık olduğu gibi geri gönderiliyor
- Backend'de tek satır değişmedi; sözleşme zaten alanı taşıyordu
- `docs/backlog.md` madde 5 kapandı
- Geçen kontroller: flutter analyze temiz, `dart format` temiz, **823 test
  geçti**, Android debug build üretildi

## 27 Ağustos 2026 — Aşama 06 Grup 5: fazla ödenmiş kart bakiyesi

- Kart borcunun kart başına `Math.Max(0, harcama − ödeme)` ile kırpılması
  **kaldırıldı**. Alacaklı bakiye artık net varlığa giriyor, kart dağılımında
  görünüyor ve kullanılabilir limiti limitin üstüne çıkarıyor. Ürün "fazla
  ödenen para kimin?" sorusuna artık tek cevap veriyor; cari hesap tarafı bu
  cevabı Aşama 02'den beri veriyordu
- Senaryonun gerçek yolu ödeme değil **iptal**: uygulama borcu aşan ödemeyi
  zaten reddediyor, ama ödenmiş bir harcamanın iptali kartı alacaklı bırakıyor
- **Taban iki yerde bilinçli olarak duruyor**, çünkü ayrı bir soruyu
  cevaplıyorlar: limiti aşmış kartta kullanılabilir tutar sıfırdır ve ekstre
  borcu negatif olmaz — ekstre "bu ay ne kadar ödemeliyim"in cevabıdır.
  Ekstrenin **devri** ise kırpılmıyor: geçen dönemden kalan alacak bu dönemin
  ekstresinden düşüyor, yoksa kartında parası olan kullanıcıdan borçlu olmadığı
  tutar isteniyordu
- Arayüz ad ve yön birlikte değişiyor: liste satırı `Kartınızda ₺500,00
  alacağınız var`, kart ayrıntısı `Kart alacağınız` (gelir tonu), Özet'in varlık
  kartı `Kart alacağı … net varlığa eklenir`. `Borç −₺500,00` hiçbir yerde
  yazmıyor
- Kırılan tek mevcut test `CalculateAvailableLimit`'in negatif borçta exception
  atmasını bekleyen testti; bilinçli olarak güncellendi
- `docs/backlog.md` madde 1 kapandı
- Yanı sıra: `SqlTestDatabase.ExecuteAsync` parametre dizisi nullable yapıldı;
  önceki gruplardan kalan tek derleyici uyarısı (CS8604) böylece düştü
- Geçen kontroller: backend build (**0 uyarı**) + format temiz + **1041 test**
  (gerçek SQL dâhil, 2 skip: Gemini ve Brevo canlı sözleşme testleri); Flutter
  analyze + format + **829 test** + Android debug build

## 27 Ağustos 2026 — Aşama 06 Grup 6: fiş/dekont cihaz kabul turu

Pixel 8 emulator'ünde, gerçek API + gerçek SQL + gerçek Gemini ile, Aşama 05'in
kabul hesabı üzerinde koşuldu. Belgelerin hepsi sentetiktir (HTML'den üretilmiş
PNG) ve tur bitince cihazdan silindi.

**Altı yolun hepsi tamamlandı:**

| Yol | Sonuç |
|---|---|
| Harcama | Market fişi okundu: tutar 280, tarih, ad ve kategori önerildi; **ödeme kaynağı boş bırakıldı** (ADR 0011) |
| Gelir | Tahsilat makbuzu 2.400 okundu, kategori `Satış geliri`, kapsam kategoriden `İşletme` |
| Vadeli fatura | `Bu faturayı ödediniz mi?` çıktı; `Henüz ödemedim` yükümlülük formunu açtı (hesap ve sıklık sormadan), son ödeme 2026-09-05 okundu |
| Taksitli fiş | Kart seçimine dallandı, plan 6 taksit / 3.600 önü dolu geldi; kaydedildikten sonra **güncel borç ₺0,00** kaldı — plan yalnız niyettir |
| İade | Eşleşen 280'lik harcama bulundu, onayla **iptal** edildi (silinmedi) |
| Dekont | Dört seçenekli karar sayfası; `Geri bekliyorum` borç/alacak planını açtı, ₺7,50 işlem ücreti **ayrı kayıt** olarak önerildi |

Turun sonunda aritmetik birebir tuttu: işletme neti −₺1.700 → **+₺60,00**
(+2.400 gelir − 640 yükümlülük), şahsi çekim −₺300 → **−₺307,50** (280'lik
harcama iade ile iptal edildi, kalan yalnız 7,50'lik dekont ücreti). Taksit
planı ve borç/alacak gelir/gidere hiç girmedi.

**Turda iki kusur bulundu ve düzeltildi:**

- **Eşleşme bulunan iade fişi hiç açılmıyordu.** `JsonReaders.object` **değer**
  alır, anahtar değil; çağrı iç nesne yerine taslağın kendisini geçiyordu.
  Taslak da geçerli bir `Map` olduğu için hata ancak `transactionId` aranırken
  çıkıyor ve ekranda "Sunucudan beklenmeyen bir fiş yanıtı alındı" görünüyordu.
  Mevcut testler eşleşmeyi hep elle inşa ettiği için kusur görünmüyordu; iki
  yeni test artık gövdeden okuyor
- **Borç/alacak formunda kapsam alanı yoktu** (Aşama 01'de atlanmış).
  `DebtAgreement` kapsam taşımak zorundadır; kaynağı ve kategorisi kapsam
  taşımayan kullanıcıda sunucu isteği `scope_unresolved` ile reddediyor ve
  dekonttan gelen borç planı hiç kurulamıyordu. Alan eklendi: zincirin
  önizlemesini gösteriyor, çözülemezse **istek gitmeden** formda söylüyor

**Üç kusur backlog'a yazıldı** (6, 7, 8): sunucunun İngilizce hata metninin
kullanıcıya düşmesi, taksit akışındaki boş kart listesinin sessiz kalması, fiş
okumanın belgede yazan KDV'yi önermemesi. Üçü de tek satırlık düzeltme değil.

- `docs/backlog.md` madde 3 kapandı
- Geçen kontroller: flutter analyze temiz, `dart format` temiz, **835 test
  geçti**, Android debug build üretildi. Backend'e dokunulmadı

## 27 Ağustos 2026 — Aşama 06 Grup 7: bütçe ekranı iyileştirmeleri

Kayıttaki "kapsamı belirsiz" madde önce **on maddelik bir öneri listesine**
döndü, liste kullanıcıyla onaylandı ve maddelerin hepsi uygulandı — 06.2'ye
devredilmesi önerilen ikisi dâhil.

**Verilen üç karar:**

- **Bütçe gerçekten silinir**, iptal edilmez. "Silme yerine iptal" kuralı para
  hareketlerini korur; bütçe bir olay değil, kullanıcının kendine koyduğu bir
  sınırdır ve hiçbir tutarı beslemez. Pasifleştirme yolu bırakılmadı çünkü tekil
  indeks (`UserId, CategoryId, Year, Month`) yanlış kurulmuş bir sınırın
  **doğrusunun da** kurulmasını engelliyordu
- **Aynı kategorinin iki tarafı ayrı bütçelenmiyor**: indekse kapsam eklenmedi,
  şema açılmadı. Bunun yerine satır hangi tarafı sınırladığını yazıyor — sessiz
  bir yarım toplam, olmayan bir ikinci limitten daha yanıltıcıydı
- **Eşik uyarısı için altıncı bir renk rolü açılmadı** (ADR 0008): uyarı ile
  aşım aynı renkte olsaydı renk, aşılmamış bir sınır için alarm verirdi

**Uygulanan maddeler:**

| # | İş | Nerede |
|---|---|---|
| 1 | Geçen ayın bütçelerini kopyalama; bu ayda karşılığı olan kategori atlanıyor | `budgets_controller` |
| 2 | Kapsam alanı forma, kapsam etiketi satıra; zincir önizleniyor, çözülemezse istek gitmiyor | `budgets_page`, `budget_models` |
| 3 | (b) yolu: şema açılmadı, satır hangi tarafı sınırladığını yazıyor | karar |
| 4 | `DELETE /api/v1/budgets/{id}` + açık onaylı silme | `DeleteBudgetUseCase`, `BudgetEndpoints` |
| 5 | Eşik uyarısı (`budgetWarningThreshold`), aşımdan önce konuşuyor | `core/models/budget_threshold.dart` |
| 6 | Harcama dökümü: kanonik feed projection'ının daraltılmış okuması | `BudgetRepository.listSpending` |
| 7 | Düzenleme alanı `100.0000` yerine `100` gösteriyor | `MoneyText.editable` |
| 8 | O ay bütçesi olan kategori seçim listesinden düşüyor | `budgets_page` |
| 9 | Dönem seçici: sekiz ay geriye tek dokunuş, tek istek | `AppMonthPicker` |
| 10 | Özet'in `Bütçe durumu` kartı eşiği de bildiriyor ve tıklanabilir | `dashboard_page` |

**Bir tespit yanlış çıktı ve düzeltildi:** "bütçe Özet ekranında hiç görünmüyor"
denmişti; `Bütçe durumu` kartı zaten oradaydı. Gerçek boşluk daha dardı — kart
yalnız aşımı konuşuyor, eşiğe dayanmış bütçeyi "limit içinde" sayıyordu ve
karttan bütçe ekranına gidilmiyordu.

Yanı sıra iki gizli kusur kapandı: kapsamı çözülemeyen bütçe isteği sunucunun
İngilizce cümlesini ekrana düşürüyordu (backlog madde 6'nın tam örneği) ve
kapsamı `Şahsi` doğan bir bütçe, aynı kategorideki işletme harcamasını hiç
saymadan "kalan 500" diyebiliyordu.

- `docs/backlog.md` madde 2 kapandı
- Geçen kontroller: backend build (**0 uyarı**) + format temiz + **1042 test**
  (gerçek SQL dâhil, 2 skip: Gemini ve Brevo canlı sözleşme testleri); Flutter
  analyze + `dart format` temiz + **857 test** + Android debug build

## 28 Ağustos 2026 — Aşama 06 Grup 8: kabul turunda çıkan üç kusur

27 Ağustos kabul turunda bulunup backlog'a yazılan üç madde (6, 7, 8) kapandı.
Üçü de "tek satırlık düzeltme değil" diye ertelenmişti ve gerçekten öyle çıktı.

**Madde 6 — sunucunun İngilizce hata metni kullanıcıya düşüyordu.**
Kabul turunda `The scope could not be resolved from the request, the account or
the category.` cümlesi Türkçe arayüzde göründü. Sebep yapıda değil, kapsamdaydı:
çeviri zaten tek yerdeydi (`ApiException._localizedMessage`) ama sözlükte
karşılığı olmayan **her** kod sunucunun `detail` alanına düşüyordu.

Backend'in ürettiği kod envanteri çıkarıldı: ~250 kod, hepsi `<alan>.<sebep>`
kalıbında. Her birine elle cümle yazan bir sözlük ilk yeni koddan sonra yine
sunucunun cümlesine düşerdi, bu yüzden çözüm **üç katmanlı** oldu — tam kod →
kalıp (alanın Türkçe adı + sebebin şablonu) → nötr yedek. `detail` artık
hiçbir koşulda ekrana yazılmıyor; kapı testi bunu sızıntı işaretleri arayarak
tutuyor.

**Madde 7 — taksit akışında boş kart listesi sessizdi.** Boşluk `children.isEmpty`
ile ölçülüyordu; fişten gelen mavi yönlendirme kutusu da bir liste elemanı
olduğu için kart yokken bile liste dolu sayılıyor ve `Henüz kredi kartı yok`
hiç çizilmiyordu. Ölçü artık listenin **verisine** bağlı.

**Madde 8 — fiş okuma KDV önermiyordu.** Model KDV tutarını zaten okuyordu
(toplam denetimi için); eksik olan onu taşımaktı. Prompt'a fişte **basılı**
oranı okuma görevi eklendi ve `taxAmount` ile `totalAmount`'tan oran
hesaplaması açıkça yasaklandı. Analiz cevabı artık kaydın KDV alanıyla aynı
biçimde `vat` (`rate` + `amount`) ve `vatState` taşıyor; form vergi bölümünü
**açık** açıyor, çünkü kapalı kalsaydı kullanıcı onaylaması gereken bir öneriyi
görmeden kaydederdi.

ADR 0016 burada da korundu: oran ile tutar bağımsız kaldı ve eksik olan
diğerinden **türetilmedi**. 280 brütün içindeki 46,67 tam olarak %20'dir ve
hesaplaması kolaydır — yine de yapılmıyor, çünkü yapılsaydı taşınan bilgi
uydurulmuş bilgiye dönerdi. Market fişinin tek bir oranı olmadığı için (%1, %10
ve %20 bir arada) oranın boş gelmesi meşru bir durumdur. Brütten büyük okunan
KDV düzeltilmiyor, reddediliyor (`receipt.vat_out_of_range`).

Sözleşme değişikliği geriye dönük kırıcıdır: `vat` ve `vatState` zorunlu
alanlardır ve istemci eksik gövdeyi `FormatException` ile reddeder. Ürün henüz
dağıtılmadığı için istemci ile sunucu birlikte gidiyor; katılığın sebebi diğer
`*State` alanlarıyla tutarlı olmak.

- `docs/backlog.md` maddeleri 6, 7 ve 8 kapandı; tabloda yalnız madde 4
  (Aşama 07'nin açılış kararı) kaldı
- Geçen kontroller: backend build (**0 uyarı**) + format temiz + **1052 test**
  (gerçek SQL dâhil, 2 skip: Gemini ve Brevo canlı sözleşme testleri); Flutter
  analyze + `dart format` temiz + **873 test**

## 28 Ağustos 2026 — Aşama 06.1 Grup 1: secret taraması

Üç ayak da tarandı ve **döndürülmesi gereken bir anahtar çıkmadı.**

- **Çalışma ağacı**: sağlayıcı anahtarı, özel anahtar bloğu, kodlanmış JWT ve
  parolalı connection string biçimleri arandı; bulunan tek şey sentetik test
  parolaları oldu
- **Repo geçmişi**: 62 commit, 3661 nesne. `.env`, `secrets.json`, keystore
  veya sertifika türünden bir dosya **hiç** commit edilmemiş
- **Debug APK**: gömülü anahtar yok; paketteki tek proje adresi `10.0.2.2`,
  yani `API_BASE_URL`'in emulator varsayılanı
- Yerel user-secrets üç değer taşıyor ve üçü de `documentation/variables.md`
  envanterinde yazılı; envanterde olmayan bir değer koda sızmamış

İki eksik kapandı. `.gitignore` imza anahtarı, sertifika ve `key.properties`
desenlerini taşımıyordu — bugün böyle bir dosya yok, ama Aşama 07 Android imza
anahtarını üretecek ve o gün geç kalmış bir `.gitignore` anahtarın commit
edilmesi demektir. Yapılandırma kapısı da dardı: yalnız `appsettings.json`
içindeki iki anahtara bakıyordu, `Gemini:ApiKey` / `Brevo:ApiKey` ve
`appsettings.Development.json` kapsam dışındaydı.

Tarama artık kalıcı ve iki yerde yaşıyor: çalışma ağacı `SecretScanTests` ile
her `dotnet test` koşusunda, repo geçmişi `scripts/Invoke-SecretScan.ps1` ile
CI'ın kendi işinde (`fetch-depth: 0` zorunlu — sığ klonda tarama sessizce
hiçbir şey görmez). **Kapının kırıldığı denendi**: sentetik bir anahtar taşıyan
paket bulguyu türüyle raporlattı ve betik 1 ile çıktı. Bulgunun değeri hiçbir
yere yazılmaz; rapor türü ve yeri taşır.

Geçen kontroller: backend build (0 uyarı) + `dotnet format` temiz +
**1057 test** (gerçek SQL dâhil, 2 skip: Gemini ve Brevo canlı sözleşme
testleri).

## 28 Ağustos 2026 — Aşama 06.1 Grup 2: bağımlılık zafiyet taraması

Backend'de transitive dâhil **zafiyetli paket yok**. Flutter tarafında kısıt
içindeki **14 paket yükseltildi** — aralarında `archive` 4.0.9 → 4.2.0, yani zip
ayrıştırıcısı; güvenlik düzeltmesinin en çok anlam taşıdığı yer orası. 873 testin
hepsi yükseltmeden sonra geçti.

Android release sınıfyolu ayrıca denetlendi: `junit`, `espresso` ve eski `guava`
yalnız `integration_test` projesinde duruyor, **ürüne girmiyorlar.** Bu bir
varsayım değil, `releaseRuntimeClasspath` çözülerek ölçüldü.

**Planlanmamış ama gerçek bir bulgu:** Android derlemesi temiz bir ağaçta hiç
kurulmuyordu. Kırılma bugünün değişikliklerinden gelmiyor — commit'li durum da
düşüyor; yalnız Gradle önbelleği eski çıktıyı tuttuğu için görünmüyordu. Sebep
AGP 9'un kendi Kotlin desteğini getirmesi ve kendi Kotlin Gradle eklentisini
uygulayan `share_plus`'ın derlenmemesi (12.0.2 ve 13.3.0'da aynı).
`settings.gradle.kts` AGP **8.13.0**'a sabitlendi, temiz derleme geri geldi ve
yeni APK yeniden tarandı — temiz.

Üç bulgu **gerekçesiyle kabul edildi** ve `docs/backlog.md` içine yazıldı:
AGP 9 sabiti (9), dört Flutter major yükseltmesi (10) ve `xunit` 2.9.3'ün
`Legacy` işareti (11). Hiçbirini bilinen bir zafiyet sürüklemiyor.

Zafiyet taraması CI kalite kapısına eklendi. `dotnet list --vulnerable` bulgu
bulduğunda sıfırdan farklı dönmüyor; çıktı okunup iş elle kırılıyor ve kapının
kırıldığı denendi.

Geçen kontroller: backend build (0 uyarı) + format temiz + **1057 test**;
Flutter analyze + `dart format` temiz + **873 test** + önbelleksiz debug APK.

## 28 Ağustos 2026 — Aşama 06.1 Grup 3: yetkilendirme kapsamı denetimi

Uç listesi elle sayılmadı, koddan üretildi: **108 uç, 46'sı kimlik taşıyor.**
Denetim tek dosyada toplandı (`OwnershipIsolationTests`) — bu grubun işi yeni
test yazmaktan çok eksik test aramaktı ve dağıtılmış testlerde eksik olanı
görmek, olanı görmekten zor.

- Kimlik taşıyan **46 uç**: sahip her kayıt türünden bir tane kuruyor,
  saldırgan her ucu iki kez çağırıyor — sahibin gerçek kimliğiyle ve hiç var
  olmamış bir kimlikle. İki statü aynı ve **404** olmak zorunda
- Kimlik taşımayan **31 okuma ucu**: sahibin hiçbir kimliği saldırganın
  gövdesinde geçmiyor. Ölçü cevabın şekline bakmadan kuruluyor
- Ölçümün boş olmadığı ayrıca kapıda: sahibin **24 kimliğinin hepsi** aynı
  uçlarda kendisine görünüyor
- Prob tablosu uygulamanın gerçek route tablosuyla karşılaştırılıyor; kimlik
  taşıyan yeni bir uç yazılmazsa takım kırmızıya döner. Denetim dışı bırakılan
  uç listesi bugün boş

**Denetim bir kusur buldu.** Taksit gerçekleştirme ucu bulunamayan plan için
`400` dönüyordu. Başka kullanıcının planı da aynı `400`'ü aldığı için sızıntı
değildi, ama ürünün kendi kuralını bozuyordu — "yok olan kayıt ve başkasının
kaydı aynı 404'e gider" — ve istemcinin hata sözlüğünde karşılığı olmayan bir
koda düşüyordu. `installments.not_found` ile 404'e çevrildi ve istemcideki
Türkçe karşılığı da kapıya bağlandı.

Geçen kontroller: backend build (0 uyarı) + format temiz + **1065 test**
(gerçek SQL dâhil, 2 skip); Flutter analyze + format temiz + **873 test**.

## 28 Ağustos 2026 — Aşama 06.1 Grup 4: log ve hata cevabı sızıntısı

Elle bakmak bir kereliktir; denetim teste bağlandı (`LeakageTests`). Gerçek bir
oturum koşuluyor — kayıt, giriş, hesap/kategori/işlem/cari yazma, doğrulama
kodu, bozuk gövde, yanlış parola, sorgu dizeli okuma — ve log gövdesi sekiz
değer için taranıyor: e-posta, parola, tutar, açıklama, karşı taraf adı, access
token, refresh token, doğrulama kodu. **Hiçbiri geçmiyor.**

Ölçü iki seviyede: ürünün gönderdiği yapılandırmayla ve bütün süzgeçler
kaldırılıp `Trace`'e inildiğinde. Uygulamanın kendi log satırları bilerek
yoksul — ele geçmemiş istisna yalnız türünü ve `traceId`'sini yazıyor, posta
sağlayıcısı yalnız sonucu yazıyor.

**Bulgu: ASP.NET Core istek satırını sorgu dizesiyle birlikte loglar.**
İstemcinin kurduğu bütün sorgular tarandı; bugün orada yalnız kimlik, tarih,
enum ve bayrak var — hiçbir tutar, açıklama veya ad yok. Ama bunu tutan bir şey
yoktu. `Microsoft.AspNetCore` kategorisinin `Warning`'de kalması artık bir
gürültü tercihi değil, sınırın kendisi ve testle tutuluyor.

Hata cevabı tarafında ele geçmemiş bir istisna üretildi: gövdede yığın izi,
istisna türü/mesajı, SQL metni, iç dosya yolu veya framework sürümü yok.
**Development ve Production ayrı ayrı** ölçüldü. İstemci tarafı da kapıya
bağlandı — `lib/` kaynağında yakalanan hatayı metne çevirmek yasak;
`error.message` serbest, çünkü o değer sunucudan değil sözlükten gelir.

Geçen kontroller: backend build (0 uyarı) + format temiz + **1065 test**
(gerçek SQL dâhil, 2 skip); Flutter analyze + format temiz + **875 test**.

## 1 Eylül 2026 — Aşama 06.1 kapandı

- **Aşama 06.1 kullanıcı onayıyla kapandı.** Beş çalışma grubunun hepsi, dört
  CI tarama kapısı ve Pixel 8 toplu kabul turu bitti. Belge
  `docs/archive/stages/06.1-guvenlik-taramasi.md` altına taşındı; tamamlanma
  kaydı (commit aralığı `9b42693`..`c56fb56`, grup grup çıktı, geçen kontroller)
  orada. `PROJECT-ROADMAP.md` ve `stages/README.md` durumu `Tamamlandı`
- **Sonraki aşama şimdilik açılmadı.** 06.2 (Arayüz düzeni) `Planlandı` kalıyor;
  kapsamı `research/rakip-arayuz-ve-akis/` altındaki rakip arayüz/akış
  araştırmasıyla besleniyor ve araştırma bitince kullanıcı açacak. **1 Eylül
  2026 itibarıyla hiçbir aşama Aktif değil; bu süre boyunca kod değişmez**
  (`stages/README.md`). Araştırma bu turda başka bir oturumda yürüyor ve
  uygulama koduna dokunmuyor
- Bu turda yalnız karar/durum belgeleri değişti; uygulama kodu değişmedi
- Geçen kontroller (1 Eylül 2026): backend build 0 uyarı + `dotnet format`
  temiz + `dotnet test` **1010 geçti**, 55 skip (bu koşuda SQL bağlı değildi;
  gerçek SQL dâhil son tam koşu 31 Ağustos 2026 Grup 4'te 1065 test). Flutter
  analyze + `dart format` temiz + **878 test** yeşil

## 2 Eylül 2026 — Aşama 06.2 yerel web denemesi

- Aşama 06.2 kullanıcı isteğiyle açıldı; yalnız ilk bağımsız checkpoint
  tamamlandı. Geniş arayüz grupları rakip araştırmasını beklemeye devam ediyor
- Flutter'ın resmî `web/` platform kabuğu eklendi. `ApiConfig` web'de
  `http://localhost:5284`, Android emulatorde `http://10.0.2.2:5284`
  varsayılanını seçiyor; açık `API_BASE_URL` her ikisini de ezebiliyor
- API'nin Development pipeline'ı yalnız `WebClient:AllowedOrigins` içindeki
  kesin origin'lere CORS izni veriyor. Yerel deneme origin'i
  `http://localhost:65087`; izinli ve izinsiz preflight ayrı testlerle tutuluyor
- Kapsam özellikle dar kaldı: responsive web düzeni, bildirim, kamera, web
  yayını, Windows/iOS ve ayrı API eklenmedi
- Geçen kontroller: backend Release build 0 uyarı + format temiz + **1012 test**
  (55 skip: SQL/canlı sağlayıcı ortamı yok); Flutter analyze + format temiz +
  **879 test**; web build ve Android debug APK başarılı

## 27 Eylül 2026 — Araştırma kaydı ve cloud denemesine hazırlık

- Araştırmanın Belge 1 ve Belge 2 kaynakları, bölüm PDF'leri ve birleşik
  PDF'leri Git'e alındı; tur öncesi yedekler (`raporlar/_yedek/`), eski sürüm
  (`belge2-v1/`) ve pilot/deneme belgeleri yerelde kalıyor (`.gitignore`)
- Aşama 06.2'ye cloud üzerinde Flutter arayüz denemeleri checkpoint'i yazıldı;
  `docs/backlog.md` madde 12 (Kasa sekmesinde çakışan yüzen düğmeler) 06.2
  Grup 6 listesine ilk madde olarak girdi
- `CLAUDE.md` belge haritasındaki "hiçbir aşama Aktif değil" ifadesi 06.2'nin
  Aktif olduğu gerçeğine çekildi
- Uygulama kodu değişmedi; build/test koşulmadı. Son doğrulanmış kontroller
  2 Eylül 2026 kaydındadır

## Son oturum kapanışı

- Yapılan değişiklik: araştırmanın Belge 1 ve 2'si commit'e alındı, karar ve
  durum belgeleri güncellendi, 06.2'ye cloud Flutter deneme checkpoint'i açıldı
- Geçen kontroller: kod değişmediği için koşulmadı; son tam koşu 2 Eylül 2026
  (backend **1012 test**, 55 skip; Flutter **879 test**; web ve Android debug
  build başarılı)
- Sıradaki görev: commit'leri push edip cloud üzerinde ilk Flutter arayüz
  denemesini başlatmak; ardından araştırmanın Belge 3'ü
