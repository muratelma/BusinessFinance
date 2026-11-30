# Kasa — envanter (24 Kasım 2026, koddan okundu)

Bu belge kararlardan önce **bugünkü durumu** kaydeder. Kod değiştikçe
güncellenmez; kararın neye göre verildiğini gösteren gerekçedir.

## 1. Bugünkü Kasa sayfası

`lib/features/cash/presentation/cash_page.dart`, yukarıdan aşağıya:

| Sıra | Parça | Kod | Not |
|---|---|---|---|
| 1 | Başlık `Kasa`, sağda `Bütün sayımlar` simgesi | `cash_page.dart:175` | Ana sekmeden açılınca geri ok yok |
| 2 | Kasa seçici | `_CashPicker`, `cash_page.dart:314` | Birden çok nakit hesap varsa; dilimde ad ve bakiye |
| 3 | Gün sonu kartı | `DayCloseTodayCard` | `Bugün girilmedi` / `Bugün girildi`; `Gün sonunu gir`, kapalıyken günün toplamı ve `Ek gün sonu gir` |
| 4 | Sayım kartı | `CashTodayCard` (`cash_count_view.dart`) | `Uygulamaya göre`, `Fark`, `Bugün nakit giriş` / `çıkış`; `Sayımı gir`, `Yeniden say`, `Farkı kaydet`; durum etiketleri `Tuttu`, `Eksik`, `Fazla`, `Sayılmadı`, `Sonradan kayıt girildi`, `Fark kaydedildi`, `Fark kaydı iptal edildi` |
| 5 | `Kendime aldım` | metin düğmesi, `cash_page.dart:276` | Seçili kasadan aktarım ya da şahsi gider (K9) |
| 6 | `POS tahsilatları` | `PosSection` (`pos_settlements_view.dart`) | `Ekle`, `Yolda · n tahsilat`, `Hesaba geçenleri işaretle`, `Son yatış`, tüm tahsilatlar sayfası (K11 A) |
| 7 | `Son sayımlar` | `CashPastCountsSection` | `Tümü` |

Brif 02'de (29 Eylül) istenip kodda **bulunmayanlar**: `Kasadan öde`,
`Bankaya yatır`, `Son günler` (gün satırları; yerine `Son sayımlar` var),
atlanan Z uyarısı ("Z 3142 girilmedi").

İşletme profilinde `Kasa` üçüncü ana sekmedir; işletmesi olmayan
kullanıcıda `Diğer` altındadır ve gün sonu orada da çalışır
(`main_shell.dart:59`, `more_page.dart:79`).

## 2. "Kasa" kavramı kodda nerede, hangi hesabı okuyor

Hesap kaydında kasayı işaretleyen bir bilgi **yoktur**. `Account` ad, tür
(nakit / banka), para birimi, açılış bakiyesi, etkinlik ve varsayılan
kapsamı (`DefaultScope`) taşır. Kayıt olurken hesap açılmaz; hesapları
kullanıcı kendisi açar.

