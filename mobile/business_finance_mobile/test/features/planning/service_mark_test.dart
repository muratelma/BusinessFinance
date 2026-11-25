import 'package:business_finance_mobile/core/theme/app_theme.dart';
import 'package:business_finance_mobile/core/widgets/app_icon_capsule.dart';
import 'package:business_finance_mobile/features/planning/subscriptions/service_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ServiceInitial', () {
    test('baş harf Türkçe büyük harfle yazılır', () {
      expect(ServiceInitial.initialOf('BluTV'), 'B');
      expect(ServiceInitial.initialOf('iCloud+'), 'İ');
      expect(ServiceInitial.initialOf('ısparta tv'), 'I');
      expect(ServiceInitial.initialOf('  mubi '), 'M');
      expect(ServiceInitial.initialOf('şahane'), 'Ş');
    });

    test('aynı ad her yerde aynı renktir; yazım farkı ad farkı değildir', () {
      expect(ServiceInitial.toneOf('BluTV'), ServiceInitial.toneOf('blutv'));
      expect(ServiceInitial.toneOf('İzle'), ServiceInitial.toneOf('izle'));
    });
  });

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    ),
  );

  testWidgets('listede olmayan hizmet adıyla baş harf gösterir', (
    tester,
  ) async {
    await pump(tester, const ServiceMark(serviceKey: 'custom', name: 'Mubi'));

    expect(find.text('M'), findsOneWidget);
    expect(find.byType(AppIconCapsule), findsNothing);
  });

  testWidgets('adı olmayan özel hizmet ortak simgeyle kalır', (tester) async {
    await pump(tester, const ServiceMark(serviceKey: 'custom', name: '  '));

    expect(find.byType(AppIconCapsule), findsOneWidget);
  });
}
