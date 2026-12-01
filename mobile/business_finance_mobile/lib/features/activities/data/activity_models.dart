import '../../../core/models/transaction_scope.dart';

/// Which real event happened. The backend sends stable machine values; the label
/// shown to the user is built here, because the API deliberately carries no
/// display sentences.
enum ActivityKind {
  accountTransaction('account-transaction'),
  transfer('transfer'),
  cardCharge('card-charge'),
  cardPayment('card-payment'),
  debtPayment('debt-payment'),
  debtCollection('debt-collection'),

  /// Borcun doğduğu an. Nakit kaynakta para el değiştirir, gider kaynakta
  /// tüketim olur; tek tür iki farklı etki taşır.
  debtOpening('debt-opening'),

  /// Veresiye satış ya da vadeli alım: gelir/gider o gün tanınır, kasa
  /// kıpırdamaz.
  counterpartyCharge('counterparty-charge'),

  /// Cari tahsilat ya da ödeme: kasa değişir, gelir/gider üretilmez.
  counterpartySettlement('counterparty-settlement'),

  /// Tek seferlik borç veya alacak doğuşu; nakdi değil gelir/gideri etkiler.
  obligation('obligation'),

  /// Yükümlülüğü kapatan nakit hareketi: kasa değişir, gelir/gider yeniden
  /// tanınmaz — ekonomik olay yükümlülük doğarken tanınmıştı.
  obligationSettlement('obligation-settlement'),

  /// POS satışının tanındığı an: gelir brüt tutar kadar yazılır, hesap
  /// kıpırdamaz. Bankanın kestiği komisyon ayrı satır değildir; bu satırın
  /// parçasıdır ([FinancialActivity.feeAmount]).
  posSale('pos-sale'),

  /// Yoldaki paranın hesaba yattığı an (ADR 0019 T5): bir yatış bir ya da
  /// birkaç tahsilatı kapatır, gelir/gider yeniden tanınmaz. Tutar bankanın
  /// gerçekten yatırdığı tutardır; eksik kalan kısım (kesinti) bu satırın
  /// parçasıdır ([FinancialActivity.feeAmount]).
  posDeposit('pos-deposit'),

  /// Kişinin hesabında borç para (`Borç verdim` / `Borç aldım`): para taşır,
  /// gelir/gider yazmaz (ADR 0022 İ3).
  counterpartyLoan('counterparty-loan'),

  /// Kalandan vazgeçme: alacaktan vazgeçmek gider, bağışlanan borç gelir;
  /// para hareket etmez, kişinin bakiyesi düşer.
  counterpartyWriteOff('counterparty-write-off');

  const ActivityKind(this.apiValue);
  final String apiValue;

  static ActivityKind fromApi(String value) => switch (value) {
    'account-transaction' => accountTransaction,
    'transfer' => transfer,
    'card-charge' => cardCharge,
    'card-payment' => cardPayment,
    'debt-payment' => debtPayment,
    'debt-collection' => debtCollection,
    'debt-opening' => debtOpening,
    'counterparty-charge' => counterpartyCharge,
    'counterparty-settlement' => counterpartySettlement,
    'obligation' => obligation,
    'obligation-settlement' => obligationSettlement,
    'pos-sale' => posSale,
    'pos-deposit' => posDeposit,
    'counterparty-loan' => counterpartyLoan,
    'counterparty-write-off' => counterpartyWriteOff,
    _ => throw FormatException('Bilinmeyen hareket türü: $value'),
  };

  String get label => switch (this) {
    accountTransaction => 'İşlem',
    transfer => 'Transfer',
    cardCharge => 'Kart harcaması',
    cardPayment => 'Kart ödemesi',
    // Taksitli kaydın ödemesi; kişinin hesabındaki `Ödeme` ve `Tahsilat`la
    // aynı listede yan yana durur (`02-TASARIM.md` §6.6).
    debtPayment => 'Taksit ödemesi',
    debtCollection => 'Taksit tahsilatı',
    // Tek tür hem borcu hem alacağı kapsıyor; satırın kendisi kiminle
    // olduğunu zaten yazıyor.
    debtOpening => 'Borç / alacak açılışı',
    // Yön satırın kendisinde: alacak doğuran kayıt gelir, borç doğuran
    // gider olarak görünür ve etiket ikisini birden karşılar.
    counterpartyCharge => 'Satış / alım',
    counterpartySettlement => 'Tahsilat / ödeme',
    // Tek ödemeli kayıt (kişisiz fatura, eski tek seferlik borç); adı yönden.
    obligation => 'Satış / alım',
    obligationSettlement => 'Tahsilat / ödeme',
    // Bu iki etikette `kart` kelimesi tek başına geçmez (ADR 0015): borçlandığın
    // kart başka bir şeydir ve ikisi aynı listede yan yana görünüyor.
    posSale => 'POS satışı',
    posDeposit => 'POS yatışı',
    counterpartyLoan => 'Borç para',
    counterpartyWriteOff => 'Vazgeçme',
  };

