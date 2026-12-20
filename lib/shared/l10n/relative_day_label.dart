import 'package:flutter/widgets.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';

/// "Today" / "Tomorrow" / "Sun, 14 Dec" (localised, e.g. "niedz., 14 gru").
/// Dates outside the current year also get the year.
String relativeDayLabel(BuildContext context, DateTime date) {
  final l10n = AppLocalizations.of(context);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  final dayDifference = target.difference(today).inDays;

  if (dayDifference == 0) return l10n?.common_Today ?? 'Today';
  if (dayDifference == 1) return l10n?.common_Tomorrow ?? 'Tomorrow';

  final locale = Localizations.localeOf(context).toLanguageTag();
  final pattern = target.year == today.year ? 'EEE, d MMM' : 'EEE, d MMM y';
  return DateFormat(pattern, locale).format(target);
}
