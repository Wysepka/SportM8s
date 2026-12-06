import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/app/app_routes.dart';
import 'package:sportm8s/app/deep_link_handler.dart';
import 'package:sportm8s/features/auth/presentation/auth_gate.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class SportM8sApp extends ConsumerStatefulWidget{
  const SportM8sApp({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SportM8sApp();

}

class _SportM8sApp extends ConsumerState<SportM8sApp> {
  final DeepLinkHandler _deepLinkHandler = DeepLinkHandler(navigatorKey);

  @override
  void initState() {
    super.initState();

    _deepLinkHandler.start();
  }

  @override
  void dispose() {
    super.dispose();

    _deepLinkHandler.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SportM8s',
      navigatorKey: navigatorKey,
      theme: SportM8sTheme.dark(),
      // Resumes a persisted, verified session or shows the login (B11).
      home: const AuthGate(),
      routes: appRoutes,
      localizationsDelegates: const[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale("en"),
        Locale("pl"),
      ],
    );
  }
}