  /// Yöne bağlı adın liste, filtre ve ayrıntıdaki tek kaynağı.
  String labelFor(ActivityDirection? direction) => switch ((this, direction)) {
    (counterpartyCharge, ActivityDirection.receivable) => 'Veresiye satış',
    (counterpartyCharge, ActivityDirection.payable) => 'Vadeli alım',
    (counterpartySettlement, ActivityDirection.receivable) => 'Tahsilat',
    (counterpartySettlement, ActivityDirection.payable) => 'Ödeme',
    (obligation, ActivityDirection.receivable) => 'Veresiye satış',
    (obligation, ActivityDirection.payable) => 'Vadeli alım',
    (obligationSettlement, ActivityDirection.receivable) => 'Tahsilat',
    (obligationSettlement, ActivityDirection.payable) => 'Ödeme',
    (counterpartyLoan, ActivityDirection.receivable) => 'Borç verdim',
    (counterpartyLoan, ActivityDirection.payable) => 'Borç aldım',
    // `Ne oldu?` panelinin adları (28 Kasım 2026): kullanıcı hangi seçenekle
    // yazdıysa listede onu okur.
    (counterpartyWriteOff, ActivityDirection.receivable) => 'Alacağı sildim',
    (counterpartyWriteOff, ActivityDirection.payable) => 'Borç silindi',
    _ => label,
  };
}

enum ActivityEffect {
  income('income'),
  expense('expense'),
  neutral('neutral');

  const ActivityEffect(this.apiValue);
  final String apiValue;

  static ActivityEffect fromApi(String value) => switch (value) {
    'income' => income,
    'expense' => expense,
    'neutral' => neutral,
    _ => throw FormatException('Bilinmeyen hareket etkisi: $value'),
  };
}

enum ActivitySourceGroup {
  account('account'),
  creditCard('credit-card'),
  transfer('transfer'),
  debt('debt'),

  /// Açık cari. Taksitli sözleşme `debt` olarak kalır: aynı kişiye ait
  /// olsalar bile biri yürüyen bir hesap, diğeri vadesi belli bir plandır.
  counterparty('counterparty'),
  obligation('obligation'),

  /// POS tahsilatı. Kredi kartından ayrı bir gruptur ve olmak zorundadır:
  /// biri borçlandığın kart, diğeri müşterinin ödediği para (ADR 0015).
  pos('pos');

  const ActivitySourceGroup(this.apiValue);
  final String apiValue;

  static ActivitySourceGroup fromApi(String value) => switch (value) {
    'account' => account,
    'credit-card' => creditCard,
    'transfer' => transfer,
    'debt' => debt,
    'counterparty' => counterparty,
    'obligation' => obligation,
    'pos' => pos,
    _ => throw FormatException('Bilinmeyen kaynak grubu: $value'),
  };
}

enum ActivityOrigin {
  manual('manual'),
  csvImport('csv-import'),
  recurring('recurring'),
  installment('installment'),

  /// Bir POS yatışının kesinti gideri: yatışla birlikte doğar ve yalnız
  /// onunla birlikte geri alınır.
  posDeposit('pos-deposit'),

  /// Bir gün sonunun ürettiği nakit gelir ya da POS satışı: gün sonuyla
  /// birlikte doğar ve yalnız onunla birlikte geri alınır.
  dayClose('day-close'),
  transfer('transfer');

  const ActivityOrigin(this.apiValue);
  final String apiValue;

