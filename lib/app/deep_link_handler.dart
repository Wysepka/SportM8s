import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

/// Opens the right screen for Firebase email-action links
/// (`/open-app?mode=resetPassword` or an email verification).
class DeepLinkHandler {
  final GlobalKey<NavigatorState> navigatorKey;
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;

  DeepLinkHandler(this.navigatorKey);

  Future<void> start() async {
    final initialLink = await _appLinks.getInitialLink();
    if(initialLink != null){
      _handleUri(initialLink);
    }

    _sub = _appLinks.uriLinkStream.listen((uri) { _handleUri(uri);});
  }

  void _handleUri(Uri uri){
    if(uri.path == '/open-app'){
      final mode = uri.queryParameters['mode'];

      if (mode == 'resetPassword') {
        navigatorKey.currentState?.pushReplacementNamed('/password-reset');
      } else {
        navigatorKey.currentState?.pushReplacementNamed('/email-verified');
      }
    }
  }

  void dispose() {
    _sub?.cancel();
  }
}
