# Backup Restore Runbook

Bu runbook yalnız sentetik yerel veridir. Yazılan şema **v18**; okunabilen
şemalar **v11, v12, v13, v14, v15, v16, v17 ve v18**. v18 hesabın kasa
işaretini ve POS'un bankasını taşır (aşağıda "Yedek v18"); v17 borcun kredi işaretini ve
açılış masrafını, kişiye ödemenin avans işaretini taşır (aşağıda "Yedek v17");
v16 planın iki şeritteki yıldızını taşır
(aşağıda "Yedek v16"); v15 aboneliği ve planın silinme anını
taşır (aşağıda "Yedek v15"); v14 kişinin türünü ve kişiye verilen ya da
kişiden alınan borç parayı (`counterpartyLoans`) taşır (aşağıda "Yedek v14").
v13 borcu tek listede durumuyla (`debtRecords`),
cari indirimi ve kişinin devreden bakiyesini taşır (aşağıda "Yedek v13").
v12 kategori rolünü ve transferin masraf gideri bağını
taşır. Rolsüz v11 kategori adları yükseltme eşlemesiyle değerlendirilir;
v12'de boş rol boş kalır, adından yeniden türetilmez.

**v11 Aşama 06.3 boyunca şekil değiştirir** (`PROJECT-ROADMAP.md` yedek şeması
politikası): Grup 2, 3 ve 5 onu ayrı ayrı değiştirir ve ara checkpoint'te
alınan bir yedeğin sonraki checkpoint'te okunamaması kabul edilir (veri
sentetik). Şekil Grup 5 sonunda sabitlenir.

v11'in bugünkü hâli (Aşama 06.3 Grup 4) bir yeni koleksiyon taşır:
`posDefinitions` (aşağıda). Bu koleksiyonu taşımayan, Grup 3 ve öncesinde
alınmış bir v11 yedeği **reddedilir** ("Every backup collection is required").
Geri kalanı v10'un **KDV ve indirilebilirlik
alanları olmadan** aynısıdır (ADR 0018, Grup 2): işlem, kart harcaması, cari
borçlandırma, yükümlülük ve POS tahsilatı `vatRate` / `vatAmount` taşımaz;
gider kayıtları `isTaxDeductible`, kategoriler `defaultIsTaxDeductible` taşımaz.
Yeni koleksiyon yoktur. v10'dan kalan alanlar yerinde:

- `savingsGoals[].scope` — işletme karşılığını şahsi birikimden ayıran etiket.

**Grup 3 vergi planını ekledi.** Vergi ayrı bir koleksiyon değildir (ADR 0018
İ6): tanımlı vergi `recurringTransactions` içinde, ödenen vergi `transactions`
ya da `charges` içinde durur. Eklenen alanlar:

- `categories[].isTax` — vergi işareti; "Ödenenler" bu kategorilerden okunur.
- `recurringTransactions[]` — `taxKind`, `dayOfMonth`, `selectedMonths` (ay
  kümesi, bit 0 Ocak); `amount` ve `sourceType` yalnız vergi planında boş
  olabilir; `frequency` artık `selected-months` da olabilir.
- `recurringTransactions[].occurrences[]` — kalemin **anlık görüntüsü**:
  `status` (`planned`, `realized`, `closed`), `amount` ("tutar belli oldu" ile
  yazılan dahil, boş olabilir), kaynak (`sourceType`, `accountId`,
  `creditCardId`; ödeme anında seçilen), `categoryId`, `scope`, `description` ve
  kapatılmış kalemde `closedByTransactionId` / `closedByChargeId` /
  `closedAtUtc`. Kapatan ödemenin bağı geri yüklerken **yeni** kimliğine
  çevrilir.

**Tekrarlayan plan geçmişi yeniden oynanarak kurulmaz.** Ritmi sonradan
değişmiş bir planın eski kalemleri yeni ritme uymaz; plan ve kalemleri anlık
görüntüden kurulur ve iki şey doğrulanır: `generatedOccurrenceCount` dosyadaki
kalem sayısına eşittir (elle büyütülmüş bir sayaç sınırı dolmuş bir planı
yeniden üretir hâle getirirdi) ve hiçbir kalem planın `nextOccurrenceDate`
gününden sonra değildir. Kalemler ayrı günlerde olmalıdır. Grup 2'de alınmış ve
tekrarlayan kalem içeren bir v11 yedeği, kalemlerin `status` alanını taşımadığı
için reddedilir (veri sentetik; aşamanın yedek politikası).

v9'un taşıdığı iki koleksiyon aynen yerinde:

- `cashCounts` — gün sonu kasa sayımı. Sayım bir **gözlemdir**: hesap
  bakiyesine dokunmaz, gelir/gider yazmaz. **Beklenen tutar ve fark dosyada
  yoktur** — ikisi de kalıcı alan değil, sayım okunduğu anda hesabın kendi
  bakiyesinden türer. Yazılsalardı geri yüklenen veritabanında sayımın
  yanındaki sayı hesabın gerçek bakiyesiyle çelişebilirdi. Farkı onaylanmış
  sayım, o farkı yazan harekete `adjustmentTransactionId` ile ya da farkı
  açıklayan aktarıma `adjustmentTransferId` ile ("Kendime aldım", şahsi
  hesaba; 8 Ekim 2026'da v11'e eklendi, alanı taşımayan v11 yedekte boş
  okunur) bağlıdır; ikisi birden dolu yedek reddedilir ve bağ
  geri yüklerken **yeni** kimliğe çevrilir. Aynı gün ve aynı kasa için ikinci
  bir sayım varsa öncekisi iptal edilmiş olarak durur; SQL'deki filtreli tekil
  indeks bunu geri yüklemede de doğrular.
- Adın karşılaştırma anahtarı (`NameKey`; kişi, hesap, kredi kartı, kategori
  ve POS) **yedekte taşınmaz**; addan yeniden hesaplanır. Eski bir yedek, ad
  tekliği sıkılaşmadan önce (kişilerde 8 Ekim, beş türde 9 Ekim 2026) açılmış
  aynı adlı kayıtlar taşıyabilir ("İş Bankası" ve "İŞ BANKASI", "Ali Can" ve
  "Alican"). Geri yükleme hepsini getirir ve birleştirmez; dosyadaki sırayla
  ilki adı tutar, sonrakiler kimlikleriyle ayrılan bir anahtar alır.
  Kategoride teklik türle birliktedir. Şema sürümü değişmedi. Migration
  `AddNameKeys` var olan satırların anahtarını SQL'de doldurur; eski aynı adlı
  kayıtlardan aktif olan (sonra kimlik sırası) adı tutar.
- `posDefinitions` — POS tanımı (Aşama 06.3 Grup 4, ADR 0019 T4): ad, banka
  hesabı, satış ve komisyon kategorisi, varsayılan oran, geçiş günü, iş günü
  seçeneği, aktiflik ve ana POS işareti (`isDefault`). Para taşımaz. Oran burada **yazılır** çünkü tanımın kendi
  alanıdır. Geri yüklemede tahsilatlardan önce kurulur ve kimliği yeniden
  eşlenir.