  static ActivityOrigin fromApi(String value) => switch (value) {
    'manual' => manual,
    'csv-import' => csvImport,
    'recurring' => recurring,
    'installment' => installment,
    'pos-deposit' => posDeposit,
    'day-close' => dayClose,
    'transfer' => transfer,
    _ => throw FormatException('Bilinmeyen hareket kökeni: $value'),
  };

  String get label => switch (this) {
    manual => 'Elle eklendi',
    csvImport => 'CSV içe aktarma',
    recurring => 'Tekrarlayan plan',
    installment => 'Taksit planı',
    posDeposit => 'Yatış kesintisi',
    dayClose => 'Gün sonu',
    transfer => 'Transfer masrafı',
  };
}

enum ActivityStatus {
  realized('realized'),
  cancelled('cancelled');

  const ActivityStatus(this.apiValue);
  final String apiValue;

  static ActivityStatus fromApi(String value) => switch (value) {
    'realized' => realized,
    'cancelled' => cancelled,
    _ => throw FormatException('Bilinmeyen hareket durumu: $value'),
  };
}

class FinancialActivity {
  const FinancialActivity({
    required this.activityId,
    required this.kind,
    required this.effect,
    required this.sourceGroup,
    required this.origin,
    required this.status,
    required this.activityDate,
    required this.amount,
    required this.currency,
    required this.title,
    required this.canCancel,
    required this.supportsAttachments,
    this.description,
    this.categoryId,
    this.categoryName,
    this.sourceId,
    this.sourceName,
    this.destinationId,
    this.destinationName,
    this.cancelledAtUtc,
    this.principalPortion,
    this.interestPortion,
    this.scope,
    this.channelName,
    this.feeAmount,
    this.discountAmount,
    this.paidNowAmount,
    this.netAmount,
    this.direction,
    this.expectedTransferDate,
    this.transferredOn,
    this.settlementCount,
    this.dayCloseId,
    this.counterpartyName,
    this.installmentCount,
    this.installmentNumber,
    this.installmentsClosed,
    this.serviceKey,
    this.isAdvance = false,
    this.isCredit = false,
    this.paidWithTitle,
    this.paidWithDate,
  });

