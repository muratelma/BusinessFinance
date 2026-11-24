# Kullanıcı kabul listesi — Özet ve Planlananlar

Her madde emülatörde tek başına denenebilir. Sıra, ekranların bağımlılığına
göredir. Sonuç sütununu sen doldurursun: `Tamam`, `Sorun: …` ya da `Atla`.
Yeni faz bitince altına yeni bölüm eklenir; eskiler silinmez.

Ön koşul: API 5284'te açık (22 Kasım'dan sonraki sürüm), emülatörde son APK.
Planlananlar'a giriş: Özet → Yaklaşanlar kartına ya da başlıktaki tarih
aralığına dokun. (Diğer menüsünde Planlananlar girişi yok; bkz. `README.md`
"Açık sorular".)

## Aşama 1 — Özet (22 Kasım düzeltmeleri, `0040302`)

| # | Nerede | Ne yap | Ne görmelisin | Sonuç |
|---|---|---|---|---|
| 1.1 | Özet · Bütçeler | Hepsi kapsamında bak | Halka büyük (60 dp), yüzde halkanın içinde rahat; başlık ile halka arasında boşluk; `Kalan` gri, tutar kalın; çizgi soluk gri | Sorun (24 Kas): boş bütçe yazısı iki satırdı → tek satır `Bu ay bütçe yok. Eklemek için dokunun.`; tek bütçede yazı üstte kalıyordu → halkaya ortalandı (halka küçültülmedi). Düzeltildi |
| 1.2 | Özet · Bütçeler | Aşılmış bütçe (İletişim) | Kırmızı zemin, `Aşım`, halka kırmızı | Tamam |
| 1.3 | Özet · Bütçeler | Uzun kategori adı (iki satıra inen) | Simge ilk satırla hizalı | Sorun (24 Kas): yan kutuda tek satırlık adın altında fazla boşluk → kullanıcı kararı: ad tek satır, sığmayan `…` ile kısalır (pano `tasarim-onizleme/ozet-butce-bosluk-2026-11-24/`). Düzeltildi |
| 1.4 | Özet · Yaklaşanlar | Kart içeriği | Tarih ve çizgi sola yakın; aynı günün iki kaydında da tarih yazılı; tutar sağda ortalı | Tamam; satır yüksekliği 60 → 56 dp (kullanıcı isteği, 24 Kas) |
| 1.5 | Özet · Yaklaşanlar | Alt satırlar | Yalnız `Bugün · …` ve `Yarın · …` gün yazar; diğerlerinde yalnız tür | Tamam |
| 1.6 | Özet · Yaklaşanlar | Altta `7 günde ödenecek` | Satır hep var; `· N ödeme` yalnız listede görünmeyen ödeme varsa | Tamam |
| 1.7 | Özet · Kategori giderleri | Toplamın altı | `Geçen ayın aynı gününe göre` ve `↑ ₺… fazla` (kırmızı) ya da `↓ … az` (yeşil); kart eskisi kadar uzun | Sorun (24 Kas): iki başlık farklı boyda, çizgi görünmüyordu, fark tutarı küçüktü → iki başlık 13 sp, çizgi Varlık durumu tonunda, fark 15 sp. Düzeltildi |
| 1.8 | Özet · Kategori giderleri | Önceki aya geç (ay oku) | Geçmiş ayda `Önceki aya göre`; önceki ayda gider yoksa `En büyük pay` | Tamam |
| 1.9 | Özet · Varlık durumu | Satırlar | POS tutarı mavi; varlık satırları arasındaki çizgiler aynı kalınlıkta; borç boydan boya çizgiyle ayrı; üstte ve altta biraz boşluk | Tamam |
| 1.10 | Özet · Hesap bakiyeleri | Başlık ve liste | Sağda `N hesap ›`; en çok 5 hesap (bakiyesi en büyükler); hesap adları önceki kadar iri değil | Tamam |
| 1.11 | Kasa · POS | `Yolda` toplamı | Mavi | Tamam |

## Aşama 2 — Planlananlar listesi (`f773928` ve sonrası)