- `posSettlements` — POS tahsilatı. `posDefinitionId` tahsilatın yazıldığı
  tanımı gösterir ve geri yüklerken **yeni** kimliğe çevrilir; tanımsız
  girilen ve tanımlardan önce yazılmış tahsilatta boştur. Tek kayıt **iki an** taşır (ADR 0014):
  tahsilat günü gelir brüt tutar kadar tanınır ve komisyon ayrı gider yazılır,
  hesap kıpırdamaz; bir yatışa (`posDepositId`) bağlandığı gün hesap net tutar
  kadar artar ve gelir/gider yeniden yazılmaz. **Geçiş günü tahsilatta
  yazılmaz** (Aşama 06.3 Grup 5): yatışın günüdür ve ondan okunur. **Net tutar,
  komisyon oranı ve "yolda mı" dosyada yoktur**: net brütten komisyon
  düşülerek, oran ikisinden, yolda olma ise iptal ve yatış bağından çözülür.
  Oran yazılsaydı kuruşa yuvarlanmış komisyonla çelişen ikinci bir gerçek
  kaynağı doğardı (ADR 0009). İptal edilmiş tahsilat yatışa bağlı olamaz.
  `kind` (`Sale` | `Collection`, Aşama 06.3 Grup 5 teslim 3/3) kartla tahsili
  ayırır: tahsil türünde `categoryId` boştur ve `scope` yalnız komisyon varsa
  doludur. Alanı taşımayan önceki v11 dosyalarında tür yoktur ve satış sayılır.
  Her tahsil kaydı tam olarak bir `counterpartyPayments` satırına ya da bir
  yükümlülük kapanışına (`posSettlementId`) aittir; sahipsiz ya da iki kez
  bağlanan tahsil kaydı yedeği geçersiz kılar. Geri yüklemede tahsil kayıtları
  tahsilatlardan önce kurulur.
- `posDeposits` — POS yatışı (Aşama 06.3 Grup 5, ADR 0019 T5): hesap, yatış
  günü, **gerçekten yatan tutar** (`depositedAmount`), kesinti
  (`deductionAmount`), kesinti giderinin kimliği (`deductionTransactionId`;
  gider `transactions` arasındadır) ve iptal damgası. **Beklenen tutar dosyada
  yoktur**: yatan ile kesintinin toplamıdır. Geri yüklemede yatış, kapattığı
  tahsilatlarla birlikte domain kurallarından geçerek kurulur ve dosyadaki
  kesinti tahsilatların netinden yeniden hesaplananla **karşılaştırılır**;
  tutmuyorsa yedek reddedilir (dosyadaki sayı olduğu gibi yazılsaydı hesaba
  giren tutar yatışın söylediğinden ayrışırdı). Geri alınmış yatış tahsilat
  taşımaz: kaydı ve iptal edilmiş kesinti gideri kalır. Yatışın ve kesinti
  giderinin kimlikleri geri yüklerken **yeni** kimliklere çevrilir.

  Grup 4'te alınmış bir v11 yedeği `posDeposits` koleksiyonunu ve tahsilatın
  `posDepositId` alanını taşımadığı için reddedilir (veri sentetik; aşamanın
  yedek politikası).
- `dayCloses` — gün sonu (Aşama 06.3 Grup 5, ADR 0019 T1): kapatılan gün
  (`closedOn`), birkaç günlük Z'nin ilk günü (`rangeStart`, boş olabilir), Z
  numarası (`zNumber`, boş olabilir), "ek gün sonu" işareti (`isAdditional`),
  yazıldığı an ve iptal damgası. **Tutar taşımaz** (ADR 0019 İ3): ürettiği
  gelir `transactions`, ürettiği tahsilat `posSettlements` arasındadır ve ona
  `dayCloseId` ile bağlanır; iki alan da elle girilen kayıtta boştur. Hiç kayıt
  üretmemiş gün sonu da dosyadadır — günün kapalı olduğu bilgisi yalnız ondadır.
  Geri yüklemede gün sonu, kayıtlarıyla birlikte domain kurallarından geçerek
  kurulur (kayıtlar canlı ve kapatılan günlerin içinde); geri alınmış gün
  sonunun kayıtları iptal edilmiş olmalıdır, değilse yedek reddedilir. Var
  olmayan bir gün sonuna bağlı kayıt da reddedilir. Kimlikler geri yüklerken
  **yeni** kimliklere çevrilir. `dayCloses[].countedRecords` gün sonunun
  saydığı (tek tek girilmiş ve tutardan düşülmüş) kayıtları taşır: türü
  (`kind`) ve dosyadaki kimliği (`recordId`). Kaydın kendisi kendi
  dizisindedir; burada yalnız bağ durur. Geri yüklemede sayılan kayıt canlı ve
  elle girilmiş olmalı, bir kayıt en çok bir gün sonunda sayılmalı ve geri
  alınmış gün sonu sayılan kayıt taşımamalıdır; aksi hâlde yedek reddedilir.

  **10 Ekim 2026'da v11'e eklendi (sürüm yükselmedi):** sayılan kayıt türüne
  iki değer daha gelir — o gün yazılmış veresiye satış (cari borçlandırma) ve
  alacak faturası (yükümlülük); ikisi de canlı ve alacak yönlü olmalıdır.
  `dayCloses[].overlaps` isteğe bağlı bir dizidir: gün sonunun saydığı
  kayıtlar arasında iki kayıtta da görünen ve nakit tutarından bir kez düşülen
  **ortak tutar** (`groupId`, `amount`). `groupId` dosyadaki kişinin ya da
  alacak faturasının kimliğidir ve geri yüklerken yeni kimliğe çevrilir.
  Ortak tutar kullanıcının verdiği bilgidir, kayıtlardan yeniden hesaplanamaz;
  bu yüzden dosyada taşınır. Geri yüklemede grubun hem satışı hem tahsilatı o
  gün sonunda sayılmış olmalı, tutar artı olmalı ve ikisinden küçük olanı
  aşmamalıdır; geri alınmış gün sonu ortak tutar taşıyamaz. Alanı taşımayan
  önceki v11 dosyası okunur (ortak tutar yoktur).

  2 Ekim 2026'da (yatış tesliminde) alınmış bir v11 yedeği `dayCloses`
  koleksiyonunu taşımadığı için reddedilir (veri sentetik; aşamanın yedek
  politikası).

v8 ise v7'nin taşıdığı her şeyin (karşı tarafın kendisi — ad, not, aktiflik —
ve cari defterin iki hareket türü: borçlandırma `counterpartyCharges`,
tahsilat `counterpartyPayments`) üstüne üç bilgi eklemişti:

- `obligations` — tek seferlik yükümlülük. Ekonomik olayı **tanır**: kategori,
  kapsam, düzenleme tarihi ve **vade** taşır, hesap taşımaz. Onu kapatan nakit
  hareketi ayrı bir koleksiyon değil, yükümlülüğün içindeki `settlement`
  alanıdır: hesap taşır, kategori ve kapsam taşımaz (ADR 0014). Bire bir bağ
  dosyada da böyle durduğu için sahipsiz bir ödeme yazılamaz. **Gecikme dosyada
  yoktur** — kalıcı bir alan değil, vade ile okunduğu günün karşılaştırmasıdır.
- `counterpartyCharges[].dueDate` — cari borçlandırmanın isteğe bağlı vadesi.
  Yokluğu meşrudur; `null` gelen satıra tarih uydurulmaz.
- `recurringTransactions[].occurrenceLimit` ve `generatedOccurrenceCount` —
  planın toplam tekrar sınırı ve üretilmiş occurrence sayacı. Sayaç dosyadaki
  kalem sayısıyla doğrulanır (Grup 3'ten beri; öncesinde geçmiş yeniden
  oynanıyordu); aksi hâlde elle değiştirilmiş bir sayaç, sınırı dolmuş bir
  planı yeniden üretir hâle getirirdi.

