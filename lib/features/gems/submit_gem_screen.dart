import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/generated/app_localizations.dart';
import 'data/gems_data.dart';

class SubmitGemScreen extends ConsumerStatefulWidget {
  const SubmitGemScreen({super.key});

  @override
  ConsumerState<SubmitGemScreen> createState() => _SubmitGemScreenState();
}

class _SubmitGemScreenState extends ConsumerState<SubmitGemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _picker = ImagePicker();
  final List<_PhotoDraft> _photos = [];
  String _category = 'viewpoint';
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final l10n = AppLocalizations.of(context);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photos.add(
          _PhotoDraft(
            bytes: bytes,
            fileName: file.name,
            contentType: _contentType(file.name),
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.photoUploadFailed)));
    }
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_photos.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.photoRequired)));
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final repository = ref.read(gemsRepositoryProvider);
      final urls = <String>[];
      for (final photo in _photos) {
        urls.add(
          await repository.uploadImage(
            bytes: photo.bytes,
            fileName: photo.fileName,
            contentType: photo.contentType,
          ),
        );
      }
      await repository.submit(
        name: _name.text.trim(),
        description: _description.text.trim(),
        category: _category,
        latitude: double.parse(_latitude.text.trim()),
        longitude: double.parse(_longitude.text.trim()),
        photos: urls,
      );
      ref.invalidate(gemsProvider);
      ref.invalidate(myGemsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.gemSubmitted)));
      context.go('/gems');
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

    return Scaffold(
      appBar: AppBar(title: Text(l10n.submitGem)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                l10n.submitGemBody,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.gemName,
                  prefixIcon: const Icon(Icons.landscape_outlined),
                ),
                validator: (value) => (value == null || value.trim().length < 3)
                    ? l10n.nameRequired
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(
                  labelText: l10n.category,
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'viewpoint',
                    child: Text(l10n.categoryViewpoint),
                  ),
                  DropdownMenuItem(
                    value: 'temple',
                    child: Text(l10n.categoryTemple),
                  ),
                  DropdownMenuItem(
                    value: 'eatery',
                    child: Text(l10n.categoryEatery),
                  ),
                  DropdownMenuItem(
                    value: 'trail',
                    child: Text(l10n.categoryTrail),
                  ),
                  DropdownMenuItem(
                    value: 'other',
                    child: Text(l10n.categoryOther),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _description,
                minLines: 4,
                maxLines: 8,
                maxLength: 5000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.gemDescription,
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 20) {
                    return l10n.descriptionTooShort;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 6),
              Text(l10n.location, style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                l10n.pickOnMap,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _latitude,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: InputDecoration(labelText: l10n.latitude),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < -90 || parsed > 90) {
                          return l10n.latitudeRequired;
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _longitude,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: InputDecoration(labelText: l10n.longitude),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < -180 || parsed > 180) {
                          return l10n.longitudeRequired;
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.photos,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _busy ? null : _addPhoto,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(l10n.addPhoto),
                  ),
                ],
              ),
              if (_photos.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _photos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) => Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            _photos[index].bytes,
                            width: 110,
                            height: 110,
                            fit: BoxFit.cover,
                            // Source bytes can be ~2000px; only a 110px
                            // thumbnail is on screen.
                            cacheWidth: 220,
                            cacheHeight: 220,
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Material(
                            color: AppColors.ink.withValues(alpha: 0.65),
                            shape: const CircleBorder(),
                            child: IconButton(
                              visualDensity: VisualDensity.compact,
                              iconSize: 18,
                              color: AppColors.creamLight,
                              tooltip: l10n.remove,
                              onPressed: _busy
                                  ? null
                                  : () =>
                                        setState(() => _photos.removeAt(index)),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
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
                          Text(l10n.submitting),
                        ],
                      )
                    : Text(l10n.submit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoDraft {
  const _PhotoDraft({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });

  final Uint8List bytes;
  final String fileName;
  final String contentType;
}

String _contentType(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}
