import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/features/aggreements/domain/aggreement_type.dart';
import 'package:sportm8s/features/aggreements/data/aggreement_storage.dart';
import 'package:sportm8s/features/aggreements/presentation/screens/privacy_policy_screen.dart';
import 'package:sportm8s/features/user/data/profile_storage.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/shared/theme/sportm8s_theme.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';


class AggreementsScreen extends ConsumerStatefulWidget
{
  /// Opened by [AuthGate] for an already signed-in user (app restart) instead
  /// of after a fresh login. Once all agreements are accepted it goes straight
  /// to the map when this account already confirmed its profile on this device.
  final bool resumingSession;

  const AggreementsScreen({super.key, this.resumingSession = false});

  @override
  ConsumerState<AggreementsScreen> createState() => _AggreementsScreenState();

}

class _AggreementsScreenState extends ConsumerState<AggreementsScreen>{

  final LoggerService _logger = LoggerService();
  bool _isLoading = false;

  /*
  Future<bool> hasAcceptedPrivacyPolicy() async
  {
    AggreementStorage instance = await AggreementStorage.getInstance();
    _logger.debug('Checking if privacy policy is accepted');
    return instance.hasPrivacyPolicyAccepted;
  }
  */

  Future<String> getPrivacyPolicyHtml() async
  {
    _logger.debug('Loading privacy policy HTML content');
    if(PlatformDispatcher.instance.locale.countryCode == "PL"){
      return await rootBundle.loadString('assets/text/privacyPolicyV3_PL.txt');
    }
    else {
      return await rootBundle.loadString('assets/text/privacyPolicyV3.txt');
    }
  }

  Future<String> getTermsOfServiceHtml() async
  {
    _logger.debug('Loading terms of service HTML content');
    if(PlatformDispatcher.instance.locale.countryCode == "PL"){
      return await rootBundle.loadString('assets/text/termsOfServiceV2_PL.txt');
    }
    else {
      return await rootBundle.loadString('assets/text/termsOfServiceV2.txt');
    }
  }

  Map<String, Style> _getHtmlStylesTermsOfService() {
    return {
      "h3": Style(
        fontSize: FontSize(20),
        fontWeight: FontWeight.bold,
        margin: Margins.only(top: 24, bottom: 12),
        color: SportM8sColors.textPrimary,
      ),
      "p": Style(
        fontSize: FontSize(16),
        lineHeight: LineHeight(1.5),
        margin: Margins.only(bottom: 12),
        color: SportM8sColors.textPrimary,
      ),
      "li": Style(
        fontSize: FontSize(16),
        lineHeight: LineHeight(1.5),
        margin: Margins.only(left: 16, bottom: 8),
        color: SportM8sColors.textPrimary,
      ),
      "ul": Style(
        margin: Margins.only(left: 16, top: 8, bottom: 16),
      ),
    };
  }

  Map<String, Style> _getPrivacyPolicyHtmlStyles() {
    return {
      "h2": Style(
        color: SportM8sColors.textPrimary,
        fontSize: FontSize(24),
      ),
      "p": Style(
        color: SportM8sColors.textPrimary,
        fontSize: FontSize(16),
      ),
      "li": Style(
        color: SportM8sColors.textPrimary,
        margin: Margins.only(left: 16),
      ),
    };
  }

  void onAggreementApplied(AggreementType aggreementType) async{
    final storageServiceAsync = ref.read(aggreementStorageProvider);
    final storageService = storageServiceAsync.valueOrNull;
    if (storageService == null) {
      // Storage is still loading or failed: don't show a spinner that nothing will reset.
      _logger.error('Cannot apply agreement, storage service not ready: ${storageServiceAsync.error ?? 'loading'}');
      return;
    }

    setState(() {
      _isLoading = true;
    });
    try {
      _logger.info('Applying agreement: ${aggreementType.toString()}');
      switch (aggreementType) {
        case AggreementType.PrivacyPolicy:
          await storageService.setPrivacyPolicyAccepted(ref, true);
          _logger.debug('Privacy Policy accepted');
          break;
        case AggreementType.TermsOfService:
          await storageService.setTermsOfServiceAccepted(ref, true);
          _logger.debug('Terms of Service accepted');
          break;
        case AggreementType.EndUserLicense:
          await storageService.setEndUserLicenseAccepted(ref, true);
          _logger.debug('End User License accepted');
          break;
        case AggreementType.ConsentForDataCollection:
          await storageService.setDataCollectionConsentAccepted(ref, true);
          _logger.debug('Data Collection Consent accepted');
          break;
      }
    }
    catch(error, stacktrace){
      _logger.error("Error setting Agreement Applied variable in server ! E: $error , ST: $stacktrace");
    }
    finally {
      // Also triggers the rebuild that shows the next agreement, if any.
      if(mounted){
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final l10n = AppLocalizations.of(context);
    final storageService = ref.watch(aggreementStorageProvider);
    return storageService.when(
      data: (storageService) {
        return FutureBuilder<bool>(
          future: storageService.hasPrivacyPolicyAccepted(ref),
          builder: (context, privacySnapshot) {
            if (privacySnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (!privacySnapshot.data!) {
              _logger.debug('Showing Privacy Policy screen');
              return PrivacyPolicyScreen(
                aggrementNameKey: l10n?.agreement_Title_PrivacyPolicy ?? "Privacy Policy",
                useHtmlMarking: true,
                aggreementType: AggreementType.PrivacyPolicy,
                aggreementTypeCallback: onAggreementApplied,
                loadAggrementHtmlText: getPrivacyPolicyHtml,
                textHtmlStyle: _getPrivacyPolicyHtmlStyles(),
                consentTextKey: l10n?.agreement_ConfirmCheckbox_ReadWholeDoc ?? "I have read whole document",
              );
            }

            return FutureBuilder<bool>(
              future: storageService.hasTermsOfServiceAccepted(ref),
              builder: (context, termsSnapshot) {
                if (termsSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!termsSnapshot.data!) {
                  _logger.debug('Showing Terms of Service screen');
                  return PrivacyPolicyScreen(
                    aggrementNameKey: l10n?.agreement_Title_TermsOfService ?? "Terms of Service",
                    useHtmlMarking: true,
                    aggreementType: AggreementType.TermsOfService,
                    aggreementTypeCallback: onAggreementApplied,
                    loadAggrementHtmlText: getTermsOfServiceHtml,
                    textHtmlStyle: _getHtmlStylesTermsOfService(),
                    consentTextKey: l10n?.agreement_ConfirmCheckbox_ReadWholeDoc ?? "I have read whole document",
                  );
                }

                if(context.mounted) {
                  WidgetsBinding.instance.addPostFrameCallback((_) async {
                    if (!mounted) return;
                    final profileStorage = await ref.read(profileStorageProvider.future);
                    if (!context.mounted) return;
                    final nextRoute = widget.resumingSession && profileStorage.hasConfirmedProfile
                        ? '/map-root-screen'
                        : '/change-profile-screen';
                    _logger.info('All agreements accepted, navigating to $nextRoute');
                    Navigator.pushReplacementNamed(context, nextRoute);
                  });
                }
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }
            );
          }
        );
      },
      error: (error, stack) {
        _logger.error('Failed to load Storage Service', error, stack);
        return Scaffold(body: Center(child: Text(
            "Loading Service Storage Failed Excp: $error ")));
      },
      loading: () {
        _logger.debug('Loading Storage Service');
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
    );
  }

}