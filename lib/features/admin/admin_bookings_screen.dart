import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/admin_data.dart';

class AdminBookingsScreen extends ConsumerStatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  ConsumerState<AdminBookingsScreen> createState() =>
      _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends ConsumerState<AdminBookingsScreen> {
  String? _status;
  String _q = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  AdminBookingFilter get _filter => AdminBookingFilter(status: _status, q: _q);

  Future<void> _refund(AdminBooking booking) async {
    final l10n = AppLocalizations.of(context);
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _RefundDialog(booking: booking),
    );
    if (reason == null) return;

    try {
      await ref.read(adminRepositoryProvider).refundBooking(booking.id, reason);
      ref.invalidate(adminBookingsProvider(_filter));
      ref.invalidate(adminSummaryProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.adminRefundDone)));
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
    final bookings = ref.watch(adminBookingsProvider(_filter));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminBookings)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.adminBookingSearchHint,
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
                _FilterChip(
                  label: l10n.all,
                  value: null,
                  selected: _status == null,
                  onSelected: _selectStatus,
                ),
                _FilterChip(
                  label: l10n.statusPaid,
                  value: 'paid',
                  selected: _status == 'paid',
                  onSelected: _selectStatus,
                ),
                _FilterChip(
                  label: l10n.statusAwaitingPayment,
                  value: 'pending',
                  selected: _status == 'pending',
                  onSelected: _selectStatus,
                ),
                _FilterChip(
                  label: l10n.statusRefunded,
                  value: 'refunded',
                  selected: _status == 'refunded',
                  onSelected: _selectStatus,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: bookings.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminBookingsProvider(_filter)),
              ),
              data: (rows) {
                if (rows.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: l10n.adminNoBookings,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.refresh(adminBookingsProvider(_filter).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final booking = rows[index];
                      return _BookingCard(
                        booking: booking,
                        locale: locale,
                        onRefund: () => _refund(booking),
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

  void _selectStatus(String? status) => setState(() => _status = status);
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.locale,
    required this.onRefund,
  });

  final AdminBooking booking;
  final String locale;
  final VoidCallback onRefund;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final payment = booking.payments.isEmpty ? null : booking.payments.first;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.adminBookingRef(booking.id),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                InfoPill(
                  icon: Icons.circle,
                  label: bookingStatusLabel(booking.status, l10n),
                  color: switch (booking.status) {
                    'paid' => AppColors.success,
                    'refunded' => AppColors.purple,
                    'cancelled' || 'expired' => AppColors.danger,
                    _ => AppColors.goldDeep,
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              booking.userName.isEmpty ? booking.userEmail : booking.userName,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (booking.userName.isNotEmpty)
              Text(
                booking.userEmail,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 6),
            Text(
              booking.sites.join(', '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                InfoPill(
                  icon: Icons.event_outlined,
                  label: formatDate(booking.visitDate, locale),
                  color: AppColors.skyDeep,
                ),
                InfoPill(
                  icon: Icons.payments_outlined,
                  label: formatNpr(booking.totalNpr),
                  color: AppColors.forest,
                ),
                InfoPill(
                  icon: Icons.qr_code_2,
                  label: l10n.adminBookingTickets(
                    booking.usedTickets,
                    booking.ticketCount,
                  ),
                  color: AppColors.goldDeep,
                ),
              ],
            ),
            if (payment != null) ...[
              const SizedBox(height: 6),
              Text(
                '${gatewayLabel(payment.gateway)} · ${payment.status}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (booking.status == 'paid') ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onRefund,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
                icon: const Icon(Icons.undo, size: 18),
                label: Text(l10n.adminBookingRefund),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RefundDialog extends StatefulWidget {
  const _RefundDialog({required this.booking});

  final AdminBooking booking;

  @override
  State<_RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends State<_RefundDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.adminRefundTitle(widget.booking.id)),
      content: SizedBox(
        width: Responsive.dialogWidth(context, 440),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.adminRefundBody(formatNpr(widget.booking.totalNpr)),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reason,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: l10n.adminRefundReason,
                  hintText: l10n.adminRefundReasonHint,
                ),
                validator: (value) =>
                    (value ?? '').trim().length < 3 ? l10n.requiredField : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(_reason.text.trim());
          },
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          child: Text(l10n.adminBookingRefund),
        ),
      ],
    );
  }
}
