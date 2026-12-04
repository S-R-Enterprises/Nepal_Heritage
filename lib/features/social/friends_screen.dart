import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/social_data.dart';

class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final friends = ref.watch(friendsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.friendsTitle),
        actions: [
          IconButton(
            tooltip: l10n.chatTitle,
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => context.push('/chat'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.purple,
        foregroundColor: AppColors.creamLight,
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: Text(l10n.addFriend),
        onPressed: () => _showAddFriendDialog(context, ref),
      ),
      body: friends.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(friendsProvider),
        ),
        data: (data) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(friendsProvider);
              await ref.read(friendsProvider.future);
            },
            child: Builder(
              builder: (context) {
                final theme = Theme.of(context);
                final hasRequests = data.requests.isNotEmpty;
                final requestCount = data.requests.length;
                // Index where the friends section starts. Everything before it
                // is a fixed header or an incoming-request tile.
                final friendsStart = hasRequests ? 4 + requestCount : 1;
                final itemCount = friendsStart +
                    3 +
                    (data.friends.isEmpty ? 1 : data.friends.length);

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                  itemCount: itemCount,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Text(
                        l10n.friendsSubtitle,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: AppColors.muted),
                      );
                    }
                    if (hasRequests) {
                      if (index == 1) return const SizedBox(height: 20);
                      if (index == 2) {
                        return Text(
                          l10n.incomingRequests,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(color: AppColors.forest),
                        );
                      }
                      if (index == 3) return const SizedBox(height: 10);
                      if (index < 4 + requestCount) {
                        return _RequestTile(
                          request: data.requests[index - 4],
                        );
                      }
                    }

                    final sectionIndex = index - friendsStart;
                    if (sectionIndex == 0) return const SizedBox(height: 20);
                    if (sectionIndex == 1) {
                      return Text(
                        l10n.friendsTitle,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: AppColors.forest),
                      );
                    }
                    if (sectionIndex == 2) return const SizedBox(height: 10);
                    if (data.friends.isEmpty) {
                      return EmptyState(
                        icon: Icons.people_outline,
                        title: l10n.noFriends,
                        body: l10n.noFriendsBody,
                      );
                    }
                    return _FriendTile(friend: data.friends[sectionIndex - 3]);
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAddFriendDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final handle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.addFriend),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.addFriendHint,
            prefixIcon: const Icon(Icons.alternate_email),
            border: const OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.search,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.of(dialogContext).pop(value);
            },
            child: Text(l10n.addFriend),
          ),
        ],
      ),
    );
    controller.dispose();
    if (handle == null || !context.mounted) return;

    try {
      final result = await ref.read(socialRepositoryProvider).addFriend(handle);
      ref.invalidate(friendsProvider);
      if (result.accepted) ref.invalidate(conversationsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.accepted ? l10n.friendAdded : l10n.friendRequestSent,
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
      }
    }
  }
}

class _RequestTile extends ConsumerWidget {
  const _RequestTile({required this.request});

  final FriendRequestView request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final outgoing = request.direction == 'outgoing';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.forest,
            child: Text(
              initialsOf(request.user.displayName),
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.gold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.user.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  outgoing ? l10n.syncPending : l10n.incomingRequests,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (!outgoing)
            IconButton(
              tooltip: l10n.decline,
              icon: const Icon(Icons.close, color: AppColors.danger),
              onPressed: () async {
                await ref
                    .read(socialRepositoryProvider)
                    .declineRequest(request.id);
                ref.invalidate(friendsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l10n.requestDeclined)));
                }
              },
            ),
          if (!outgoing)
            IconButton(
              tooltip: l10n.accept,
              icon: const Icon(Icons.check, color: AppColors.success),
              onPressed: () async {
                await ref
                    .read(socialRepositoryProvider)
                    .acceptRequest(request.id);
                ref.invalidate(friendsProvider);
                ref.invalidate(conversationsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l10n.requestAccepted)));
                }
              },
            ),
        ],
      ),
    );
  }
}

class _FriendTile extends ConsumerWidget {
  const _FriendTile({required this.friend});

  final SocialUser friend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.forest,
          child: Text(
            initialsOf(friend.displayName),
            style: theme.textTheme.labelMedium?.copyWith(color: AppColors.gold),
          ),
        ),
        title: Text(
          friend.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'Lv ${friend.levelNo} · ${l10n.xpLabel(friend.totalXp)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          tooltip: l10n.chatWithFriend,
          icon: const Icon(Icons.chat_outlined, color: AppColors.purple),
          onPressed: () async {
            final detail = await ref
                .read(socialRepositoryProvider)
                .startConversation(friend.id);
            ref.invalidate(conversationsProvider);
            if (context.mounted) {
              context.push('/chat/${detail.id}', extra: detail.friend);
            }
          },
        ),
      ),
    );
  }
}
