import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:sportm8s/core/location/place_search_api.dart';
import 'package:sportm8s/core/network/api_result.dart';
import 'package:sportm8s/shared/theme/sportm8s_tokens.dart';

/// Search box with a list of matching places below it. Searches while typing
/// (debounced); the keyboard's search key picks the best match.
class PlaceSearchField extends StatefulWidget {
  static const Duration debounce = Duration(milliseconds: 400);
  static const int minQueryLength = 3;

  /// Owned by the parent, which may change the text (this doesn't search).
  final TextEditingController controller;

  /// Owned by the parent. The list is only visible while this has focus.
  final FocusNode focusNode;
  final Future<ApiResult<List<PlaceSuggestion>>> Function(String query) onSearch;
  final void Function(PlaceSuggestion place) onSelected;
  final VoidCallback onCleared;

  const PlaceSearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSearch,
    required this.onSelected,
    required this.onCleared,
  });

  @override
  State<PlaceSearchField> createState() => _PlaceSearchFieldState();
}

class _PlaceSearchFieldState extends State<PlaceSearchField> {
  Timer? _debounceTimer;

  /// Number of the newest search; answers to older ones are ignored.
  int _searchId = 0;
  bool _isSearching = false;

  /// Answer for the current text, `null` before there is one.
  ApiResult<List<PlaceSuggestion>>? _result;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// Drops the current answer and any search still pending or running.
  void _reset() {
    _debounceTimer?.cancel();
    _searchId++;
    setState(() {
      _isSearching = false;
      _result = null;
    });
  }

  void _onChanged(String text) {
    _reset();
    if (text.trim().length < PlaceSearchField.minQueryLength) return;
    _debounceTimer = Timer(PlaceSearchField.debounce, _search);
  }

  Future<void> _search({bool selectFirst = false}) async {
    final searchId = ++_searchId;
    setState(() => _isSearching = true);

    final result = await widget.onSearch(widget.controller.text.trim());
    if (!mounted || searchId != _searchId) return;

    setState(() {
      _isSearching = false;
      _result = result;
    });
    if (selectFirst) _selectFirst();
  }

  void _onSubmitted(String text) {
    if (text.trim().isEmpty) return;
    if (_result is OkResult<List<PlaceSuggestion>>) {
      _selectFirst();
      return;
    }
    _debounceTimer?.cancel();
    _search(selectFirst: true);
  }

  void _selectFirst() {
    final result = _result;
    if (result is OkResult<List<PlaceSuggestion>> && result.data.isNotEmpty) {
      _select(result.data.first);
    }
  }

  void _select(PlaceSuggestion place) {
    _reset();
    widget.controller.text = place.name;
    widget.focusNode.unfocus();
    widget.onSelected(place);
  }

  void _clear() {
    _reset();
    widget.controller.clear();
    widget.onCleared();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FloatingSurface(
          child: SizedBox(
            height: 48,
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              onChanged: _onChanged,
              // Replaces the default "hide the keyboard", so the list stays
              // open when the search has to run first or finds nothing.
              onEditingComplete: () {},
              onSubmitted: _onSubmitted,
              textInputAction: TextInputAction.search,
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                hintText: l10n?.event_PlaceSearch_Hint ?? 'Search street or place',
                filled: false,
                isCollapsed: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _buildSuffix(),
              ),
            ),
          ),
        ),
        ListenableBuilder(
          listenable: widget.focusNode,
          builder: (context, _) {
            final result = _result;
            if (result == null || !widget.focusNode.hasFocus) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _FloatingSurface(child: _buildResult(result, l10n)),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSuffix() {
    if (_isSearching) {
      return const Center(
        widthFactor: 1,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5)),
        ),
      );
    }
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) => value.text.isEmpty
          ? const SizedBox.shrink()
          : IconButton(
              onPressed: _clear,
              icon: const Icon(Icons.close_rounded),
              tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
            ),
    );
  }

  Widget _buildResult(ApiResult<List<PlaceSuggestion>> result, AppLocalizations? l10n) {
    if (result is! OkResult<List<PlaceSuggestion>>) {
      return _MessageRow(
        icon: Icons.cloud_off_rounded,
        text: l10n?.event_PlaceSearch_Failed ?? 'Search failed. Try again.',
      );
    }
    if (result.data.isEmpty) {
      return _MessageRow(
        icon: Icons.search_off_rounded,
        text: l10n?.event_PlaceSearch_Empty ?? 'No places found',
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 232),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 4),
        children: [
          for (final place in result.data)
            ListTile(
              dense: true,
              leading: const Icon(Icons.place_rounded),
              title: Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: place.details.isEmpty
                  ? null
                  : Text(place.details, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => _select(place),
            ),
        ],
      ),
    );
  }
}

/// Rounded, raised background that stays readable on top of the map.
class _FloatingSurface extends StatelessWidget {
  final Widget child;

  const _FloatingSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surfaceContainerHigh,
      elevation: 6,
      shadowColor: colorScheme.shadow,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: SportM8sRadius.mdAll,
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: child,
    );
  }
}

class _MessageRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MessageRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