  factory FinancialActivity.fromJson(Map<String, dynamic> json) =>
      FinancialActivity(
        activityId: json['activityId'] as String,
        kind: ActivityKind.fromApi(json['activityKind'] as String),
        effect: ActivityEffect.fromApi(json['effect'] as String),
        sourceGroup: ActivitySourceGroup.fromApi(json['sourceGroup'] as String),
        origin: ActivityOrigin.fromApi(json['origin'] as String),
        status: ActivityStatus.fromApi(json['status'] as String),
        activityDate: json['activityDate'] as String,
        amount: json['amount'] as String,
        currency: json['currency'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        categoryId: json['categoryId'] as String?,
        categoryName: json['categoryName'] as String?,
        sourceId: json['sourceId'] as String?,
        sourceName: json['sourceName'] as String?,
        destinationId: json['destinationId'] as String?,
        destinationName: json['destinationName'] as String?,
        cancelledAtUtc: json['cancelledAtUtc'] as String?,
        principalPortion: json['principalPortion'] as String?,
        interestPortion: json['interestPortion'] as String?,
        scope: json['scope'] is String
            ? TransactionScope.fromApi(json['scope'] as String)
            : null,
        canCancel: json['canCancel'] as bool,
        supportsAttachments: json['supportsAttachments'] as bool,
        channelName: json['channelName'] as String?,
        feeAmount: json['feeAmount'] as String?,
        discountAmount: json['discountAmount'] as String?,
        paidNowAmount: json['paidNowAmount'] as String?,
        netAmount: json['netAmount'] as String?,
        expectedTransferDate: json['expectedTransferDate'] as String?,
        transferredOn: json['transferredOn'] as String?,
        settlementCount: json['settlementCount'] as int?,
        dayCloseId: json['dayCloseId'] as String?,
        counterpartyName: json['counterpartyName'] as String?,
        installmentCount: json['installmentCount'] as int?,
        installmentNumber: json['installmentNumber'] as int?,
        installmentsClosed: json['installmentsClosed'] as int?,
        serviceKey: json['serviceKey'] as String?,
        isAdvance: json['isAdvance'] as bool? ?? false,
        isCredit: json['isCredit'] as bool? ?? false,
        paidWithTitle: json['paidWithTitle'] as String?,
        paidWithDate: json['paidWithDate'] as String?,
        direction: switch (json['direction']) {
          null => null,
          'receivable' => ActivityDirection.receivable,
          'payable' => ActivityDirection.payable,
          final other => throw FormatException('Bilinmeyen yön: $other'),
        },
      );

  final String activityId;
  final ActivityKind kind;
  final ActivityEffect effect;
  final ActivitySourceGroup sourceGroup;
  final ActivityOrigin origin;
  final ActivityStatus status;
  final String activityDate;
  final String amount;
  final String currency;
  final String title;
  final String? description;
  final String? categoryId;
  final String? categoryName;
  final String? sourceId;
  final String? sourceName;
  final String? destinationId;
  final String? destinationName;
  final String? cancelledAtUtc;

  /// Borç taksidinin anapara ve faiz payı; diğer türlerde `null`.
  ///
  /// Ayrı bir hareket **değil**, bu hareketin bölünmesi: 2.600 TL'lik taksidin
  /// içindeki 100 TL faiz. Ayrı satır olsaydı işlemler toplamı hesaptan çıkan
  /// parayla tutmazdı (2.600 + 100 = 2.700).
  ///
  /// İkisi de sunucudan geliyor; anapara burada çıkarılmıyor çünkü istemci
  /// para aritmetiği yapmaz.
  final String? principalPortion;

  /// Faiz payı; ayrıntısı [principalPortion] belgesinde.
  final String? interestPortion;
  final bool canCancel;
  final bool supportsAttachments;

  /// Kaydın kapsamı; transfer ve kart ödemesinde `null` (gelir/gider
  /// raporuna sıfır etki ederler ve kapsam taşımazlar).
  final TransactionScope? scope;

  /// Kaydın geldiği POS'un adı (POS satışı, yatışı ve kartla tahsil); POS
  /// seçilmeden girilende `null`.
  final String? channelName;

  /// Kaydın **parçası** olan gider: POS satışında bankanın kestiği komisyon,
  /// yatışta eksik yatan kesinti. Ayrı satır değildir; bağlı olduğu kaydın
  /// satırında ve ayrıntısında gösterilir. Sıfırsa ya da yoksa `null`.
  final String? feeAmount;

  /// Alım ya da satışa yapılmış indirimin toplamı; satır indirim düşülmüş
  /// bedeli yazar, indirim tutarın altında (`indirim ₺200,00`). Yoksa `null`.
  final String? discountAmount;

  /// Kişinin hesabındaki satış ya da alımla birlikte alınan/ödenen peşin
  /// tutar; iptalde ayrıca sorulur. Yoksa `null`.
  final String? paidNowAmount;

  /// POS satışında hesaba geçecek (ya da geçmiş) net tutar.
  final String? netAmount;

  /// POS satışında paranın beklendiği gün ve, geçtiyse, geçtiği gün.
  final String? expectedTransferDate;
  final String? transferredOn;

  /// Yatışın kapattığı tahsilat sayısı.
  final int? settlementCount;

  /// Cari ve yükümlülük kayıtlarında yön; diğer türlerde boştur.
  final ActivityDirection? direction;

  /// Kaydın bağlı olduğu gün sonu: gün sonunun yazdığı ya da saydığı kayıtta
  /// doludur. İkisi de tek başına iptal edilemez; gün sonu geri alınır.
  final String? dayCloseId;

  /// Satırın kişisi (kişinin hesabındaki hareket ya da kaydın kişisi);
  /// kişisiz kayıtta ve diğer türlerde `null`. Sunucu gönderir.
  final String? counterpartyName;

  /// Taksitli kaydın taksit sayısı (açılış ve taksit ödemesi satırında).
  final int? installmentCount;

  /// Ödeme tam olarak tek taksidi kapattıysa o taksidin sırası.
  final int? installmentNumber;

  /// Bu ödemeyle birlikte kapanmış taksit sayısı (halkanın dolu payı).
  final int? installmentsClosed;

  /// Abonelik planından gelen kayıtta hizmetin anahtarı (logo).
  final String? serviceKey;

  /// Avans olarak yazılmış tahsilat ya da ödeme (`Avans aldım / verdim`).
  final bool isAdvance;

  /// Banka kredisinin açılışı ya da taksidi (`Kredi çektim`).
  final bool isCredit;

  /// Satışla ya da alımla birlikte alınan/ödenen peşin tutarın tahsilat ya da
  /// ödeme satırında: bağlı olduğu kaydın adı ve günü (30 Kasım 2026). Tür
  /// `Tahsilat` / `Ödeme` kalır; bağ ayrıntıda yazılır.
  final String? paidWithTitle;
  final String? paidWithDate;

  /// Gün sonunun yazdığı kayıt (nakit satış ya da POS satışı).
  bool get isWrittenByDayClose => origin == ActivityOrigin.dayClose;

  /// Tek tek girilmiş, sonra bir gün sonunda sayılmış (tutardan düşülmüş)
  /// kayıt.
  bool get isCountedInDayClose => dayCloseId != null && !isWrittenByDayClose;

  bool get belongsToDayClose => isWrittenByDayClose || dayCloseId != null;

  /// Türün adı. Tahsilat ile ödeme aynı türdür; hangisi olduğunu yön söyler.
  ///
  /// Adlar **yalnız burada** durur: satır, ayrıntı ve ekran okuyucu buradan
  /// okur. Bir ad değişecekse burada değişir; başka bir sayfa kopyalamaz.
  String get kindLabel => switch ((kind, direction)) {
    // Hesaptan yazılan kaydın adı etkisidir; `İşlem` hiçbir şey söylemez.
    (ActivityKind.accountTransaction, _) when effect == ActivityEffect.income =>
      'Gelir',
    (ActivityKind.accountTransaction, _)
        when effect == ActivityEffect.expense =>
      'Gider',
    // Ayrı kaydın açılışı `Ne oldu?` seçeneğinin adıyla okunur: taksitli
    // satış ya da alım, borç para (28 Kasım 2026).
    (ActivityKind.debtOpening, _) when effect == ActivityEffect.income =>
      installmentCount == null ? 'Veresiye satış' : 'Taksitli satış',
    (ActivityKind.debtOpening, _) when effect == ActivityEffect.expense =>
      installmentCount == null ? 'Vadeli alım' : 'Taksitli alım',
    (ActivityKind.debtOpening, ActivityDirection.payable) =>
      isCredit ? 'Kredi' : 'Borç aldım',
    (ActivityKind.debtOpening, ActivityDirection.receivable) => 'Borç verdim',
    // Ödeme tek taksidi kapattıysa sırası; yarım ya da birden çok taksitte
    // türün adı.
    (ActivityKind.debtPayment || ActivityKind.debtCollection, _)
        when installmentNumber != null =>
      '$installmentNumber. taksit',
    // Avans ayrı kayıt değil, işarettir: `Ne oldu?` seçeneğinin adıyla okunur.
    (ActivityKind.counterpartySettlement, ActivityDirection.receivable)
        when isAdvance =>
      'Avans aldım',
    (ActivityKind.counterpartySettlement, ActivityDirection.payable)
        when isAdvance =>
      'Avans verdim',
    _ => kind.labelFor(direction),
  };

  /// Para karşı taraftan hesaba mı geliyor: alacağın tahsilatı.
  bool get isCollection =>
      direction == ActivityDirection.receivable &&
      (kind == ActivityKind.counterpartySettlement ||
          kind == ActivityKind.obligationSettlement);

  /// Alacağın kartla (POS) tahsili (ADR 0019 T5): para yoldadır ve hesaba
  /// yatışla geçer. Sunucu net tutarı yalnız kartla tahsilde gönderir.
  bool get isCardCollection => isCollection && netAmount != null;

  bool get hasFee =>
      feeAmount != null &&
      feeAmount!.replaceAll(RegExp('[^0-9]'), '').contains(RegExp('[1-9]'));

  bool get isCancelled => status == ActivityStatus.cancelled;

  /// Ids repeat across write models, so a list key needs the kind as well.
  String get listKey => '${kind.apiValue}:$activityId';
}

/// Bir hareketten hemen sonra hesabın bakiyesi ya da kartın borcu. Sunucu
/// hesaplar; istemci para aritmetiği yapmaz.
/// Hareketin o bakiyeye ne yaptığı. Sunucu söyler; istemci türden türetmez
/// (cari tahsilatın yönü satırda yoktur).
enum ActivityBalanceChange {
  increased,
  decreased,

