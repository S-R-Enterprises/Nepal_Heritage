import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/bookings_data.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.bookingId});

  final int bookingId;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  Timer? _timer;
  String _gateway = 'esewa';
  String _flow = 'intent';
  bool _developerMode = false;
  PaymentInitiation? _initiation;
  PaymentRecord? _activePayment;
  Booking? _result;
  String? _idempotencyKey;
  bool _busy = false;
  bool _awaitingBrowser = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _selectGateway(String gateway) {
    if (_gateway == gateway) return;
    setState(() {
      _gateway = gateway;
      _initiation = null;
      _activePayment = null;
      _idempotencyKey = null;
      _awaitingBrowser = false;
    });
  }

  void _resetInitiation() {
    setState(() {
      _initiation = null;
      _activePayment = null;
      _idempotencyKey = null;
      _awaitingBrowser = false;
    });
  }

  void _selectFlow(String flow) {
    if (_flow == flow) return;
    setState(() => _flow = flow);
    _resetInitiation();
  }

  Future<void> _startPayment(Booking booking) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    _idempotencyKey ??= newIdempotencyKey();

    try {
      final initiation = await ref
          .read(bookingsRepositoryProvider)
          .initiate(
            gateway: _gateway,
            bookingId: booking.id,
            idempotencyKey: _idempotencyKey!,
            flow: _gateway == 'esewa' && _developerMode ? _flow : null,
          );
      if (!mounted) return;
      setState(() {
        _initiation = initiation;
        _activePayment = initiation.payment;
        _busy = false;
      });

      if (initiation.mock) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.demoPaymentTitle),
            content: Text(l10n.demoPaymentBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.confirmTestPayment),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await _confirmPayment(booking);
        }
        return;
      }

      final checkoutUrl = initiation.checkoutUrl;
      if (checkoutUrl != null && checkoutUrl.isNotEmpty) {
        final uri = Uri.parse(checkoutUrl);
        final canOpen = await canLaunchUrl(uri);
        if (!canOpen) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(l10n.esewaAppMissing)));
          }
        } else {
          final opened = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (!opened && mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(l10n.genericError)));
          }
        }
      }
      if (mounted) setState(() => _awaitingBrowser = true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    }
  }

  Future<void> _confirmPayment(Booking booking) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final payment = _activePayment ?? booking.latestInitiatedPayment;
    if (payment == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.paymentNotConfirmed)));
      return;
    }

    setState(() => _busy = true);
    try {
      final confirmed = await ref
          .read(bookingsRepositoryProvider)
          .confirm(gateway: payment.gateway, paymentId: payment.id);
      ref.invalidate(myBookingsProvider);
      ref.invalidate(bookingProvider(widget.bookingId));
      if (!mounted) return;
      _timer?.cancel();
      setState(() {
        _result = confirmed;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (error is ApiException &&
          (error.code == 'BOOKING_EXPIRED' ||
              error.code == 'PAYMENT_FAILED' ||
              error.code == 'BOOKING_NOT_PAYABLE')) {
        ref.invalidate(bookingProvider(widget.bookingId));
        ref.invalidate(myBookingsProvider);
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    }
  }

  Future<void> _cancelBooking(Booking booking) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cancelBooking),
        content: Text(l10n.cancelBookingConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.keepBooking),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.cancelBooking),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      final cancelled = await ref
          .read(bookingsRepositoryProvider)
          .cancel(booking.id);
      ref.invalidate(myBookingsProvider);
      ref.invalidate(bookingProvider(widget.bookingId));
      if (!mounted) return;
      _timer?.cancel();
      setState(() {
        _result = cancelled;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    }
  }

  String _remainingLabel(Booking booking) {
    final hold = booking.holdExpiresAt;
    if (hold == null) return '—';
    final remaining = hold.difference(DateTime.now());
    if (remaining.isNegative) return '00:00';
    final minutes = remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bookingAsync = ref.watch(bookingProvider(widget.bookingId));

    if (_result != null) {
      return _buildResult(_result!);
    }

    return bookingAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(l10n.payment)),
        body: const LoadingState(),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: Text(l10n.payment)),
        body: ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(bookingProvider(widget.bookingId)),
        ),
      ),
      data: _buildPending,
    );
  }

  Widget _buildPending(Booking booking) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final config = ref.watch(paymentConfigProvider).value;
    final esewaTest = config?.isEsewaTest ?? true;
    final pendingPayment = _activePayment ?? booking.latestInitiatedPayment;
    final holdActive = booking.isHoldActive;
    final hasPayment = pendingPayment != null;

    if (booking.isPaid) {
      return _buildResult(booking);
    }
    if (!booking.isPending || !holdActive) {
      return _buildBookingClosed(booking);
    }

    final primaryLabel = hasPayment
        ? (_initiation?.mock == true
              ? l10n.confirmTestPayment
              : l10n.confirmPayment)
        : l10n.payNow(formatNpr(booking.totalNpr));
    final showDemoNotice = _initiation?.mock == true;
    final showBrowserNotice = _awaitingBrowser && !(_initiation?.mock ?? false);

    if (!booking.isPending) {
      return _buildBookingClosed(booking);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.payment)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _BookingSummaryCard(booking: booking),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: holdActive
                  ? AppColors.gold.withValues(alpha: 0.22)
                  : AppColors.danger.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: holdActive
                    ? AppColors.goldDeep.withValues(alpha: 0.5)
                    : AppColors.danger.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  holdActive ? Icons.timer_outlined : Icons.timer_off_outlined,
                  color: holdActive ? AppColors.goldDeep : AppColors.danger,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    holdActive
                        ? l10n.holdExpiresIn(_remainingLabel(booking))
                        : l10n.holdExpired,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: holdActive ? AppColors.ink : AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showDemoNotice) ...[
            const SizedBox(height: 10),
            _NoticeCard(
              icon: Icons.science_outlined,
              title: l10n.demoMode,
              body: l10n.demoPaymentBody,
              color: AppColors.purple,
            ),
          ],
          if (showBrowserNotice) ...[
            const SizedBox(height: 10),
            _NoticeCard(
              icon: Icons.open_in_browser,
              title: l10n.realPaymentNote,
              body: l10n.holdNotice(15),
              color: AppColors.skyDeep,
            ),
          ],
          const SizedBox(height: 22),
          SectionHeader(title: l10n.paymentMethod),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _GatewayCard(
                  gateway: 'esewa',
                  label: l10n.payWithEsewa,
                  icon: Icons.account_balance_wallet_outlined,
                  color: AppColors.forest,
                  selected: _gateway == 'esewa',
                  enabled: !_busy,
                  onTap: () => _selectGateway('esewa'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _GatewayCard(
                  gateway: 'khalti',
                  label: l10n.payWithKhalti,
                  icon: Icons.credit_card_outlined,
                  color: AppColors.purple,
                  selected: _gateway == 'khalti',
                  enabled: !_busy,
                  onTap: () => _selectGateway('khalti'),
                ),
              ),
            ],
          ),
          if (_gateway == 'esewa') ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.creamLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _developerMode,
                    onChanged: _busy
                        ? null
                        : (value) {
                            setState(() => _developerMode = value);
                            _resetInitiation();
                          },
                    title: Text(l10n.esewaTestMode),
                    subtitle: Text(
                      esewaTest
                          ? l10n.esewaTestModeBody
                          : l10n.developerFlowHint,
                    ),
                  ),
                  if (_developerMode) ...[
                    const SizedBox(height: 2),
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'intent',
                          label: Text(l10n.esewaFlowIntent),
                          icon: const Icon(Icons.smartphone_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: 'epay',
                          label: Text(l10n.esewaFlowEpay),
                          icon: const Icon(Icons.language_outlined, size: 16),
                        ),
                      ],
                      selected: {_flow},
                      onSelectionChanged: (selection) =>
                          _selectFlow(selection.first),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.creamLight,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.amountDue,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      formatNpr(booking.totalNpr),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.event_outlined,
                      size: 15,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      formatDate(booking.visitDate, locale),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy || !holdActive
                ? null
                : () => hasPayment
                      ? _confirmPayment(booking)
                      : _startPayment(booking),
            child: _busy
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.creamLight,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(l10n.processingPayment),
                    ],
                  )
                : Text(primaryLabel),
          ),
          if (hasPayment && !_busy) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _confirmPayment(booking),
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.checkAgain),
            ),
          ],
          const SizedBox(height: 10),
          TextButton(
            onPressed: _busy || !holdActive
                ? null
                : () => _cancelBooking(booking),
            child: Text(l10n.cancelBooking),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingClosed(Booking booking) {
    final l10n = AppLocalizations.of(context);
    final expired = booking.status == 'expired' || booking.status == 'pending';
    return Scaffold(
      appBar: AppBar(title: Text(l10n.payment)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _BookingSummaryCard(booking: booking),
          const SizedBox(height: 20),
          EmptyState(
            icon: expired ? Icons.timer_off_outlined : Icons.cancel_outlined,
            title: expired ? l10n.bookingExpired : l10n.bookingCancelled,
            body: expired ? l10n.holdExpired : l10n.paymentCancelled,
            action: FilledButton.icon(
              onPressed: () {
                final siteId = booking.site?.id;
                if (siteId != null) {
                  context.push('/sites/$siteId/book');
                } else {
                  context.go('/tickets');
                }
              },
              icon: const Icon(Icons.confirmation_number_outlined, size: 18),
              label: Text(l10n.bookAgain),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(Booking booking) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final paid = booking.status == 'paid';
    final ticketRows = <({int id, String name, String status})>[
      for (final item in booking.items)
        for (final ticket in item.tickets)
          (id: ticket.id, name: item.name, status: ticket.status),
    ];

    if (!paid) {
      return _buildBookingClosed(booking);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.paymentSuccess)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.24),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: AppColors.gold,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.paymentSuccess,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.creamLight,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.paymentSuccessBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.creamLight.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _BookingSummaryCard(booking: booking),
          if (ticketRows.isNotEmpty) ...[
            const SizedBox(height: 22),
            SectionHeader(title: l10n.yourTickets),
            const SizedBox(height: 8),
            for (final row in ticketRows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _TicketRow(
                  name: row.name,
                  status: row.status,
                  onTap: () => context.push('/tickets/${row.id}'),
                ),
              ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => context.go('/tickets'),
            icon: const Icon(Icons.confirmation_number_outlined, size: 18),
            label: Text(l10n.viewAllTickets),
          ),
          const SizedBox(height: 8),
          Text(
            formatDate(booking.visitDate, locale),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BookingSummaryCard extends StatelessWidget {
  const _BookingSummaryCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final site = booking.site;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.creamLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          Row(
            children: [
              AppNetworkImage(
                url: site?.photoUrl,
                width: 64,
                height: 64,
                borderRadius: 13,
                placeholderIcon: Icons.account_balance_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      site?.name ?? l10n.bookingLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.bookingRef(booking.id),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Flexible(
                          child: _StatusChip(
                            label: bookingStatusLabel(booking.status, l10n),
                            color: booking.isPaid
                                ? AppColors.success
                                : AppColors.goldDeep,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            formatDate(booking.visitDate, locale),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          for (final item in booking.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.name} × ${item.quantity}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    formatNpr(item.lineTotalNpr),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          const Divider(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(l10n.total, style: theme.textTheme.titleMedium),
              ),
              Text(
                formatNpr(booking.totalNpr),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppColors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GatewayCard extends StatelessWidget {
  const _GatewayCard({
    required this.gateway,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String gateway;
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected ? color.withValues(alpha: 0.1) : AppColors.creamLight,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? color : AppColors.outline,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 22),
                  const Spacer(),
                  if (selected)
                    Icon(Icons.check_circle, color: color, size: 20),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                gatewayLabel(gateway),
                style: theme.textTheme.titleMedium?.copyWith(color: color),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(color: color),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(body, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({
    required this.name,
    required this.status,
    required this.onTap,
  });

  final String name;
  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      color: AppColors.creamLight,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.qr_code_2,
                  color: AppColors.forest,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      ticketStatusLabel(status, l10n),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                l10n.viewTicket,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.purple,
                ),
              ),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.purple,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}
