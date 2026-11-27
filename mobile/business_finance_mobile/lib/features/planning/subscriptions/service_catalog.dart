import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/widgets/app_icon_capsule.dart';

/// Abonelik kataloğunun bir hizmeti: sunucuya giden anahtar, ekrandaki ad,
/// katalog grubu ve aramada da bulunan başka adlar.
///
/// Logolar tek yerdedir (`assets/services/<anahtar>.png`); lisans kararı
/// değişirse yalnız bu dosya ve o klasör değişir (24 Kasım 2026).
class ServiceInfo {
  const ServiceInfo(this.key, this.name, this.group, {this.aliases = const []});

  final String key;
  final String name;
  final ServiceGroup group;
  final List<String> aliases;

  String get asset => 'assets/services/$key.png';
}

enum ServiceGroup {
  video('Dizi ve film'),
  music('Müzik'),
  ai('Yapay zekâ ve tasarım'),
  work('İş ve depolama');

  const ServiceGroup(this.label);
  final String label;
}

/// Listede olmayan hizmetin anahtarı; logosu yoktur.
const customServiceKey = 'custom';

/// Katalog. Gruplar iki sütunda soldan sağa okunur: benzer hizmetler yan
/// yana (Netflix–Prime Video, Disney+–Exxen), müzik ayrı grupta.
const serviceCatalog = <ServiceInfo>[
  ServiceInfo('netflix', 'Netflix', ServiceGroup.video),
  ServiceInfo(
    'prime-video',
    'Prime Video',
    ServiceGroup.video,
    aliases: ['amazon prime', 'amazon'],
  ),
  ServiceInfo('disney', 'Disney+', ServiceGroup.video, aliases: ['disney']),
  ServiceInfo('exxen', 'Exxen', ServiceGroup.video),
  ServiceInfo(
    'youtube',
    'YouTube Premium',
    ServiceGroup.video,
    aliases: ['youtube music'],
  ),
  ServiceInfo('gain', 'GAİN', ServiceGroup.video),
  ServiceInfo('spotify', 'Spotify', ServiceGroup.music),
  ServiceInfo('apple-music', 'Apple Music', ServiceGroup.music),
  ServiceInfo('chatgpt', 'ChatGPT', ServiceGroup.ai, aliases: ['openai']),
  ServiceInfo('claude', 'Claude', ServiceGroup.ai, aliases: ['anthropic']),
  ServiceInfo('gemini', 'Gemini', ServiceGroup.ai, aliases: ['google ai']),
  ServiceInfo('canva', 'Canva', ServiceGroup.ai),
  ServiceInfo(
    'microsoft-365',
    'Microsoft 365',
    ServiceGroup.work,
    aliases: ['office', 'excel', 'word', 'powerpoint', 'outlook'],
  ),
  ServiceInfo('dropbox', 'Dropbox', ServiceGroup.work),
  ServiceInfo(
    'google-one',
    'Google One',
    ServiceGroup.work,
    aliases: ['google drive', 'drive'],
  ),
  ServiceInfo('notion', 'Notion', ServiceGroup.work),
];

ServiceInfo? serviceOf(String? key) =>
    key == null ? null : serviceCatalog.where((s) => s.key == key).firstOrNull;

/// Aramada harf büyüklüğü ve Türkçe i/ı farkı ad farkı değildir.
String serviceSearchKey(String value) => value
    .replaceAll('İ', 'i')
    .replaceAll('I', 'ı')
    .toLowerCase()
    .replaceAll('ı', 'i')
    .trim();

/// Hizmetin işareti: katalogdaki hizmette logo, listede olmayanda adın baş
/// harfi (kullanıcı kararı, 26 Kasım 2026; pano `40-kendi-hizmet-isareti`).
/// Ad yoksa ortak abonelik simgesi. Boyutu satır kapsülüyle aynı ölçüden
/// gelir.
class ServiceMark extends StatelessWidget {
  const ServiceMark({
    required this.serviceKey,
    super.key,
    this.name,
    this.size = AppSizes.menuButton,
    this.dimmed = false,
  });

  final String serviceKey;

  /// Listede olmayan hizmetin adı; baş harfi ve rengi ondan gelir.
  final String? name;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final service = serviceOf(serviceKey);
    final custom = name?.trim() ?? '';
    final Widget fallback = custom.isEmpty
        ? AppIconCapsule(icon: Icons.subscriptions_outlined, size: size)
        : ServiceInitial(name: custom, size: size);
    final Widget mark = service == null
        ? fallback
        : ClipRRect(
            borderRadius: BorderRadius.circular(size * AppRadius.logoRatio),
            child: Image.asset(
              service.asset,
              width: size,
              height: size,
              fit: BoxFit.cover,
              semanticLabel: service.name,
              errorBuilder: (_, _, _) => AppIconCapsule(
                icon: Icons.subscriptions_outlined,
                size: size,
              ),
            ),
          );
    return dimmed ? Opacity(opacity: 0.55, child: mark) : mark;
  }
}

/// Listede olmayan hizmetin işareti: dolu zeminde beyaz baş harf. Renk addan
/// sabit seçilir; aynı ad her ekranda aynı renktir. Yeşil ve kırmızı yoktur:
/// uygulamada para anlamı taşırlar.
class ServiceInitial extends StatelessWidget {
  const ServiceInitial({
    required this.name,
    super.key,
    this.size = AppSizes.menuButton,
  });

  final String name;
  final double size;

  static const _tones = <Color>[
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFF0F8A7E),
    Color(0xFFDB2777),
    Color(0xFFE2580B),
    Color(0xFF475569),
    Color(0xFF0E7490),
  ];
  static const _letter = Color(0xFFFFFFFF);

  /// Harfin kutuya oranı.
  static const _letterRatio = 0.46;

  /// Adın rengi: arama anahtarından (harf büyüklüğü ve i/ı farkı ad farkı
  /// değildir) türetilen sabit sıra.
  static Color toneOf(String name) => _tones[_toneIndex(name)];

  /// Listede art arda gelen adların renkleri: her ad kendi rengini alır,
  /// ama önceki iki adla aynıysa sıradaki renge geçer (aynı harfle başlayan
  /// komşu kişiler aynı renkte görünmesin; kullanıcı, 27 Kasım 2026). Aynı
  /// ad ikinci kez geçerse ilk rengini korur.
  static Map<String, Color> distinctTones(Iterable<String> names) {
    final tones = <String, Color>{};
    final recent = <int>[];
    for (final name in names) {
      if (tones.containsKey(name)) continue;
      var index = _toneIndex(name);
      while (recent.contains(index)) {
        index = (index + 1) % _tones.length;
      }
      tones[name] = _tones[index];
      recent.add(index);
      if (recent.length > 2) recent.removeAt(0);
    }
    return tones;
  }

  static int _toneIndex(String name) {
    final hash = serviceSearchKey(
      name,
    ).codeUnits.fold<int>(0, (a, c) => (a * 31 + c) & 0x7fffffff);
    return hash % _tones.length;
  }

  /// Türkçe büyük harf: `i` → `İ`, `ı` → `I`.
  static String initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '';
    final first = String.fromCharCode(trimmed.runes.first);
    return switch (first) {
      'i' => 'İ',
      'ı' => 'I',
      _ => first.toUpperCase(),
    };
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: toneOf(name),
        borderRadius: BorderRadius.circular(size * AppRadius.logoRatio),
      ),
      child: Text(
        initialOf(name),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size * _letterRatio,
          fontWeight: FontWeight.w700,
          height: 1,
          color: _letter,
        ),
      ),
    ),
  );
}
