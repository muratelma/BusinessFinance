# Kasa — senaryolar ve sayfa incelemesi (24 Kasım 2026)

Yöntem (kullanıcı, 24 Kasım): kararlar önce incelenir, sonra farklı
kullanıcıların günleri üzerinden denenir; senaryodan çıkan sorun yeni karar
ya da var olan kararın düzeltilmesi olur. Kararların durumu `02-KARARLAR.md`
ve bu belgenin §3 tablosundadır.

Kareler: `tasarim-onizleme/kasa-inceleme-2026-11-24/` (`emu-01…03` emülatörde
gerçek veriyle, `11`, `14`, `21`–`23` ekran testinden).

## 1. Senaryolar

Hepsi sentetik. "Bugün" sütunu kodun bugünkü davranışıdır.

| # | Kim | Günü | Bugün ne oluyor | Çıkan sorun |
|---|---|---|---|---|
| S1 | Bakkal: yazar kasa (Z), tek banka POS'u, nakit ağırlıklı | Gün içinde toptancıya kasadan öder; akşam Z alır, kasayı sayar, fazla parayı bankaya yatırır ya da eve götürür | Toptancı ödemesi `+ → Gider`den, hesap elle seçilir. Gün sonu girilmeden sayarsa kasa günün satışı kadar `Fazla` çıkar ve en belirgin düğme `Farkı kaydet` olur. Kaydederse satış seçtiği gelir kalemine yazılır; gün sonu panelinde bu kayıt "zaten girilmiş" diye çıkar ve düşülür (çifte sayım olmaz ama satış yanlış kalemde kalır). Bankaya yatırmak için Kasa'da düğme yok | Sayım ile gün sonunun sırası sayfada belli değil; kasadan ödeme ve aktarım kısayolu yok |
| S2 | Kafe: banka POS'u + yemek kartı, kart ağırlıklı, nadiren sayar | Akşam iki POS'un tutarını girer; yatışları haftada bir işaretler | İlk ekranı nadiren kullandığı sayım kartı doldurur; asıl derdi olan yoldaki para ikinci ekranda. Yoldaki satırların hepsi `12 Kasım gün sonu` adını taşır; hangisinin hangi POS olduğu okunmaz | Öncelik ve satır adı |
| S3 | Kuaför ya da tesisatçı: Z yok, gün sonu kullanmaz, satışları tek tek girer, tek `Nakit` hesabı (kapsamı boş) | Ara sıra cüzdanı sayar | Gün sonu kartı her gün `Bugün girilmedi` ve büyük siyah `Gün sonunu gir` gösterir | Hiç kullanmadığı iş için her gün uyarı |
| S4 | Veresiyeci manav: akşam on kişiden nakit tahsilat | Gün sonu girer | Panel her nakit tahsilat için "gün sonu tutarında var mı?" diye sorar, cevaplanmadan kayıt olmaz (10 Ekim kararı) | Gün sonu panelinin konusu; Kasa sayfası kararından ayrı, panel incelemesinde ele alınır |
| S5 | Dükkan + pazar tezgâhı: iki işletme kasası | Pazardaki satışı tek tek girer, iki kasayı da sayar | Kasa'da seçiciyle iki kasa sayılır; gün sonu son kullanılan kasaya yazar | D1-c (a) ile pazar kasası hiçbir yerde sayılamaz → KY1 |
| S6 | Yeni kullanıcı, ilk gün | Kasa'yı açar | Kasa sayfası "Sayılacak kasa yok… önce bir nakit hesap açın" der ve düğmesi yoktur; hesap Hesaplar'dan açılır. Gün sonu panelinin `Kasa` alanında ise hesap açma var | İlk kurulum dolaylı ve iki yerde farklı → KY2 |
| S7 | S1'in bakkalı, düzeltme | Dünkü gün sonunu 8.000 yerine 800 girdiğini fark eder | Kasa yalnız bugünün gün sonunu gösterir; düne İşlemler'de o günün bir kaydından `Gün sonunu gör` ile ulaşılır | Geçmiş güne Kasa'dan yol yok → KY6 |
| S8 | İşletmesi olmayan kullanıcı | Diğer → Kasa'dan cüzdanını sayar | Gün sonu kartı ona da her gün `Bugün girilmedi` der | S3 ile aynı → KY4 |
| S9 | S1'in bakkalı, sabah | Kasada bozuk para yok; bankadan 2.000 TL çekip ya da kendi cebinden koyup kasaya ekler | Kasa'da bunun yolu yok. `+ → Transfer` doğru yoldur ama bulmak zor; `Gelir ekle`ye yazarsa işletme neti şişer | Kasaya para girişi yok → KY8 (24 Kasım öz denetiminde eklendi) |

