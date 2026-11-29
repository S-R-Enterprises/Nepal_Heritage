import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/json_utils.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/data/auth_controller.dart';
import '../events/data/events_data.dart';
import '../sites/data/sites_data.dart';
import '../treks/data/treks_data.dart';
import 'data/social_data.dart';

class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({
    super.key,
    required this.conversationId,
    this.friend,
  });

  final int conversationId;
  final SocialUser? friend;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final _controller = TextEditingController();
  bool _sending = false;
  bool _markedRead = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_markedRead) {
        _markedRead = true;
        ref
            .read(socialRepositoryProvider)
            .markRead(widget.conversationId)
            .catchError((_) {});
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _sending = true);
    try {
      await ref
          .read(socialRepositoryProvider)
          .sendMessage(widget.conversationId, body: text);
      _controller.clear();
      ref.invalidate(conversationMessagesProvider(widget.conversationId));
      ref.invalidate(conversationsProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showShareSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ShareSheet(conversationId: widget.conversationId),
    );
  }

  void _openShared(Map<String, dynamic> payload) {
    final type = asString(payload['type']);
    final id = asInt(payload['id']);
    if (id <= 0) return;
    final path = switch (type) {
      'site' => '/sites/$id',
      'trek' => '/treks/$id',
      'event' => '/events/$id',
      'gem' => '/gems/$id',
      _ => null,
    };
    if (path != null) context.push(path);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final messages = ref.watch(
      conversationMessagesProvider(widget.conversationId),
    );
    final currentUserId = ref.watch(authControllerProvider).value?.id;

    return Scaffold(
      appBar: AppBar(
        title: widget.friend == null || widget.friend!.username.isEmpty
            ? Text(widget.friend?.displayName ?? l10n.chatTitle)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.friend!.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '@${widget.friend!.username}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(
                  conversationMessagesProvider(widget.conversationId),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.chat_bubble_outline,
                    title: l10n.noConversations,
                    body: l10n.noConversationsBody,
                  );
                }
                final locale = Localizations.localeOf(context).toLanguageTag();
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    // Index backwards without copying the whole conversation.
                    final message = items[items.length - 1 - index];
                    final mine = message.senderId == currentUserId;
                    final share =
                        message.kind == 'share' && message.payload.isNotEmpty;
                    final title = asString(
                      message.payload['title'],
                      message.body,
                    );
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                        ),
                        decoration: BoxDecoration(
                          color: mine ? AppColors.forest : AppColors.creamDark,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(mine ? 16 : 4),
                            bottomRight: Radius.circular(mine ? 4 : 16),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              share ? l10n.sharedTrip : message.body,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: mine
                                    ? AppColors.creamLight
                                    : AppColors.ink,
                              ),
                            ),
                            if (share) ...[
                              const SizedBox(height: 6),
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: mine
                                      ? AppColors.gold
                                      : AppColors.purple,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _openShared(message.payload),
                                style: TextButton.styleFrom(
                                  foregroundColor: mine
                                      ? AppColors.creamLight
                                      : AppColors.purple,
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                  Icons.place_outlined,
                                  size: 16,
                                ),
                                label: Text(l10n.openShared),
                              ),
                            ],
                            const SizedBox(height: 2),
                            Text(
                              formatTime(message.createdAt, locale),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: mine
                                    ? AppColors.creamLight.withValues(
                                        alpha: 0.7,
                                      )
                                    : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: const BoxDecoration(
                color: AppColors.creamLight,
                border: Border(
                  top: BorderSide(color: AppColors.outline, width: 0.8),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.shareTrip,
                    icon: const Icon(
                      Icons.place_outlined,
                      color: AppColors.forest,
                    ),
                    onPressed: _showShareSheet,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: l10n.messageHint,
                        filled: true,
                        fillColor: AppColors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: const BorderSide(
                            color: AppColors.outline,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sending ? null : _send,
                    child: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: AppColors.creamLight,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareSheet extends ConsumerWidget {
  const _ShareSheet({required this.conversationId});

  final int conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 3,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.shareTrip,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            TabBar(
              labelColor: AppColors.purple,
              unselectedLabelColor: AppColors.muted,
              indicatorColor: AppColors.purple,
              tabs: [
                Tab(text: l10n.heritageSites),
                Tab(text: l10n.trekkingRoutes),
                Tab(text: l10n.festivals),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _ShareList(
                    async: ref.watch(sitesProvider),
                    emptyLabel: l10n.noResults,
                    itemBuilder: (item) => (
                      type: 'site',
                      id: item.id,
                      title: item.name,
                      subtitle: item.address ?? item.heritageType,
                    ),
                    conversationId: conversationId,
                    onRetry: () => ref.invalidate(sitesProvider),
                  ),
                  _ShareList(
                    async: ref.watch(treksProvider),
                    emptyLabel: l10n.noResults,
                    itemBuilder: (item) => (
                      type: 'trek',
                      id: item.id,
                      title: item.name,
                      subtitle: item.region,
                    ),
                    conversationId: conversationId,
                    onRetry: () => ref.invalidate(treksProvider),
                  ),
                  _ShareList(
                    async: ref.watch(eventsProvider),
                    emptyLabel: l10n.noResults,
                    itemBuilder: (item) => (
                      type: 'event',
                      id: item.id,
                      title: item.name,
                      subtitle: item.city,
                    ),
                    conversationId: conversationId,
                    onRetry: () => ref.invalidate(eventsProvider),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareList<T> extends ConsumerWidget {
  const _ShareList({
    required this.async,
    required this.emptyLabel,
    required this.itemBuilder,
    required this.conversationId,
    required this.onRetry,
  });

  final AsyncValue<List<T>> async;
  final String emptyLabel;
  final ({String type, int id, String title, String subtitle}) Function(T)
  itemBuilder;
  final int conversationId;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return async.when(
      loading: () => const LoadingState(),
      error: (error, _) => ErrorState(
        message: errorText(error, AppLocalizations.of(context)),
        retryLabel: AppLocalizations.of(context).retry,
        onRetry: onRetry,
      ),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(icon: Icons.place_outlined, title: emptyLabel);
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final entry = itemBuilder(items[index]);
            return ListTile(
              leading: const Icon(
                Icons.place_outlined,
                color: AppColors.purple,
              ),
              title: Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                entry.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () async {
                await ref
                    .read(socialRepositoryProvider)
                    .sendMessage(
                      conversationId,
                      body: entry.title,
                      kind: 'share',
                      payload: {
                        'type': entry.type,
                        'id': entry.id,
                        'title': entry.title,
                      },
                    );
                ref.invalidate(conversationMessagesProvider(conversationId));
                ref.invalidate(conversationsProvider);
                if (context.mounted) Navigator.of(context).pop();
              },
            );
          },
        );
      },
    );
  }
}