  /// Hareket hesaba dokunmadı: POS satışı tanır, para henüz yoldadır.
  unchanged,
}

/// Cari ve yükümlülük kaydının yönü: `receivable` karşı taraf bize borçlu,
/// `payable` biz ona borçluyuz.
enum ActivityDirection { receivable, payable }

/// Bakiyesi gösterilen yer.
enum ActivityBalanceHolder {
  account,
  card,

  /// Karşı tarafın açık cari bakiyesi.
  counterparty,

  /// Borç anlaşmasının kalan tutarı.
  debt,
}

/// Cari ve borç bakiyesinin tarafı. Tutar hep artıdır; kimin kime borçlu
/// olduğunu sunucu söyler.
enum ActivityBalanceSide { receivable, payable, settled }

class ActivityBalance {
  const ActivityBalance({
    required this.holder,
    required this.name,
    required this.balance,
    required this.currency,
    required this.change,
    this.availableLimit,
    this.side,
    this.previousSide,
  });

  factory ActivityBalance.fromJson(Map<String, dynamic> json) =>
      ActivityBalance(
        holder: switch (json['holder']) {
          'account' => ActivityBalanceHolder.account,
          'credit-card' => ActivityBalanceHolder.card,
          'counterparty' => ActivityBalanceHolder.counterparty,
          'debt' => ActivityBalanceHolder.debt,
          final other => throw FormatException(
            'Bilinmeyen bakiye yeri: $other',
          ),
        },
        availableLimit: json['availableLimit'] as String?,
        side: _side(json['side']),
        previousSide: _side(json['previousSide']),
        name: json['name'] as String,
        balance: json['balance'] as String,
        currency: json['currency'] as String,
        change: switch (json['change']) {
          'increased' => ActivityBalanceChange.increased,
          'decreased' => ActivityBalanceChange.decreased,
          'unchanged' => ActivityBalanceChange.unchanged,
          final other => throw FormatException(
            'Bilinmeyen bakiye değişimi: $other',
          ),
        },
      );