## 2. Gerçek veride sayfanın sorunları (emülatör, 24 Kasım)

1. Sayfa üç ekran boyu. İlk ekranda iki kart ve iki büyük siyah düğme
   (`Gün sonunu gir`, `Sayımı gir`) yarışıyor; tek birincil eylem yok.
2. İki büyük tutar: kasadaki (siyah, kart içinde) ve yoldaki (mavi, ikinci
   ekranda). Sayfanın başında "şu an durum ne" diyen tek bir özet yok.
3. Aynı akşamın iki işi iki ayrı kartta, tarih iki biçimde: `Gün sonu · Bugün
   girilmedi` ve `24 Kasım Salı · Sayılmadı`.
4. Sıfır satırlar: `Bugün nakit giriş +₺0,00`, `Bugün nakit çıkış −₺0,00`
   (kırmızı).
5. `Kendime aldım` iki bölüm arasında tek başına; öbür nakit işleri yok.
6. POS bölümü kart içinde kart: başlık + `POS'larım` + `Ekle`, içinde başlık,
   tutar, açıklama, eylem, liste, `Son yatış`, `Tüm tahsilatlar`. Yoldaki
   satırların başlığı satışın günü (`12 Kasım gün sonu`); hangi POS olduğu
   yazmaz. (Kırmızı `Gecikti` simgeleri sorun değil: deneme verisinde
   tahsilatlar gerçekten gecikmiş.)
7. `Son sayımlar` her satırda `Beklenen ₺…` tekrar eder; sağ üstteki geçmiş
   simgesi aynı listeyi ikinci kez açar.
8. Açıklama dili: `Uygulamaya göre kasada`, `Net varlığa dahildir`, `hesaba
   geçmedi`.
9. Gün sonu geçmişi yok.

## 3. Senaryolardan çıkan kararlar

**Karar (kullanıcı, 24 Kasım 2026): aşağıdaki önerilerin hepsi kabul.**
KY1'de yeni etiket ya da hesap türü yoktur; her nakit hesap kendi sayfasından
sayılır. KY2 kullanıcının tek ekranıdır, KY3 düzeltilmiş hâlidir. Yerleşim
Claude Design brifiyle seçilir: `design/brifler/10-kasa-sayfasi.md`.