Sözleşme karşı tarafı adla değil kimlikle gösterir; ad yedeğin içinde tek yerde
durur. Restore merge,
overwrite veya kullanıcı seçerek silme yapmaz; hedef kullanıcının finans alanı
boş olmalıdır. Yeni hesapta uygulamanın otomatik oluşturduğu, hiç değiştirilmemiş
başlangıç kategorileri boş alan sayılır ve yedekteki kategorilerle atomik olarak
değiştirilir.

## Veritabanı yükseltme notu — Aşama 06.3 Grup 5 (gün sonunun saydığı kayıtlar)

`AddDayCloseCountedRecords` migration'ı **veri kaybettirmez** ve mevcut hiçbir
tabloya dokunmaz: yalnız yeni, boş `DayCloseCountedRecords` tablosunu ve iki
indeksini kurar. Tablo tutar taşımaz. Tekil indeks (`UserId, Kind, RecordId`)
bir kaydın iki gün sonunda sayılmasını SQL'de de engeller. Bu migration'dan
önce girilmiş gün sonlarının (yalnız 4 Ekim 2026 deneme verisi) saydığı
kayıtlar bilinmez ve uydurulmaz: o kayıtlar bağsız kalır.

## Veritabanı yükseltme notu — Aşama 06.3 Grup 5 (kartla tahsil)

`AddCardCollections` migration'ı **veri kaybettirmez**. `PosSettlements`'a
`Kind` eklenir: nullable eklenir, mevcut her satır satış (`1`) olarak
doldurulur, sonra `NOT NULL` yapılır; kalıcı DEFAULT bırakılmaz.
`CategoryId` ve `Scope` yalnız gevşer (nullable); `CounterpartyPayments` ve
`ObligationSettlements`'a nullable `PosSettlementId` ile filtreli tekil indeks
ve foreign key eklenir. Yeni CHECK'ler (`CK_PosSettlements_Kind`,
`CK_PosSettlements_KindShape`, gevşeyen `CK_PosSettlements_Scope`) kolonlardan
ve backfill'den sonra gelir. Geri dönüş (`Down`) kartla tahsil kaydı varken
çalışmaz: kategorisi olmayan satır `NOT NULL` kategoriye dönemez.

## Veritabanı yükseltme notu — Aşama 06.3 Grup 5 (gün sonu)

`AddDayCloses` migration'ı **veri kaybettirmez** ve mevcut veriye dokunmaz:
`BudgetTransactions` ve `PosSettlements` tablolarına nullable, varsayılansız
bir `DayCloseId` kolonu ekler ve yeni, boş `DayCloses` tablosunu kurar.
**Backfill yoktur**: mevcut hiçbir kayıt bir gün sonundan gelmedi. Sıra kurala
uyar: önce kolonlar, sonra tablo ve indeksler, en son foreign key'ler.

`DayCloses` tutar kolonu taşımaz. İki filtreli tekil indeks kuralı SQL'de de
tutar: kullanıcı ve gün başına geri alınmamış, "ek" olmayan tek gün sonu; kullanıcı
başına geri alınmamış tek Z numarası.

Geri dönüş (`Down`) iki kolonu ve tabloyu düşürür; gün sonunun ürettiği
kayıtlar sıradan gelir ve tahsilat olarak kalır, hangi gün sonundan geldikleri
bilgisi geri gelmez — geri dönüş yalnız geliştirme içindir.

## Veritabanı yükseltme notu — Aşama 06.3 Grup 5 (giriş anı)

`AddEntryTimestamps` migration'ı **veri kaybettirmez**: yedi tabloya
(`BudgetTransactions`, `Transfers`, `CreditCardCharges`, `CreditCardPayments`,
`CounterpartyCharges`, `CounterpartyPayments`, `DebtAgreements`) nullable ve
varsayılansız bir `CreatedAtUtc` kolonu ekler. **Backfill yoktur**: mevcut
kayıtların ne zaman girildiği bilinmez; bugünün saatini yazmak bütün geçmişi
aynı ana girilmiş gösterirdi. Boş değer İşlemler'de günün sonuna düşer ve o
kayıt için "işlem sonrası bakiye" gösterilmez.

**Yedek** bu yedi kaydın `createdAtUtc` alanını taşır (v11, isteğe bağlı alan).
Geri yüklemede dosyadaki an yazılır; dosyada yoksa kolon boş kalır — geri
yükleme anı kaydın girildiği an değildir.

## Veritabanı yükseltme notu — Aşama 06.3 Grup 5 (yatış)

`AddPosDeposits` migration'ı **veri kaybettirmez**, ama mevcut veriyi yeni
biçime **taşır**. Sıra kurala uyar: önce `PosDeposits` tablosu ve
`PosSettlements`'a iki kolon (`PosDepositId` nullable, `Version` rowversion;
ikisi de varsayılansız), sonra backfill, en son kısıtlar ve tahsilat → yatış
foreign key'i.

- **Her "hesaba geçti" bir yatışa dönüşür**: `TransferredOn` dolu her tahsilat
  için aynı gün, tahsilatın netiyle ve **kesintisiz** bir yatış yazılır (eski
  yolda fark yazılamıyordu; uydurulmaz). Tahsilat o yatışa bağlanır;
  `TransferredOn` yerinde kalır ve artık yatışın gününün kopyasıdır.
- **Hesaba geçtikten sonra iptal edilmiş tahsilat** yeni kuralda bir yatışa
  bağlı kalamaz. Geçiş bilgisi kaybolmaz: aynı gün ve tutarla **iptal edilmiş
  bir yatış** olarak durur; tahsilattaki geçiş günü ve damgası boşalır.
- Hiçbir bakiye değişmez: yükseltme testi dolu bir veritabanında (geçmiş,
  yoldaki, geçip iptal edilmiş ve yoldayken iptal edilmiş tahsilat) hesap
  bakiyesini, yoldaki parayı ve aylık raporu yükseltmeden sonra ölçer ve
  taşınan yatışın yeni kuralla geri alınabildiğini doğrular.
- Yeni kısıtlar: tahsilatta yatış, geçiş günü ve damgası birlikte bulunur ya
  da hiç bulunmaz; iptal edilmiş tahsilat yatışa bağlı olamaz; yatışta kesinti
  ile gider kaydı birlikte bulunur ya da hiç bulunmaz; bir gider en çok bir
  yatışın kesintisidir.

Geri dönüş (`Down`) yatış tablosunu düşürür ve eski geçiş kısıtını yeniden
kurar; canlı tahsilatlar geçiş gününü korur. Kesinti giderleri sıradan gider
olarak kalır ve iptal edilmiş yatışların bilgisi geri gelmez — geri dönüş
yalnız geliştirme içindir.

## Veritabanı yükseltme notu — Aşama 06.3 Grup 3

`AddTaxPlans` migration'ı **veri kaybettirmez**. `RecurringTransactions` ve
`RecurringTransactionOccurrences` tablolarında `Amount` ile `SourceType`
nullable olur; plana `TaxKind`, `DayOfMonth`, `SelectedMonths`, kaleme
`ClosedByTransactionId`, `ClosedByChargeId`, `ClosedAtUtc` eklenir (hepsi
nullable, varsayılansız); `Categories.IsTax` nullable eklenir, varsayılan
setlerin iki vergi kategorisi ("SGK ve vergi ödemesi", "Vergi ve harç") bir
kez işaretlenerek doldurulur, sonra `NOT NULL` yapılır — kalıcı bir DEFAULT
kalmaz. Sıra kurala uyar: eski kısıtlar düşer, kolonlar eklenir ve gevşer,
backfill çalışır, yeni kısıtlar en son kurulur. Mevcut her satır yeni kısıtları
olduğu gibi sağlar; yükseltme testi dolu bir veritabanında bunu ve kısıtların
NULL'u "bilinmiyor" diye geçirmediğini doğrular.