  final ActivityBalanceHolder holder;
  final String name;

  /// Hesapta bakiye, kartta borç, caride açık tutar, borçta kalan tutar.
  final String balance;
  final String currency;
  final ActivityBalanceChange change;

  /// Yalnız kartta: o andaki borca göre kalan limit. Kartın bugünkü
  /// limitiyle hesaplanır; limitin geçmişi tutulmaz.
  final String? availableLimit;

  /// Yalnız cari ve borçta.
  final ActivityBalanceSide? side;

  /// Yalnız caride: hareketten hemen önceki taraf.
  final ActivityBalanceSide? previousSide;

  bool get isCard => holder == ActivityBalanceHolder.card;

  /// Hareket tarafı çevirdi: alacak kapandı ve geriye borç kaldı, ya da tersi.
  /// İlk kayıt (önce açık hesap yoktu) ve kapanış çevirme sayılmaz.
  bool get flippedSide =>
      (previousSide == ActivityBalanceSide.receivable &&
          side == ActivityBalanceSide.payable) ||
      (previousSide == ActivityBalanceSide.payable &&
          side == ActivityBalanceSide.receivable);

  static ActivityBalanceSide? _side(Object? value) => switch (value) {
    null => null,
    'receivable' => ActivityBalanceSide.receivable,
    'payable' => ActivityBalanceSide.payable,
    'settled' => ActivityBalanceSide.settled,
    final other => throw FormatException('Bilinmeyen bakiye tarafı: $other'),
  };
}

class ActivityPagination {
  const ActivityPagination({
    required this.pageNumber,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasPreviousPage,
    required this.hasNextPage,
  });

  factory ActivityPagination.fromJson(Map<String, dynamic> json) =>
      ActivityPagination(
        pageNumber: json['pageNumber'] as int,
        pageSize: json['pageSize'] as int,
        totalCount: json['totalCount'] as int,
        totalPages: json['totalPages'] as int,
        hasPreviousPage: json['hasPreviousPage'] as bool,
        hasNextPage: json['hasNextPage'] as bool,
      );

  final int pageNumber;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasPreviousPage;
  final bool hasNextPage;
}

class ActivityPage {
  const ActivityPage({required this.items, required this.pagination});

