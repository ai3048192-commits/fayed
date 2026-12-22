import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/engagement_models.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';

final handoverProvider = StreamProvider.autoDispose.family<Handover?, String>(
  (ref, requestId) => ref.watch(engagementRepoProvider).handover(requestId),
);

/// The beneficiary's pickup receipt: a QR the pharmacist scans at handover.
/// Once scanned, it turns into a proof that the medicine was received.
class HandoverReceiptCard extends ConsumerWidget {
  const HandoverReceiptCard({super.key, required this.requestId, required this.medicineName, required this.quantity});
  final String requestId;
  final String medicineName;
  final int quantity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final h = ref.watch(handoverProvider(requestId)).value;
    if (h == null) return const SizedBox.shrink();

    if (h.confirmed) {
      return AppCard(
        color: c.successSoft,
        child: Row(children: [
          const IconTile(icon: AppIcons.success, tone: Tone.success),
          const SizedBox(width: Space.x3),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.handoverDoneTitle, style: context.text.titleMedium?.copyWith(color: c.success)),
              Text(l.handoverDoneBody(formatDate(context, h.confirmedAt)), style: context.text.bodySmall),
            ]),
          ),
        ]),
      );
    }

    return AppCard(
      child: Column(children: [
        Row(children: [
          const IconTile(icon: AppIcons.qr),
          const SizedBox(width: Space.x3),
          Expanded(child: Text(l.handoverReceiptTitle, style: context.text.titleMedium)),
        ]),
        const SizedBox(height: Space.x3),
        Text(l.handoverReceiptBody, style: context.text.bodyMedium),
        const SizedBox(height: Space.x4),
        // Always black on white, so any scanner reads it (also in dark mode).
        Container(
          padding: const EdgeInsets.all(Space.x3),
          decoration: BoxDecoration(color: Colors.white, borderRadius: Radii.cardR),
          child: QrImageView(
            data: h.payload,
            size: 220,
            backgroundColor: Colors.white,
            semanticsLabel: l.handoverReceiptTitle,
          ),
        ),
        const SizedBox(height: Space.x3),
        Text(l.handoverManualCode, style: context.text.labelMedium),
        SelectableText(
          h.displayCode,
          textDirection: TextDirection.ltr,
          style: context.text.titleLarge?.copyWith(letterSpacing: 2, color: c.primary),
        ),
        const SizedBox(height: Space.x2),
        Text('$medicineName • ${l.quantity}: $quantity', style: context.text.bodySmall, textAlign: TextAlign.center),
        const SizedBox(height: Space.x3),
        InfoBanner(text: l.handoverKeepPrivate, tone: Tone.warning, icon: AppIcons.lock),
      ]),
    );
  }
}

/// Pharmacist: scan the beneficiary's receipt (or type its code) to hand
/// the medicine over. This is the only way a request becomes "fulfilled".
class HandoverScanScreen extends ConsumerStatefulWidget {
  const HandoverScanScreen({super.key});

  @override
  ConsumerState<HandoverScanScreen> createState() => _HandoverScanScreenState();
}

class _HandoverScanScreenState extends ConsumerState<HandoverScanScreen> {
  final _scanner = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  final _code = TextEditingController();
  bool _busy = false;
  bool _manual = kIsWeb;

  @override
  void dispose() {
    _scanner.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm(String raw) async {
    if (_busy || raw.trim().isEmpty) return;
    setState(() => _busy = true);
    await _scanner.stop().catchError((Object _) {});
    try {
      final r = await ref.read(engagementRepoProvider).confirmHandover(raw);
      if (!mounted) return;
      if (r.ok) {
        HapticFeedback.heavyImpact();
        await showSuccessSheet(
          context,
          title: context.l10n.handoverSuccessTitle,
          body: context.l10n.handoverSuccessBody(r.medicineName, r.quantity),
        );
        if (mounted) context.pop();
        return;
      }
      HapticFeedback.vibrate();
      showToast(context, r.error.isNotEmpty ? r.error : context.l10n.errorGeneric, error: true);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (!_manual) _scanner.start().catchError((Object _) {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.handoverScanTitle),
        actions: [
          if (!_manual)
            IconButton(
              tooltip: l.handoverTorch,
              icon: const Icon(AppIcons.flashlight),
              onPressed: () => _scanner.toggleTorch(),
            ),
          IconButton(
            tooltip: _manual ? l.handoverUseCamera : l.handoverTypeCode,
            icon: Icon(_manual ? AppIcons.camera : AppIcons.keyboard),
            onPressed: kIsWeb ? null : () => setState(() => _manual = !_manual),
          ),
        ],
      ),
      body: _manual
          ? ListView(
              padding: const EdgeInsets.all(Space.screen),
              children: [
                InfoBanner(text: l.handoverTypeHint, icon: AppIcons.keyboard),
                const SizedBox(height: Space.x4),
                AppTextField(
                  label: l.handoverManualCode,
                  controller: _code,
                  icon: AppIcons.qr,
                  maxLength: 14,
                  textDirection: TextDirection.ltr,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Fa-f0-9-]')),
                    TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toUpperCase())),
                  ],
                  textInputAction: TextInputAction.done,
                  onSubmitted: _confirm,
                ),
                const SizedBox(height: Space.x4),
                PrimaryButton(label: l.handoverConfirm, icon: AppIcons.success, loading: _busy, onPressed: () => _confirm(_code.text)),
              ],
            )
          : Stack(children: [
              MobileScanner(
                controller: _scanner,
                onDetect: (capture) {
                  final v = capture.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
                  if (v != null && v.startsWith('fayed:handover:')) _confirm(v);
                },
                errorBuilder: (context, error) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.x8),
                    child: Text(l.handoverCameraError, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(border: Border.all(color: c.accent, width: 4), borderRadius: Radii.cardR),
                ),
              ),
              PositionedDirectional(
                start: Space.screen,
                end: Space.screen,
                bottom: Space.x8,
                child: Material(
                  color: c.surface,
                  borderRadius: Radii.cardR,
                  child: Padding(
                    padding: const EdgeInsets.all(Space.x4),
                    child: Row(children: [
                      if (_busy) const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3))
                      else Icon(AppIcons.scan, color: c.primary),
                      const SizedBox(width: Space.x3),
                      Expanded(child: Text(l.handoverScanHint, style: context.text.bodyMedium)),
                    ]),
                  ),
                ),
              ),
            ]),
    );
  }
}