| # | Nerede | Ne yap | Ne görmelisin | Sonuç |
|---|---|---|---|---|
| 2.1 | Özet'ten giriş | Yaklaşanlar'a dokun | Başlıkta bugünden başlayan 7 gün (24 Kasım'da `24–30 Kasım`); `Ödenecek` Özet'teki `7 günde ödenecek` ile aynı | |
| 2.2 | Özet'ten giriş | Üstteki kırmızı gecikme şeridine dokun | Aynı ekran, `N geciken kayıt` açık gelir | |
| 2.3 | Dönem kartı | `Hepsi ⌄` → İşletme | Liste ve toplamlar değişir; Özet'e dönünce Özet de İşletme'de | |
| 2.4 | Dönem kartı | Toplamlar | Yalnız kaydı olan satırlar: `Ödenecek`, `Beklenen giriş`, `Karta yansıyacak`; tutarı belli olmayan vergi varsa `Tutarı eksik: N ödeme` | |
| 2.5 | Gecikenler | Satıra dokun | Açılır/kapanır; her kayıt kendi gününü yazar; tutar dönem toplamına girmez | |
| 2.6 | Gün başlıkları | Bak | `25 Kasım Çarşamba`; bugünün günü `Bugün`, dönem içindeki geçmiş gün `Gecikmiş` (kırmızı) | |
| 2.7 | Satır | Bak | Ad ve tutar; altında tür (`Tekrarlayan ödeme`, `Vergi`, `Kart ekstresi`…); en altta kaynak ve etki solda, mavi kısa eylem sağda | |
| 2.8 | Satır | Tutarı belli olmayan vergi | Tutar yerine `Tutar bekliyor` tek satırda | |
| 2.9 | Filtre | `Filtre` → Tür → Vergi → Sonuçları göster | Yalnız vergiler; dönem kartının altında `Vergi ✕` etiketi; toplamlar da yalnız vergiden | |
| 2.10 | Filtre | Etiketteki ✕ | Tür kalkar, dönem aynı kalır | |
| 2.11 | Filtre | Önümüzdeki 30 gün / 90 gün | Başlıktaki tarih ve liste değişir | |
| 2.12 | Filtre | Tarih aralığı seç… → takvimde iki gün → Seç → Sonuçları göster | Başlık seçilen aralığı yazar; aralıktan önce açık kalanlar gecikenler satırında | |
| 2.13 | Filtre | İleri bir ay seç (ör. 1–31 Aralık) | Bugün ile 1 Aralık arasındaki kayıtlar listede **yok** (gecikmiş sayılmaz); gecikenler satırında yalnız bugünden önceki açıklar | |
| 2.14 | Filtre | Sıfırla | 30 gün ve tüm türler; panel açık kalır | |
| 2.15 | Boş durum | Kaydı olmayan bir tür seç | `Bu filtreye uyan planlanan işlem yok` ve `Filtreyi temizle` | |
| 2.16 | Boş durum | Kaydı olmayan bir aralık | `Bu dönemde bekleyen kayıt yok` ve `Dönem seç` | |
| 2.17 | Hata | API kapalıyken aşağı çekip yenile | Liste yerinde kalır, `Liste güncellenemedi.` ve `Tekrar dene` | |

## Aşama 3 — Satırdan ödeme (A3)

| # | Nerede | Ne yap | Ne görmelisin | Sonuç |
|---|---|---|---|---|
| 3.1 | Vergi satırı | `Ödedim ›` ya da satırın herhangi bir yeri | Aynı vadenin `Ödedim` paneli Planlananlar'ın üstünde; kaydedince satır listeden düşer | |
| 3.2 | Gecikmiş vergi | Aç | Tutar boş gelir (gecikme zammını uygulama bilemez) | |
| 3.3 | Ekstre satırı | `Ekstreyi öde ›` | Doğru kartın `Ödeme tutarı` seçimi (kalan dönem borcu / asgari / başka tutar) | |
| 3.4 | Ekstre ödemesi | Kısmi tutar öde | Planlananlar'a dönülür; ekstre satırı kalanla kalır | |
| 3.5 | Ekstre ödemesi | Vazgeç (geri) | Doğrudan Planlananlar'a dönülür | |
| 3.6 | Günü gelmemiş kart taksidi | `Planı görüntüle ›` | Kartın taksit planı açılır; kapatınca Planlananlar | |
| 3.7 | Günü gelmiş kart taksidi | `Karta yansıt ›` | `Karta yansıtılsın mı?` onayı; onayla kart harcaması yazılır | |
| 3.8 | Tekrarlayan ödeme / gelir | `Ödeme kaydet ›` / `Geliri kaydet ›` | Gün soran panel (bugünle açılır); önceki dönem bekliyorsa onay sorar | |
| 3.9 | Kişinin vadesi, borç taksidi | Satıra dokun | Kişinin ya da kaydın sayfası açılır (Faz 8'den beri; 24 Kasım'da güncellendi) | |
| 3.10 | Ödeme sonrası | Özet'e dön | Yaklaşanlar ve toplamlar güncel | |

## Aşama 4 — Tekrarlayanlar listesi (B1)

| # | Nerede | Ne yap | Ne görmelisin | Sonuç |
|---|---|---|---|---|
| 4.1 | Diğer → Planlama | Menüye bak | `Planlananlar` ve `Tekrarlayanlar` girişleri | |
| 4.2 | Tekrarlayanlar | Aç | Başlıkta `+`, altında `Plan ara`; planlar tek kartta | |
| 4.3 | Satır | Bak | Ad ve tutar; altında `Aylık gider` / `Aylık gelir`; sağda `Vade 1 Ara` ya da kırmızı `15 Kas gecikti` | |
| 4.4 | Sıra | Bak | Önce gecikenler (en eskisi üstte), sonra yaklaşan vadeler | |
| 4.5 | Simge | Bak | Gelir yeşil, gider gri | |
| 4.6 | Arama | `işyeri` yaz | `İşyeri …` planları bulunur (büyük/küçük harf fark etmez) | |
| 4.7 | Arama | Olmayan bir ad yaz (`Spor salonu`) | `“Spor salonu” adında plan yok` ve `… adıyla plan ekle`; dokununca form açıklama alanı dolu açılır | |
| 4.8 | Duraklat | Bir plana dokun → Duraklat | Plan listeden çıkar; altta `Duraklatılan ve bitenler N ›` | |
| 4.9 | Duraklatılanlar | `Duraklatılan ve bitenler` | Ayrı sayfa; satırda `Duraklatıldı`, tarih yok; dokununca `Sürdür` | |
| 4.10 | Planlama ve raporlar → Tekrarlayanlar sekmesi | Aç | Aynı liste, üstte `Tekrarlayan plan ekle` düğmesi | |

## Aşama 5 — Plan ayrıntısı (B2)

| # | Nerede | Ne yap | Ne görmelisin | Sonuç |
|---|---|---|---|---|
| 5.1 | Tekrarlayanlar | Bir plana dokun | Planın sayfası: koyu özet kartında `Her ayın 15'i` ve tutar, altında kaynak ve `Gider`/`Gelir` | |
| 5.2 | Açık vadeler | Bak | Geciken bütün vadeler (`Gecikti`) ve gelecekteki ilk vade; her kartta kaynak ve mavi eylem | |
| 5.3 | Açık vade | Kartın herhangi bir yerine dokun | Gün soran ödeme paneli (bugünle açılır); kaydedince vade kalkar, `Geçmiş ödemeler`e girer | |
| 5.4 | Açık vade | Sonraki dönemi, önceki beklerken öde | `Önceki kalem bekliyor` onayı | |
| 5.5 | Geçmiş ödemeler | Üçten fazla ödemesi olan plan | Son iki ödeme ve `Tümü ›`; dokununca bütün geçmiş | |
| 5.6 | Yönetim | `Planı duraklat` | Altındaki cümle sonucu anlatır; plan duraklar, düğme `Planı sürdür` olur | |
| 5.7 | Yönetim | Hiç ödemesi olmayan plan | `Planı sil` görünür; onaydan sonra plan silinir, listeye dönülür | |
| 5.8 | Yönetim | Ödemesi olan plan | `Planı sil` görünmez | |
| 5.9 | Planlananlar | Tekrarlayan satır → `Ödeme kaydet ›` → başlık altındaki `Planı görüntüle ›` | Planın sayfası açılır; geri dönünce ödeme paneli ve seçtiğin gün yerinde | |

## Aşama 6 — Planı düzenleme ve sona erdirme (B3)

| # | Nerede | Ne yap | Ne görmelisin | Sonuç |
|---|---|---|---|---|
| 6.1 | Plan ayrıntısı | Sağ üst `Düzenle` | `Planı düzenle`: kaynak, kategori, tutar (`1.200` biçiminde), `Hangi vadeden itibaren?`, plan adı | |
| 6.2 | Düzenle | Tutarı değiştir, vade olarak sonraki vadeyi seç, kaydet | Önceki (gecikmiş) vade eski tutarda kalır; seçilen vade ve sonrası yeni tutarda; Planlananlar ve Tekrarlayanlar da öyle | |
| 6.3 | Düzenle | Yalnız adı değiştir | Bütün vadelerde yeni ad | |
| 6.4 | Düzenle | Kaynağı karta çevir | Seçilen vadeden itibaren Planlananlar'da `Karta yansıyacak` / `Harcamayı kaydet` | |
| 6.5 | Yönetim | `Planı sona erdir` | Son vade seçimi ve `… beklemeye devam edecek. … ve sonrasında yeni vade oluşmayacak.` | |
| 6.6 | Sona erdir | İlk açık vadeyi seç, onayla | Plan `Tamamlandı`; seçilen vadeye kadarki bekleyenler Planlananlar'da görünmeye devam eder, sonrası yok; `Düzenle` kalkar | |
| 6.7 | Tekrarlayanlar | Sona erdirilen plan | Bekleyen vadesi varken listede; ödenince `Duraklatılan ve bitenler`e geçer | |

## Aşama 2b — 24 Kasım yeniden tasarım (Aşama 2'nin 2.9–2.14'ü bunun yerine)

| # | Nerede | Ne yap | Ne görmelisin | Sonuç |
|---|---|---|---|---|
| 2b.1 | Dönem kartı | Bak | Takvim simgesi ve dönem; bu yıl içinde uzun, yıl atlayınca `24 Kas – 21 Şub 2027` | |
| 2b.2 | Dönem menüsü | `Tarih aralığı seç` → iki gün → `Seç` | Yeni takvim: üstte seçim, ay satırında oklar, bugün halkalı; başlık seçilen aralığı yazar | |
| 2b.0 | Filtre | Sağ üstteki simge → Tür → Vergi | Simge dolu huni olur; kartın başlığında `Yalnız vergiler ✕`; ✕ kaldırır | |
| 2b.3 | Kapsam | `Hepsi ⌄` | Kart ekle'deki gibi simgeli, alt yazılı menü; seçince liste ve Özet değişir | |
| 2b.5 | Gecikenler | Şeride dokun | 60 dp kırmızı şerit, saat; açılınca satırlar kırmızı `N gün gecikti` ile | |
| 2b.6 | Satır | Bak | Aylık kartlarda zaman çizelgesi; gün, günün satırlarının ortasında; ad iki satıra iner; eylem tutarın altında (`Ödedim ›` …); 360 dp'de kesilme yok | |
| 2b.7 | Tekrarlayan satır | Dokun | Borç-alacaktaki gibi `Ödeme`/`Tahsilat` paneli: Tutar (+ `Planın tutarı`), Gün, Hesap; `Planı görüntüle ›`; kaydedince satır düşer | |
| 2b.8 | Tekrarlayan satır | Tutarı değiştirip kaydet | Kayıt yeni tutarla; planın tutarı değişmez | |
| 2b.9 | Ekstre satırı | `Öde ›` | Kart sayfası açılmadan ödeme seçimi; kaydedince Planlananlar | |
| 2b.10 | Kart taksidi | `Plan ›` | Taksit planı paneli Planlananlar'ın üstünde | |
| 2b.11 | Kişinin vadesi | `Tahsil et ›` | Kişinin `Tahsilat` paneli doğrudan açılır | |
| 2b.12 | Taksitli borç | `Öde ›` | Kaydın ödeme paneli doğrudan açılır | |
| 2b.13 | Vergi | `Ödedim ›` | `Tanımdan geldi.` yok; alt satırın altında `Vergi takibi ›` | |
| 2b.14 | Kart Hareketleri | Dönem seçici | Aynı takvim çerçevesi; ekstre / özel aralık | |