  factory ActivityPage.fromJson(Map<String, dynamic> json) => ActivityPage(
    items: (json['items'] as List<dynamic>)
        .map((item) => FinancialActivity.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    pagination: ActivityPagination.fromJson(
      json['pagination'] as Map<String, dynamic>,
    ),
  );

  final List<FinancialActivity> items;
  final ActivityPagination pagination;
}

/// The quick chips are shortcuts over two independent dimensions, not one enum:
/// three of them narrow the source group while `recurring` narrows the origin.
enum ActivityQuickFilter {
  all('Tümü'),
  accounts('Hesaplar'),
  creditCards('Kredi kartları'),
  transfers('Transferler'),
  debts('Borçlar'),
  recurring('Tekrarlananlar');

  const ActivityQuickFilter(this.label);
  final String label;

  ActivitySourceGroup? get sourceGroup => switch (this) {
    accounts => ActivitySourceGroup.account,
    creditCards => ActivitySourceGroup.creditCard,
    transfers => ActivitySourceGroup.transfer,
    debts => ActivitySourceGroup.debt,
    all || recurring => null,
  };

  ActivityOrigin? get origin =>
      this == recurring ? ActivityOrigin.recurring : null;
}

/// Ready-made ranges so narrowing the history is a visible choice. The default is
/// [all]: the feed never hides older movements behind a window the user did not
/// ask for.
enum ActivityDateRange {
  all('Tümü'),
  today('Bugün'),
  thisMonth('Bu ay'),
  lastThreeMonths('Son 3 ay'),
  lastTwelveMonths('Son 12 ay');

  const ActivityDateRange(this.label);
  final String label;

  String? dateFrom(DateTime today) {
    final from = switch (this) {
      all => null,
      ActivityDateRange.today => DateTime(today.year, today.month, today.day),
      thisMonth => DateTime(today.year, today.month, 1),
      lastThreeMonths => DateTime(today.year, today.month - 2, 1),
      lastTwelveMonths => DateTime(today.year, today.month - 11, 1),
    };
    if (from == null) return null;
    return _iso(from);
  }

  /// Yalnız `Bugün` bir üst sınır taşır; öbürleri bugüne kadar uzanır.
  String? dateTo(DateTime today) =>
      this == ActivityDateRange.today ? _iso(today) : null;

  static String _iso(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

class ActivityFilter {
  const ActivityFilter({
    this.quickFilter = ActivityQuickFilter.all,
    this.dateRange = ActivityDateRange.all,
    this.effect,
    this.accountId,
    this.creditCardId,
    this.categoryId,
    this.includeCancelled = true,
    this.search,
  });

  final ActivityQuickFilter quickFilter;

  /// Kayıt adı, kategori ve hesap adında aranan metin; sunucuda aranır, çünkü
  /// sayfalı listenin yalnız yüklenen kısmını süzmek eksik sonuç verirdi.
  final String? search;
  final ActivityDateRange dateRange;
  final ActivityEffect? effect;
  final String? accountId;
  final String? creditCardId;
  final String? categoryId;

  /// İptal edilenler listede mi. Bir filtre değildir ([hasAdvancedFilters]
  /// saymaz): ortak `İptal edilenleri göster` seçimidir
  /// (`CancelledVisibility`).
  final bool includeCancelled;

  bool get hasAdvancedFilters =>
      dateRange != ActivityDateRange.all ||
      effect != null ||
      accountId != null ||
      creditCardId != null ||
      categoryId != null;

  ActivityFilter copyWith({
    ActivityQuickFilter? quickFilter,
    ActivityDateRange? dateRange,
    ActivityEffect? effect,
    String? accountId,
    String? creditCardId,
    String? categoryId,
    bool? includeCancelled,
    bool clearEffect = false,
    bool clearAccountId = false,
    bool clearCreditCardId = false,
    bool clearCategoryId = false,
    String? search,
    bool clearSearch = false,
  }) => ActivityFilter(
    search: clearSearch ? null : (search ?? this.search),
    quickFilter: quickFilter ?? this.quickFilter,
    dateRange: dateRange ?? this.dateRange,
    effect: clearEffect ? null : (effect ?? this.effect),
    accountId: clearAccountId ? null : (accountId ?? this.accountId),
    creditCardId: clearCreditCardId
        ? null
        : (creditCardId ?? this.creditCardId),
    categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
    includeCancelled: includeCancelled ?? this.includeCancelled,
  );
}
