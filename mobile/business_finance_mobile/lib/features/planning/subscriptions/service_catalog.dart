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

/// Hizmetin işareti: katalogdaki hizmette logo, listede olmayanda ortak
/// abonelik simgesi. Boyutu satır kapsülüyle aynı ölçüden gelir.
class ServiceMark extends StatelessWidget {
  const ServiceMark({
    required this.serviceKey,
    super.key,
    this.size = AppSizes.menuButton,
    this.dimmed = false,
  });

  final String serviceKey;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final service = serviceOf(serviceKey);
    final Widget mark = service == null
        ? AppIconCapsule(icon: Icons.subscriptions_outlined, size: size)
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
