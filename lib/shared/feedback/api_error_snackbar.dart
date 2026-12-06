import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/core/network/api_error.dart';
import 'package:sportm8s/core/network/api_result.dart';

final LoggerService _logger = LoggerService();

/// Shows a localized SnackBar when [result] is an [ErrorResult] and does
/// nothing for a success.
///
/// [failedAction] is the localized "what failed" line (for example
/// `l10n.apiAction_JoinEvent`). It is shown above the reason.
///
/// Returns `true` when an error was shown, so callers can write
/// `if (showApiError(context, result)) return;`.
bool showApiError(BuildContext context, ApiResult<Object?> result, {String? failedAction}) {
  if (result is! ErrorResult<Object?>) return false;

  _logger.error("API error | status: ${result.statusCode} | code: ${result.error.errorCode}"
      " | correlationID: ${result.correlationID} | ${result.error.errorMessage}");

  if (!context.mounted) return true;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return true;

  final l10n = AppLocalizations.of(context);
  final reason = l10n != null ? apiErrorMessage(l10n, result) : result.error.errorMessage;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (failedAction != null)
            Text(failedAction, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(reason),
          // The raw server message is useful while developing but is not
          // localized and can leak internals, so release builds hide it.
          if (kDebugMode)
            Text(
              "[${result.statusCode}/${result.error.errorCode}] ${result.error.errorMessage}",
              style: const TextStyle(fontSize: 11),
            ),
        ],
      ),
    ));
  return true;
}

/// Maps an [ErrorResult] to a localized, user-facing reason.
///
/// Client-side failures (status 0) are mapped by [ApiErrorCodes].
/// Server failures are mapped by HTTP status.
String apiErrorMessage(AppLocalizations l10n, ErrorResult<Object?> result) {
  if (result.statusCode == 0) {
    return switch (result.error.errorCode) {
      ApiErrorCodes.noAuthenticatedUser => l10n.apiError_SignedOut,
      ApiErrorCodes.timeout => l10n.apiError_Timeout,
      ApiErrorCodes.network => l10n.apiError_Network,
      ApiErrorCodes.invalidResponse => l10n.apiError_InvalidResponse,
      _ => l10n.apiError_Unknown,
    };
  }

  final status = result.statusCode;
  return switch (status) {
    400 || 422 => l10n.apiError_BadRequest,
    401 => l10n.apiError_SignedOut,
    403 => l10n.apiError_Forbidden,
    404 => l10n.apiError_NotFound,
    409 => l10n.apiError_Conflict,
    429 => l10n.apiError_TooManyRequests,
    _ when status >= 500 => l10n.apiError_Server,
    _ => l10n.apiError_Unknown,
  };
}
