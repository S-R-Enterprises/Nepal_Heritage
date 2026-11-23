import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/operator_data.dart';

class OperatorSitesScreen extends ConsumerWidget {
  const OperatorSitesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sites = ref.watch(operatorSitesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.operatorSitesTitle),
        actions: [
          IconButton(
            tooltip: l10n.operatorScanLog,
            onPressed: () => context.push('/operator/scans'),
            icon: const Icon(Icons.fact_check_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(operatorSitesProvider.future),
        child: sites.when(
          loading: () => const LoadingState(),
          error: (error, _) => ListView(
            children: [
              ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(operatorSitesProvider),
              ),
            ],
          ),
          data: (rows) {
            if (rows.isEmpty) {
              return ListView(
                children: [
                  EmptyState(
                    icon: Icons.storefront_outlined,
                    title: l10n.operatorNoSites,
                    body: l10n.operatorNoSitesBody,
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              itemCount: rows.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Text(
                    l10n.operatorSitesSubtitle,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.muted),
                  );
                }
                return _SiteCard(site: rows[index - 1]);
              },
            );
          },
        ),
      ),
    );
  }
}

class _SiteCard extends StatelessWidget {
  const _SiteCard({required this.site});

  final OperatorSite site;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/operator/sites/${site.id}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: site.photoUrl == null
                      ? Container(
                          color: AppColors.creamDark,
                          child: const Icon(
                            Icons.temple_hindu,
                            color: AppColors.forest,
                          ),
                        )
                      : AppNetworkImage(url: site.photoUrl!),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            site.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (!site.active)
                          InfoPill(
                            icon: Icons.visibility_off_outlined,
                            label: l10n.ticketTypeInactive,
                            color: AppColors.danger,
                          ),
                      ],
                    ),
                    if (site.address != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        site.address!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        InfoPill(
                          icon: Icons.today_outlined,
                          label: l10n.operatorVisitsToday(site.visitsToday),
                          color: AppColors.forest,
                        ),
                        InfoPill(
                          icon: Icons.confirmation_number_outlined,
                          label: l10n.operatorTicketTypeCount(
                            site.ticketTypes.length,
                          ),
                          color: AppColors.goldDeep,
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

class OperatorSiteScreen extends ConsumerWidget {
  const OperatorSiteScreen({super.key, required this.siteId});

  final int siteId;

  OperatorSite? _find(List<OperatorSite> sites) {
    for (final site in sites) {
      if (site.id == siteId) return site;
    }
    return null;
  }

  Future<void> _editListing(
    BuildContext context,
    WidgetRef ref,
    OperatorSite site,
  ) async {
    final l10n = AppLocalizations.of(context);
    final changes = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _SiteEditDialog(site: site),
    );
    if (changes == null || changes.isEmpty) return;

    try {
      await ref.read(operatorRepositoryProvider).updateSite(site.id, changes);
      ref.invalidate(operatorSitesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.savedChanges)));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
      }
    }
  }

  Future<void> _editTicketType(
    BuildContext context,
    WidgetRef ref,
    OperatorSite site,
    OperatorTicketType? ticket,
  ) async {
    final l10n = AppLocalizations.of(context);
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _TicketTypeDialog(ticket: ticket),
    );
    if (values == null || values.isEmpty) return;

    final repository = ref.read(operatorRepositoryProvider);
    try {
      if (ticket == null) {
        await repository.createTicketType(site.id, values);
      } else {
        await repository.updateTicketType(ticket.id, values);
      }
      ref.invalidate(operatorSitesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ticket == null ? l10n.ticketTypeCreated : l10n.ticketTypeUpdated,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sites = ref.watch(operatorSitesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.operatorSiteTitle),
        actions: [
          IconButton(
            tooltip: l10n.operatorScanLog,
            onPressed: () => context.push('/operator/scans?siteId=$siteId'),
            icon: const Icon(Icons.fact_check_outlined),
          ),
        ],
      ),
      body: sites.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(operatorSitesProvider),
        ),
        data: (rows) {
          final site = _find(rows);
          if (site == null) {
            return EmptyState(
              icon: Icons.storefront_outlined,
              title: l10n.operatorNoSites,
              body: l10n.operatorNoSitesBody,
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(operatorSitesProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Text(
                  site.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (site.nameNe != null && site.nameNe!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    site.nameNe!,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.muted),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    InfoPill(
                      icon: Icons.today_outlined,
                      label: l10n.operatorVisitsToday(site.visitsToday),
                    ),
                    InfoPill(
                      icon: Icons.groups_outlined,
                      label: l10n.operatorVisitsTotal(site.visitsTotal),
                      color: AppColors.purple,
                    ),
                    InfoPill(
                      icon: site.active
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      label: site.active
                          ? l10n.siteActive
                          : l10n.ticketTypeInactive,
                      color: site.active ? AppColors.success : AppColors.danger,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  site.description,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => _editListing(context, ref, site),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.editListing),
                ),
                const SizedBox(height: 26),
                SectionHeader(
                  title: l10n.ticketTypes,
                  actionLabel: l10n.ticketTypeAdd,
                  onAction: () => _editTicketType(context, ref, site, null),
                ),
                const SizedBox(height: 8),
                if (site.ticketTypes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      l10n.operatorNoTicketTypes,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.muted),
                    ),
                  )
                else
                  for (final ticket in site.ticketTypes)
                    _TicketTypeTile(
                      ticket: ticket,
                      onTap: () => _editTicketType(context, ref, site, ticket),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TicketTypeTile extends StatelessWidget {
  const _TicketTypeTile({required this.ticket, required this.onTap});

  final OperatorTicketType ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        title: Text(ticket.name),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              InfoPill(
                icon: Icons.public,
                label: ticketCategoryLabel(ticket.category, l10n),
                color: AppColors.skyDeep,
              ),
              InfoPill(
                icon: Icons.people_outline,
                label: ticket.dailyCapacity == null
                    ? l10n.ticketTypeUnlimited
                    : l10n.ticketTypeCapacityValue(ticket.dailyCapacity!),
                color: AppColors.forest,
              ),
            ],
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatNpr(ticket.priceNpr),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: ticket.active ? AppColors.forest : AppColors.muted,
              ),
            ),
            if (!ticket.active)
              Text(
                l10n.ticketTypeInactive,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.danger),
              ),
          ],
        ),
      ),
    );
  }
}