| # | Soru | Seçenekler ve sonuçları | Öneri | Karar |
|---|---|---|---|---|
| D1-a | Kasa hangi hesap? | `02-KARARLAR.md` | A — hesapta işaret (S5 doğruladı) | |
| D1-b | İşaret nerede verilir? | KY2 ile birleşti | KY2 | |
| D1-c | Kasa sayfası hangi hesapları gösterir? | (a) yalnız kasa (b) seçici kalır | (a) + KY1 | |
| D1-d | Kasanın kapsamı | Şahsi olamaz / İşletme yapılır / serbest | Şahsi olamaz | |
| D1-e | Adı | `Kasa` / `Dükkan kasası` / `Ana kasa` | `Kasa` | |
| KY1 | Kasa olmayan nakit hesaplar nerede sayılır? (çelik kasa, pazar tezgâhının kasası, cüzdan). Bugün: Kasa'daki seçici yalnız iki ya da daha çok İşletme / kapsamı boş nakit hesap varsa çıkar (`cash_page.dart:191`); tek hesabı olan seçici görmez. Yeni bir etiket ya da hesap türü yoktur: işaret yalnız Kasa'dadır, **her nakit hesap** kendi sayfasından sayılabilir; banka hesabı sayılmaz (kapsam dışı) | **A** hesap sayfasında `Sayımı gir`: Kasa sayfası tek kasaya odaklanır, ikinci nakit hesabı sayma imkânı kaybolmaz; işletme profilinde bugün Kasa'da gizli olan şahsi cüzdan da sayılabilir · **B** sayılmaz (daha az iş; ikinci kasası olan sayamaz) · **C** Kasa'da seçici kalır (sayfada iki kasanın bilgisi karışır) | A | |
| KY2 | İlk kurulum (kullanıcının önerisiyle, 24 Kasım) | **A** Tek ekran "Kasa olarak hangi hesap kullanılsın?": İşletme ve kapsamı boş nakit hesaplar listelenir, en altta `Yeni kasa hesabı`; o seçilince "Kasanızda şu an ne kadar nakit var?" sorulur, `Kasa` adlı nakit hesap açılır (işletmesi olanda İşletme) ve işaretlenir. Hiç nakit hesap yoksa doğrudan tutar sorusu. Var olan hesap seçilirse tutar sorulmaz (bakiye kayıtlardan gelir). Kasa sayfası ilk açılışta ve gün sonu paneli kasa yokken aynı ekranı açar; kasa pasife alınırsa yeniden sorulur. Sonradan değiştirmek hesap formundan · **B** bugünkü gibi Hesaplar'a yönlendirme | A | |
| KY3 | Gün sonu girilmeden sayım (S1) | **A** yalnız gün sonu kullanan kullanıcıda (KY4'ün koşulu): sayım kartında "Bugünün gün sonu girilmedi; fazla çıkan para satış olabilir" satırı ve `Farkı kaydet`in yerinde `Gün sonunu gir`; engel değil. Gün sonu kullanmayanda (S3) hiçbir şey değişmez · **B** gün sonu girilmeden sayım yapılamaz (gün sonu kullanmayanı kilitler) · **C** bugünkü gibi | A | |
| KY4 | Gün sonu kullanmayan (S3, S8) | **A** hiç gün sonu girmemiş kullanıcıda kart uyarı değil sessiz bir giriş satırıdır; ilk gün sonundan sonra her gün durumunu gösterir. Özellik kapanmaz · **B** bugünkü gibi her gün `Bugün girilmedi` | A | |
| KY5 | Kasa'daki nakit işleri (S1) | `Sayımı gir` · `Kasadan öde` (gider formu, kasa seçili) · `Aktar` (transfer formu, kaynak kasa; bankaya, çelik kasaya ya da başka hesaba) · `Kendime aldım`. KP14'teki `Bankaya yatır` → `Aktar` | Dördü; hiyerarşi tasarımda | |
| KY6 | Geçmiş günler (S7) | **A** `Son günler`: gün satırı (satış toplamı, sayım sonucu), dokununca günün ayrıntısı (gün sonu + o günün sayımı); `Son sayımlar` ve sağ üstteki simge onun yerine. Sunucuda günleri birleştiren bir okuma ister · **B** `Son sayımlar` kalır, gün sonları ayrı bir sayfada | A | |
| KY7 | Yoldaki satırın adı (S2) | Başlık POS adı (kartla tahsilde kişi), alt satır satışın günü ve beklenen gün | Öneri | |
| KY8 | Kasaya para girişi (S9) | **A** KY5'teki `Aktar` iki yönlü: `Kasadan` ve `Kasaya`; kaynak banka ya da şahsi hesap. Şahsi hesap yoksa `Kendime aldım`daki gibi `Şahsi cüzdan aç` bağlantısı. Kayıt var olan transferdir, gelir yazmaz · **B** ayrı bir `Kasaya koydum` eylemi · **C** yok, `+ → Transfer` | A | |

**Öz denetim (24 Kasım).** Rapor iddiaları koda karşı yeniden denendi.
Doğrulananlar: gün sonu girilmeden kaydedilen fazla farkı gün sonu varsayılan
olarak düşer (`EfDayCloseRepository`, nakit gelir hazır cevapla gelir);
gider formunda ödeme kaynağı boş gelir; işletmesi olmayan kullanıcıda da gün
sonu kartı çizilir; gün sonu listesi tutar taşımaz (KY6 sunucu okuması
ister); sağ üstteki simge ile `Tümü` aynı listeyi açar. Düzeltilenler: S6
(gün sonu panelinde hesap açma var), §2 madde 6 (kırmızı simgeler gerçek
gecikme), KY3'ün KY4 ile çelişmesi. Eklenen: S9 ve KY8.

Sayfanın yerleşimi (bölümlerin sırası, hangi tutarın büyük, hangi düğmenin
birincil olduğu) kararla değil çizimle seçilir: kararlar verilince Claude
Design brifi yazılır.
