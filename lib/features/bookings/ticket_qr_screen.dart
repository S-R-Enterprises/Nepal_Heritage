import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/bookings_data.dart';

class TicketQrScreen extends ConsumerWidget {
  const TicketQrScreen({super.key, required this.ticketId});

  final int ticketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ticket = ref.watch(ticketProvider(ticketId));

    return ticket.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(l10n.ticketLabel)),
        body: const LoadingState(),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: Text(l10n.ticketLabel)),
        body: ErrorState(
          message: errorText(error, l10n),
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(ticketProvider(ticketId)),
        ),
      ),
      data: (data) => _TicketView(ticket: data),
    );
  }
}

class _TicketView extends ConsumerWidget {
  const _TicketView({required this.ticket});

  final TicketDetail ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final statusColor = _statusColor(ticket.status);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ticketLabel),
        actions: [
          IconButton(
            tooltip: l10n.checkAgain,
            onPressed: () => ref.invalidate(ticketProvider(ticket.id)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (ticket.isOffline) ...[
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.goldDeep.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: AppColors.goldDeep,
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.offlineTicket,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.goldDeep,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.offlineTicketBody,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          Container(
            decoration: BoxDecoration(
              color: AppColors.creamLight,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: const BoxDecoration(
                    gradient: AppColors.heroGradient,
                  ),
                  child: Row(
                    children: [
                      AppNetworkImage(
                        url: ticket.site?.photoUrl,
                        width: Responsive.cardWidth(context, 54),
                        height: Responsive.cardWidth(context, 54),
                        borderRadius: 13,
                        placeholderIcon: Icons.account_balance_outlined,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ticket.site?.name ?? l10n.siteLabel,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppColors.creamLight,
                              ),
                            ),
                            if (ticket.site?.address != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                ticket.site!.address!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.creamLight.withValues(
                                    alpha: 0.75,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: _StatusChip(
                              label: ticketStatusLabel(ticket.status, l10n),
                              color: statusColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              l10n.bookingRef(ticket.bookingId),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.outline),
                        ),
                        child: Column(
                          children: [
                            if (ticket.qrPayload.isNotEmpty)
                              QrImageView(
                                data: ticket.qrPayload,
                                version: QrVersions.auto,
                                size: Responsive.cardWidth(context, 236),
                                gapless: false,
                                backgroundColor: Colors.white,
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: AppColors.ink,
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: AppColors.ink,
                                ),
                                errorCorrectionLevel: QrErrorCorrectLevel.M,
                              )
                            else
                              const Padding(
                                padding: EdgeInsets.all(40),
                                child: Icon(
                                  Icons.qr_code_2,
                                  size: 90,
                                  color: AppColors.muted,
                                ),
                              ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.showQr,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      _DetailRow(
                        icon: Icons.confirmation_number_outlined,
                        label: l10n.ticketType,
                        value: ticket.ticketTypeName,
                      ),
                      _DetailRow(
                        icon: Icons.event_outlined,
                        label: l10n.validFor,
                        value: formatDate(ticket.validForDate, locale),
                      ),
                      _DetailRow(
                        icon: Icons.place_outlined,
                        label: l10n.siteLabel,
                        value: ticket.site?.name ?? '—',
                      ),
                      if (ticket.usedAt != null)
                        _DetailRow(
                          icon: Icons.check_circle_outline,
                          label: l10n.statusUsed,
                          value: formatDate(ticket.usedAt, locale),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.scanQrHint,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 17, color: AppColors.muted),
          const SizedBox(width: 7),
          Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'used':
      return AppColors.skyDeep;
    case 'expired':
    case 'cancelled':
      return AppColors.danger;
    default:
      return AppColors.success;
  }
}