## Veritabanı yükseltme notu — Aşama 06.3 Grup 2

`RemoveVatAndTaxDeductibility` migration'ı **veri kaybettiren** bir adımdır
(kullanıcı kararı, `docs/project-status.md`; ADR 0018). Beş tablodaki
`VatRate`/`VatAmount` kolonları, dört tablodaki `IsTaxDeductible` kolonu,
`Categories.DefaultIsTaxDeductible` kolonu ve bunları koruyan `CK_*` kısıtları
düşer. Sıra kurala uyar: kısıtlar kolonlardan önce düşer; geri dönüşte kolonlar
nullable ve varsayılansız eklenir, kısıtlar sonra kurulur (geri dönüş veriyi
geri getirmez). Kayıtların kendisi ve tutarları kalır; yükseltme testi dolu bir
veritabanında bunu doğrular.

## Veritabanı yükseltme notu — Aşama 06 Grup 2

`AddVerificationCodes` migration'ı **yalnız yeni bir tablo kurar**: mevcut hiçbir
tabloya kolon veya kısıt eklenmez, dolayısıyla backfill sorusu doğmaz. Tablo
doğrulama ve parola sıfırlama kodlarının **hash'ini** tutar; kodun kendisi
hiçbir kolonda durmaz.

**Yedek şeması ilerlemez** (o gün v10'du). Doğrulama kodu finansal bir kayıt
değil, on beş dakika yaşayan geçici bir kimlik durumudur; yedeklenip geri
yüklenecek bir geçmişi yoktur. Aynı gerekçeyle `RefreshSessions` de yedeğin
dışındadır. Geri yüklenen bir hesap kodlarını taşımaz ve taşımamalıdır —
taşısaydı, eski bir yedeği eline geçiren biri o kodları da eline geçirirdi.

Hesap silindiğinde bu tablodaki satırlar da silinir (ADR 0017); silme sırası
`EfUserAccountEraser` içindedir.

## Veritabanı yükseltme notu — Aşama 03 Grup 2

`AddObligationsAndCounterpartyDueDates` migration'ı yedek şeması sürümünden
ayrı bir SQL yükseltmesidir. Dolu olabilen `CounterpartyCharges` tablosuna
`DueDate date NULL` **varsayılansız** eklenir; geçmiş hareketlerin bilinmeyen
vadesi doldurulmaz. `Obligations` ve `ObligationSettlements` bu adımda boş
doğduğu için zorunlu kolonları backfill istemez. Yükseltme testi önceki
`LinkDebtsToCounterparties` şemasına gerçek bir cari satırı yazar, migration'ı
uygular ve vadenin `null` kaldığını doğrular.

Bu migration kendi checkpoint'inde backup biçimini değiştirmedi; yükümlülük ve
cari vadesi Aşama 03 Grup 7'de **v8** kapsamına alındı ve artık kayıpsız
taşınır.

## Veritabanı yükseltme notu — Aşama 03 Grup 3

`AddRecurringOccurrenceLimit` migration'ı `OccurrenceLimit int NULL` ve
`GeneratedOccurrenceCount int NOT NULL` alanlarını ekler. Sayaç önce nullable
eklenir, mevcut occurrence satırları owner + plan anahtarıyla sayılarak backfill
edilir, sonra zorunlu hâle getirilir ve CHECK kısıtları en son kurulur. Kalıcı
DEFAULT bırakılmaz. Mevcut planların sınırı bilinmediği için `OccurrenceLimit`
uydurulmaz ve `null` kalır.

Sınır ve sayaç Grup 7'de **v8** kapsamına alındı; sınırı dolmuş bir plan geri
yüklendiğinde pasif ve `nextOccurrenceDate` alanı boş döner.

## Veritabanı yükseltme notu — Aşama 06.2 (Kasa tasarımı)

`AddCashCountExpectedSnapshot` migration'ı `CashCounts` tablosuna tek bir
nullable kolon ekler: `ExpectedAtCount decimal(19,4)`. Kolon sayım anındaki
beklenen bakiyenin **gözlemidir**; hiçbir hesap onu okumaz. Varsayılan ve
backfill yoktur: eski sayımlarda boş kalır, çünkü o günün beklenen tutarını
bugünkü bakiyeden türetmek olmamış bir geçmiş uydurmak olurdu.

Yedek biçimi (**v9**) bu kolonu **taşımaz**. Geri yüklenen sayımlarda kolon boş
kalır ve `Son sayımlar` o satırlar için beklenen tutarı/farkı göstermez; sayılan
tutar ve düzeltme kaydı kayıpsızdır. Kolonu yedeğe almak bir sonraki biçim
sürümünün işidir.

## Veritabanı yükseltme notu — Aşama 04 Grup 4

`AddCashCountsAndPosSettlements` migration'ı `CashCounts` ve `PosSettlements`
tablolarını kurar. İkisi de bu adımda **boş doğar**, bu yüzden zorunlu kolonlar
backfill istemez ve kalıcı bir DEFAULT bırakılmaz; migration kuralının "gerçekten
boş tablo" istisnası burada bilinçli olarak kullanılıyor. Mevcut hiçbir tabloya
kolon eklenmez, dolayısıyla dolu bir veritabanında yorumlanacak bir geçmiş
yoktur.

Türetilen hiçbir şey kolon değildir: net tutar, komisyon oranı, "yolda mı" ve
kasa sayımının beklenen tutarı ile farkı şemada **bulunmaz**. Migration testi bu
yokluğu açıkça sınar. `CashCounts` üzerindeki filtreli tekil indeks
(`IsCancelled = 0`) bir gün ve bir kasa için tek açık sayım bırakır.

Bu migration kendi checkpoint'inde backup biçimini değiştirmedi; kasa sayımı
ve POS tahsilatı Aşama 04 Grup 8'de **v9** kapsamına alındı ve artık kayıpsız
taşınır. Grup 8 **şema değiştirmez**: yeni migration yoktur, yalnız var olan
iki tablo dosyaya girer.

## Ön koşullar

- SQL Server `healthy`, API `/health/ready` cevabı 200 olmalıdır.
- Backup dosyası `business-finance-backup` formatında ve şeması **v11**
  olmalıdır. v11, v6'nın taşıdığı her şeyin (her finansal kaydın kapsamı
  `scope`, hesap/kategori/kart varsayılan kapsamı `defaultScope`) üstüne cari
  defteri, yükümlülükleri, kasa sayımlarını, POS tahsilatlarını ve hedeflerin
  kapsamını ekler; KDV ve indirilebilirlik taşımaz. Tanıyan kayıt kategori ve kapsam taşır,
  hesap taşımaz; taşıyan kayıt hesap taşır, kategori ve kapsam taşımaz
  (ADR 0014) — iki kaydın alan listesi dosyada da bilerek farklıdır.
- **Yedek kullanıcı profilini (işletmeniz var mı) taşımaz.** Profil finansal
  bir kayıt değil, bir arayüz tercihidir; geri yüklenen hesabın kendi cevabı
  geçerli kalır. Kategoriler yedekten geldiği için kapsam varsayılanları da
  yedekten gelir ve raporlar doğru bölünür.
