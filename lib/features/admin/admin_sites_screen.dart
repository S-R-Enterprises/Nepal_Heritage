import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/common.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/admin_data.dart';

class AdminSitesScreen extends ConsumerStatefulWidget {
  const AdminSitesScreen({super.key});

  @override
  ConsumerState<AdminSitesScreen> createState() => _AdminSitesScreenState();
}

class _AdminSitesScreenState extends ConsumerState<AdminSitesScreen> {
  final _search = TextEditingController();
  String _q = '';
  String? _busySiteId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addPhoto(AdminSite site) async {
    final l10n = AppLocalizations.of(context);
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (file == null) return;

    setState(() => _busySiteId = site.id.toString());
    try {
      final bytes = await file.readAsBytes();
      final repository = ref.read(adminRepositoryProvider);
      final url = await repository.uploadSitePhoto(
        bytes: bytes,
        contentType: _contentType(file.name),
      );
      await repository.replaceSitePhotos(site.id, [...site.photoUrls, url]);
      ref.invalidate(adminSitesProvider(_q));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.adminSitePhotoAdded)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    } finally {
      if (mounted) setState(() => _busySiteId = null);
    }
  }

  Future<void> _removePhoto(AdminSite site, String url) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busySiteId = site.id.toString());
    try {
      final urls = site.photoUrls.where((item) => item != url).toList();
      await ref.read(adminRepositoryProvider).replaceSitePhotos(site.id, urls);
      ref.invalidate(adminSitesProvider(_q));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.adminSitePhotoRemoved)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errorText(error, l10n))));
    } finally {
      if (mounted) setState(() => _busySiteId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sites = ref.watch(adminSitesProvider(_q));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminSites)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.adminSiteSearchHint,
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
          Expanded(
            child: sites.when(
              loading: () => const LoadingState(),
              error: (error, _) => ErrorState(
                message: errorText(error, l10n),
                retryLabel: l10n.retry,
                onRetry: () => ref.invalidate(adminSitesProvider(_q)),
              ),
              data: (rows) {
                if (rows.isEmpty) {
                  return EmptyState(
                    icon: Icons.account_balance_outlined,
                    title: l10n.adminSiteNoSites,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(adminSitesProvider(_q).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final site = rows[index];
                      return _SiteCard(
                        site: site,
                        busy: _busySiteId == site.id.toString(),
                        onAdd: () => _addPhoto(site),
                        onRemove: (url) => _removePhoto(site, url),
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

class _SiteCard extends StatelessWidget {
  const _SiteCard({
    required this.site,
    required this.busy,
    required this.onAdd,
    required this.onRemove,
  });

  final AdminSite site;
  final bool busy;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: site.coverUrl == null
                        ? Container(
                            color: AppColors.creamDark,
                            child: const Icon(
                              Icons.account_balance_outlined,
                              color: AppColors.forest,
                            ),
                          )
                        : AppNetworkImage(url: site.coverUrl!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(site.name, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${heritageTypeLabel(site.heritageType, l10n)} · ${site.photoUrls.length}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : TextButton.icon(
                        onPressed: onAdd,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(l10n.adminSiteAddPhoto),
                      ),
              ],
            ),
            if (site.photoUrls.isEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l10n.adminSiteNoPhotos,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ] else ...[
              const SizedBox(height: 10),
              Text(
                l10n.adminSitePhotos,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: site.photoUrls.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final url = site.photoUrls[index];
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: AppNetworkImage(url: url, borderRadius: 10),
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: Material(
                            color: AppColors.ink.withValues(alpha: 0.65),
                            shape: const CircleBorder(),
                            child: IconButton(
                              visualDensity: VisualDensity.compact,
                              iconSize: 16,
                              color: AppColors.creamLight,
                              tooltip: l10n.remove,
                              onPressed: busy ? null : () => onRemove(url),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _contentType(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}
