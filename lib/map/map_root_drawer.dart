
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/enums/enums_container.dart';
import 'package:sportm8s/core/services/auth_service.dart';
import 'package:sportm8s/features/auth/presentation/sign_out_flow.dart';

class MapRootDrawer extends StatefulWidget{
  final Function(MapBodyType) onMapBodyTypeChanged;

  const MapRootDrawer({super.key, required this.onMapBodyTypeChanged});

  @override
  State<StatefulWidget> createState() => _MapRootDrawer();
}

class _MapRootDrawer extends State<MapRootDrawer>{
  MapBodyType mapBodyType = MapBodyType.Map;
  //const _MapRootDrawer({required this.onCreateEventCallback});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Drawer(
      child: Column(
        children: [
          Expanded(
            child: ListView(children: [
              _buildAccountHeader(context),
              ListTile(
                title: TextButton(onPressed: onMapButtonClicked,
                  child: Text("Map"),),
              ),
              ListTile(
                title: TextButton(onPressed: onCalendarButtonClicked,
                  child: Text("Calendar")),
              ),
              ListTile(
                title: TextButton(onPressed: onProfileButtonClicked,
                  child: Text("Profile"),
                ),
              ),
            ],),
          ),
          const Divider(height: 1),
          // Pinned to the bottom, away from the navigation items, so it is not
          // tapped by accident. It asks for confirmation before signing out.
          SafeArea(
            top: false,
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: Text(l10n?.auth_SignOut ?? "Sign out"),
              onTap: () => signOutAndReturnToLogin(context),
            ),
          ),
        ],
      ),
    );
  }

  /// Shows which account is signed in, so the user knows what "Sign out"
  /// (switch account) applies to.
  Widget _buildAccountHeader(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Consumer(
      builder: (context, ref, child) {
        final email = ref.watch(authStateProvider).valueOrNull?.email;
        return SafeArea(
          bottom: false,
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            leading: const Icon(Icons.account_circle, size: 40),
            title: Text(
              l10n?.auth_SignedInAs ?? "Signed in as",
              style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            subtitle: Text(
              email ?? "-",
              style: theme.textTheme.bodyLarge,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }

  void onMapButtonClicked(){
    Scaffold.of(context).closeDrawer();
    mapBodyType = MapBodyType.Map;
    widget.onMapBodyTypeChanged(mapBodyType);
  }

  void onCalendarButtonClicked(){
    Scaffold.of(context).closeDrawer();
    mapBodyType = MapBodyType.Calendar;
    widget.onMapBodyTypeChanged(mapBodyType);
  }

  void onProfileButtonClicked(){
    Scaffold.of(context).closeDrawer();
    mapBodyType = MapBodyType.Profile;
    widget.onMapBodyTypeChanged(mapBodyType);
  }
}