- **v2–v10 yedekleri `restore.unsupported_version` ile reddedilir ve
  yükseltilmez.** v10 KDV ve indirilebilirlik taşıyordu; Aşama 06.3 yalnız
  v11'i okur ve alanları sessizce düşürmek yerine dosyayı reddeder. v8'de kasa sayımı ve POS tahsilatı hiç yoktu; boş dizi
  yazarak yükseltmek dürüst olmazdı, çünkü o dosyayı yazan kullanıcı kartla
  yaptığı satışı elle bir gelir kaydı olarak girmiş olabilir ve hangi gelirin
  POS satışı olduğunu yalnız kendisi bilir — yükseltilseydi aynı satış iki kez
  sayılabilirdi. v2–v5'te kapsam alanı yoktu; v6'da cari defter yoktu —
  o dosya karşı tarafı yalnız sözleşmenin taşıdığı ad olarak biliyordu, açık
  bakiyesi ve hareketleri hiç yoktu; v7'de yükümlülük yoktu — ödenmemiş
  faturayı tanıyan ekonomik olay o dosyada hiç bulunmuyor. Eksik alanı
  doldurmak için bir değer seçmek, kullanıcının işletme ile cebi arasındaki
  ayrımını (ADR 0013), alacağını ya da bir gideri hangi ay ve hangi tarafta
  tanıyacağını uydurmak olurdu; hepsini yalnız kullanıcı bilir. Reddetme,
  sessizce yanlış bir geçmiş üretmekten iyidir. Eski bir yedeği taşımanın
  yolu yoktur; o veri sentetiktir ve yeniden girilir.
- Dosya en fazla 14 MiB envelope, decoded payload en fazla 10 MiB olmalıdır.
- Hedef kullanıcıda herhangi bir finans veya attachment metadata kaydı olmamalıdır.
  Yalnızca eksiksiz, aktif ve değiştirilmemiş başlangıç kategori setine izin verilir;
  özel, yeniden adlandırılmış veya pasif kategori hedefi dolu yapar.
- Gerçek veri kullanılmaz; dış paylaşım için backup şifreli değildir.

> **Yedek ile CSV dışa aktarma aynı şey değildir.** İşlem CSV'si okumak ve
> arşivlemek içindir; kaydın kapsamını (`scope` kolonu) taşır ama geri
> yüklenemez — gelir/gider türü ve kapsam ayrı kolonlarda durduğu için banka
> ekstresi importer'ına güvenle verilemez ve verilirse her hareket ikinci kez
> yazılır. Veriyi bir hesaptan diğerine taşımanın **tek** yolu bu runbook'taki
> yedek/geri yükleme akışıdır. İstemci, kendi dışa aktarımını içe aktarma
> ekranında tanır ve reddeder.

> **Cari defterin kendi CSV'si vardır** (`/api/v1/exports/counterparty-ledger.csv`).
> İşlem CSV'sine karşı taraf kolonu **eklenmedi**: o dosya `BudgetTransaction`
> tablosunun dökümüdür ve cari hareket orada hiç bulunmaz — kolon her satırda
> boş kalırdı. Her dışa aktarma tek kaydın dökümü olduğu sürece kullanıcı ne
> okuduğunu bilir. Cari CSV'si de geri yüklenemez.

> **Önceki uygulamanın yedekleri okunmaz.** Kişisel bütçe uygulaması
> `personal-budget-backup` format kimliğiyle ve `.pbbackup.json` uzantısıyla
> yazıyordu; bu uygulama `business-finance-backup` ve `.bfbackup.json`
> kullanır ve farklı format kimliğini `restore.invalid` ile reddeder. Bu
> bilinçlidir: iki uygulamanın verisi karışmaz. Devralınan veri dosya üzerinden
> değil, SQL seviyesinde `BACKUP`/`RESTORE` ile taşındı (bkz. ADR 0012).

## Tatbikat

1. Kaynak sentetik kullanıcıyla Flutter `Veri araçları > Yedek` ekranından backup
   oluştur ve güvenli yerel hedefe paylaş.
2. Boş ikinci sentetik kullanıcıyla giriş yap.
3. `Backup doğrula ve geri yükle` seçeneğiyle dosyayı seç.
4. Schema, entity count ve checksum özetini kontrol et; yalnız beklenen dosyada
   ikinci onayı ver.
5. Restore sonrası hesap/transaction, borç, hedef ve attachment listelerini aç.
   **Cari hesabı da aç:** karşı taraf listesi, notu, pasif olanlar ve her
   birinin açık bakiyesi kaynaktakiyle aynı olmalı. Bakiye kalıcı kolon
   değildir; hareketler eksik gelseydi bakiye sessizce küçülürdü.
   **`Diğer > Yükümlülükler` ekranını da aç:** yaklaşan, geciken ve kapanan
   sekmelerinin sayıları kaynaktakiyle aynı olmalı. Kapanmış bir yükümlülük
   yeniden açık görünüyorsa kapanış dosyadan gelmemiştir. Gecikme sekmesini
   vadeye göre kontrol et — gecikme dosyada taşınmaz, geri yüklenen vadeden
   yeniden türer. Tekrarlayan plan listesinde bitiş sınırlı bir planın
   `üretilen/toplam` sayacı da kaynaktakiyle aynı olmalıdır.
6. **Kapsamı doğrula:** Özet ekranında anahtarı `İşletme` ve `Şahsi`
   konumlarına al; iki tarafın gelir/gider toplamları kaynaktakiyle aynı
   olmalı. Bir hesabın ve bir kategorinin varsayılan kapsamının da geri
   geldiğini kontrol et — gelmezse yeni kayıtlar zinciri çözemez ve
   `*.scope_unresolved` ile reddedilir.
7. En az bir attachment'ı indir; kaynakla SHA-256/byte eşitliğini otomasyon doğrular.
8. Kaynak kullanıcıya geri dönerek kaynak kayıtların değişmediğini kontrol et.

## Beklenen hata davranışları

| Durum | Beklenen sonuç |
|---|---|
| Bozuk byte/hash veya eksik attachment | 400; hedefe yazma yok |
| Schema v2–v7 veya gelecek bir schema | 422 `restore.unsupported_version`; yükseltme denenmez |
| Dolu hedef kullanıcı | 409 destination not empty; mevcut kayıt korunur |
| SQL constraint/save hatası | Transaction rollback; hedef SQL graph'ı boş |
| Object write sonrası SQL hatası | O çağrıda yazılan object key'ler silinir |
| API/SQL bağlantı kesilmesi | Başarı varsayılmaz; hedef ve trace tekrar incelenir |

## Geri dönüş ve inceleme

Restore “undo” endpoint'i içermez. Başarısız restore atomik rollback yapmalıdır;
manuel tablo silme uygulanmaz. Beklenmeyen kısmi durum görülürse servisi durdur,
sentetik hedefi izole et, trace id ve DB/object metadata sayımlarını kaydet. Kaynak
backup dosyasını değiştirme. Gerçek veri için olay müdahalesi, şifreleme anahtarı,
retention ve yönetilen object store prosedürü bulut aşamasından (Aşama 07) önce ayrıca yazılmalıdır.

## Kategori rolü ve transfer masrafı yükseltmesi — 13 Ekim 2026

