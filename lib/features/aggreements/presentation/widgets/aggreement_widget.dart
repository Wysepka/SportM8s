import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:sportm8s/core/logging/logger_service.dart';
import 'package:sportm8s/features/aggreements/domain/aggreement_type.dart';
import 'package:sportm8s/gen/assets.gen.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';
import 'package:sportm8s/shared/widgets/empty_state.dart';
import 'package:sportm8s/shared/widgets/info_chip.dart';

/// One legal document with a reading progress bar and a consent panel. The
/// consent can only be given after scrolling to the end of the document.
class AggreementWidget extends StatefulWidget
{
  final AggreementType type;
  final int step;
  final int totalSteps;
  final VoidCallback onAccept;

  const AggreementWidget({
    super.key,
    required this.type,
    required this.step,
    required this.totalSteps,
    required this.onAccept,
  });

  @override
  State<AggreementWidget> createState() => _AggreementWidgetState();
}

class _AggreementWidgetState extends State<AggreementWidget> {
  /// Scroll positions are fractional, so "the end" needs some tolerance.
  static const double _endTolerance = 16;

  final LoggerService _logger = LoggerService();
  final ValueNotifier<double> _progress = ValueNotifier(0);

  Future<String>? _html;
  String? _assetPath;

  bool _hasReachedEnd = false;
  bool _hasConsented = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Same language as the rest of the app.
    final isPolish = Localizations.localeOf(context).languageCode == 'pl';
    final assetPath = switch (widget.type) {
      AggreementType.TermsOfService => isPolish ? Assets.text.termsOfServiceV2PL : Assets.text.termsOfServiceV2,
      _ => isPolish ? Assets.text.privacyPolicyV3PL : Assets.text.privacyPolicyV3,
    };
    if (assetPath == _assetPath) return;

    _assetPath = assetPath;
    _html = _load();
  }

  Future<String> _load() async {
    try {
      return await rootBundle.loadString(_assetPath!);
    } catch (error, stackTrace) {
      _logger.error('Could not load $_assetPath', error, stackTrace);
      rethrow;
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  bool _onMetrics(ScrollMetrics metrics) {
    final extent = metrics.maxScrollExtent;
    _progress.value = extent <= 0 ? 1 : (metrics.pixels / extent).clamp(0.0, 1.0);
    if (!_hasReachedEnd && metrics.extentAfter <= _endTolerance) {
      setState(() => _hasReachedEnd = true);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return FutureBuilder<String>(
      future: _html,
      builder: (context, snapshot) {
        final html = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (html == null) {
          return EmptyState(
            icon: Icons.description_outlined,
            title: l10n?.agreement_DocumentLoadFailed ?? 'Could not open the document',
            action: FilledButton.icon(
              onPressed: () => setState(() => _html = _load()),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n?.common_Retry ?? 'Retry'),
            ),
          );
        }

        return Column(
          children: [
            ValueListenableBuilder(
              valueListenable: _progress,
              builder: (context, progress, _) => LinearProgressIndicator(value: progress, minHeight: 3),
            ),
            Expanded(child: _buildText(l10n, html)),
            _buildConsentPanel(l10n),
          ],
        );
      },
    );
  }

  Widget _buildText(AppLocalizations? l10n, String html) {
    // The metrics notification also covers a document that needs no scrolling,
    // which never sends a scroll notification.
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) => _onMetrics(notification.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) => _onMetrics(notification.metrics),
        child: Scrollbar(
          child: SingleChildScrollView(
            primary: true,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.totalSteps > 1)
                      InfoChip(
                        icon: Icons.description_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        label: l10n?.agreement_Step(widget.step, widget.totalSteps) ??
                            'Document ${widget.step} of ${widget.totalSteps}',
                      ),
                    Html(data: html, style: _htmlStyles(Theme.of(context))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConsentPanel(AppLocalizations? l10n) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(SportM8sRadius.lg)),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSize(
                duration: SportM8sMotion.medium,
                curve: SportM8sMotion.standard,
                child: _hasReachedEnd ? const SizedBox(width: double.infinity) : _buildScrollHint(l10n),
              ),
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _hasConsented,
                  onChanged: _hasReachedEnd ? (value) => setState(() => _hasConsented = value ?? false) : null,
                  title: Text(
                    l10n?.agreement_ConfirmCheckbox_ReadWholeDoc ?? 'I have read the whole document',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: _hasReachedEnd && _hasConsented ? widget.onAccept : null,
                icon: const Icon(Icons.check_rounded),
                label: Text(l10n?.agreement_ConfirmButton_Accept ?? 'Accept'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScrollHint(AppLocalizations? l10n) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.keyboard_double_arrow_down_rounded, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              l10n?.agreement_ScrollHint ?? 'Scroll to the end to accept',
              style: theme.textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }

  static Map<String, Style> _htmlStyles(ThemeData theme) {
    final text = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;

    Style heading(double size, {required double top, Color? color}) => Style(
          fontSize: FontSize(size),
          fontWeight: FontWeight.w700,
          lineHeight: const LineHeight(1.25),
          color: color ?? text,
          margin: Margins.only(top: top, bottom: 8),
        );

    return {
      'body': Style(margin: Margins.zero, fontSize: FontSize(15), lineHeight: const LineHeight(1.55), color: muted),
      'h1': heading(26, top: 16),
      'h2': heading(20, top: 28, color: theme.colorScheme.primary),
      'h3': heading(17, top: 20),
      'h4': heading(15, top: 16),
      'p': Style(margin: Margins.only(bottom: 12)),
      'strong': Style(color: text),
      'ul': Style(margin: Margins.only(bottom: 12), padding: HtmlPaddings.only(left: 20)),
      'li': Style(margin: Margins.only(bottom: 6)),
      'li p': Style(margin: Margins.zero),
    };
  }
}
