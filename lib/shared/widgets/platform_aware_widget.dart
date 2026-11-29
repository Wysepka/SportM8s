import 'package:flutter/material.dart';
import '../../core/platform/platform_service.dart';

abstract class PlatformAwareWidget extends StatelessWidget {
  final PlatformService platformService;

  const PlatformAwareWidget({
    super.key,
    required this.platformService,
  });

  Widget buildAndroidWidget(BuildContext context);
  Widget buildIOSWidget(BuildContext context);

  @override
  Widget build(BuildContext context) {
    if (platformService.isIOS) {
      return buildIOSWidget(context);
    }
    return buildAndroidWidget(context);
  }
} 