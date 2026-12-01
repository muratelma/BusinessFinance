# Kasa — giriş kapısı

Aşama 06.3'ün Kasa işlerinin çalışma klasörü (24 Kasım 2026'da açıldı).
**Bu konuda yeni oturum buradan başlar.**

| Belge | İçerik | Ne zaman değişir |
|---|---|---|
| `README.md` (bu) | Kapsam, durum, sıradaki görev, günlük | Her oturum |
| `01-ENVANTER.md` | Bugünkü Kasa sayfası, "kasa"nın koddaki izleri, brif 02'den sonra gelen kararlar | Değişmez (gerekçe) |
| `02-KARARLAR.md` | D1 (kasa hangi hesap) seçenekleri ve önerileri, D3–D6'nın sonucu, şema ve sözleşme soruları | Karar verildikçe |
| `04-TASARIM.md` | Tasarım ilkeleri, panolar ve kararlar | Tasarım turunda |
| `05-PLAN.md` | Kararlaşanlar, tasarlanmamış sayfalar, sunucu/Flutter fazları | Kod fazlarında |
| `03-SENARYOLAR.md` | Sekiz kullanıcı senaryosu, gerçek veride sayfanın sorunları, senaryolardan çıkan kararlar (KY1–KY7) ve karar tablosu | Karar verildikçe |

## Kapsam

1. **ADR 0020'nin Kasa adımı** (T7; aşama belgesinde "Z6 · yön" D1–D6).
   Taraf kuralı çekirdeğinin yapılmamış tek adımı. D1 verilmeden
   başlamaz.
2. **Grup 6 · Kasa sekmesi.** Brif 02'nin (29 Eylül) yerine yeni brif,
   Claude Design teslimi, Flutter. Brifin girdileri `01-ENVANTER.md` §3.
3. **Grup 7 · gün sonu okuma** (Z raporu). Ön koşulu gerçek örneklerdir
   (`06.3-butunsel-duzenleme.md` Grup 7); bu klasörde sonra ele alınır.

Kapsam dışı: çok kasa (F28), banka hesabı sayımı.

## Çalışma kuralı (24 Kasım 2026)

Borç-alacak testi (Faz 9) aynı dalda (`borc-alacak-cari`) başka bir oturumda
sürüyor. Bu klasörün işi **o bitene kadar yalnız karar ve tasarımdır**; kod
değişmez. Ayrı dal (worktree, ayrı veritabanı, ayrı port) konuşuldu;
kullanıcı istemedi (24 Kasım): kod işi borç-alacak kapanınca başlar, kullanıcı
o sırada tasarımı (brif 10) Claude Design'la yürütür. Kod başlamadan iki soru
sorulur: hesaplara kasa kolonu + yedek v15, gün sonu isteğinden
`cashAccountId`'nin kalkması (öneri ikisine de evet).

## Durum

| Adım | İş | Durum |
|---|---|---|
| K0 | Envanter, D1 ve senaryolarla kararlar (KY1–KY8) | **Bitti** (24 Kasım): kullanıcı önerilerin hepsini kabul etti |
| K1 | Sunucu: kasa işareti, D4, D6, D3; yedek v18; KY6 için günleri birleştiren okuma | **Uygulandı** (1 Aralık): `05-PLAN.md` §3 durum ve sapmalar |
| K2 | Flutter: işaret (hesap formu, Hesaplar), Kasa'nın tek hesabı, gün sonunda hesap alanının ve sayımda kapsamın kalkması, hesap sayfasında sayım (KY1) | **Uygulandı ve commit edildi** (1 Aralık): `05-PLAN.md` §4 durum ve sapmalar; kullanıcının emülatör incelemesinin düzeltmeleri dahil |
| K3 | Grup 6 brifi (Claude Design) | **Yazıldı** (24 Kasım): `design/brifler/10-kasa-sayfasi.md`; tur 1 ana ekran, tur 2 ayrıntılar |
| K4 | Grup 6 Flutter | Başlamadı |
| K5 | Grup 7 Z okuma | Başlamadı: gerçek örnek bekliyor |

## Sıradaki tek görev

> **1 Aralık 2026 (K2):** Flutter işi uygulandı — kurulum, Kasa ana sayfası
> (tek büyük kart, bankadan gelecek, boş hâller), sayım paneli, Günler, hesap
> formunda `Kasa olarak kullan`, İşlemler'de `Bugün` ve `Hesap` süzgeci; gün
> sonundan kasa alanı kalktı. Ekler: nakit işleri kasayı seçili açar,
> Planlananlar'a hesap süzgeci (backlog 28), pano 43 (KY1). Sıradaki:
> **kullanıcının emülatör denemesi**, sonra commit; ardından **K3** (ilk iş
> pano 43'ün kararı: kasa olmayan nakit hesap şu an hiçbir yerde
> sayılamıyor). Devir: **`research/DEVIR-2026-12-01-kasa-k3.md`**.

> **1 Aralık 2026 (K1):** sunucu işi uygulandı — hesapta kasa işareti ve
> kurulum, migration `AddCashRegisterAndPosBank`, yedek v18, D4/D6/D3 (D5
> testle korundu), `cash-register/overview` ve `cash-register/days`,
> POS'un bankası. İlgili testler SQL dahil geçti. Sıradaki: **K2 Flutter**
> (kurulum K-D, Kasa ana sayfası, sayım paneli, Günler, hesap formunda kasa
> işareti, İşlemler filtre ekleri). Commit `87f57ca`; migration geliştirme
> veritabanına da uygulandı. Devir (uçların alanları, K2 sırası, panolar):
> **`research/DEVIR-2026-12-01-kasa-k2.md`**.

