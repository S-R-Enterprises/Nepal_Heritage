import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/data/auth_controller.dart';
import 'data/admin_data.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String? _role;
  String _q = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  AdminUserFilter get _filter => AdminUserFilter(role: _role, q: _q);

  Future<void> _setRole(AdminUser user, String role) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(adminRepositoryProvider).assignRole(user.id, role);
      ref.invalidate(adminUsersProvider(_filter));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.adminRoleUpdated)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final users = ref.watch(adminUsersProvider(_filter));
    final me = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminUsers)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.adminUserSearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _q.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.cancel,
                        onPressed: () {
                          _search.clear();
                          setState(() => _q = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
              onSubmitted: (value) => setState(() => _q = value.trim()),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _RoleChip(
                  label: l10n.all,
                  value: null,
                  selected: _role == null,
                  onSelected: _selectRole,
                ),
                _RoleChip(
                  label: l10n.adminRoleTraveler,
                  value: 'traveler',
                  selected: _role == 'traveler',
                  onSelected: _selectRole,
                ),
                _RoleChip(
                  label: l10n.adminRoleOperator,
                  value: 'operator',
                  selected: _role == 'operator',
                  onSelected: _selectRole,
                ),
                _RoleChip(
                  label: l10n.adminRoleAdmin,
                  value: 'admin',
                  selected: _role == 'admin',
                  onSelected: _selectRole,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: users.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminUsersProvider(_filter)),
              ),
              data: (rows) {
                if (rows.isEmpty) {
                  return EmptyState(
                    icon: Icons.people_outline,
                    title: l10n.adminNoUsers,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.refresh(adminUsersProvider(_filter).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final user = rows[index];
                      final isMe = me?.id == user.id;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.creamDark,
                            child: Text(
                              initialsOf(user.name),
                              style: const TextStyle(
                                color: AppColors.forest,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: Text(
                            user.nickname == null
                                ? user.name
                                : '${user.name} · ${user.nickname}',
                          ),
                          subtitle: Text(
                            '${user.email}\n${l10n.levelLine(user.levelNo, formatNumber(user.totalXp))}',
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            enabled: !isMe,
                            tooltip: l10n.adminRole,
                            initialValue: user.role,
                            onSelected: (role) => _setRole(user, role),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'traveler',
                                child: Text(l10n.adminRoleTraveler),
                              ),
                              PopupMenuItem(
                                value: 'operator',
                                child: Text(l10n.adminRoleOperator),
                              ),
                              PopupMenuItem(
                                value: 'admin',
                                child: Text(l10n.adminRoleAdmin),
                              ),
                            ],
                            child: InfoPill(
                              icon: Icons.badge_outlined,
                              label: _roleLabel(user.role, l10n),
                              color: switch (user.role) {
                                'admin' => AppColors.purple,
                                'operator' => AppColors.forest,
                                _ => AppColors.skyDeep,
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _selectRole(String? role) => setState(() => _role = role);
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final String? value;
  final bool selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(value),
      ),
    );
  }
}

String _roleLabel(String role, AppLocalizations l10n) {
  switch (role) {
    case 'admin':
      return l10n.adminRoleAdmin;
    case 'operator':
      return l10n.adminRoleOperator;
    default:
      return l10n.adminRoleTraveler;
  }
}