`AddCategoryRolesAndTransferFees` iki nullable kolon ekler: `Categories.Role`
ve `Transfers.FeeTransactionId`. Eski transferlerin bağı boş kalır; uydurma
masraf yazılmaz. Kategori ad anahtarları dört role eşlenir ve işaretli
kategorilerin kapsamı genişletilir. Kolonlar ve bu backfill, CHECK ve tekil
indeksten önce gelir. Aynı adlı eski adaylar korunur; rol aktif ve kimlik
sırasındaki ilkine verilir. Rol başına en çok bir kategori ve role uygun
tür/açık kapsam SQL'de zorlanır; masraf bağı kompozit sahiplik foreign key'idir.

Yedek v12 `categories.role` ve `transfers.feeTransactionId` taşır. Masrafın
gideri normal işlemler dizisinde durur; geri yükleme yeni gider kimliğini
transferin bağına eşler. Masrafı transferinden ayrışan dosya
(`restore.invalid_backup`) reddedilir: transfer dururken iptal edilmiş ya da
tersine iptal durumu farklı masraf, iki transfere ya da bir yatışın kesintisine
bağlanmış masraf. v11 de okunur: rolsüz adlar dört role eşlenir;
aynı rolün birden çok eski adayı birleştirilmez. v12'de boş rol yeniden
yorumlanmaz. Dolu şema yükseltmesi, v11 rol eşlemesi ve v12 rol/ad ayrımı
kalıcı testlerle korunur. Sunucu checkpoint'inde migration SQL test hedefi
`BusinessFinanceApiSqlTests`'e uygulandı. Devam oturumunda geliştirme hedefi
`BusinessFinance` de yükseltildi: bekleyen bu migration, güncel kodun
kategoriler ve raporlar okumalarında 500 üretmesine neden oluyordu. İncelenmiş
veri kaybettirmeyen yükseltmeden sonra aynı API okumaları 200 döndü.

API açılışta migration uygulamaz. Yeni şemalı kodla çalıştırmadan önce hedefin
`dotnet ef migrations list` çıktısı kontrol edilir; connection string yerel
secret'tan yalnız işlem ortamına yüklenir ve ekrana yazılmaz. Pending kayıt
varsa migration incelenip `dotnet ef database update` ile o hedef yükseltilir;
health/ready 200 tek başına şemanın güncelliğini kanıtlamaz.

## Tek borç modeli yükseltmesi — 16 Ekim 2026

