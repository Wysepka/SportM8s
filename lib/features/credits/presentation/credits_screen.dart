import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/features/credits/domain/credit_links.dart';
import 'package:sportm8s/shared/widgets/brand_title.dart';
import 'package:sportm8s/shared/widgets/card_container.dart';
import 'package:url_launcher/url_launcher.dart';

Future<bool> _openInBrowser(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// Credits for map data and packages, plus the "Support me" link.
class CreditsScreen extends StatelessWidget {
  /// Opens an external page; replaced in tests.
  final Future<bool> Function(Uri uri) openLink;

  const CreditsScreen({super.key, this.openLink = _openInBrowser});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n?.credits_Title ?? 'Credits & licenses')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: BrandTitle(markSize: 44)),
              const SizedBox(height: 12),
              CardContainer(
                title: l10n?.credits_Support_Title ?? 'Support the app',
                icon: Icons.favorite_outline,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n?.credits_Support_Body ??
                        'Do you like SportM8s? You can support its development.'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _open(context, CreditLinks.support),
                      icon: const Icon(Icons.local_cafe_outlined),
                      label: Text(l10n?.credits_Support_Button ?? 'Support me'),
                    ),
                  ],
                ),
              ),
              CardContainer(
                title: l10n?.credits_Map_Title ?? 'Map',
                icon: Icons.map_outlined,
                child: Column(
                  children: [
                    _LinkTile(
                      title: '© OpenStreetMap contributors',
                      onTap: () => _open(context, CreditLinks.openStreetMap),
                    ),
                    _LinkTile(
                      title: '© OpenMapTiles',
                      onTap: () => _open(context, CreditLinks.openMapTiles),
                    ),
                  ],
                ),
              ),
              CardContainer(
                title: l10n?.credits_Packages_Title ?? 'Open-source software',
                icon: Icons.code,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n?.credits_Packages_Show ?? 'Show package licenses'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(context: context, applicationName: 'SportM8s'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, String url) async {
    bool opened;
    try {
      opened = await openLink(Uri.parse(url));
    } on PlatformException {
      opened = false;
    }
    if (opened || !context.mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)?.credits_OpenLinkFailed ?? 'Could not open the link'),
      ));
  }
}

/// Row that opens an external page.
class _LinkTile extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _LinkTile({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: onTap,
    );
  }
}
