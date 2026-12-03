import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/tap_scale.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/search_data.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String _type = 'all';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = _query.isEmpty
        ? null
        : ref.watch(searchResultsProvider((query: _query, type: _type)));

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: (value) {
            _debounce?.cancel();
            setState(() => _query = value.trim());
          },
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            border: InputBorder.none,
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _controller.clear();
                      _debounce?.cancel();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(
              children: [
                _TypeChip(
                  label: l10n.all,
                  selected: _type == 'all',
                  onTap: () => setState(() => _type = 'all'),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: l10n.sites,
                  selected: _type == 'site',
                  onTap: () => setState(() => _type = 'site'),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: l10n.treks,
                  selected: _type == 'route',
                  onTap: () => setState(() => _type = 'route'),
                ),
                const SizedBox(width: 8),
                _TypeChip(
                  label: l10n.events,
                  selected: _type == 'event',
                  onTap: () => setState(() => _type = 'event'),
                ),
              ],
            ),
          ),
          Expanded(
            child: results == null
                ? EmptyState(
                    icon: Icons.search,
                    title: l10n.search,
                    body: l10n.searchHint,
                  )
                : results.when(
                    loading: () => const LoadingState(),
                    error: (error, _) => ErrorState(
                      message: errorText(error, l10n),
                      retryLabel: l10n.retry,
                      onRetry: () => ref.invalidate(
                        searchResultsProvider((query: _query, type: _type)),
                      ),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return EmptyState(
                          icon: Icons.search_off,
                          title: l10n.noResults,
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) =>
                            TapScale(child: _ResultTile(item: items[index])),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.purple,
      checkmarkColor: AppColors.gold,
      labelStyle: TextStyle(
        color: selected ? AppColors.creamLight : AppColors.ink,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.item});

  final SearchResultItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (icon, label) = switch (item.type) {
      'site' => (Icons.account_balance_outlined, l10n.sites),
      'route' => (Icons.hiking, l10n.treks),
      _ => (Icons.celebration_outlined, l10n.events),
    };

    return Material(
      color: AppColors.creamLight,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          final path = switch (item.type) {
            'site' => '/sites/${item.id}',
            'route' => '/treks/${item.id}',
            _ => '/events/${item.id}',
          };
          context.push(path);
        },
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              AppNetworkImage(
                url: item.photoUrl,
                width: 60,
                height: 60,
                borderRadius: 12,
                placeholderIcon: icon,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (item.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(icon, size: 12, color: AppColors.purple),
                        const SizedBox(width: 4),
                        Text(
                          label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.purple,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
