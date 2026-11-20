import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import '../auth/data/auth_controller.dart';
import '../sites/data/sites_data.dart';
import 'data/bookings_data.dart';

class BookingScreen extends ConsumerWidget {
  const BookingScreen({super.key, required this.siteId, this.ticketTypeId});

  final int siteId;
  final int? ticketTypeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final site = ref.watch(siteDetailProvider(siteId));

    return site.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingState()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(siteDetailProvider(siteId)),
        ),
      ),
      data: (data) =>
          _BookingForm(site: data, initialTicketTypeId: ticketTypeId),
    );
  }
}

class _BookingForm extends ConsumerStatefulWidget {
  const _BookingForm({required this.site, this.initialTicketTypeId});

  final SiteDetail site;
  final int? initialTicketTypeId;

  @override
  ConsumerState<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends ConsumerState<_BookingForm> {
  final Map<int, int> _quantities = {};
  late DateTime _visitDate;
  String? _idempotencyKey;
  bool _busy = false;

  static const _maxQuantity = 10;
  static const _maxAdvanceDays = 90;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visitDate = DateTime(now.year, now.month, now.day);

    final country = ref.read(authControllerProvider).value?.countryCode ?? 'NP';
    final category = ticketCategoryForCountry(country);
    final initialId = widget.initialTicketTypeId;
    if (initialId != null &&
        widget.site.ticketTypes.any(
          (ticket) => ticket.id == initialId && ticket.category == category,
        )) {
      _quantities[initialId] = 1;
    }
  }

  List<SiteTicketType> _ticketsFor(String category) => widget.site.ticketTypes
      .where((ticket) => ticket.category == category)
      .toList();

  int get _ticketTotal =>
      _quantities.values.fold(0, (sum, quantity) => sum + quantity);

  int _totalFor(List<SiteTicketType> tickets) {
    var total = 0;
    for (final ticket in tickets) {
      final quantity = _quantities[ticket.id] ?? 0;
      total += ticket.priceNpr * quantity;
    }
    return total;
  }

  void _setQuantity(int ticketTypeId, int quantity) {
    setState(() {
      _idempotencyKey = null;
      if (quantity <= 0) {
        _quantities.remove(ticketTypeId);
      } else {
        _quantities[ticketTypeId] = quantity.clamp(0, _maxQuantity);
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _visitDate,
      firstDate: firstDate,
      lastDate: firstDate.add(const Duration(days: _maxAdvanceDays)),
      helpText: AppLocalizations.of(context).chooseDate,
    );
    if (picked == null) return;
    setState(() {
      _visitDate = picked;
      _idempotencyKey = null;
    });
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_ticketTotal == 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.selectAtLeastOne)));
      return;
    }

    setState(() => _busy = true);
    _idempotencyKey ??= newIdempotencyKey();
    try {
      final booking = await ref
          .read(bookingsRepositoryProvider)
          .create(
            visitDate: _visitDate,
            quantities: _quantities,
            idempotencyKey: _idempotencyKey!,
          );
      ref.invalidate(myBookingsProvider);
      if (!mounted) return;
      context.push('/bookings/${booking.id}/pay');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final country =
        ref.watch(authControllerProvider).value?.countryCode ?? 'NP';
    final category = ticketCategoryForCountry(country);
    final tickets = _ticketsFor(category);
    final total = _totalFor(tickets);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.bookTickets),
        actions: [
          IconButton(
            tooltip: l10n.tickets,
            onPressed: () => context.go('/tickets'),
            icon: const Icon(Icons.confirmation_number_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _SiteCard(site: widget.site, category: category),
          const SizedBox(height: 18),
          SectionHeader(title: l10n.visitDate),
          const SizedBox(height: 8),
          Material(
            color: AppColors.creamLight,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      color: AppColors.forest,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatDate(_visitDate, locale),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.bookUpTo90Days,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: l10n.ticketType),
          const SizedBox(height: 8),
          if (tickets.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: EmptyState(
                icon: Icons.confirmation_number_outlined,
                title: l10n.noTicketsForCategory,
                body: ticketCategoryLabel(category, l10n),
              ),
            )
          else
            for (final ticket in tickets)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TicketSelector(
                  ticket: ticket,
                  quantity: _quantities[ticket.id] ?? 0,
                  maxQuantity: _maxQuantity,
                  onChanged: (quantity) => _setQuantity(ticket.id, quantity),
                ),
              ),
          if (tickets.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.creamLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                children: [
                  for (final ticket in tickets)
                    if ((_quantities[ticket.id] ?? 0) > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${ticket.name} × ${_quantities[ticket.id]}',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              formatNpr(
                                ticket.priceNpr * (_quantities[ticket.id] ?? 0),
                              ),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                  const Divider(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.total,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        formatNpr(total),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: AppColors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.priceNote,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: tickets.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatNpr(total),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppColors.purple,
                          ),
                        ),
                        Text(
                          l10n.ticketsSelected(_ticketTotal),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _busy || _ticketTotal == 0 ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.creamLight,
                            ),
                          )
                        : Text(l10n.continueToPayment),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SiteCard extends StatelessWidget {
  const _SiteCard({required this.site, required this.category});

  final SiteDetail site;
  final String category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cover = site.photos.isEmpty ? null : site.photos.first.url;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          AppNetworkImage(
            url: cover,
            width: 72,
            height: 72,
            borderRadius: 14,
            placeholderIcon: Icons.account_balance_outlined,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  site.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                if (site.address != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    site.address!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 7),
                InfoPill(
                  icon: Icons.person_outline,
                  label: ticketCategoryLabel(category, l10n),
                  color: AppColors.purple,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketSelector extends StatelessWidget {
  const _TicketSelector({
    required this.ticket,
    required this.quantity,
    required this.maxQuantity,
    required this.onChanged,
  });

  final SiteTicketType ticket;
  final int quantity;
  final int maxQuantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.confirmation_number_outlined,
              color: AppColors.forest,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticket.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  formatNpr(ticket.priceNpr),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.purple,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _QuantityStepper(
            quantity: quantity,
            maxQuantity: maxQuantity,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.maxQuantity,
    required this.onChanged,
  });

  final int quantity;
  final int maxQuantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepperButton(
          icon: Icons.remove,
          tooltip: l10n.decreaseQuantity,
          onPressed: quantity == 0 ? null : () => onChanged(quantity - 1),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        _StepperButton(
          icon: Icons.add,
          tooltip: l10n.increaseQuantity,
          onPressed: quantity >= maxQuantity
              ? null
              : () => onChanged(quantity + 1),
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.creamDark,
          disabledBackgroundColor: AppColors.creamDark.withValues(alpha: 0.5),
          foregroundColor: AppColors.forest,
          disabledForegroundColor: AppColors.muted,
        ),
        icon: Icon(icon, size: 18),
      ),
    );
  }
}
