# Kasa — kararlar

Her madde seçenekleri, sonuçlarını ve önerimi taşır. Karar verilince
`Karar` sütunu doldurulur; kod ancak ondan sonra değişir. Bağlayıcı çerçeve
ADR 0020 T7'dir: satışın yazıldığı kasa **tektir ve belirlenmiştir**, Kasa
hiçbir yerde kapsam sormaz, gün sonunda hesap seçimi kalkar ve "zaten
girilmiş" okumaları o kasayı okur. Çok kasa (F28) bu kararın konusu değil.

Bugünkü durumun dökümü `01-ENVANTER.md` §2'de.

**Karar (kullanıcı, 24 Kasım 2026):** D1-a A (hesapta işaret), D1-c (a),
D1-d (a), D1-e (a) kabul. D1-b yerini `03-SENARYOLAR.md` KY2'ye (kullanıcının
tek ekranı) bıraktı. Senaryolardan çıkan KY1–KY8 de kabul; kesin hâlleri
`03-SENARYOLAR.md` §3'te. "Ayrıca sorulacaklar" (şema, sözleşme) kod
aşamasından önce sorulur.

## Örnek durumlar

Seçenekler bu altı durumla karşılaştırılır (sentetik):

| # | Durum |
|---|---|
| Ö1 | Tek nakit hesap `Kasa`, kapsamı boş |
| Ö2 | `Kasa` (İşletme) ve `Cüzdan` (Şahsi). Öğlen bir müşterinin 300 TL'si elden alınıp cüzdana `İşletme` geliri olarak yazılmış |
| Ö3 | `Kasa` ve `Cüzdan`, ikisinin de kapsamı boş |
| Ö4 | `Kasa` (İşletme) ve `Çelik kasa` (İşletme); akşam fazla para çelik kasaya aktarılıyor |
| Ö5 | Hiç nakit hesap yok; ilk gün sonu |
| Ö6 | Kullanıcı yeni bir çekmece hesabı açıp onu kasa yapıyor ya da eski kasayı pasife alıyor |

**Bugün ne oluyor:** Ö1'de gün sonu `Kasa`ya yazar. Ö2'de satış `Kasa`ya
yazılır ama cüzdandaki 300 TL "zaten girilmiş" listesine girer ve
işaretlenirse kasa satışından düşülür (D6 hatası). Ö3 ve Ö4'te iki aday
vardır: ilk gün sonu hesap sorar, sonrakiler son kullanılanı alır; Kasa
sayfasında seçici çıkar, Ö3'te sayım kapsam sorar. Ö5'te paneldeki `Kasa`
alanından hesap açılır. Ö6'da son kullanılan hesap pasifse gün sonu yeniden
sorar.

## D1-a · Kasa hangi hesaptır, nasıl belirlenir?

| Seçenek | Ne yapılır | Sonuç |
|---|---|---|
| **A — Hesapta işaret** | Bir nakit hesap "kasa" olarak işaretlenir; kullanıcı başına en çok bir tane (ana POS gibi: başkası işaretlenince eskisinden kalkar). Hesaplara bir kolon eklenir, yedek v15 olur. Var olan hesaplarda işaret yoktur (geçmişi bilinmeyen bilgi uydurulmaz) | Ö1: ilk gün sonunda ya da Kasa'yı ilk açışta bir kez sorulur, tek aday seçili gelir, bir dokunuşla biter. Ö2: cüzdandaki 300 TL listeye girmez. Ö3, Ö4: kullanıcı birini bir kez seçer, bir daha sorulmaz. Ö5: `Kasa aç` hesap formunu nakit, İşletme ve işaretli olarak açar. Ö6: yeni hesaba işaret verilince eskisinden kalkar; pasife alınan hesabın işareti düşer ve Kasa yeniden sorar |
| **B — Kural** | İşletme profilinde şahsi etiketli olmayan tek etkin nakit hesap kasadır. Şema değişmez | Ö1, Ö2, Ö5 kendiliğinden çözülür. Ö3'te kasa belli olmaz: ya her gün sonunda sorulur ya da kullanıcı cüzdanı `Şahsi` yapmak zorunda kalır. Ö4 çözülemez: çelik kasa işletme parasıdır, şahsi yapılamaz. Ö6'da ikinci bir işletme kasası açmak gün sonunu bozar. Hesabın kapsamı "paranın kimin olduğu" bilgisiyken "kasa hangisi" bilgisini de taşımaya başlar |
| **C — Ayarda seçim** | Kullanıcının profilinde "kasa hesabı" alanı (boş olabilir). Şema değişir (profilde kolon), yedek v15 | Ö1–Ö5'te A ile aynı. Fark nerede göründüğündedir: işaret hesapta değil ayardadır; Hesaplar listesinde ve hesap formunda görünmez. Hesap silinir ya da pasife alınırsa profildeki bağ ayrıca temizlenir |

**Öneri: A.** Ana POS'ta aynı desen zaten kullanılıyor ve çalışıyor.
Kullanıcı kasasını hesabın kendisinde görür (formda, Hesaplar listesinde).
B'de kasanın kimliği kapsam etiketine bağlanır ve ikinci bir işletme kasası
açıldığı gün belirsizleşir. Çok kasaya (F28) geçilirse A'nın işareti "satış
noktası"na genişler; tek kasa varken yazılan kayıtlar o kasaya ait kalır,
veri kaybolmaz.

| Karar | |
|---|---|

## D1-b · İşaret nerede verilir?

Yalnız D1-a A ya da C seçilirse.