class _SiteEditDialog extends StatefulWidget {
  const _SiteEditDialog({required this.site});

  final OperatorSite site;

  @override
  State<_SiteEditDialog> createState() => _SiteEditDialogState();
}

class _SiteEditDialogState extends State<_SiteEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _nameNe;
  late final TextEditingController _description;
  late final TextEditingController _descriptionNe;
  late final TextEditingController _address;
  late bool _active;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.site.name);
    _nameNe = TextEditingController(text: widget.site.nameNe ?? '');
    _description = TextEditingController(text: widget.site.description);
    _descriptionNe = TextEditingController(
      text: widget.site.descriptionNe ?? '',
    );
    _address = TextEditingController(text: widget.site.address ?? '');
    _active = widget.site.active;
  }

  @override
  void dispose() {
    _name.dispose();
    _nameNe.dispose();
    _description.dispose();
    _descriptionNe.dispose();
    _address.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop({
      'name': _name.text.trim(),
      'nameNe': _nameNe.text.trim().isEmpty ? null : _nameNe.text.trim(),
      'description': _description.text.trim(),
      'descriptionNe': _descriptionNe.text.trim().isEmpty
          ? null
          : _descriptionNe.text.trim(),
      'address': _address.text.trim().isEmpty ? null : _address.text.trim(),
      'active': _active,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.editListingTitle),
      content: SizedBox(
        width: Responsive.dialogWidth(context, 480),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l10n.siteName),
                  validator: (value) => (value ?? '').trim().length < 3
                      ? l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _nameNe,
                  decoration: InputDecoration(labelText: l10n.siteNameNe),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _description,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(labelText: l10n.siteDescription),
                  validator: (value) => (value ?? '').trim().length < 20
                      ? l10n.descriptionTooShort
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _descriptionNe,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: l10n.siteDescriptionNe,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _address,
                  decoration: InputDecoration(labelText: l10n.siteAddress),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.siteActive),
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.saveChanges)),
      ],
    );
  }
}

class _TicketTypeDialog extends StatefulWidget {
  const _TicketTypeDialog({this.ticket});

  final OperatorTicketType? ticket;

  @override
  State<_TicketTypeDialog> createState() => _TicketTypeDialogState();
}

class _TicketTypeDialogState extends State<_TicketTypeDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _capacity;
  late String _category;
  late bool _active;

  @override
  void initState() {
    super.initState();
    final ticket = widget.ticket;
    _name = TextEditingController(text: ticket?.name ?? '');
    _price = TextEditingController(
      text: ticket == null ? '' : ticket.priceNpr.toStringAsFixed(0),
    );
    _capacity = TextEditingController(
      text: ticket?.dailyCapacity?.toString() ?? '',
    );
    _category = ticket?.category ?? 'foreign';
    _active = ticket?.active ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _capacity.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop({
      'name': _name.text.trim(),
      'category': _category,
      'priceNpr': double.parse(_price.text.trim()),
      'dailyCapacity': _capacity.text.trim().isEmpty
          ? null
          : int.parse(_capacity.text.trim()),
      'active': _active,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.ticket == null ? l10n.ticketTypeAdd : l10n.ticketTypeEdit,
      ),
      content: SizedBox(
        width: Responsive.dialogWidth(context, 460),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: l10n.ticketTypeName),
                  validator: (value) => (value ?? '').trim().length < 2
                      ? l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: l10n.ticketTypeCategory,
                  ),
                  items: [
                    for (final category in const ['nepali', 'saarc', 'foreign'])
                      DropdownMenuItem(
                        value: category,
                        child: Text(ticketCategoryLabel(category, l10n)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.ticketTypePrice),
                  validator: (value) {
                    final price = double.tryParse((value ?? '').trim());
                    return price == null || price <= 0
                        ? l10n.invalidNumber
                        : null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _capacity,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.ticketTypeCapacity,
                    helperText: l10n.ticketTypeCapacityHint,
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) return null;
                    final capacity = int.tryParse(text);
                    return capacity == null || capacity <= 0
                        ? l10n.invalidNumber
                        : null;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.ticketTypeActive),
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }
}