| Yer | Bugün hangi hesap | Kod | Karar maddesi |
|---|---|---|---|
| Kasa sayfasındaki liste | Etkin nakit hesaplar; işletme profilinde şahsi etiketliler gizli | `cash_controller.dart:105–118` | K8, KP15 |
| Gün sonunun nakit satışı hangi hesaba | İstekteki `cashAccountId`; yoksa son gün sonunun hesabı (hâlâ adaysa); yoksa tek aday. Aday yoksa ya da birden çoksa panel `Kasa` alanını sorar | `DayClosePlan.cs:359–385`, `EfDayCloseRepository.GetDefaultsAsync`, `day_close_sheets.dart:629` | **D4** |
| Gün sonunun adayları | Şahsi etiketli olmayan etkin nakit hesaplar | `EfDayCloseRepository.cs:111–118` | D1 |
| "Zaten girilmiş" nakit gelir | Türü nakit olan **her** hesaptaki `İşletme` geliri (şahsi cüzdan dahil) | `EfDayCloseRepository.cs` ~241 | **D6** (hata) |
| "Zaten girilmiş" nakit tahsilat | Türü nakit olan her hesaba yazılmış kişiden tahsilat | ~316 | **D6** |
| "Zaten girilmiş" tek seferlik alacağın nakit tahsili | Türü nakit olan her hesap (borç görünümü `ObligationSettlements`) | ~349 | **D6** |
| Sayımın kapsamı | Hesabın etiketi; boşsa formda kapsam çipi. Sunucu çözemezse `cash_counts.scope_unresolved` | `cash_count_view.dart:763–771`, `CashCountUseCases.cs:209` | **D3** |
| Fark kaydının kapsamı | `Kendime aldım` → `Şahsi`; öbürleri kategorinin kapsamı, iki kapsama açıksa sayımın kapsamı | `CashCountUseCases.cs:398–419` | D5 (büyük ölçüde var) |
| `Kendime aldım` | Kasa sayfasında seçili hesap | `cash_withdrawal_sheet.dart` | — |
| POS | Paranın geçeceği **banka** hesabı; kasayla bağı yok | `PosDefinition` | — |

Sonuç: "dükkan kasası" bugün dört ayrı kuralla okunuyor (Kasa listesi,
gün sonu adayları, "zaten girilmiş" okumaları, sayım). Kurallar birbirini
tutmuyor: gün sonu şahsi cüzdana satış yazmaz ama şahsi cüzdandaki işletme
gelirini kasa satışından düşmeye aday sayar.

## 3. Brif 02'den sonra gelen ve yeni brife girecek kararlar

Brif 02 (`design/brifler/02-kasa-gun-sonu-pos.md`) 29 Eylül'de yazıldı.
Ondan sonra verilen ve Kasa sekmesinin yeni tasarımına girdi olan kararlar:

| Karar | Kaynak | Kasa'ya etkisi |
|---|---|---|
| K6 B: fark tek sayıdır, önceki sayımın farkı bilgi satırıdır | 06.3 Grup 5 | "Kaydedilmemiş son fark" satırı brifteki gibi değil |
| K7, K10: fark panelinde `Gider` · `Kendime aldım` · `Bilmiyorum` | 06.3 Grup 5 | Fark panelinin üç cevabı |
| K8: işletme profilinde şahsi etiketli nakit hesap Kasa'da görünmez | 06.3 Grup 5 | Seçicinin içeriği (D1 ile yeniden ele alınıyor) |
| K11 A: Kasa'da yalnız yoldakiler, `Son yatış`, ayrı tüm tahsilatlar sayfası | 06.3 Grup 5 | `Kartla gelecek` bölümü |
| KS1: fark yalnız güncel sayıma yazılır, yoksa `Yeniden say` | 8 Ekim | Sayım kartının durumları |
| Gün ayrıntısı günü gösterir (ana + ekler, yazılan, sayılan, dışarıda kalan) | 4 Ekim | Gün sonu kartına dokununca açılan ekran |
| Fikir: geçmiş güne Kasa'dan ulaşmak; `GET /api/v1/day-closes` hazır, ekranı yok | 11 Ekim, Grup 6 | `Son günler` |
| D1, D3, D4: tek kasa; Kasa taraf sormaz; gün sonunda hesap alanı yok | ADR 0020 T7 | Bu klasörün kararı (`02-KARARLAR.md`) |
| Grup 8 liste dili (`ActivityTile`, `AppFilterStrip`, ay seçici) | Grup 8 | Liste ve süzgeçler |
| Ortak ölçü kuralı, yüzen alt çubuk, boş durumlar | Aşama 06.4 | Bütün ekran |
| Cari = `İşletme` kişilerinin hesabı; kartla tahsil kişi sayfasındaki `Tahsilat`tan | ADR 0022 | `Kartla gelecek` satırlarının kaynağı |