`MergeObligationsAndDebtAgreements` migration'ı yükümlülük (`Obligations`,
`ObligationSettlements`) ile borç planını (`DebtAgreements`,
`DebtInstallments`) tek borç modelinin dört tablosuna taşır: `Debts`,
`DebtScheduleItems`, `DebtPayments`, `DebtPaymentAllocations` (ADR 0021,
dalga 1). Yeni tablolar kurulur, eski verinin tamamı **kimlikleriyle**
kopyalanır, eski tablolar en son düşer. Yükümlülüğün tek kalemi borcun
kimliğini, kapanış ödemenin kimliğini, ödenmiş taksit hem kalemin hem
ödemenin kimliğini taşır; gün sonunun saydığı kayıtlar (FK'siz) bu yüzden
bağlı kalır. Eski para birimi sayısı (1) `TRY` metnine çevrilir; yükümlülük
yöne göre gider ya da gelir kaynaklı tek kalemli borç olur. Açılışı
bilinmeyen eski borcun giriş anı ve anapara/faiz ayrımı boş kalır. `Down`
ters kopyadır; dalga 1'in verisi eski dört tabloda kayıpsız temsil edilir.

**Yedek biçimi ve sürümü değişmedi: v12.** Yazılan dosya yine
`obligations` (kapanışıyla) ve `debts` (taksitleriyle) listelerini taşır;
yeni model aynı iki listeyi yazar ve aynı dosyayı geri yükler. Birleşmeden
önceki kodla alınmış v12 yedeğin geri yüklenmesi, aynı senaryonun yeni kodla
kurulmuş hâliyle her okumada aynı cevabı verir (kalıcı test). Sürüm dalga
2'de ilerler.

Yükseltme `BusinessFinanceApiSqlTests` test hedefine uygulandı: içindeki 103
yükümlülük, 50 kapanış, 97 borç planı ve 407 taksidin (110'u ödenmiş) satır
sağlama toplamları yükseltmeden önce ve sonra birebir aynı çıktı; her ödemenin
tutarına eşit bir tahsisi, her tek ödemeli borcun kendi kimliğiyle kalemi var.
Geliştirme hedefi `BusinessFinance` de kullanıcı onayıyla yükseltildi; 40 yükümlülük, 22 kapanış, 13 borç planı ve 37 taksidin sağlama toplamları önce ve sonra aynı çıktı.

`AddDebtPartialPaymentsAndPlans` (dalga 2a) kısmi ödeme, plan değişikliği,
kartla ödeme, indirim ve devir için kolon ekler. Yeni kolonlar önce boş
bırakılabilir eklenir, eski satırlar bilinen değerle doldurulur (her eski
kapanış gerçek bir ödemedir, hiçbir kalem yerini yeni plana bırakmadı, hiçbir
borç devir değildi), sonra zorunlu olur; kalıcı DEFAULT kalmaz. Planın vadesi
ve ödemenin hesabı boş bırakılabilir olur. `Down`, eski şemaya sığmayan kayıt
(planı olmayan borç, kartla ödeme, indirim, değişmiş plan) varsa veri
kaybettirmek yerine durur. Yedek biçimi bu adımda değişmez.

## Yedek v13 — 16 Ekim 2026 (ADR 0021 dalga 2c)

**Yazılan sürüm v13; v11 ve v12 okunmaya devam eder.** v12 borcu iki listede
(`obligations` tek ödeme ve kapanışı, `debts` taksitler ve taksit başına tek
ödeme) taşıyordu; kısmi ödeme, kartla ödeme, indirim, değişmiş plan, devir,
kişisiz ve planı olmayan borç bu biçime sığmaz. v13 o iki listeyi **boş** yazar
ve her borcu `debtRecords` listesinde durumuyla taşır:

- borcun alanları (`planKind`, `isCarriedOver`, `planRevision`, kişi isteğe bağlı,
  iptal anı);
- `items`: eski planlarınki dahil bütün kalemler (sıra, tutar, vade, anapara/faiz
  payı, plan numarası, yerini bırakmış mı);
- `closings`: ödeme ve indirimler, geri alınmışlar dahil; hesap, kart ya da POS
  bağı ve kalemlere dağılımı (kalem sırasıyla).

Geri yükleme işlemleri yeniden oynatmaz (plan değişikliğinin anı tutulmuyor,
oynatma ödemenin hangi plana yapıldığını kaybettirirdi); `Debt.Restore` durumu
kurar ve değişmezleri denetler: geçerli plan son plandır ve kalem sayısı planın
sayısıdır, her kapanış kendi tutarı kadar var olan kalemlere dağılır, hiçbir
kalem iptal edilmemiş kapanışlarla tutarından fazla kapanmaz, ödemenin tek yeri
vardır, indirim yalnız kayıtlı alım ya da satışta olur, iptal edilmiş borcun
kapanışı açık kalmaz, POS bağı aynı hesaba ve tahsilata aittir. Tutmayan dosya
reddedilir. Kalan, gecikme ve faiz oranı yazılmaz; türetilir.

Cari tarafta `counterparties[]` devreden bakiyeyi (`openingReceivable`,
`openingPayable`), `counterpartyCharges[].discounts[]` indirimleri taşır; eski
dosyada ikisi de yoktur ve sıfır/boş okunur. Gün sonunun saydığı kapanış
bağları yeni kapanış kimliğine çevrilir.

Kayıt sayısı (`entityCount`) borcu, kalemlerini ve kapanışlarını ayrı sayar;
aynı veri v12'ye göre biraz büyük bir sayı verir.

`AddCounterpartyDiscountsAndOpeningBalances` migration'ı indirim tablosunu
kurar ve kişiye iki devir kolonu ekler: kolonlar önce boş eklenir, eski kişiler
sıfır devirle doldurulur, sonra zorunlu olur ve kısıt (`>= 0`) en son gelir;
kalıcı DEFAULT kalmaz. `Down`, indirim ya da sıfırdan farklı devir varsa veri
kaybettirmek yerine durur (`THROW 50022`). Kalıcı test:
`DebtBackupV13Tests` (InMemory ve gerçek SQL) — senaryonun 15 okuması yedekten
dönünce kimlikler dışında birebir aynı.

`BackfillUsernamesFromEmail` migration'ı (Aşama 06.4, 8 Kasım 2026) **yalnız
veri yazar**, şema ve yedek sürümü değişmez: kullanıcı adı alınmadan açılmış
hesaplara (Identity `UserName`'i e-postanın kopyası) e-postanın `@` öncesinden
bir kullanıcı adı yazar (küçük harf; yalnız a–z, rakam, `.`, `_`, `-` kalır;
3 karakterden kısaysa başına `kullanici`; çakışırsa sonuna sayı). Kullanıcı adı
zaten olan hesaba dokunmaz, ikinci kez çalışsa da bir şey değiştirmez. Yedek
kimlik kayıtlarını taşımaz; geri yükleme kullanıcı adına dokunmaz. `Down`
bütün kullanıcı adlarını yeniden e-posta yapar (sonradan seçilmiş adlar da
gider). Kalıcı test: `BackfillUsernamesFromEmail_DerivesAValidUniqueNameForEveryAccount`
(gerçek SQL).

## Yedek v14 — 17 Kasım 2026 (ADR 0022, Aşama 06.3 borç ve alacak Faz 2)

**Yazılan sürüm v14; v11, v12 ve v13 okunmaya devam eder.** İki şey eklendi:

- `counterparties[].scope` — kişinin türü (`business` / `personal`). Kaydın
  rapordaki kapsamı değildir; `Borç ve alacak` listesini böler (ADR 0022 İ5).
  v13 ve öncesinde yoktur ve **boş** okunur; uydurulmaz.
- `counterpartyLoans[]` — kişiye verilen ya da kişiden alınan borç para (ADR
  0022 İ3): kişi, hesap, yön, tutar, gün, isteğe bağlı vade ve açıklama, iptal
  anı, giriş anı. **Taşır**: kategori ve kapsam yoktur. v13 dosyasında liste
  yoktur ve borç para kaydı da yoktu; v14 dosyasında liste eksikse dosya
  reddedilir ("Every backup collection is required").

- `counterpartyPayments[].paidWithChargeId` — satışla birlikte yazılmış
  peşin ya da avans tutarında o satış; eski dosyada yoktur ve boş okunur.
- `counterpartyWriteOffs[]` — vazgeçme: kişi, kategori, yön, tutar, kapsam,
  gün, açıklama, iptal ve giriş anı. **Tanır**: hesap yoktur. v13'te yoktur;
  v14 dosyasında liste eksikse dosya reddedilir.
- `counterpartyCharges[].discounts[].paymentId` — `Kalanı indirim say` ile
  ödemeyle yazılmış indirimde o ödeme; geri yüklemede ödemenin **yeni**
  kimliğine bağlanır (ödeme kimlikleri önceden üretilir). Eski dosyada boştur.
- `counterpartyPayments[].creditCardId` — kişiye kredi kartıyla ödemede kart;
  o zaman `accountId` boştur. Tam olarak biri dolu olmayan ya da tahsilat
  yönünde kart taşıyan dosya reddedilir.

Avans ayrı bir koleksiyon değildir: tahsilat ya da ödemedir ve
`counterpartyPayments` içinde durur (`stages/06.3-borc-alacak/02-TASARIM.md`
§7a). Pasif kişinin ve hesabın borç parası geri yüklenir; pasifleştirme
kayıtlar kurulduktan sonra uygulanır. Kayıt sayısı borç paraları da sayar.

`AddCounterpartyScopeAndLoans` migration'ı **veri kaybettirmez**:
`Counterparties.Scope` nullable eklenir ve doldurulmaz (eski kişinin türü
bilinmiyor), `CounterpartyLoans` yeni ve boş bir tablodur, kişinin türü için
CHECK (`IS NULL OR IN (1, 2)`) kolondan sonra gelir. `Down`, borç para ya da
türü yazılmış kişi varsa veri kaybettirmek yerine durur (`THROW 50023`). Kalıcı testler: `AddCounterpartyScopeAndLoans_AddsANullableKindAndAnEmptyTable`,
`BackupV14_CarriesThePersonsKindAndLoans`,
`BackupV13WithoutLoans_RestoresAnUnknownKind_AndV14RequiresTheLoanList`.
`AddCounterpartyPaidNow` migration'ı `CounterpartyPayments.PaidWithChargeId`
kolonunu nullable ekler (eski tahsilatın hangi satışla yazıldığı bilinmiyor;
doldurulmaz), sonra dizini ve bileşik yabancı anahtarı. `Down`, bağlı tahsilat
varsa durur (`THROW 50024`). Kalıcı test:
`AddCounterpartyPaidNow_AddsANullableLinkWithoutBackfill`.
`AddCounterpartyCardPayments` migration'ı `CounterpartyPayments.AccountId`'yi
boş olabilir yapar, `CreditCardId`'yi nullable ekler, sonra dizini, CHECK'i
(`CK_CounterpartyPayments_Source`: hesap ya da kart, kart yalnız ödemede) ve
yabancı anahtarı. Var olan her ödemenin hesabı dolu olduğu için CHECK geçer;
backfill yoktur. `Down`, kartla ödeme varsa durur (`THROW 50025`); hesap
kolonuna uydurma varsayılan yazmaz. Dolu test veritabanında yükseltme, geri
dönüş ve yeniden yükseltme denendi. Kalıcı test:
`AddCounterpartyCardPayments_RelaxesTheAccountBeforeItConstrains`.
`AddCounterpartyWriteOffsAndRemainderDiscounts` migration'ı
`CounterpartyChargeDiscounts.PaymentId`'yi nullable ekler (eski indirim
hiçbir ödemeyle yazılmadı; doldurulmaz) ve boş `CounterpartyWriteOffs`
tablosunu kurar. `Down`, vazgeçme ya da ödemeye bağlı indirim varsa durur
(`THROW 50026`). Dolu test veritabanında ileri, geri, ileri denendi. Kalıcı
test: `AddCounterpartyWriteOffsAndRemainderDiscounts_AddsAnEmptyTableAndANullableLink`.
Hesap silme indirimleri artık ödemelerden önce siler (indirim ödemeye bağlı).
`BusinessFinanceApiSqlTests` hedefi 17 Kasım'da dört migration'la yükseltildi.

## Yedek v18 — 1 Aralık 2026 (Aşama 06.3 Kasa K1, kasa işareti ve POS'un bankası)

**Yazılan sürüm v18; v11–v17 okunmaya devam eder.** İki alan eklendi:

- `accounts[].isCashRegister` — hesap kasadır (gün sonu nakit satışı buraya
  yazar, Kasa sayfası onu gösterir). Kullanıcı başına en çok bir tane; yalnız
  etkin, şahsi olmayan nakit hesapta doludur. Geri yüklemede pasif hesabın
  işareti düşer; elle düzenlenip birden çok kasa işaretlenmiş dosya
  `restore.invalid_backup` ile reddedilir ve hiçbir şey yazmaz.
- `posDefinitions[].bankKey` — POS'un parasının geldiği bankanın uygulamadaki
  banka listesindeki anahtarı (`ziraat`); yalnız logo içindir.

v17 ve öncesinde alanlar yoktur ve **boş** geri gelir: o sürümde kasa
işaretlenmemişti, POS'un bankası bilinmiyordu (uydurulmaz). Eski yedekten
dönen kullanıcı kasasını Kasa sayfasında ya da hesap formunda bir kez seçer.

`AddCashRegisterAndPosBank` migration'ı **veri kaybettirmez**:
`Accounts.IsCashRegister` önce nullable eklenir, var olan hesaplar işaretsiz
(`0`) doldurulur, sonra zorunlu yapılır (kalıcı DEFAULT bırakılmaz); kısıt
`CK_Accounts_CashRegister` ve süzgeçli tekil indeks
`UX_Accounts_UserId_CashRegister` kolon dolduktan sonra gelir.
`PosDefinitions.BankKey` nullable eklenir, eski POS'ta boş kalır. Geri dönüş
işaretli kasa ya da bankası olan POS varken `THROW 50029` ile durur. Kalıcı
testler: `AddCashRegisterAndPosBank_BackfillsTheMarkBeforeItsGuards`
(migration işlemleri) ve `AddCashRegisterAndPosBank_LeavesExistingAccountsUnmarked`
(dolu veritabanında yükseltme, SQL). `BusinessFinanceApiSqlTests` hedefi
1 Aralık 2026'da yükseltildi. **Geliştirme veritabanına uygulanması API
yeniden başlatılırken yapılır**: kolon zorunlu olduğundan eski kodla çalışan
API hesap açamaz.

## Yedek v17 — 28 Kasım 2026 (Aşama 06.3, kredi ve avans işareti)

**Yazılan sürüm v17; v11–v16 okunmaya devam eder.** Üç alan eklendi:

- `debtRecords[].isCredit` — kayıt banka kredisidir (`Kredi çektim`). Yalnız
  alınan nakit borçta doludur.
- `debtRecords[].openingFee`, `openingFeeCategoryId` — kredinin açılışında
  bankanın kestiği masraf ve gider kategorisi. Hesaba çekilen eksi masraf
  geçer; masraf açılış günü gider olarak tanınır (`RecognizedItems`,
  `AccountMovements`). İkisi birlikte gelir; devredilmiş kredide yoktur.
- `counterpartyPayments[].isAdvance` — tahsilat ya da ödeme avans olarak
  yazılmıştır (`Avans verdim / aldım`). Satışla birlikte yazılan peşin tutar
  avans değildir.

v16 ve öncesinde alanlar yoktur ve **boş** geri gelir: eski kaydın kredi ya da
avans olduğu bilinmiyordu ve uydurulmaz.

`AddCreditAndAdvanceMarks` migration'ı **veri kaybettirmez**: dört kolon
nullable eklenir, mevcut satırlar boş kalır (geçmişi bilinmeyen bilgi). Geri
dönüş işaretli ya da masraflı kayıt varsa `THROW 50028` ile durur.

## Yedek v16 — 26 Kasım 2026 (Aşama 06.3, özet şeridinin yıldızı)

**Yazılan sürüm v16; v11–v15 okunmaya devam eder.** Tekrarlayan planın
(`recurringTransactions[]`) `isStarredInRecurring` ve
`isStarredInSubscriptions` alanları eklendi: plan Tekrarlayanlar ya da
Abonelikler özetinin ay şeridinde logosu ya da simgesiyle görünür. Para ve
rapor etkisi yoktur. Abonelik olmayan planda `isStarredInSubscriptions`
doluysa dosya reddedilir. v15 ve öncesinde alanlar yoktur ve plan yıldızsız
geri gelir; o sürümlerde yıldız yoktu, bu uydurma değildir.

`AddRecurringStars` migration'ı **veri kaybettirmez**: iki kolon önce
nullable eklenir, mevcut planlar `0` ile doldurulur, sonra zorunlu yapılır;
kalıcı DEFAULT bırakılmaz. Test:
`AddRecurringStars_BackfillsBeforeMakingTheColumnsRequired`. Geliştirme
veritabanı ve `BusinessFinanceApiSqlTests` hedefi 27 Kasım'da yükseltildi
(commit edilmemiş tek kolonlu `AddRecurringStar` önce geri alındı).

## Yedek v15 — 24 Kasım 2026 (Aşama 06.3, Tekrarlayanlar ve abonelik)

**Yazılan sürüm v15; v11–v14 okunmaya devam eder.** Tekrarlayan planın
(`recurringTransactions[]`) dört abonelik alanı ve silinme anı eklendi:

- `serviceKey`, `trialEndsOn`, `trialIntent`, `trialReminderDays` — abonelik
  ve ücretsiz deneme. Sıradan planda boştur. Ücreti girilmemiş deneme
  (`trialIntent` iptal) tutarsız ve kaynaksız geri gelir.
- `deletedAtUtc` — geçmişi olan ve silinmiş plan. Plan ödenmiş kalemleriyle
  birlikte yedeğe girer (yedek sorgu süzgecini kaldırarak okur) ve silinmiş
  olarak geri gelir; listelerde görünmez, ödemeleri İşlemler'de kalır.
- **v14 ve öncesi:** abonelik rolü (`CategoryRole.Subscriptions`, 5) yoktu.
  v12–v14 dosyasında rolsüz "Abonelikler" gider kategorisi geri yüklemede bu
  role bağlanır ve iki kapsama açılır (göçteki eşlemenin aynısı; aynı adlı
  birden çoksa biri). v15 dosyasında rol olduğu gibi okunur.

Eski bir hata da düzeldi: sona erdirilen planın silinen bekleyen kalemleri
sayaçtan düşülmüyordu; sayaç kalem sayısını tutmadığı için böyle bir planın
yedeği geri yüklenemiyordu (`ForgetPendingOccurrences`).

`AddSubscriptionsAndPlanRetirement` migration'ı **veri kaybettirmez**: beş
kolon nullable eklenir ve doldurulmaz (eski planın abonelik olup olmadığı
bilinmiyor), CHECK'ler (`CK_RecurringTransactions_Subscription`,
`CK_RecurringTransactions_Trial`, genişleyen `_Amount` / `_Source`,
`CK_Categories_Role` 1–5) kolonlardan sonra gelir. `Down`, silinmiş ya da
abonelik bilgisi taşıyan plan varsa durur (`THROW 50027`).
`AdoptSubscriptionCategories` yalnız veri yazar: kullanıcıda rol 5 yoksa
NameKey'i `abonelikler` olan rolsüz gider kategorisini (aktif ve en eski
kimlikli olanı) role bağlar ve `DefaultScope`'unu boşaltır (kategorinin
kapsamı yalnız genişler, ADR 0020 İ6); kayıtların kapsamı değişmez. `Down`
rolü kaldırır, açılan kapsamı geri daraltmaz. Kalıcı testler:
`AddSubscriptionsAndPlanRetirement_AddsNullableColumnsBeforeTheirChecks`,
`AdoptSubscriptionCategories_OnlyAdoptsAnUnroledExpenseCategory`,
`BackupV15_CarriesSubscriptionsTrialsAndDeletedPlans`,
`BackupV14_AdoptsTheUnroledSubscriptionsCategory`.
