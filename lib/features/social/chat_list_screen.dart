import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/social_data.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final conversations = ref.watch(conversationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.chatTitle),
        actions: [
          IconButton(
            tooltip: l10n.friendsTitle,
            icon: const Icon(Icons.people_outline),
            onPressed: () => context.push('/friends'),
          ),
        ],
      ),
      body: conversations.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(conversationsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.chat_bubble_outline,
              title: l10n.noConversations,
              body: l10n.noConversationsBody,
              action: FilledButton(
                onPressed: () => context.push('/friends'),
                child: Text(l10n.friendsTitle),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(conversationsProvider);
              await ref.read(conversationsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                final locale = Localizations.localeOf(context).toLanguageTag();
                final lastMessage = item.lastMessage?.body.isNotEmpty == true
                    ? item.lastMessage!.body
                    : item.lastMessage?.kind == 'share'
                    ? l10n.sharedTrip
                    : '';
                final subtitle = [
                  if (item.friend.username.isNotEmpty)
                    '@${item.friend.username}',
                  lastMessage,
                ].where((part) => part.isNotEmpty).join(' · ');
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.creamLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.forest,
                      child: Text(
                        initialsOf(item.friend.displayName),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: AppColors.gold),
                      ),
                    ),
                    title: Text(
                      item.friend.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (item.updatedAt != null)
                          Text(
                            formatTime(item.updatedAt, locale),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.muted),
                          ),
                        if (item.unreadCount > 0)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.purple,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${item.unreadCount}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: AppColors.creamLight),
                            ),
                          ),
                      ],
                    ),
                    onTap: () =>
                        context.push('/chat/${item.id}', extra: item.friend),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
