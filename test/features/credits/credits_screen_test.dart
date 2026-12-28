import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sportm8s/features/credits/domain/credit_links.dart';
import 'package:sportm8s/features/credits/presentation/credits_screen.dart';
import 'package:sportm8s/features/events/domain/event_enums.dart';
import 'package:sportm8s/features/events/domain/event_utility.dart';
import 'package:sportm8s/features/events/presentation/sport_utility.dart';
import 'package:sportm8s/features/map/presentation/panels/map_attribution_label.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

void main() {
  Future<List<String>> show(WidgetTester tester, {String locale = 'en', bool opens = true}) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final opened = <String>[];
    await tester.pumpWidget(MaterialApp(
      theme: SportM8sTheme.dark(),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: CreditsScreen(openLink: (uri) async {
        opened.add(uri.toString());
        return opens;
      }),
    ));
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('support button opens the support page', (tester) async {
    final opened = await show(tester);
    await tester.tap(find.text('Support me'));
    await tester.pumpAndSettle();
    expect(opened, ['https://buymeacoffee.com/wysepka']);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('map credits open their source pages', (tester) async {
    final opened = await show(tester);
    for (final title in ['© OpenStreetMap contributors', '© OpenMapTiles']) {
      await tester.ensureVisible(find.text(title));
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
    }
    expect(opened, [CreditLinks.openStreetMap, CreditLinks.openMapTiles]);
  });

  testWidgets('every sport and event field has an icon that loads', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Wrap(children: [
        for (final type in SportEventType.values)
          SportEventUtils.getTransparentIconBasedOnSportEventType(type, 24, 24),
        for (final type in EventParamType.values)
          EventUtility.getEventIconBasedOnEventParam(type, 24, 24),
      ]),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final icons = tester.widgetList<SvgPicture>(find.byType(SvgPicture));
    expect(icons.length, SportEventType.values.length + EventParamType.values.length);
    for (final icon in icons) {
      final asset = (icon.bytesLoader as SvgAssetLoader).assetName;
      expect(await rootBundle.loadString(asset), contains('<svg'), reason: asset);
    }
  });

  testWidgets('shows a message when a link cannot be opened', (tester) async {
    await show(tester, opens: false);
    await tester.tap(find.text('Support me'));
    await tester.pump();
    expect(find.text('Could not open the link'), findsOneWidget);
  });

  testWidgets('is translated to Polish', (tester) async {
    await show(tester, locale: 'pl');
    expect(find.text('Autorzy i licencje'), findsOneWidget);
    expect(find.text('Wesprzyj mnie'), findsOneWidget);
  });

  testWidgets('map label opens the credits route', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: SportM8sTheme.dark(),
      home: const Stack(children: [MapAttributionLabel()]),
      routes: {'/credits': (_) => const Text('credits page')},
    ));
    await tester.tap(find.textContaining('OpenStreetMap'));
    await tester.pumpAndSettle();
    expect(find.text('credits page'), findsOneWidget);
  });
}
