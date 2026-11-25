import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/admin_data.dart';

class AdminEventsScreen extends ConsumerStatefulWidget {
  const AdminEventsScreen({super.key});

  @override
  ConsumerState<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends ConsumerState<AdminEventsScreen> {
  String _q = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AdminEvent> _filtered(List<AdminEvent> events) {
    final query = _q.toLowerCase();
    if (query.isEmpty) return events;
    return events.where((event) {
      return event.name.toLowerCase().contains(query) ||
          (event.nameNe ?? '').toLowerCase().contains(query) ||
          event.city.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _edit(AdminEvent event) async {
    final l10n = AppLocalizations.of(context);
    final changes = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _EventEditDialog(event: event),
    );
    if (changes == null || changes.isEmpty) return;

    try {
      await ref.read(adminRepositoryProvider).updateEvent(event.id, changes);
      ref.invalidate(adminEventsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.adminEventUpdated)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final events = ref.watch(adminEventsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminEvents)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.adminEventSearchHint,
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
              onChanged: (value) => setState(() => _q = value.trim()),
            ),
          ),
          Expanded(
            child: events.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminEventsProvider),
              ),
              data: (rows) {
                final filtered = _filtered(rows);
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.celebration_outlined,
                    title: l10n.adminNoEvents,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(adminEventsProvider.future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final event = filtered[index];
                      return _EventCard(
                        event: event,
                        locale: locale,
                        onEdit: () => _edit(event),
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
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.locale,
    required this.onEdit,
  });

  final AdminEvent event;
  final String locale;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (event.nameNe != null && event.nameNe!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          event.nameNe!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                InfoPill(
                  icon: event.active
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  label: event.active
                      ? l10n.siteActive
                      : l10n.ticketTypeInactive,
                  color: event.active ? AppColors.success : AppColors.danger,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                InfoPill(
                  icon: Icons.event_outlined,
                  label: formatDateRange(
                    event.startDate,
                    event.endDate,
                    locale,
                  ),
                  color: AppColors.skyDeep,
                ),
                InfoPill(
                  icon: Icons.location_city_outlined,
                  label: event.city,
                  color: AppColors.forest,
                ),
                if (event.nepaliDateText.isNotEmpty)
                  InfoPill(
                    icon: Icons.calendar_month_outlined,
                    label: event.nepaliDateText,
                    color: AppColors.goldDeep,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              event.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              event.verifiedBy == null || event.verifiedBy!.isEmpty
                  ? l10n.adminEventUnverified
                  : l10n.adminEventVerifiedByValue(event.verifiedBy!),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(l10n.edit),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventEditDialog extends StatefulWidget {
  const _EventEditDialog({required this.event});

  final AdminEvent event;

  @override
  State<_EventEditDialog> createState() => _EventEditDialogState();
}

class _EventEditDialogState extends State<_EventEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _nameNe;
  late final TextEditingController _description;
  late final TextEditingController _nepaliDate;
  late final TextEditingController _city;
  late final TextEditingController _verifiedBy;
  late bool _active;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    _name = TextEditingController(text: event.name);
    _nameNe = TextEditingController(text: event.nameNe ?? '');
    _description = TextEditingController(text: event.description);
    _nepaliDate = TextEditingController(text: event.nepaliDateText);
    _city = TextEditingController(text: event.city);
    _verifiedBy = TextEditingController(text: event.verifiedBy ?? '');
    _active = event.active;
  }

  @override
  void dispose() {
    _name.dispose();
    _nameNe.dispose();
    _description.dispose();
    _nepaliDate.dispose();
    _city.dispose();
    _verifiedBy.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop({
      'name': _name.text.trim(),
      'nameNe': _nameNe.text.trim().isEmpty ? null : _nameNe.text.trim(),
      'description': _description.text.trim(),
      'nepaliDateText': _nepaliDate.text.trim(),
      'city': _city.text.trim(),
      'verifiedBy': _verifiedBy.text.trim().isEmpty
          ? null
          : _verifiedBy.text.trim(),
      'active': _active,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.adminEventEditTitle),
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
                  decoration: InputDecoration(labelText: l10n.adminEventName),
                  validator: (value) => (value ?? '').trim().length < 3
                      ? l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _nameNe,
                  decoration: InputDecoration(labelText: l10n.adminEventNameNe),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _description,
                  minLines: 3,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: l10n.adminEventDescription,
                  ),
                  validator: (value) => (value ?? '').trim().length < 20
                      ? l10n.descriptionTooShort
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _nepaliDate,
                  decoration: InputDecoration(
                    labelText: l10n.adminEventNepaliDate,
                  ),
                  validator: (value) => (value ?? '').trim().length < 2
                      ? l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _city,
                  decoration: InputDecoration(labelText: l10n.city),
                  validator: (value) => (value ?? '').trim().length < 2
                      ? l10n.requiredField
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _verifiedBy,
                  decoration: InputDecoration(
                    labelText: l10n.adminEventVerifiedBy,
                    helperText: l10n.adminEventVerifiedByHint,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.adminEventActive),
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