> **1 Aralık 2026:** tasarım turu bitti (panolar 01–42; son kararlar
> `04-TASARIM.md` tablosunda, toplu liste ve uygulama planı **`05-PLAN.md`**).
> Tutarın adı `Kasada olması gereken`; bankadan gelecekte POS davet kartı
> yalnız `POS ekle`. Sıradaki: **K1 sunucu** (kasa işareti + v18, D4, D3/D5/D6,
> kasa özeti ve Günler okumaları, POS'un bankası). Bağlam limiti yüzünden kod
> yeni oturumda başlar. Backlog 26 (Özet/İşlemler boş hâlleri), 27 (Apple
> renkleri uygulama geneli), 28 (Planlananlar hesap filtresi) eklendi.
> Devir: **`research/DEVIR-2026-12-01-kasa.md`**. Tutar alanı pano 41'deki gibi.

> **30 Kasım 2026 gece (borç-alacak kapandı, `fb255a9`; Kasa bu oturumda):**
> kullanıcı iki onayı verdi: hesaplara kasa işareti + yedek v18, gün sonu
> isteğinden `cashAccountId`'nin kalkması. Pano 08–10'a cevap: üst kısım daha
> yaratıcı olmalı (T3'te sağ taraf boş kalıyor), bankadan gelecekte K2'nin iki
> ayrı kartı kötü, üst kart daha iyi olmalı; Z2'nin iOS renkleri soruldu.
> Ana sayfaya eklenebilecek özellikler soruldu. Panolar 11–14 çizildi
> (renkler, üst kısım U1–U3, bankadan gelecek Y1–Y3, özellikler Ö2–Ö6);
> kullanıcının kararı bekleniyor. Üreteç `_uretim/test/kasa11_test.dart`.
> Kullanıcı: Apple renkleri (açık `#F2F2F7`/`#FFFFFF`, koyu `#000000`/`#1C1C1E`)
> kullanılır. Panolar 15–20 çizildi (Apple renkleriyle); karar bekleniyor.
> Üreteç `_uretim/test/kasa15_test.dart`.
> Pano 15–19'a dönüş üzerine 21–26 çizildi (`kasa21_test.dart`); karar bekleniyor.

> **30 Kasım 2026 (son):** ana sayfa tasarımı burada, pano yöntemiyle
> sürüyor; ilkeler ve pano listesi `04-TASARIM.md`. Kararlaşan: düzen 4
> (günler: hafta şeridi + bugün), adımlar A2 (iki kutu), nakit işleri kartı
> (üç hücre). Karar bekleyen: pano 08 üst tutar (T1/T2/T3, öneri T3), pano
> 09 bankadan gelecek (K1/K2/K3, öneri K2), pano 10 zemin ve kart
> (Z1/Z2/Z3, öneri Z2; uygulama geneli). Kullanıcı panoları inceliyor;
> sonraki oturum onun kararlarıyla başlar. Borç-alacak bitince Kasa'ya
> geçilir. Üreteç: `tasarim-onizleme/kasa-2026-11-30/_uretim/`
> (`flutter test test/kasa05_test.dart`).


> **26 Kasım 2026 gecesi (kullanıcı):** borç-alacak ekranları bu oturumdaki
> pano yöntemiyle burada yeniden tasarlanacak; iyi giderse Kasa da burada
> tasarlanır, Claude Design'a gidilmez (brif içerik listesi olur). Yedek v16
> planın yıldızına gitti; K1'in yedeği **v17** olur. Devir:
> `research/DEVIR-2026-11-26-gece.md` §6.

Kullanıcı brifi (`design/brifler/10-kasa-sayfasi.md`) Claude Design'a verir;
tur 1'in (ana ekran) teslimi gelince birlikte incelenir ve bir yerleşim
seçilir, sonra tur 2 (ayrıntı ekranları). Bu arada K1–K2'nin uygulama planı
bu klasöre yazılabilir.

## Günlük

### 24 Kasım 2026 — klasör açıldı

Kullanıcı, borç-alacak testi başka bir oturumda sürerken Kasa'nın
kararlarının paralel yürümesini istedi. Koddan envanter çıkarıldı: hesapta
kasayı işaretleyen bilgi yok; "kasa" dört ayrı kuralla okunuyor (Kasa
listesi, gün sonu adayları, "zaten girilmiş" okumaları, sayımın kapsamı).
D3, D4 ve D6 kodda yapılmamış; D5 büyük ölçüde var. D1 için üç seçenek ve
dört alt karar yazıldı, öneri hesapta işaret (ana POS deseni).

Kullanıcı yöntemi belirledi: kararlar senaryolar üzerinden alınır, konuşma
sohbette yürür (belgeye yönlendirme yapılmaz). Sekiz senaryo yazıldı;
emülatörde gerçek veriyle Kasa sayfası kareye alındı (dokuz sorun). Çıkan
yedi yeni karar (KY1–KY7) ve D1'in güncellenmesi `03-SENARYOLAR.md` §3'te,
kullanıcıya soruldu.

### 30 Kasım 2026 — tasarım burada, pano yöntemiyle

Kullanıcı Kasa'nın tasarımını Claude Design yerine burada, borç-alacakta
beğenilen pano yöntemiyle yapmak istedi; borç-alacak başka bir oturumda
sürüyor. İstek: büyük geliştiricilerin (Apple) tasarımları incelensin,
karmaşık ve özensiz değil, modern ve doğal bir sayfa kurulsun. İnceleme ve
Kasa'nın tasarım ilkeleri `04-TASARIM.md`; panolar
`tasarim-onizleme/kasa-2026-11-30/` (üreteç ayrı bir Flutter paketi,
uygulamanın klasörüne yazmaz). Pano 01 (sayfanın üstü, A/B) çizildi;
karar bekliyor.
