import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/models.dart';
import '../../data/repositories/storage_repository.dart';
import '../../state/providers.dart';
import '../labels.dart';
import 'feedback.dart';

/// Picks images from camera/gallery (re-encoded and downscaled on device,
/// which also drops most embedded metadata) and validates type and size.
class FilePickerGrid extends StatelessWidget {
  const FilePickerGrid({
    super.key,
    required this.files,
    required this.onChanged,
    required this.max,
    required this.addLabel,
  });

  final List<UploadFile> files;
  final ValueChanged<List<UploadFile>> onChanged;
  final int max;
  final String addLabel;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final l = context.l10n;
    try {
      final x = await ImagePicker().pickImage(source: source, maxWidth: 2000, maxHeight: 2000, imageQuality: 82);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      final f = UploadFile.fromNameAndBytes(x.name, bytes);
      if (!context.mounted) return;
      if (f == null) {
        showToast(context, l.errorGeneric, error: true);
        return;
      }
      if (f.tooLarge) {
        showToast(context, l.photoTooLarge, error: true);
        return;
      }
      onChanged([...files, f]);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  void _chooseSource(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.x4, 0, Space.x4, Space.x5),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(AppIcons.camera),
            title: Text(ctx.l10n.commonCamera),
            onTap: () {
              Navigator.pop(ctx);
              _pick(context, ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(AppIcons.upload),
            title: Text(ctx.l10n.commonGallery),
            onTap: () {
              Navigator.pop(ctx);
              _pick(context, ImageSource.gallery);
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: Space.x3,
      runSpacing: Space.x3,
      children: [
        for (var i = 0; i < files.length; i++)
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: Radii.inputR,
                child: files[i].contentType == 'application/pdf'
                    ? Container(width: 96, height: 96, color: c.surfaceMuted, child: Icon(AppIcons.file, color: c.primary))
                    : Image.memory(files[i].bytes, width: 96, height: 96, fit: BoxFit.cover, gaplessPlayback: true,
                        // Decode at thumbnail size, not the full photo (memory on low-end phones).
                        cacheWidth: (2 * 96 * MediaQuery.devicePixelRatioOf(context)).round()),
              ),
              PositionedDirectional(
                top: -10,
                end: -10,
                child: IconButton.filledTonal(
                  tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                  iconSize: IconSizes.s,
                  onPressed: () => onChanged([...files]..removeAt(i)),
                  icon: const Icon(AppIcons.close),
                ),
              ),
            ],
          ),
        if (files.length < max)
          Semantics(
            button: true,
            label: addLabel,
            child: InkWell(
              borderRadius: Radii.inputR,
              onTap: () => _chooseSource(context),
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  borderRadius: Radii.inputR,
                  border: Border.all(color: c.primary.withValues(alpha: 0.5), width: 1.5),
                  color: c.primarySoft.withValues(alpha: 0.5),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(AppIcons.camera, color: c.primary),
                  const SizedBox(height: Space.x1),
                  Text(addLabel, style: context.text.labelSmall?.copyWith(color: c.primary), textAlign: TextAlign.center),
                ]),
              ),
            ),
          ),
      ],
    );
  }
}

final _fileProvider = FutureProvider.autoDispose.family<StoredFile, String>(
  (ref, path) => ref.watch(storageRepoProvider).read(path),
);

/// Displays a private file (image or PDF placeholder) read through the SDK.
class SecureFileTile extends ConsumerWidget {
  const SecureFileTile({super.key, required this.path, this.size = 112});
  final String path;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final v = ref.watch(_fileProvider(path));
    Widget box(Widget child) => ClipRRect(
          borderRadius: Radii.inputR,
          child: Container(width: size, height: size, color: c.surfaceMuted, child: child),
        );
    return v.when(
      loading: () => box(const Center(child: CircularProgressIndicator(strokeWidth: 2))),
      error: (_, _) => Tooltip(
        message: context.l10n.reviewDocumentLoadFailed,
        child: box(Icon(AppIcons.alert, color: c.error)),
      ),
      data: (f) => f.isPdf
          ? box(Icon(AppIcons.file, color: c.primary, size: 40))
          : GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  insetPadding: const EdgeInsets.all(Space.x4),
                  child: InteractiveViewer(child: Image.memory(f.bytes)),
                ),
              ),
              child: box(Image.memory(f.bytes, fit: BoxFit.cover,
                  // A 2000 px photo decoded at full size is ~16 MB; 2× the tile width keeps landscape shots sharp under BoxFit.cover (~1 MB).
                  cacheWidth: (2 * size * MediaQuery.devicePixelRatioOf(context)).round())),
            ),
    );
  }
}

/// Vertical status timeline.
class Timeline extends StatelessWidget {
  const Timeline({super.key, required this.events});
  final List<TimelineEvent> events;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Column(
      children: [
        for (var i = 0; i < events.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 24,
                  child: Column(children: [
                    Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.only(top: 6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == events.length - 1 ? c.primary : c.surface,
                        border: Border.all(color: c.primary, width: 2),
                      ),
                    ),
                    if (i != events.length - 1) Expanded(child: Container(width: 2, color: c.border)),
                  ]),
                ),
                const SizedBox(width: Space.x3),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Space.x4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(anyStatusLabel(l, events[i].status), style: context.text.titleSmall),
                        if (events[i].message.isNotEmpty)
                          Text(events[i].message, style: context.text.bodyMedium),
                        Text(formatDate(context, events[i].at), style: context.text.bodySmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