| Seçenek | Sonuç |
|---|---|
| **a — Hesap formunda bir satır; işaret yoksa Kasa ve gün sonu bir kez sorar** | Kullanıcı ayara gitmeden ilk gün sonunda kasasını seçer (tek aday seçili gelir). Sonradan hesap formundan değiştirir |
| **b — Yalnız hesap formunda** | Gün sonu "kasa seçilmedi" der ve Hesaplar'a yollar; ilk gün sonu yarıda kalır |
| **c — Tek aday varsa uygulama kendisi işaretler** | Ö1'de hiç soru çıkmaz. Ama uygulama kullanıcı adına bir şey seçmiş olur; ikinci hesap açılınca neden onun seçildiği belli değildir |

**Öneri: a.** Tek soru bir kez sorulur ve ilk gün sonu yarıda kalmaz.

| Karar | |
|---|---|

## D1-c · Kasa sayfası hangi hesapları gösterir?

| Seçenek | Sonuç |
|---|---|
| **a — Yalnız kasa olarak işaretli hesap** | Seçici kalkar; gün sonu, sayım ve `Kendime aldım` aynı hesaptadır. Ö4'teki çelik kasa Kasa sayfasında sayılamaz, Hesaplar'da durur; aktarım transferle yazılır. Başka nakit hesapların eski sayımları Kasa'da görünmez olur (veri yerinde kalır) |
| **b — İşaretli hesap başta, öbür işletme ve kapsamı boş nakit hesaplar seçicide** | Çelik kasa da sayılabilir. Ama seçici başka hesaptayken gün sonu kartı hâlâ işaretli kasanın gününü anlatır; aynı sayfada iki ayrı kasanın bilgisi karışır |

**Öneri: a.** Kasa tek bir çekmecenin sayfası olur; ikinci kasayı saymak
çok kasa işinin (F28) konusudur ve o gelince sayfanın üstüne kasa seçimi
gelir.

| Karar | |
|---|---|

## D1-d · Kasa olarak işaretlenen hesabın kapsamı

| Seçenek | Sonuç |
|---|---|
| **a — Şahsi olamaz; İşletme ya da boş olabilir** | Bugünkü K8 kuralıyla aynı yöne gider (şahsi cüzdan Kasa'da görünmez). Kapsamı boş tek hesapla her şeyi yöneten esnaf için değişiklik yoktur |
| **b — İşaretlenince kapsam İşletme yapılır** | Kapsamı boş hesap da İşletme olur; hesaptan kapsam kategoriden türüyordu, artık hesabın kapsamı da işe karışır (kasadan şahsi market yine Şahsi yazılır, kural değişmez ama formdaki ön değerler değişir) |
| **c — Serbest** | Şahsi cüzdan da kasa olabilir; K8 ile çelişir |

**Öneri: a.** İşletmesi olmayan kullanıcıda kapsam görünmediği için bu
kural ona hiç çıkmaz.

| Karar | |
|---|---|

## D1-e · Arayüzde adı

İşletmesi olmayan kullanıcı da Kasa'yı (`Diğer` altından) ve gün sonunu
kullanabiliyor; ad ona da uymalı.

| Seçenek | Sonuç |
|---|---|
| **a — `Kasa`** (formda `Kasa olarak kullan`, Hesaplar'da `Kasa` etiketi) | Sekmenin adıyla aynı; "Kasa sayfası bu hesabı gösterir" dışında yeni bir kavram yok |
| **b — `Dükkan kasası`** | Esnafa doğal; işletmesi olmayan kullanıcıya uymaz |
| **c — `Ana kasa`** | `Ana POS` ile simetrik, ama ana POS "seçili gelen" demek, bu "tek" demek; aynı kelime iki anlamda kullanılır |

**Öneri: a.**

| Karar | |
|---|---|

## Kararın ardından ne olur (D3–D6)

D1 verildikten sonra çekirdeğin Kasa adımı şöyle uygulanır; ayrıntı
uygulama planında yazılır.

- **D4:** gün sonu panelindeki `Kasa` alanı kalkar; nakit satış her zaman
  kasaya yazılır. Kasa yoksa panel D1-b'deki soruyu sorar.
- **D6:** "zaten girilmiş" okumalarının üçü de (nakit gelir, nakit tahsilat,
  tek seferlik alacağın nakit tahsili) türü nakit olan hesapları değil
  kasayı okur. Ö2'deki hata kapanır.
- **D3:** sayım kapsam sormaz; kasanın sayımı işletmesi olan kullanıcıda
  `İşletme`, olmayanda `Şahsi` yazılır.
- **D5:** fark kaydının kapsamı bugün de kategoriden geliyor; iki kapsama
  açık kategoride sayımın kapsamına (D3 ile hep `İşletme`) düşer. Kodda
  doğrulanıp testle korunur.

## Kullanıcıya ayrıca sorulacaklar (şema ve sözleşme)

`AGENTS.md` gereği bunlar sapma değildir, önce sorulur:

1. **Şema:** D1-a A ise hesaplara bir kolon, C ise profile bir kolon ve
   yedek v15. Veri kaybettirmez; eski yedekler okunmaya devam eder.
2. **Sözleşme:** gün sonu isteğindeki `cashAccountId` alanı. **a —** alan
   sözleşmeden çıkar (tek istemci bizimki; tek yol kalır). **b —** alan kalır,
   kasadan farklı bir hesap gelirse istek reddedilir. Öneri: a.
3. **Bilinen sınır (Ö6):** kasa değiştirildikten sonra geçmiş bir güne ek gün
   sonu girilirse "zaten girilmiş" listesi yeni kasayı okur; eski kasadaki o
   günün kayıtları listede çıkmaz. Öneri: kabul edilir, çok kasada (F28)
   kayıt kendi kasasını taşıyınca kalkar.
